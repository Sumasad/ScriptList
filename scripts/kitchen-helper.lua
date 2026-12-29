script_name('KitchenHelper');
script_version('2025-01-18');
script_dependencies('samp.events', 'inicfg');
script_author('https://samp-rp.online/members/1017623/');

local hook = require 'samp.events';
local inicfg = require 'inicfg';
local encoding = require 'encoding';
local u8 = encoding.UTF8;

encoding.default = 'cp1251';

local FF_AUTORENT_ENABLED = false;
local CONFIG_DIALOG_ID = 2003;
local DELAY_DIALOG_ID = 2004;
local MIN_DELAY, MAX_DELAY = 1, 120; -- пределы паузы после Enter, сек
local CONFIG_FILE_NAME = 'srp-kitchen-helper.ini';

local autoCookItemId = nil;
local dishesDialogId = nil;
local lastSentCommandAt = os.clock();

local state = inicfg.load({
  config = {
    autoRent = false,
    autoCook = true,
    autoKeys = false, -- отдельно от autoCook: после выбора блюда самому нажимать Alt и Enter
    cookDelay = 7    -- пауза после Enter, сек
  },
  stats = {
    rentCount = 0,
    cookCount = 0
  }
}, CONFIG_FILE_NAME);

state.config.cookDelay = tonumber(state.config.cookDelay) or 7;

local KEY_ALT, KEY_ENTER = 21, 15; -- игровые клавиши: ходьба (Alt) и вход/выход (Enter)
local MAX_ATTEMPTS = 3;

-- Шаги: alt -> enter -> confirm (если открылся диалог) -> cooking; menu - ждём новое меню блюд
local step, stepAt = nil, 0;
local lastEnterAt, attempts = -100, 0;

function setStep(name, delay)
  step, stepAt = name, os.clock() + (delay or 0);
end

function stopKeys(reason)
  if step and reason then
    sampAddChatMessage(u8:decode('{6AB1FF}[KitchenHelper] {FFFFFF}' .. reason), -1);
  end

  step, attempts = nil, 0;
end

function onDishSelected()
  if not state.config.autoKeys then
    return;
  end

  -- не раньше, чем через секунду, и не раньше конца паузы после прошлого Enter
  setStep('alt', math.max(1, lastEnterAt + state.config.cookDelay - os.clock()));
end

function onEnterPressed()
  lastEnterAt = os.clock();
  setStep('cooking', state.config.cookDelay);
end

function pressGameKey(key)
  local releaseAt = os.clock() + 0.2;

  while os.clock() < releaseAt do
    setGameKeyState(key, 255);
    wait(0);
  end
end

function processKeys()
  if not step or os.clock() < stepAt then
    return;
  end

  if step == 'confirm' then
    if sampIsDialogActive() then
      sampCloseCurrentDialogWithButton(1);
    end

    onEnterPressed();
  elseif sampIsDialogActive() or sampIsChatInputActive() then
    return; -- игрок занят, клавиши подождут
  elseif step == 'alt' then
    setStep('enter', 1.5); -- столько ждём диалог после Alt
    pressGameKey(KEY_ALT);
  elseif step == 'enter' then
    onEnterPressed();
    pressGameKey(KEY_ENTER);
  else -- cooking или menu: сервер так и не ответил
    attempts = attempts + 1;

    if attempts >= MAX_ATTEMPTS then
      stopKeys('Готовка не идёт, остановился. Выберите блюдо заново.');
    elseif step == 'menu' then
      setStep('menu', 3);
      openKitchenMenu();
    else
      setStep('alt');
    end
  end
end

function main()
  sampRegisterChatCommand('cook', showConfigDialog);

  while not isSampAvailable() do
    wait(100);
  end

  while true do
    wait(100);
    processKeys();

    local result, button, listId, input = sampHasDialogRespond(CONFIG_DIALOG_ID);

    if result and button == 1 then
      local listItems = splitDialogBody(sampGetDialogText());
      local listText = listItems[listId + 1];
      local openDelayDialog = false;

      if listText:find('Аренда') then
        state.config.autoRent = not state.config.autoRent;
      elseif listText:find('Готовка') then
        state.config.autoCook = not state.config.autoCook;

        if not state.config.autoCook then
          autoCookItemId = nil;
        end
      elseif listText:find('Alt и Enter') then
        state.config.autoKeys = not state.config.autoKeys;
        stopKeys();
      elseif listText:find('Пауза') then
        openDelayDialog = true;
      elseif listText:find('Сбросить статистику') then
        state.stats.cookCount = 0;
        state.stats.rentCount = 0;
      end

      saveConfig(state);

      if openDelayDialog then
        showDelayDialog();
      else
        showConfigDialog();
      end
    end

    local delayResult, delayButton, _, delayInput = sampHasDialogRespond(DELAY_DIALOG_ID);

    if delayResult then
      if delayButton ~= 1 or setCookDelay(delayInput) then
        showConfigDialog();
      else
        showDelayDialog('{ff6347}Нужно число от ' .. MIN_DELAY .. ' до ' .. MAX_DELAY .. '.');
      end
    end
  end
end

function hook.onShowDialog(id, style, title, button, button2, text)
  if isSRP() and title:equals('Кухня') then
    if FF_AUTORENT_ENABLED and state.config.autoRent and text:find('Аренда кухни') and button:equals('Заплатить') then
      sampSendDialogResponse(id, 1);

      return false;
    end

    if style == DIALOG_STYLE_TABLIST_HEADERS and text:find('Блюдо') and button:equals('Ок') then
      dishesDialogId = id;
      step = nil; -- дальше ждём выбора блюда

      if state.config.autoCook and autoCookItemId then
        sampSendDialogResponse(id, 1, autoCookItemId);
        onDishSelected();

        return false;
      end
    end

    if style == DIALOG_STYLE_MSGBOX and button:equals('Начать') then
      sampSendDialogResponse(id, 1);

      if step == 'enter' then
        onEnterPressed();
      end

      return false;
    end
  end

  if step == 'enter' then -- диалог открылся после нашего Alt
    if button:equals('Заплатить') then
      stopKeys('Кухня просит оплату, подтвердите её сами.');
    else
      setStep('confirm', 0.4);
    end
  end
end

function hook.onSendDialogResponse(id, button, listboxId, input)
  if id == dishesDialogId and button == 1 then
    if state.config.autoCook then
      autoCookItemId = listboxId;
    end

    attempts = 0;
    onDishSelected();
  end
end

function hook.onServerMessage(color, text)
  if isSRP() then
    if color == -10270721 and (text:equals(' У вас нет нужных ингредиентов') or text:equals(' Нет места')) then
      stopKeys('Нет ингредиентов или места, остановился.');
    end

    if state.config.autoCook then
      if color == -10270721 and (text:equals(' У вас нет нужных ингредиентов') or text:equals(' Нет места')) then       
      sampSendChat('/accept grib'); 
      end
    end

    if color == 1790050303 and text:match('Вы приготовили.*: %d+/%d+') then
      sampSendChat('/accept grib'); 	
      state.stats.cookCount = state.stats.cookCount + 1;
      saveConfig(state);

      if step then
        attempts = 0;
        setStep('menu', 3); -- если меню не откроется, попросим его ещё раз
      end

      openKitchenMenu();
    end

    if color == 1790050303 and text:find('Вы арендовали кухню на') then
      state.stats.rentCount = state.stats.rentCount + 1;
      saveConfig(state);

      openKitchenMenu();
    end
  end
end

function openKitchenMenu()
  if os.clock() - lastSentCommandAt < 1 then
    return true;
  end

  lastSentCommandAt = os.clock();

  sampSendChat('/kitchen cooking');


  return true;
end

function isSRP()
  local serverName = sampGetCurrentServerName();

  return serverName:find('Samp%-Rp.Ru') ~= nil or serverName:find('SRP') ~= nil;
end

function showConfigDialog()
  if not isSRP() then
    return false;
  end

  local function getStatusCaption(status)
    return status and '{00ff00}автоматически' or '{ffa500}вручную';
  end

  local body = '';

  if FF_AUTORENT_ENABLED then
    body = body .. 'Аренда\t' .. getStatusCaption(state.config.autoRent) .. '\n';
  end

  body = body ..
    'Готовка\t' .. getStatusCaption(state.config.autoCook) .. '\n' ..
    'Alt и Enter\t' .. getStatusCaption(state.config.autoKeys) .. '\n' ..
    'Пауза после Enter\t' .. state.config.cookDelay .. ' сек\n \n' ..
    'Блюд приготовлено\t' .. state.stats.cookCount .. '\n' ..
    'Плит арендовано\t' .. state.stats.rentCount .. '\n \n' ..
    'Сбросить статистику';

  sampShowDialog(CONFIG_DIALOG_ID, 'KitchenHelper', u8:decode(body), u8:decode('Выбрать'), u8:decode('Закрыть'), DIALOG_STYLE_TABLIST);
end

function showDelayDialog(errorText)
  local body = '{ffffff}Сколько секунд ждать после Enter?\n' ..
    'Сейчас: ' .. state.config.cookDelay .. '. Можно дробное число, например 7.5\n' ..
    (errorText or '');

  sampShowDialog(DELAY_DIALOG_ID, 'KitchenHelper', u8:decode(body), u8:decode('Сохранить'), u8:decode('Назад'), DIALOG_STYLE_INPUT);
end

function setCookDelay(input)
  local text = (input or ''):gsub(',', '.');
  local value = tonumber(text);

  if not value or not (value >= MIN_DELAY and value <= MAX_DELAY) then
    return false;
  end

  state.config.cookDelay = math.floor(value * 10 + 0.5) / 10; -- до десятых
  saveConfig(state);

  return true;
end

function saveConfig(data)
  inicfg.save(data, CONFIG_FILE_NAME);
end

function splitDialogBody(body)
  local result = {};

  for listItem in body:gmatch('([^\n]*)') do
    if listItem ~= '' then
      table.insert(result, listItem)
    end
  end

  return result;
end


local find = string.find;
local match = string.match;
local gmatch = string.gmatch;

function string.find(self, pattern)
  return find(self, u8:decode(pattern), init, plain);
end

function string.match(self, pattern)
  return match(self, u8:decode(pattern));
end

function string.gmatch(self, pattern)
  return gmatch(self, u8:decode(pattern));
end

function string.equals(self, s2)
  return self == u8:decode(s2);
end
