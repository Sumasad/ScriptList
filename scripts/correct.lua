script_name('CorrectionWords')
script_authors('TWIX EMPIRES')
script_version('2.8.3')

require 'lib.moonloader'
local hasEvents, sampev = pcall(require, "lib.samp.events")
local eventsError = sampev
if not hasEvents then sampev = {} end  -- докачаем в main и перезапустимся
local hasImgui, imgui = pcall(require, "imgui")
if not hasImgui then                   -- без imgui скрипт работает, но без меню
	imgui = {ImBool = function(v) return {v = v} end, ImBuffer = function() return {v = ""} end, ImGlyphRanges = function() end}
end
local inicfg = require 'inicfg'
local vkeys = require 'vkeys'
local ffi = require 'ffi'

ffi.cdef[[
  short __stdcall GetAsyncKeyState(int key);
  void* __stdcall GetForegroundWindow(void);
  unsigned long __stdcall GetWindowThreadProcessId(void* window, unsigned long* process);
  unsigned long __stdcall GetCurrentProcessId(void);
]]
-- Перевод текста для imgui между CP1251 и UTF-8 средствами Windows, без библиотеки encoding
ffi.cdef[[
	int __stdcall MultiByteToWideChar(unsigned int page, unsigned long flags, const char* text, int length, wchar_t* out, int size);
	int __stdcall WideCharToMultiByte(unsigned int page, unsigned long flags, const wchar_t* text, int length, char* out, int size, const char* fallback, int* used);
]]
local function convert(text, from, to)
	if text == "" then return "" end
	local wide = ffi.new("wchar_t[?]", #text)
	local count = ffi.C.MultiByteToWideChar(from, 0, text, #text, wide, #text)
	local out = ffi.new("char[?]", count * 4)
	return ffi.string(out, ffi.C.WideCharToMultiByte(to, 0, wide, count, out, count * 4, nil, nil))
end
local u8 = setmetatable({decode = function(_, text) return convert(text, 65001, 1251) end}, {
	__call = function(_, text) return convert(text, 1251, 65001) end
})

local INI = 'CorrectionWords.ini'
local COMMANDS = 'me do try todo s w c b n r rb f fb d db m o u fam sq gov ad sms t pm'
local settings = inicfg.load({
  main = {
    mode = 2,
    hint = 1,
    auto_upper_and_point = true,
    theme = 'Янтарь',
    key_fix = '17 88',  -- CTRL + X
    key_undo = '17 90', -- CTRL + Z
    key_send = '113',   -- F2
    commands = COMMANDS -- в каких командах проверять текст, остальные не трогаем
  }
}, INI)

local URL = 'https://speller.yandex.net/services/spellservice.json/checkText?options=6&text='
local TIMEOUT = 7       -- сколько секунд ждать ответа
local MAX_LENGTH = 120  -- длиннее чат SA-MP не отправит

local with_id = { sms = true, t = true, pm = true }              -- сначала номер, потом текст
local no_upper = { me = true, ['do'] = true, try = true, todo = true } -- отыгровки не переделываем в предложение
local text_commands = {}

local function read_commands()
  text_commands = {}
  for name in settings.main.commands:gmatch('%a+') do text_commands[name:lower()] = true end
end
settings.main.commands = tostring(settings.main.commands or COMMANDS)
read_commands()

-- Клавиши: CTRL, SHIFT, ALT в любом сочетании и одна обычная клавиша
local MODIFIERS = { 17, 16, 18 }
local actions = {
  { id = 'key_fix', label = 'Исправить текст в чате', default = '17 88' },
  { id = 'key_undo', label = 'Вернуть как было', default = '17 90' },
  { id = 'key_send', label = 'Вывести или скопировать', default = '113' },
}

-- Клавиши, которые не печатают текст и не нужны чату: их можно назначать без CTRL и ALT
local function is_free_key(key)
  return key >= 112 and key <= 135 or key == 45 or key == 19 or key == 145 -- F1-F24, Insert, Pause, Scroll Lock
end

local function parse_combo(value)
  local combo = { mods = {} }
  for code in tostring(value or ''):gmatch('%d+') do
    code = tonumber(code)
    if code >= 16 and code <= 18 then combo.mods[code] = true else combo.key = code end
  end
  if not combo.key or not vkeys.id_to_name(combo.key) then return nil end
  if not (combo.mods[17] or combo.mods[18] or is_free_key(combo.key)) then return nil end
  return combo
end

local function combo_value(combo)
  local codes = {}
  for _, mod in ipairs(MODIFIERS) do if combo.mods[mod] then codes[#codes + 1] = mod end end
  codes[#codes + 1] = combo.key
  return table.concat(codes, ' ')
end

local function combo_name(combo)
  local names = {}
  for code in combo_value(combo):gmatch('%d+') do names[#names + 1] = vkeys.id_to_name(tonumber(code)) end
  return table.concat(names, ' + ')
end

local combos = {}
local function read_combos()
  for _, action in ipairs(actions) do
    combos[action.id] = parse_combo(settings.main[action.id]) or parse_combo(action.default)
  end
end
read_combos()

local function key_name(id)
  return combo_name(combos[id])
end

-- Состояние клавиш берём у Windows: игра после ALT + TAB может считать ALT зажатым
local process_id = ffi.new('unsigned long[1]')
local function game_focused()
  process_id[0] = 0
  ffi.C.GetWindowThreadProcessId(ffi.C.GetForegroundWindow(), process_id)
  return process_id[0] == ffi.C.GetCurrentProcessId()
end

local function is_down(key)
  return ffi.C.GetAsyncKeyState(key) < 0
end

local was_down = {}
local function just_pressed(key) -- вызывать один раз за кадр для каждой клавиши
  local down = is_down(key)
  local pressed = down and not was_down[key]
  was_down[key] = down
  return pressed
end

local function pressed_action() -- какое действие вызвано в этом кадре
  local fresh, best, best_count = {}, nil, -1
  for _, action in ipairs(actions) do
    local combo = combos[action.id]
    if fresh[combo.key] == nil then fresh[combo.key] = just_pressed(combo.key) end
    if fresh[combo.key] then
      local match, count = true, 0
      for _, mod in ipairs(MODIFIERS) do
        if combo.mods[mod] then
          count = count + 1
          if not is_down(mod) then match = false end
        end
      end
      if match and count > best_count then best, best_count = action.id, count end -- самое точное сочетание
    end
  end
  if best then
    local stuck = {}
    for _, mod in ipairs(MODIFIERS) do
      if isKeyDown(mod) ~= is_down(mod) then stuck[#stuck + 1] = vkeys.id_to_name(mod) end
    end
    print('keys: ' .. best .. ', chat ' .. tostring(sampIsChatInputActive()) .. ', stuck: ' .. table.concat(stuck, ' '))
  end
  return best
end

local old_message = nil     -- текст до исправления
local correct_message = nil -- исправленные слова, ждут нажатия
local correct_command = nil
local correct_until = 0     -- после этого времени исправление забываем
local sent_count = 0        -- номер последнего отправленного сообщения
local KEEP_TIME = 15        -- сколько секунд помнить исправление

-- Исправление относится только к последнему сообщению. Иначе клавиша отправит его позже, например в старое /sms
local function forget_correction()
  sent_count = sent_count + 1
  correct_message = nil
end
local own_messages = {}     -- что скрипт отправил сам, второй раз не проверяем

local function msg(text)
  sampAddChatMessage('{DAA520}[CorrectionWords]{FFFFFF} ' .. text, -1)
end

-- Докачка samp.events с GitHub автора MoonLoader. Версия закреплена, имеющиеся файлы не трогаем
local EVENTS_URL = "https://raw.githubusercontent.com/THE-FYP/SAMP.Lua/c0f2de815425b20615f93816f36372d3a03110f2/samp/"
local EVENTS_FILES = {                 -- файл и его точный размер
	{"events.lua", 26562}, {"raknet.lua", 11945}, {"synchronization.lua", 4097},
	{"events/bitstream_io.lua", 6888}, {"events/core.lua", 3739}, {"events/extra_types.lua", 1528},
	{"events/handlers.lua", 16879}, {"events/utils.lua", 1340},
}

local function fetch(url, path, timeout)   -- вызывать из потока; вернёт содержимое или nil
	local finished, deadline = false, os.clock() + timeout
	os.remove(path)
	downloadUrlToFile(url, path, function(id, status)
		if status == 58 then finished = true end   -- STATUSEX_ENDDOWNLOAD
	end)
	while not finished and os.clock() < deadline do wait(0) end
	local file = finished and io.open(path, "rb")
	if not file then return nil end
	local data = file:read("*a")
	file:close()
	return data ~= "" and data or nil
end

local function installEvents()
	local root = getWorkingDirectory() .. "\\lib\\samp\\"
	local missing = {}
	for _, item in ipairs(EVENTS_FILES) do
		if not doesFileExist(root .. item[1]:gsub("/", "\\")) then missing[#missing + 1] = item end
	end
	if #missing == 0 then
		print(tostring(eventsError))
		return msg("Библиотека samp.events не запускается, подробности в moonloader.log. Переустановите её.")
	end
	msg("Нет библиотеки samp.events, скачиваю с GitHub её автора...")
	for _, dir in ipairs{getWorkingDirectory() .. "\\lib", root:sub(1, -2), root .. "events"} do
		if not doesDirectoryExist(dir) then createDirectory(dir) end
	end
	for _, item in ipairs(missing) do
		local path = root .. item[1]:gsub("/", "\\")
		local temp = path .. "." .. thisScript().name .. ".tmp"
		local data = fetch(EVENTS_URL .. item[1], temp, 20)
		if not data or #data ~= item[2] or not loadstring(data) then
			os.remove(temp)
			return msg("Не удалось скачать samp.events. Проверьте интернет и перезайдите в игру.")
		end
		if not os.rename(temp, path) then os.remove(temp) end   -- файл уже мог поставить другой скрипт
	end
	msg("Библиотека установлена, перезапускаюсь.")
	thisScript():reload()
end

local function trim(s)
  return s:match('^%s*(.-)%s*$')
end

local function save()
  inicfg.save(settings, INI)
end

local function upper_first(s) -- string.upper не знает кириллицу CP1251
  local ch = s:byte(1)
  if not ch then return s end
  if ch >= 224 then ch = ch - 32 elseif ch == 184 then ch = 168 else return s:sub(1, 1):upper() .. s:sub(2) end
  return string.char(ch) .. s:sub(2)
end

local function format_text(text) -- заглавная буква и точка
  if not settings.main.auto_upper_and_point then return text end
  text = upper_first(text)
  if text:find('[%w\168\184\192-\255]$') then text = text .. '.' end
  return text
end

local request_count = 0
local function request(url, resolve, reject)
  request_count = request_count + 1
  local path = ('%s\\cw_%d_%d.tmp'):format(os.getenv('TEMP') or getWorkingDirectory(), os.time(), request_count)
  lua_thread.create(function()
    local body = fetch(url, path, TIMEOUT)
    os.remove(path)
    if body then resolve(body) else reject() end
  end)
end

-- done(список ошибок): {from, to, fix}; nil, если проверить не удалось
local function check(text, done)
  local query = u8(text):gsub('[^%w]', function(c) return ('%%%02X'):format(c:byte()) end)
  request(URL .. query, function(body)
    local ok, words = pcall(decodeJson, body)
    if not ok or type(words) ~= 'table' then return done(nil) end
    local errors = {}
    for _, v in ipairs(words) do
      local fix = type(v.s) == 'table' and v.s[1]
      local from, to = v.pos + 1, v.pos + v.len
      -- ники вида Имя_Фамилия пропускаем
      if fix and text:sub(from, to) == u8:decode(v.word) and not text:sub(math.max(from - 1, 1), to + 1):find('_', 1, true) then
        errors[#errors + 1] = { from = from, to = to, fix = u8:decode(fix) }
      end
    end
    table.sort(errors, function(a, b) return a.from < b.from end)
    done(errors)
  end, function() done(nil) end)
end

local function apply(text, errors, before, after) -- замена по позициям, с конца
  for i = #errors, 1, -1 do
    local e = errors[i]
    text = text:sub(1, e.from - 1) .. (before or '') .. e.fix .. (after or '') .. text:sub(e.to + 1)
  end
  return text
end

local function send(text)
  own_messages[text] = os.clock()
  sampSendChat(text)
end

local function is_own(text)
  local time = own_messages[text]
  own_messages[text] = nil
  return time and os.clock() - time < 2
end

-- Возвращает true, если сообщение нужно задержать: скрипт отправит его сам
local function handle_message(prefix, command, text)
  local mode = settings.main.mode
  if mode == 1 then
    check(text, function(errors)
      local result = errors and apply(text, errors) or text -- нет связи - уходит как написано
      if not no_upper[command] then result = format_text(result) end
      if #prefix + #result > MAX_LENGTH then result = text end
      send(prefix .. result)
    end)
    return true
  elseif mode == 2 or mode == 3 then
    local number = sent_count
    check(text, function(errors)
      if not errors or #errors == 0 or number ~= sent_count then return end -- пока ждали ответа, ушло другое сообщение
      local list, used = {}, {}
      for _, e in ipairs(errors) do
        if not used[e.fix] then
          used[e.fix] = true
          list[#list + 1] = e.fix
        end
      end
      correct_message, correct_command, correct_until = table.concat(list, ', '), prefix, os.clock() + KEEP_TIME
      local place = prefix == '' and 'в чат' or 'в ' .. trim(prefix)
      msg('Найдены ошибки: {20B802}' .. correct_message .. '{FFFFFF}. Нажмите - "' .. key_name('key_send') .. '" для ' .. (mode == 2 and 'вывода ' .. place or 'копирования'))
    end)
  end
end

function sampev.onSendChat(message)
  if is_own(message) then return end
  forget_correction()
  if settings.main.mode == 0 then return end
  local text = trim(message)
  if text ~= '' and handle_message('', nil, text) then return false end
end

function sampev.onSendCommand(line)
  if is_own(line) then return end
  forget_correction()
  if settings.main.mode == 0 then return end
  local command, text = line:match('^/(%a+)%s+(.-)%s*$')
  if not command or text == '' then return end
  command = command:lower()
  if not text_commands[command] then return end
  local prefix = line:match('^/%a+%s+')
  if with_id[command] then
    local id, rest = text:match('^(%d+%s+)(.+)$')
    if not id then return end
    prefix, text = prefix .. id, rest
  end
  if handle_message(prefix, command, text) then return false end
end

local function use_correction() -- нажата клавиша вывода или копирования
  if not correct_message then return end
  if os.clock() > correct_until then
    correct_message = nil
    return
  end
  if settings.main.mode == 2 then
    if sampIsChatInputActive() or sampIsDialogActive() then return msg('Сначала закройте чат или окно, потом нажмите ещё раз') end
    send(correct_command .. 'Кхе.. ' .. correct_message .. '.')
  elseif settings.main.mode == 3 then
    setClipboardText(correct_message)
    msg('Исправленные слова скопированы')
  end
  correct_message = nil
end

local last_input = '' -- строка чата в прошлом кадре: лаунчер по CTRL + X вырезает текст

local function put_input(text, known) -- вставляем после того, как лаунчер сам обработает нажатие
  lua_thread.create(function()
    wait(50)
    if not sampIsChatInputActive() then return end
    local current = sampGetChatInputText()
    if current == '' or current == known then sampSetChatInputText(text) end -- напечатанное за это время не трогаем
  end)
end

-- fixed(исправленный текст, сколько ошибок); не вызывается, если исправить нельзя
local function fix_text(original, fixed)
  local text = trim(original)
  if text == '' then return end
  local prefix, body = text:match('^(/%S+%s+)(.+)$')
  if not prefix then
    if text:sub(1, 1) == '/' then return end
    prefix, body = '', text
  end
  check(body, function(errors)
    if not errors then return msg('Ошибка при проверке') end
    local result = apply(body, errors)
    if prefix == '' then result = format_text(result) end
    result = prefix .. result
    if #result > MAX_LENGTH then return msg('Исправленный текст не помещается в чат') end
    if not sampIsChatInputActive() then return msg('Чат уже закрыт. Исправленный текст: ' .. result) end
    fixed(result, #errors)
  end)
end

local function correct_samp_input() -- обычный чат SA-MP
  local original = sampGetChatInputText()
  if original == '' then original = last_input end
  if trim(original) == '' then return end
  put_input(original, original) -- возвращаем вырезанное сразу, не дожидаясь проверки
  fix_text(original, function(result, count)
    local current = sampGetChatInputText()
    if current ~= original and current ~= '' then return msg('Текст в чате уже изменён, не вставляю: ' .. result) end
    if result ~= original then old_message = original end
    put_input(result, original)
    msg(count > 0 and 'Ошибки исправлены' or 'Ошибок не найдено')
  end)
end

-- Чат лаунчера: на экране его собственное поле, строка SA-MP с ним не связана.
-- Поэтому читаем и вставляем текст как человек: CTRL + A, CTRL + C, CTRL + V
ffi.cdef[[
  void* __stdcall GetModuleHandleA(const char* name);
  void __stdcall keybd_event(unsigned char key, unsigned char scan, unsigned long flags, uintptr_t extra);
  unsigned int __stdcall MapVirtualKeyA(unsigned int code, unsigned int type);
  int __stdcall OpenClipboard(void* window);
  int __stdcall CloseClipboard(void);
  int __stdcall EmptyClipboard(void);
  void* __stdcall GetClipboardData(unsigned int format);
  void* __stdcall SetClipboardData(unsigned int format, void* data);
  unsigned long __stdcall GetClipboardSequenceNumber(void);
  void* __stdcall GlobalAlloc(unsigned int flags, size_t size);
  void* __stdcall GlobalLock(void* data);
  int __stdcall GlobalUnlock(void* data);
]]

local function launcher_chat()
  return ffi.C.GetModuleHandleA('samp-rp.dll') ~= nil
end

local function open_clipboard() -- буфер может быть занят другой программой
  local deadline = os.clock() + 0.3
  while ffi.C.OpenClipboard(nil) == 0 do
    if os.clock() > deadline then return false end
    wait(0)
  end
  return true
end

-- Текст буфера храним в UTF-16, чтобы вернуть его без потерь на любом языке
local function get_clipboard()
  if not open_clipboard() then return nil end
  local result
  local data = ffi.C.GetClipboardData(13) -- CF_UNICODETEXT
  local text = data ~= nil and ffi.C.GlobalLock(data) or nil
  if text ~= nil then
    local chars, length = ffi.cast('const wchar_t*', text), 0
    while chars[length] ~= 0 do length = length + 1 end
    result = ffi.string(chars, length * 2)
    ffi.C.GlobalUnlock(data)
  end
  ffi.C.CloseClipboard()
  return result
end

local function set_clipboard(wide)
  if not open_clipboard() then return false end
  local data, done = ffi.C.GlobalAlloc(0x42, #wide + 2), false -- перемещаемая память, заполненная нулями
  if data ~= nil then
    ffi.copy(ffi.C.GlobalLock(data), wide, #wide)
    ffi.C.GlobalUnlock(data)
    ffi.C.EmptyClipboard()
    done = ffi.C.SetClipboardData(13, data) ~= nil
  end
  ffi.C.CloseClipboard()
  return done
end

local function to_wide(text)
  if text == '' then return '' end
  local wide = ffi.new('wchar_t[?]', #text)
  return ffi.string(wide, ffi.C.MultiByteToWideChar(1251, 0, text, #text, wide, #text) * 2)
end

local function from_wide(wide)
  local count = #wide / 2
  if count == 0 then return '' end
  local chars, out = ffi.new('wchar_t[?]', count), ffi.new('char[?]', count)
  ffi.copy(chars, wide, #wide)
  return ffi.string(out, ffi.C.WideCharToMultiByte(1251, 0, chars, count, out, count, nil, nil))
end

local function chat_ready()
  return sampIsChatInputActive() and game_focused()
end

local function press_ctrl(key)
  if not chat_ready() then return false end
  for _, event in ipairs{ { 17, 0 }, { key, 0 }, { key, 2 }, { 17, 2 } } do -- 2 - отпустить
    ffi.C.keybd_event(event[1], ffi.C.MapVirtualKeyA(event[1], 0), event[2], 0)
  end
  wait(80)
  return true
end

local function wait_release() -- пока клавиши сочетания зажаты, CTRL + A не получится
  local deadline = os.clock() + 3
  repeat
    local held = false
    for _, mod in ipairs(MODIFIERS) do held = held or is_down(mod) end
    for _, action in ipairs(actions) do held = held or is_down(combos[action.id].key) end
    if not held then return true end
    wait(0)
  until os.clock() > deadline
  return false
end

local function read_field() -- весь текст поля остаётся выделенным
  local number = ffi.C.GetClipboardSequenceNumber()
  if not press_ctrl(65) or not press_ctrl(67) then return nil end
  local deadline = os.clock() + 0.3
  while ffi.C.GetClipboardSequenceNumber() == number do
    if os.clock() > deadline then return '' end -- пустое поле ничего не копирует
    wait(0)
  end
  return from_wide(get_clipboard() or '')
end

local function write_field(text) -- вставляет вместо выделенного
  return set_clipboard(to_wide(text)) and press_ctrl(86)
end

local field_busy = false -- скрипт сам нажимает клавиши, свои сочетания в это время не слушаем
local function with_field(action)
  if field_busy then return end
  field_busy = true
  lua_thread.create(function()
    if wait_release() and chat_ready() then
      local saved = get_clipboard()
      action(saved)
      if saved then set_clipboard(saved) end
    end
    field_busy = false
  end)
end

local function correct_field()
  with_field(function(saved)
    local original = read_field()
    if not original then return end
    local cut = original == '' and combo_value(combos.key_fix) == '17 88' -- CTRL + X уже вырезал текст в буфер
    if cut then original = from_wide(saved or '') end
    print('keys: field length ' .. #original)
    if cut and original ~= '' then write_field(original) end
    if trim(original) == '' then return msg('В чате нет текста') end
    -- пока идёт проверка, буфер уже должен быть прежним
    if saved then set_clipboard(saved) end
    fix_text(original, function(result, count)
      with_field(function()
        local current = read_field()
        if not current then return msg('Чат уже закрыт. Исправленный текст: ' .. result) end
        if current ~= original then return msg('Текст в чате уже изменён, не вставляю: ' .. result) end
        if result ~= original then
          if not write_field(result) then return msg('Не удалось вставить: ' .. result) end
          old_message = original
        end
        msg(count > 0 and 'Ошибки исправлены' or 'Ошибок не найдено')
      end)
    end)
  end)
end

local function correct_input()
  if launcher_chat() then correct_field() else correct_samp_input() end
end

local function undo_input()
  local text = old_message
  old_message = nil
  if not launcher_chat() then return put_input(text, sampGetChatInputText()) end
  with_field(function()
    if not press_ctrl(65) or not write_field(text) then old_message = text end
  end)
end

local function check_command(text)
  text = trim(text or '')
  if text == '' then return msg('/sh [Слово/Предложение]') end
  if #text >= 100 then return msg('Слишком длинное предложение или слово') end
  msg('Производится проверка..')
  check(text, function(errors)
    if not errors then return msg('Ошибка при проверке') end
    if #errors == 0 then return msg('Ошибок не найдено') end
    msg('Найдены ошибки: ' .. apply(text, errors, '{20B802}', '{FFFFFF}'))
  end)
end

-- Значки и переключатель свои: библиотеки faIcons и imgui_addons у всех разных версий
local iconFile = getWorkingDirectory() .. "\\resource\\fonts\\fontawesome-webfont.ttf"
local hasIcons = doesFileExist(iconFile)
local fa = {
	ICON_CHECK = "\239\128\140",
	ICON_FILES_O = "\239\131\133",
	ICON_PENCIL = "\239\129\128",
	ICON_REFRESH = "\239\128\161",
	ICON_TIMES = "\239\128\141",
}
if not hasIcons then
	for name in pairs(fa) do fa[name] = "" end
end

local toggleColors = nil               -- кружок вкл/выкл, фон вкл/выкл
local function toggleButton(id, state)
	local pos, height = imgui.GetCursorScreenPos(), imgui.GetTextLineHeightWithSpacing()
	local width, radius = height * 1.8, height / 2
	local clicked = imgui.InvisibleButton(id, imgui.ImVec2(width, height))
	if clicked then state.v = not state.v end
	local draw = imgui.GetWindowDrawList()
	draw:AddRectFilled(imgui.ImVec2(pos.x, pos.y + 2), imgui.ImVec2(pos.x + width, pos.y + height - 2), imgui.GetColorU32(toggleColors[state.v and 3 or 4]), radius)
	draw:AddCircleFilled(imgui.ImVec2(pos.x + (state.v and width - radius or radius), pos.y + radius), radius - 1, imgui.GetColorU32(toggleColors[state.v and 1 or 2]))
	return clicked
end

-- Стили меню. Выбор хранится в настройках этого скрипта и ни от каких других скриптов не зависит
local builtinThemes = {
	{ name = "Красный крест",	accent = {1.00, 0.28, 0.28}, bg = {0.08, 0.08, 0.08}, panel = {0.22, 0.22, 0.22}, text = {0.95, 0.96, 0.98}, round = 14 },
	{ name = "Океан",			accent = {0.16, 0.52, 0.90}, bg = {0.05, 0.08, 0.12}, panel = {0.14, 0.21, 0.30}, text = {0.92, 0.96, 1.00}, round = 10 },
	{ name = "Изумруд",			accent = {0.10, 0.58, 0.38}, bg = {0.05, 0.09, 0.07}, panel = {0.13, 0.23, 0.18}, text = {0.92, 0.98, 0.95}, round = 10 },
	{ name = "Фиалка",			accent = {0.52, 0.34, 0.92}, bg = {0.08, 0.06, 0.12}, panel = {0.20, 0.16, 0.30}, text = {0.96, 0.94, 1.00}, round = 14 },
	{ name = "Янтарь",			accent = {0.80, 0.44, 0.05}, bg = {0.09, 0.07, 0.05}, panel = {0.25, 0.20, 0.15}, text = {1.00, 0.97, 0.92}, round = 6 },
	{ name = "Сакура",			accent = {0.86, 0.30, 0.52}, bg = {0.11, 0.07, 0.09}, panel = {0.28, 0.18, 0.23}, text = {1.00, 0.95, 0.97}, round = 14 },
	{ name = "Белый халат",		accent = {0.45, 0.72, 0.95}, bg = {0.94, 0.96, 0.98}, panel = {0.76, 0.82, 0.88}, text = {0.10, 0.14, 0.20}, round = 10 },
	{ name = "Консоль",			accent = {0.03, 0.45, 0.09}, bg = {0.00, 0.00, 0.00}, panel = {0.11, 0.82, 0.07}, text = {1.00, 1.00, 1.00}, round = 14 },
}
local theme, themeDirty, pal = builtinThemes[1], true, nil

local themeNames = {}
for i, t in ipairs(builtinThemes) do
	themeNames[i] = u8(t.name)
	if t.name == settings.main.theme then theme = t end
end

local function themeCombo()            -- список стилей
	local index = imgui.ImInt(0)
	for i, t in ipairs(builtinThemes) do
		if t == theme then index.v = i - 1 end
	end
	imgui.PushItemWidth(170)
	if imgui.Combo("##theme", index, themeNames) and builtinThemes[index.v + 1] then
		theme, themeDirty = builtinThemes[index.v + 1], true
		settings.main.theme = theme.name
		save()
	end
	imgui.PopItemWidth()
end

local function mix(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

local function applyTheme()
	imgui.SwitchContext()
	local style = imgui.GetStyle()
	local colors = style.Colors
	local clr = imgui.Col
	local function c(color, alpha) return imgui.ImVec4(color[1], color[2], color[3], alpha or 1.0) end

	local accent, bg, panel, text = theme.accent, theme.bg, theme.panel, theme.text
	local light = mix(accent, {1, 1, 1}, 0.15)
	local dark = mix(accent, {0, 0, 0}, 0.10)
	pal = {
		accent		= c(accent),
		accentDark	= c(dark),
		text		= c(text),
		disabled	= c(mix(text, bg, 0.45)),
		bg			= c(bg),
		child		= c(mix(bg, panel, 0.15)),
		soft		= c(mix(bg, panel, 0.50)),
		border		= c(mix(bg, panel, 0.60)),
		frame		= c(mix(bg, panel, 0.85)),
		hover		= c(mix(panel, text, 0.12)),
		menu		= c(mix(bg, panel, 0.40), 0.85),
		menuHover	= c(accent, 0.75),
	}

	style.WindowPadding = imgui.ImVec2(8, 8)
	style.WindowRounding = theme.round
	style.ChildWindowRounding = theme.round * 0.3
	style.FramePadding = imgui.ImVec2(5, 3)
	style.FrameRounding = theme.round * 0.3
	style.ItemSpacing = imgui.ImVec2(5, 4)
	style.ItemInnerSpacing = imgui.ImVec2(4, 4)
	style.IndentSpacing = 21
	style.ScrollbarSize = 12.0
	style.ScrollbarRounding = 13
	style.GrabMinSize = 8
	style.GrabRounding = theme.round * 0.3
	style.WindowTitleAlign = imgui.ImVec2(0.5, 0.5)
	style.ButtonTextAlign = imgui.ImVec2(0.5, 0.5)

	colors[clr.Text]					= c(text)
	colors[clr.TextDisabled]			= pal.disabled
	colors[clr.WindowBg]				= c(bg)
	colors[clr.ChildWindowBg]			= pal.child
	colors[clr.PopupBg]					= c(mix(bg, panel, 0.10), 0.98)
	colors[clr.Border]					= pal.border
	colors[clr.BorderShadow]			= c(bg, 0.0)
	colors[clr.FrameBg]					= pal.frame
	colors[clr.FrameBgHovered]			= pal.hover
	colors[clr.FrameBgActive]			= pal.soft
	colors[clr.TitleBg]					= pal.soft
	colors[clr.TitleBgActive]			= pal.soft
	colors[clr.TitleBgCollapsed]		= c(bg, 0.51)
	colors[clr.MenuBarBg]				= pal.soft
	colors[clr.ScrollbarBg]				= c(bg, 0.40)
	colors[clr.ScrollbarGrab]			= c(mix(panel, text, 0.18))
	colors[clr.ScrollbarGrabHovered]	= c(accent, 0.80)
	colors[clr.ScrollbarGrabActive]		= c(accent)
	colors[clr.Separator]				= pal.border
	colors[clr.ComboBg]					= c(panel)
	colors[clr.CheckMark]				= c(accent)
	colors[clr.SliderGrab]				= c(accent)
	colors[clr.SliderGrabActive]		= c(light)
	colors[clr.Button]					= c(accent)
	colors[clr.ButtonHovered]			= c(light)
	colors[clr.ButtonActive]			= c(dark)
	colors[clr.Header]					= c(accent)
	colors[clr.HeaderHovered]			= c(light)
	colors[clr.HeaderActive]			= c(dark)
	colors[clr.ResizeGrip]				= c(accent)
	colors[clr.ResizeGripHovered]		= c(light)
	colors[clr.ResizeGripActive]		= c(dark)
	colors[clr.CloseButton]				= c(text, 0.16)
	colors[clr.CloseButtonHovered]		= c(text, 0.39)
	colors[clr.CloseButtonActive]		= c(text, 1.00)
	colors[clr.PlotLines]				= c(mix(text, bg, 0.3))
	colors[clr.PlotLinesHovered]		= c(light)
	colors[clr.PlotHistogram]			= c(accent)
	colors[clr.PlotHistogramHovered]	= c(light)
	colors[clr.TextSelectedBg]			= c(accent, 0.60)
	colors[clr.ModalWindowDarkening]	= c({0, 0, 0}, 0.55)

	toggleColors = { c(accent), c(mix(panel, text, 0.45)), c(mix(panel, accent, 0.35)), c(mix(bg, panel, 0.9)) }
end

local fontReady = false
local iconRanges = imgui.ImGlyphRanges({0xF000, 0xF2E0})

function imgui.BeforeDrawFrame()
	if fontReady then return end
	fontReady = true
	local fonts = imgui.GetIO().Fonts
	local config = imgui.ImFontConfig()
	config.MergeMode = true
	local ranges = fonts:GetGlyphRangesCyrillic()
	fonts:Clear()
	fonts:AddFontFromFileTTF(getFolderPath(0x14) .. "\\Arial.ttf", 13.0, nil, ranges)
	if hasIcons then fonts:AddFontFromFileTTF(iconFile, 13.0, config, iconRanges) end
	imgui.RebuildFonts()
end

local function centerText(text)
	imgui.SetCursorPosX((imgui.GetWindowWidth() - imgui.CalcTextSize(text).x) / 2)
	imgui.TextUnformatted(text)
end

local window = imgui.ImBool(false)
local commands_input = imgui.ImBuffer(256)
local phrase_input = imgui.ImBuffer(256)
local phrase_result, phrase_fixed, phrase_busy = nil, nil, false
local save_at = nil -- запись с задержкой, чтобы не сохранять каждую букву

local modes = {
  { 0, 'Выключен' },
  { 1, 'Исправлять текст перед отправкой' },
  { 2, 'Показывать ошибки, %s - вывести в чат' },
  { 3, 'Показывать ошибки, %s - скопировать' },
}

local function set_mode(mode)
  settings.main.mode = mode
  correct_message = nil
  save()
end

local capture, capture_note = nil, nil -- для какого действия ждём клавиши

local function set_combo(id, combo)
  for _, action in ipairs(actions) do
    if action.id ~= id and combo_value(combos[action.id]) == combo_value(combo) then
      capture_note = combo_name(combo) .. ' уже занято: «' .. action.label .. '».'
      return false
    end
  end
  settings.main[id] = combo_value(combo)
  read_combos()
  save()
  return true
end

local function capture_key(key)
  if key >= 16 and key <= 18 or key == 91 or key == 92 then return end -- ждём обычную клавишу
  if key == 27 then
    capture, capture_note = nil, nil
    return
  end
  local combo = { mods = {}, key = key }
  for _, mod in ipairs(MODIFIERS) do if is_down(mod) then combo.mods[mod] = true end end
  if not vkeys.id_to_name(key) then
    capture_note = 'Эту клавишу назначить нельзя.'
  elseif not parse_combo(combo_value(combo)) then
    capture_note = 'Эта клавиша нужна для чата. Добавьте к ней Ctrl или Alt.'
  elseif set_combo(capture, combo) then
    capture, capture_note = nil, nil
  end
end

local function start_capture(id)
  capture, capture_note = id, nil
  for key = 8, 254 do was_down[key] = is_down(key) end -- уже зажатые клавиши не считаем
end

local function capture_tick()
  local pressed
  for key = 8, 254 do
    if just_pressed(key) and not (key >= 16 and key <= 18 or key >= 160 and key <= 165) then pressed = pressed or key end -- кроме CTRL, SHIFT, ALT
  end
  if pressed then
    capture_key(pressed)
    print('keys: captured ' .. pressed .. ', note: ' .. tostring(capture_note ~= nil))
  end
end

local function toggle_menu()
  capture, capture_note = nil, nil
  window.v = not window.v
  if window.v then
    commands_input.v = u8(settings.main.commands)
  end
end

local function check_phrase()
  local text = trim(u8:decode(phrase_input.v))
  if text == '' or phrase_busy then return end
  phrase_busy, phrase_fixed, phrase_result = true, nil, 'Проверяю...'
  check(text, function(errors)
    phrase_busy = false
    if not errors then
      phrase_result = 'Не удалось проверить: нет ответа от Яндекса.'
    elseif #errors == 0 then
      phrase_result = 'Ошибок не найдено.'
    else
      phrase_fixed = apply(text, errors)
      phrase_result = 'Исправлено: ' .. phrase_fixed
    end
  end)
end

local function toggle(id, label, value)
  local state = imgui.ImBool(value)
  local clicked = toggleButton(id, state)
  imgui.SameLine()
  imgui.TextUnformatted(u8(label))
  return clicked
end

local function separator()
  imgui.Spacing()
  imgui.Separator()
  imgui.Spacing()
end

function imgui.OnDrawFrame()
  if not window.v then return end
  if themeDirty then
    themeDirty = false
    applyTheme()
  end
  local sw, sh = getScreenResolution()
  imgui.SetNextWindowPos(imgui.ImVec2(sw / 2, sh / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
  imgui.SetNextWindowSize(imgui.ImVec2(420, math.min(600, sh - 20)), imgui.Cond.Always)
  imgui.Begin('##correctionwords', window, imgui.WindowFlags.NoResize + imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoTitleBar)
  imgui.PushStyleColor(imgui.Col.Text, pal.disabled)
  centerText(fa.ICON_PENCIL .. ' CorrectionWords')
  imgui.PopStyleColor()
  imgui.BeginChild('##main', imgui.ImVec2(0, -32), true)

  imgui.TextUnformatted(u8('Режим'))
  for _, mode in ipairs(modes) do
    if imgui.RadioButton(u8((mode[2]:gsub('%%s', key_name('key_send')))) .. '##mode' .. mode[1], settings.main.mode == mode[1]) then set_mode(mode[1]) end
  end
  separator()

  if toggle('##upper', 'Заглавная буква и точка', settings.main.auto_upper_and_point) then
    settings.main.auto_upper_and_point = not settings.main.auto_upper_and_point
    save()
  end
  if toggle('##hint', 'Подсказки при входе в игру', settings.main.hint == 1) then
    settings.main.hint = settings.main.hint == 1 and 0 or 1
    save()
  end
  separator()

  imgui.TextUnformatted(u8('Клавиши'))
  for _, action in ipairs(actions) do
    imgui.TextUnformatted(u8(action.label))
    imgui.SameLine(200)
    local label = capture == action.id and 'Нажмите клавиши...' or key_name(action.id)
    if imgui.Button(u8(label) .. '##' .. action.id, imgui.ImVec2(-1, 20)) then
      if capture == action.id then capture, capture_note = nil, nil else start_capture(action.id) end
    end
  end
  if capture then imgui.TextWrapped(u8(capture_note or 'Нажмите нужное сочетание. Esc - отмена.')) end
  if imgui.Button(fa.ICON_REFRESH .. u8(' Вернуть клавиши по умолчанию'), imgui.ImVec2(-1, 22)) then
    for _, action in ipairs(actions) do settings.main[action.id] = action.default end
    capture, capture_note = nil, nil
    read_combos()
    save()
  end
  separator()

  imgui.TextUnformatted(u8('В каких командах проверять текст'))
  imgui.PushItemWidth(-1)
  if imgui.InputText('##commands', commands_input) then
    settings.main.commands = u8:decode(commands_input.v)
    read_commands()
    save_at = os.clock() + 1
  end
  imgui.PopItemWidth()
  imgui.TextWrapped(u8('Через пробел, без «/». Личные сообщения - это sms, t и pm.'))
  if imgui.Button(fa.ICON_REFRESH .. u8(' Вернуть список по умолчанию'), imgui.ImVec2(-1, 22)) then
    settings.main.commands = COMMANDS
    commands_input.v = u8(COMMANDS)
    read_commands()
    save()
  end
  separator()

  imgui.TextUnformatted(u8('Проверить фразу'))
  imgui.PushItemWidth(-1)
  imgui.InputText('##phrase', phrase_input)
  imgui.PopItemWidth()
  if imgui.Button(fa.ICON_CHECK .. u8(' Проверить'), imgui.ImVec2(phrase_fixed and 190 or -1, 22)) then check_phrase() end
  if phrase_fixed then
    imgui.SameLine()
    if imgui.Button(fa.ICON_FILES_O .. u8(' Скопировать'), imgui.ImVec2(-1, 22)) then setClipboardText(phrase_fixed) end
  end
  if phrase_result then
    imgui.PushTextWrapPos(0)
    imgui.TextUnformatted(u8(phrase_result))
    imgui.PopTextWrapPos()
  end

  imgui.EndChild()
  themeCombo()
  imgui.SameLine()
  if imgui.Button(fa.ICON_TIMES .. u8(' Закрыть'), imgui.ImVec2(-1, 24)) then window.v = false end
  imgui.End()
end

local swallow_key = nil -- отпускание назначенной клавиши тоже не отдаём игре

function onWindowMessage(message, wparam)
  if window.v and capture and (message == 0x100 or message == 0x104) then
    swallow_key = wparam
    return consumeWindowMessage(true, true)
  end
  if swallow_key == wparam and (message == 0x101 or message == 0x105) then
    swallow_key = nil
    return consumeWindowMessage(true, true)
  end
  if window.v and wparam == 0x1B and (message == 0x100 or message == 0x101) -- Esc закрывает меню
  and not sampIsDialogActive() and not sampIsChatInputActive() then
    consumeWindowMessage(true, false)
    if message == 0x101 then window.v = false end
  end
end

-- Чат SAMP открывается раньше, чем клавиша доходит до скриптов: лаунчер читает ее первым. Поэтому, пока открыто окно,
-- закрываем саму функцию открытия чата (CInput::Open, только SA-MP 0.3.7 R1), а потом возвращаем ее первый байт
do
	local memory = require "memory"
	local place, saved
	function holdChat(open)
		if place == nil then
			local base = getModuleHandle("samp.dll") or 0
			if base == 0 then return end
			local header = base + memory.getint32(base + 0x3C, true)
			place = memory.getuint32(header + 0x28, true) == 0x31DF13 and base + 0x657E0
		end
		if not place then return end
		local now = memory.getuint8(place, true)
		if open then
			-- 0x83 - обычное начало функции, 0xE9 - перехват лаунчера. 0xC3 значит, что чат уже придержал другой наш скрипт
			if now == 0x83 or now == 0xE9 then
				saved = now
				memory.setuint8(place, 0xC3, true)
			end
		elseif saved then
			if now == 0xC3 then memory.setuint8(place, saved, true) end
			saved = nil
		end
	end
	addEventHandler("onScriptTerminate", function(s) if s == thisScript() then holdChat(false) end end)
end
-- Пока открыто окно, клавиши не доходят до игры, лаунчера и других скриптов, даже если поле ввода потеряло фокус.
-- isOpen() - открыто ли окно, isFree(key) - клавиши, которые нужны самому скрипту
function guardKeys(isOpen, isFree)
	local caught = {} -- нажатия, которые мы забрали: их отпускание тоже никому не нужно
	addEventHandler("onWindowMessage", function(message, key)
		if message == 0x008 then caught = {} end -- окно игры потеряло фокус
		if message < 0x100 or message > 0x109 then return end
		if message == 0x101 or message == 0x105 then
			if caught[key] then
				caught[key] = nil
				consumeWindowMessage(true, true)
			end
			return -- клавишу зажали еще до открытия окна: игра должна узнать, что ее отпустили
		end
		if not isOpen() or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive() then return end
		if message == 0x100 or message == 0x104 then
			-- Esc, Shift, Ctrl, Alt, Win, снимок экрана F8, Alt + Tab и Alt + F4 работают как обычно
			if key == 0x1B or key >= 0x10 and key <= 0x12 or key == 0x5B or key == 0x5C or key == 0x77 or message == 0x104 and (key == 0x09 or key == 0x73) then return end
			if isFree and isFree(key) then return end
			imgui.SwitchContext()
			if imgui.GetIO().WantCaptureKeyboard then return end -- поле ввода активно, клавишу заберет сама библиотека окон
			caught[key] = true
		else
			imgui.SwitchContext()
			if imgui.GetIO().WantCaptureKeyboard then return end
		end
		consumeWindowMessage(true, true)
	end)
end
if hasImgui then guardKeys(function() return window.v and not capture end) end

local function settings_command(text)
  text = trim(text or '')
  if text == '' and hasImgui then
    toggle_menu()
  elseif text:find('^[0-3]$') then
    set_mode(tonumber(text))
    msg('Вы установили мод:{5F9EA0} номер ' .. text)
  elseif text == '4' then
    settings.main.auto_upper_and_point = not settings.main.auto_upper_and_point
    save()
    msg('Вы ' .. (settings.main.auto_upper_and_point and '{008000}включили' or '{800000}отключили') .. '{FFFFFF} авто-точку и авто-заглавную букву')
  else
    if text ~= '' then msg('{800000}Неверный номер мода') end
    msg('/setl {DAA520}[{ffffff}Номер мода{DAA520}]{FFFFFF}, сейчас: ' .. settings.main.mode)
    msg('0 {DAA520}- отключить скрипт')
    msg('1 {DAA520}- исправлять текст перед отправкой (небольшая задержка)')
    msg('2 {DAA520}- вывод исправленных слов в чат по ' .. key_name('key_send'))
    msg('3 {DAA520}- копирование исправленных слов по ' .. key_name('key_send'))
    msg('4 {DAA520}- включить/выключить авто-точку и авто-заглавную букву')
  end
end

local function cmd_command()
  msg('/setl - меню настроек')
  msg('/sh - поиск ошибок')
  msg('/ct - подсказки при входе')
  msg('/cmd - все команды')
  msg(key_name('key_fix') .. ' - исправить текст в открытом чате, ' .. key_name('key_undo') .. ' - вернуть как было')
end

local function hint_command()
  settings.main.hint = settings.main.hint == 1 and 0 or 1
  save()
  msg('Подсказки были ' .. (settings.main.hint == 1 and '{008000}включены' or '{800000}отключены'))
end

-- Курсор окна прячет поток imgui, а он остановится вместе со скриптом
function onScriptTerminate(s)
  if s == thisScript() and imgui.Process then
    imgui.Process = false
    showCursor(false, false)
  end
end

-- После перезапуска с открытым меню игра через миг снова показывает курсор, поэтому первые две секунды убираем его и здесь
local freed = { count = 0 }
function freeCursor(open)
	freed.at = freed.at or os.clock()
	if freed.count == 4 or os.clock() - freed.at < 0.5 then return end
	freed.at, freed.count = os.clock(), freed.count + 1
	if open or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive() or sampIsCursorActive() or sampGetCursorMode() ~= 0 then return end
	showCursor(false, false)
end

function main()
  if not isSampfuncsLoaded() or not isSampLoaded() then return end
  while not isSampAvailable() do wait(100) end
  if not hasEvents then return installEvents() end
  if not hasImgui then msg('Нет библиотеки imgui, работаю без меню. Настройки: /setl и номер.') end
  sampRegisterChatCommand('sh', check_command)
  sampRegisterChatCommand('setl', settings_command)
  sampRegisterChatCommand('ct', hint_command)
  sampRegisterChatCommand('cmd', cmd_command)
  while not sampIsLocalPlayerSpawned() do wait(100) end
  msg('by {DAA520}TWIX EMPIRES')
  if settings.main.hint == 1 then
    msg('{DAA520}/setl{FFFFFF} - меню | {DAA520}/sh{FFFFFF} - проверить слово/предложение | {DAA520}/cmd{FFFFFF} - команды')
    msg('{DAA520}' .. key_name('key_fix') .. '{FFFFFF} - исправить текст в открытом чате | {DAA520}/ct{FFFFFF} - убрать эту подсказку')
  end
  while true do
    wait(0)
    imgui.Process = window.v
    freeCursor(window.v)
    holdChat(window.v)
    if save_at and os.clock() >= save_at then
      save_at = nil
      save()
    end
    local action
    if game_focused() then
      if window.v and capture then capture_tick() else action = pressed_action() end
      if field_busy then action = nil end
    end
    if sampIsChatInputActive() then
      if action == 'key_fix' then
        correct_input()
      elseif action == 'key_undo' and old_message then
        undo_input()
      end
    end
    last_input = sampIsChatInputActive() and sampGetChatInputText() or ''
    if action == 'key_send' then use_correction() end
  end
end
