script_name("CopyTextChat")
script_version("2.3")
script_author("TWIX EMPIRES")
script_description("Копирует строки чата, работает и с чатом лаунчера. Откройте чат и нажмите правую кнопку мыши: появится список последних строк, нажатая копируется в буфер обмена. Alt + стрелки влево и вправо вставляют строки прямо в поле ввода. Команда /copychat открывает настройки: клавиши, правая кнопка, цвет, число строк и размер шрифта. Написан заново на Lua по идее старого CLEO-скрипта CopyTextChat.")

-- Старый CopyTextChat.cs писал в строку ввода SA-MP. У лаунчера Samp-Rp свое поле, оно с ней не связано,
-- поэтому сюда вставляем через буфер обмена: CTRL + A, CTRL + V. Настройки остались в cleo\CopyTextChat.ini.

require "lib.moonloader"
local ffi = require "ffi"
local bit = require "bit"
local hasEvents, sampev = pcall(require, "lib.samp.events")
if not hasEvents then sampev = {} end

ffi.cdef[[
	short __stdcall GetAsyncKeyState(int key);
	void* __stdcall GetForegroundWindow(void);
	unsigned long __stdcall GetWindowThreadProcessId(void* window, unsigned long* process);
	unsigned long __stdcall GetCurrentProcessId(void);
	void* __stdcall GetModuleHandleA(const char* name);
	void __stdcall keybd_event(unsigned char key, unsigned char scan, unsigned long flags, uintptr_t extra);
	unsigned int __stdcall MapVirtualKeyA(unsigned int code, unsigned int type);
	int __stdcall MultiByteToWideChar(unsigned int page, unsigned long flags, const char* text, int length, wchar_t* out, int size);
	int __stdcall OpenClipboard(void* window);
	int __stdcall CloseClipboard(void);
	int __stdcall EmptyClipboard(void);
	void* __stdcall SetClipboardData(unsigned int format, void* data);
	void* __stdcall GlobalAlloc(unsigned int flags, size_t size);
	void* __stdcall GlobalLock(void* data);
	int __stdcall GlobalUnlock(void* data);
]]

local INI = getWorkingDirectory():gsub("[\\/][^\\/]+[\\/]*$", "").."\\cleo\\CopyTextChat.ini"
local DEFAULT = "[Settings]\r\nAutoON=1\r\nColor=0\r\nRightClick=1\r\nRows=18\r\nFontSize=10\r\n[ControlUP]\r\nKey1=18\r\nKey2=37\r\n[ControlDown]\r\nKey1=18\r\nKey2=39\r\n"
local STEP = 0.15      -- пауза между строками, пока клавиши зажаты
local DIALOG = 27461

local enabled = false
local received = {}    -- сообщения сервера, если в самом SA-MP чат пустой
local lines, index = {}, 0

---- Настройки

local function readIni()
	local f = io.open(INI, "rb")
	local data = f and f:read("*a")
	if f then f:close() end
	return data
end

local function writeIni(data)
	local f = io.open(INI, "wb")
	if not f then return false end
	f:write(data)
	f:close()
	return true
end

local function loadSettings()
	local result, section = {}, ""
	for line in (readIni() or DEFAULT):gmatch("[^\r\n]+") do
		local title = line:match("^%s*%[(.-)%]")
		if title then section = title:lower() end
		local key, value = line:match("^%s*([%w_]+)%s*=%s*(%d+)")
		if key then result[section.."."..key:lower()] = tonumber(value) end
	end
	return {
		auto = result["settings.autoon"] == 1, color = result["settings.color"] == 1,
		up = { result["controlup.key1"] or 18, result["controlup.key2"] or 37 },
		down = { result["controldown.key1"] or 18, result["controldown.key2"] or 39 },
		right = result["settings.rightclick"] ~= 0, -- в старом файле этих трех строк нет
		rows = math.max(5, math.min(30, result["settings.rows"] or 18)),
		size = math.max(8, math.min(16, result["settings.fontsize"] or 10)),
	}
end

-- Меняет одно значение, остальной файл остается как был. Чего нет, добавляет
local function setValue(section, key, value)
	local data = (readIni() or DEFAULT):gsub("([^\n])$", "%1\r\n")
	local result, current, done = {}, "", false
	local function add() result[#result + 1] = key.."="..value.."\r\n" done = true end
	for line in data:gmatch("[^\n]*\n") do
		local title = line:match("^%s*%[(.-)%]")
		if title then
			if not done and current == section:lower() then add() end
			current = title:lower()
		elseif not done and current == section:lower() then
			local left, name, right = line:match("^(%s*([%w_]+)%s*=%s*)[^\r\n;]-(%s*[\r\n;].*)$")
			if name and name:lower() == key:lower() then line, done = left..value..right, true end
		end
		result[#result + 1] = line
	end
	if not done then
		if current ~= section:lower() then result[#result + 1] = "["..section.."]\r\n" end
		add()
	end
	return writeIni(table.concat(result))
end
---- Клавиши

local function isDown(key) return ffi.C.GetAsyncKeyState(key) < 0 end
local function pressed(keys) return isDown(keys[1]) and isDown(keys[2]) end

local function isFocused()
	local process = ffi.new("unsigned long[1]")
	ffi.C.GetWindowThreadProcessId(ffi.C.GetForegroundWindow(), process)
	return process[0] == ffi.C.GetCurrentProcessId()
end

local function isReady() return sampIsChatInputActive() and isFocused() end

local function pressCtrl(key)
	if not isReady() then return false end
	for _, event in ipairs({ { 17, 0 }, { key, 0 }, { key, 2 }, { 17, 2 } }) do -- 2 - отпустить
		ffi.C.keybd_event(event[1], ffi.C.MapVirtualKeyA(event[1], 0), event[2], 0)
	end
	wait(80)
	return true
end

local function hasLauncherChat() return ffi.C.GetModuleHandleA("samp-rp.dll") ~= nil end

---- Строки чата

function sampev.onServerMessage(color, text)
	received[#received + 1] = { text = text, color = bit.ror(color, 8) }
	if #received > 100 then table.remove(received, 1) end
end

-- Снимок чата в момент открытия, чтобы строки не сдвигались, пока их листают. Последняя строка самая новая
local function takeLines()
	local own, known = {}, {}
	for i = 0, 99 do
		local text, _, color = sampGetChatString(i)
		if text and text ~= "" then
			own[#own + 1] = { text = text, color = bit.tobit(color or 0) }
			known[text:sub(1, 60)] = true
		end
	end
	-- если последних сообщений сервера в чате SA-MP нет, значит, лаунчер туда не пишет
	local missing = #received > 0
	for i = math.max(1, #received - 9), #received do if known[received[i].text:sub(1, 60)] then missing = false end end
	if not missing then return own end
	local copy = {}
	for i, line in ipairs(received) do copy[i] = line end
	return copy
end

local function textOf(line, withColor)
	if withColor then return ("%s | [%d] {%06X}"):format(line.text, line.color, bit.band(line.color, 0xFFFFFF)) end
	return (line.text:gsub("{%x%x%x%x%x%x}", ""))
end

-- Кладем в буфер обмена как Unicode: setClipboardText при английской раскладке портит русский текст
local function copy(text)
	local deadline = os.clock() + 0.3
	while ffi.C.OpenClipboard(nil) == 0 do -- буфер может быть занят другой программой
		if os.clock() > deadline then return false end
		wait(0)
	end
	local size, done = (#text + 1) * 2, false
	local data = ffi.C.GlobalAlloc(0x42, size) -- перемещаемая память, заполненная нулями
	if data ~= nil then
		ffi.C.MultiByteToWideChar(1251, 0, text, #text, ffi.cast("wchar_t*", ffi.C.GlobalLock(data)), #text)
		ffi.C.GlobalUnlock(data)
		ffi.C.EmptyClipboard()
		done = ffi.C.SetClipboardData(13, data) ~= nil -- CF_UNICODETEXT
	end
	ffi.C.CloseClipboard()
	return done
end

-- Текст остается и в буфере обмена: его можно сразу вставить в другом окне
local function put(text)
	if not hasLauncherChat() then return sampSetChatInputText(text) end
	if not copy(text) then return end
	if pressCtrl(65) then pressCtrl(86) end
end

---- Работа

local font

-- Клавиши еще зажаты: CTRL + V сейчас не сработает, поэтому показываем строку на экране, а вставляем, когда их отпустят
local function choose(s)
	local lastStep = 0
	while isReady() do
		local up, down = pressed(s.up), pressed(s.down)
		if (up or down) and os.clock() - lastStep >= STEP then
			lastStep = os.clock()
			index = math.max(1, math.min(#lines, index + (up and -1 or 1)))
		end
		local held = isDown(16) or isDown(17) or isDown(18)
		for _, keys in ipairs({ s.up, s.down }) do held = held or isDown(keys[1]) or isDown(keys[2]) end
		if not held then return put(textOf(lines[index], s.color)) end
		local _, height = getScreenResolution()
		local text = ("%d/%d  %s"):format(index, #lines, textOf(lines[index], false))
		renderDrawBox(20, height * 0.5 - 6, renderGetFontDrawTextLength(font, text) + 20, renderGetFontDrawHeight(font) + 12, 0xD0101418)
		renderFontDrawText(font, text, 30, height * 0.5, 0xFFFFFFFF)
		wait(0)
	end
end

---- Правая кнопка мыши: список последних строк, нажатая копируется
-- Лаунчер рисует чат сам, с переносами и прокруткой, и не сообщает, какая строка под курсором. Поэтому список свой.

local list = { rows = 18, shown = false, lines = {}, top = 0, wheel = 0, down = {}, note = nil }

local function fit(text, width)
	if renderGetFontDrawTextLength(font, text) <= width then return text end
	local from, to = 0, #text
	while from < to do -- самая длинная часть, которая помещается
		local middle = math.ceil((from + to) / 2)
		if renderGetFontDrawTextLength(font, text:sub(1, middle).."...") <= width then from = middle else to = middle - 1 end
	end
	return text:sub(1, from).."..."
end

function list.open(x, y)
	local width, height = getScreenResolution()
	list.lines, list.w = {}, 200
	for _, line in ipairs(takeLines()) do
		local text = textOf(line, false)
		local label = fit(text, math.min(900, width - 60))
		list.w = math.max(list.w, renderGetFontDrawTextLength(font, label) + 20)
		list.lines[#list.lines + 1] = { text = text, label = label, color = bit.band(line.color, 0xFFFFFF) }
	end
	if #list.lines == 0 then return end
	list.row = renderGetFontDrawHeight(font) + 4
	list.count = math.min(list.rows, #list.lines, math.floor((height - 60) / list.row) - 1)
	list.top, list.wheel = #list.lines - list.count, 0
	local h = (list.count + 1) * list.row + 12
	list.x = math.max(10, math.min(x + 12, width - list.w - 10))
	list.y = math.max(10, math.min(y - h / 2, height - h - 10))
	list.shown, list.openedAt = true, os.clock()
end

local function clicked(key)
	local down = isDown(key)
	local before = list.down[key]
	list.down[key] = down
	return down and before == false, not down and before == true
end

-- Вызывается каждый кадр, пока открыт чат
function list.update()
	local right, released = clicked(2)
	local left = clicked(1)
	local x, y = getCursorPos()
	if not list.shown then
		if right then list.open(x, y) end
		return
	end
	list.top = math.max(0, math.min(#list.lines - list.count, list.top + list.wheel))
	list.wheel = 0
	renderDrawBox(list.x, list.y, list.w, (list.count + 1) * list.row + 12, 0xF0101418)
	renderFontDrawText(font, "Нажмите на строку, чтобы скопировать. Колесо мыши листает", list.x + 10, list.y + 6, 0xFF6AB1FF)
	local hovered
	for i = 1, list.count do
		local line, top = list.lines[list.top + i], list.y + 6 + i * list.row
		if x >= list.x and x < list.x + list.w and y >= top and y < top + list.row then
			hovered = line
			renderDrawBox(list.x, top, list.w, list.row, 0xFF2B4A63)
		end
		renderFontDrawText(font, line.label, list.x + 10, top + 2, 0xFF000000 + line.color)
	end
	-- можно и удерживать правую кнопку: строка копируется, когда ее отпустят
	local held = released and hovered and os.clock() - list.openedAt > 0.35
	if right or left or held then
		list.shown = false
		if hovered then list.note = { at = os.clock(), text = copy(hovered.text) and "Скопировано: "..hovered.label or "Буфер обмена занят, попробуйте еще раз", x = list.x, y = list.y } end
	end
end

function list.drawNote()
	local note = list.note
	if not note then return end
	if os.clock() - note.at > 1.5 then list.note = nil return end
	renderDrawBox(note.x, note.y, renderGetFontDrawTextLength(font, note.text) + 20, renderGetFontDrawHeight(font) + 12, 0xF0101418)
	renderFontDrawText(font, note.text, note.x + 10, note.y + 6, 0xFFFFFFFF)
end

---- Настройки по команде /copychat или /chat

local menu = { id = DIALOG, rows = DIALOG + 1, size = DIALOG + 2, capture = nil }

local names = {
	[9] = "Tab", [16] = "Shift", [17] = "Ctrl", [18] = "Alt", [19] = "Pause", [20] = "Caps Lock", [32] = "Пробел", [33] = "Page Up", [34] = "Page Down", [35] = "End", [36] = "Home",
	[37] = "Влево", [38] = "Вверх", [39] = "Вправо", [40] = "Вниз", [45] = "Insert", [46] = "Delete", [186] = ";", [187] = "=", [188] = ",", [189] = "-", [190] = ".", [191] = "/", [192] = "~",
	[219] = "[", [220] = "\\", [221] = "]", [222] = "'", [106] = "Num *", [107] = "Num +", [109] = "Num -", [110] = "Num .", [111] = "Num /",
}

local function nameOf(keys)
	local function one(code)
		if code >= 48 and code <= 57 or code >= 65 and code <= 90 then return string.char(code) end
		if code >= 96 and code <= 105 then return "Num "..code - 96 end
		if code >= 112 and code <= 135 then return "F"..code - 111 end
		return names[code] or "код "..code
	end
	return keys[1] == keys[2] and one(keys[1]) or one(keys[1]).." + "..one(keys[2])
end

local function say(text) sampAddChatMessage("[CopyTextChat] {FFFFFF}"..text, 0x6AB1FF) end

local function store(section, key, value)
	if setValue(section, key, value) then return true end
	say("Не удалось записать файл cleo\\CopyTextChat.ini")
end

function menu.show()
	local s = loadSettings()
	local function state(value) return value and "{0FA814}ВКЛ" or "{EB1515}ВЫКЛ" end
	sampShowDialog(menu.id, "CopyTextChat: настройки", table.concat({
		"Скрипт сейчас\t"..state(enabled), "Включать при входе в игру\t"..state(s.auto), "Правая кнопка мыши\t"..state(s.right), "Коды цвета при вставке клавишами\t"..state(s.color),
		"Строка выше\t{6AB1FF}"..nameOf(s.up), "Строка ниже\t{6AB1FF}"..nameOf(s.down), "Строк в списке\t{6AB1FF}"..s.rows, "Размер шрифта\t{6AB1FF}"..s.size, "Вернуть стандартные настройки\t ",
	}, "\n"), "Изменить", "Закрыть", 4)
end

-- Почему такое сочетание не подходит, nil если подходит
local function problemOf(keys, other)
	local code = keys[1]
	if keys[1] == keys[2] and (code >= 16 and code <= 18) then return "Одной этой клавиши мало, добавьте к ней вторую" end
	if keys[1] == keys[2] and (code == 32 or code >= 48 and code <= 90 or code >= 96 and code <= 111 or code >= 186 and code <= 222) then return "Эта клавиша печатает текст. Добавьте к ней Alt или Ctrl" end
	if code == other[1] and keys[2] == other[2] or code == other[2] and keys[2] == other[1] then return "Это сочетание уже занято другой строкой" end
end

-- Ждет одну клавишу или две вместе, запоминает, когда их отпустят. Esc отменяет
function menu.captureKeys(section)
	local s, isUp = loadSettings(), section == "ControlUP"
	local function held()
		local found = {}
		for code = 8, 222 do
			if not (code >= 160 and code <= 165) and code ~= 13 and code ~= 8 and code ~= 91 and code ~= 92 and isDown(code) then found[#found + 1] = code end
		end
		return found
	end
	local deadline = os.clock() + 15
	while (#held() > 0 or isDown(1) or isDown(13)) and os.clock() < deadline do wait(0) end
	menu.capture = true
	lockPlayerControl(true)
	local best = {}
	while os.clock() < deadline and isFocused() and not sampIsChatInputActive() do
		wait(0)
		local now = held()
		if isDown(27) then best = {} break end
		if #now > #best then best = now end
		if #best > 0 and #now == 0 then break end
		local width, height = getScreenResolution()
		local text = "Нажмите клавишу или две вместе ("..(isUp and "строка выше" or "строка ниже").."). Esc - отмена"
		if #best > 0 then text = nameOf({ best[1], best[2] or best[1] }) end
		local size = renderGetFontDrawTextLength(font, text)
		renderDrawBox((width - size) / 2 - 14, height * 0.4 - 10, size + 28, renderGetFontDrawHeight(font) + 20, 0xF0101418)
		renderFontDrawText(font, text, (width - size) / 2, height * 0.4, 0xFFFFFFFF)
	end
	lockPlayerControl(false)
	menu.capture = nil
	if #best > 2 then say("Можно не больше двух клавиш")
	elseif #best > 0 then
		local a, b = best[1], best[2] or best[1]
		if b >= 16 and b <= 18 then a, b = b, a end -- Alt, Ctrl и Shift первыми
		local problem = problemOf({ a, b }, isUp and s.down or s.up)
		if problem then say(problem)
		elseif store(section, "Key1", a) and store(section, "Key2", b) then say("Сохранено: "..nameOf({ a, b })) end
	end
	menu.show()
end

local function makeFont() font = renderCreateFont("Segoe UI", loadSettings().size, 5) end

function menu.pick(item)
	local s = loadSettings()
	if item == 0 then enabled = not enabled
	elseif item == 1 then store("Settings", "AutoON", s.auto and 0 or 1)
	elseif item == 2 then store("Settings", "RightClick", s.right and 0 or 1)
	elseif item == 3 then store("Settings", "Color", s.color and 0 or 1)
	elseif item == 4 then return menu.captureKeys("ControlUP")
	elseif item == 5 then return menu.captureKeys("ControlDown")
	elseif item == 6 then return sampShowDialog(menu.rows, "Строк в списке", "{FFFFFF}Сколько строк показывать по правой кнопке, от 5 до 30:", "Готово", "Назад", 1)
	elseif item == 7 then return sampShowDialog(menu.size, "Размер шрифта", "{FFFFFF}Размер шрифта списка, от 8 до 16:", "Готово", "Назад", 1)
	elseif item == 8 then
		enabled = true
		if writeIni(DEFAULT) then makeFont() say("Стандартные настройки возвращены") else say("Не удалось записать файл cleo\\CopyTextChat.ini") end
	end
	menu.show()
end

function menu.check()
	local answered, button, item = sampHasDialogRespond(menu.id)
	if answered and button == 1 then menu.pick(item) end
	for id, rule in pairs({ [menu.rows] = { "Rows", 5, 30 }, [menu.size] = { "FontSize", 8, 16 } }) do
		local answered, button, _, input = sampHasDialogRespond(id)
		if answered then
			local value = tonumber((tostring(input):match("^%s*(%d+)%s*$")))
			if button == 1 then
				if value and value >= rule[2] and value <= rule[3] then store("Settings", rule[1], value) makeFont()
				else say(("Введите целое число от %d до %d"):format(rule[2], rule[3])) end
			end
			menu.show()
		end
	end
end

function onScriptTerminate(s)
	if s == thisScript() and menu.capture then lockPlayerControl(false) end
end

-- Пока список открыт, нажатия и колесо не должны доходить до чата под ним
function onWindowMessage(message, wparam)
	-- клавиша, которую назначают, не должна дойти до игры. Отпускание пропускаем, чтобы ничего не залипло
	if menu.capture and (message == 0x100 or message == 0x104) then return consumeWindowMessage(true, true) end
	if not list.shown then return end
	if message == 0x20A then
		local delta = bit.rshift(bit.band(wparam, 0xFFFF0000), 16)
		list.wheel = list.wheel + (delta < 0x8000 and -3 or 3)
		consumeWindowMessage(true, true)
	elseif message >= 0x201 and message <= 0x206 then
		consumeWindowMessage(true, true)
	end
end

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	if not readIni() then writeIni(DEFAULT) end
	enabled = loadSettings().auto
	makeFont()
	local wanted = false
	-- /chat бывает занята: старый CLEO-скрипт держит ее до перезапуска игры, даже если его файл уже убрали
	sampRegisterChatCommand("copychat", function() wanted = true end)
	local both = sampRegisterChatCommand("chat", function() wanted = true end)
	say("Настройки: {6AB1FF}/copychat"..(both and "{FFFFFF} или {6AB1FF}/chat" or ""))

	local open, s, readAt = false, nil, 0
	while true do
		wait(0)
		if wanted then
			wanted = false
			menu.show()
		end
		menu.check()
		local now = sampIsChatInputActive()
		if now and not open then
			lines = takeLines()
			index = #lines + 1
			readAt, list.down = 0, {}
		end
		open = now
		list.drawNote()
		if enabled and now and isFocused() then
			if not s or os.clock() - readAt > 0.3 then s, readAt = loadSettings(), os.clock() end
			list.rows = s.rows
			if s.right then list.update() else list.shown = false end
			if not list.shown and #lines > 0 and (pressed(s.up) or pressed(s.down)) then choose(s) end
		else
			list.shown, list.down = false, {}
		end
	end
end
