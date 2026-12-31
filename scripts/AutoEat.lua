script_name("AutoEat")
script_version("1.9.1")
script_description("Samp-RP: ест выбранную еду через /eat, когда сытость упала до заданной. Меню: /aeat")

require "lib.moonloader"
local hasEvents, sampev = pcall(require, "lib.samp.events")
local eventsError = sampev
if not hasEvents then sampev = {} end  -- докачаем в main и перезапустимся
local hasImgui, imgui = pcall(require, "imgui")
if not hasImgui then                   -- без imgui скрипт работает, но без меню
	imgui = {ImBool = function(v) return {v = v} end, ImBuffer = function() return {v = ""} end, ImGlyphRanges = function() end}
end
local inicfg = require "inicfg"
local ffi = require "ffi"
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

ffi.cdef[[
	void* __stdcall GetModuleHandleA(const char* name);
	void* __stdcall GetProcAddress(void* module, const char* name);
]]

local INI = "AutoEat.ini"
local cfg = inicfg.load({
	main = {
		enabled = true,
		food = "",       -- строка еды из диалога /eat, запоминается сама
		eaten = "",      -- название из сообщения "Вы съели '...'"
		from = 0,        -- с какой сытости начинать есть
		limit = 100,     -- до какой сытости есть
		delay = 4,       -- пауза между порциями, сек
		theme = "Янтарь",
	}
}, INI)
cfg.main.food, cfg.main.eaten = cfg.main.food or "", cfg.main.eaten or ""
cfg.main.from = tonumber(cfg.main.from) or 0

local active, phase = false, "idle"    -- idle, ready, wait_dialog, manual, wait_result
local nextAt, deadline, fails = 0, 0, 0
local satiety, pending, manual, candidate = nil, nil, nil, nil
local gain, foodMax = 0, nil           -- из окна "Съесть": сколько даёт порция и предел для этой еды
local hudFn, hudAt = nil, 0            -- функция плагина samp-rp.dll, которая отдаёт сытость для худа
local seen = false                     -- видели ли сытость больше 0 после входа
local lowSince, retryAt = nil, 0       -- с какого момента сытость низкая и когда можно пробовать снова
local foodTop = nil                    -- выше этой сытости запомненную еду съесть уже нельзя

local window = imgui.ImBool(false)
local foods, foodsNote = {}, "Нажмите «Обновить список»."
local scan = nil                       -- запрос списка еды для меню: {sent, deadline, closeId, closeAt}
local saveAt = nil                     -- отложенная запись настроек, чтобы не писать файл на каждое движение ползунка

local function msg(text)
	sampAddChatMessage("{6AB1FF}[AutoEat] {FFFFFF}" .. text, -1)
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

local function strip(text)
	return (text:gsub("{%x%x%x%x%x%x}", ""))
end

local function lower(text)             -- string.lower не знает кириллицу CP1251
	return (text:lower():gsub("[\192-\223]", function(c) return string.char(c:byte() + 32) end):gsub("\168", "\184"))
end

local function key(row)                -- без количества: "Грибы [12 шт]" и "Грибы [11 шт]" - одна еда
	return (lower(strip(row)):gsub("[%d%p%s]+", " "):gsub("^ ", ""):gsub(" $", ""))
end

local function parseRows(style, text)  -- 2 - список, 4 - таблица, 5 - таблица с заголовком
	if style ~= 2 and style ~= 4 and style ~= 5 then return nil end
	local rows = {}
	for line in (text:gsub("\r", "") .. "\n"):gmatch("(.-)\n") do rows[#rows + 1] = line end
	if rows[#rows] == "" then rows[#rows] = nil end
	if style == 5 then table.remove(rows, 1) end
	return rows
end

local function findFood(rows)
	if cfg.main.food == "" then return nil end
	for i, row in ipairs(rows) do
		if key(row) == cfg.main.food then return i - 1 end
	end
	if cfg.main.eaten ~= "" then
		for i, row in ipairs(rows) do
			if key(row):find(cfg.main.eaten, 1, true) then return i - 1 end
		end
	end
end

local function isFull(text)
	return text:find("^%s*Вы") and (text:find("не голодны") or text:find("сыты") or text:find("наелись") or text:find("не хотите есть"))
end

local function readHud()               -- сытость, которую показывает худ лаунчера
	if not hudFn then
		local module = ffi.C.GetModuleHandleA("samp-rp.dll")
		if module == nil then return nil end
		local address = ffi.C.GetProcAddress(module, "SRP_UI_GetPlayerSatiety")
		if address == nil then return nil end
		hudFn = ffi.cast("float (__cdecl*)(void)", address)
	end
	return math.floor(hudFn() + 0.5)   -- худ округляет так же
end

local function stop(text, wait)        -- wait - через сколько секунд можно начать снова, если сытость так и 0
	retryAt = os.clock() + (wait or 60)
	if pending then sampSendDialogResponse(pending.id, 0, 0, "") end  -- закрыть скрытый диалог и для сервера
	active, phase, pending, manual, candidate = false, "idle", nil, nil, nil
	if text then msg(text) end
end

local function start()
	if active then return end
	active, phase, fails, nextAt = true, "ready", 0, os.clock() + 0.5
	gain, foodMax = 0, nil
end

local function setFood(food)
	cfg.main.food, cfg.main.eaten, foodTop, retryAt = food, "", nil, 0
	inicfg.save(cfg, INI)
end

local function eatNow()
	satiety = nil
	start()
end

local function setEnabled(value)
	cfg.main.enabled = value
	inicfg.save(cfg, INI)
	if not value then stop() end
	retryAt = 0
end

local function threshold()             -- порог с учётом предела еды, иначе /eat отправлялся бы впустую
	return math.max(0, math.min(cfg.main.from, cfg.main.limit - 1, foodTop or 100))
end

local function requestFoods()
	if active or scan then return end
	if sampIsDialogActive() then
		foodsNote = "Сначала закройте открытый диалог."
		return
	end
	scan, foodsNote = {deadline = os.clock() + 6}, "Запрашиваю список..."
	sampSendChat("/eat")
end

local function scanTick()
	local now = os.clock()
	if scan.closeId then
		if now >= scan.closeAt then
			sampSendDialogResponse(scan.closeId, 0, 0, "")   -- список получен, скрытый диалог закрываем
			scan = nil
		end
	elseif now > scan.deadline then
		scan, foodsNote = nil, "Сервер не прислал список (нет еды или нельзя есть сейчас)."
	end
end

local function watch()                 -- запуск, когда сытость дошла до порога
	local now = os.clock()
	if now < hudAt then return end
	hudAt = now + 1
	if not cfg.main.enabled or active or scan or not sampIsLocalPlayerSpawned() then
		lowSince = nil
		return
	end
	local value = readHud()
	if value and value > 0 then seen = true end
	if not value or value > threshold() then
		lowSince = nil
		if value then retryAt = 0 end
		return
	end
	lowSince = lowSince or now
	-- до первого значения от сервера в плагине тоже 0, поэтому сразу после входа ждём дольше
	if now - lowSince >= (seen and 2 or 15) and now >= retryAt then
		lowSince, satiety = nil, value
		start()
	end
end

local function tick()
	if scan then return scanTick() end
	if not active or not sampIsLocalPlayerSpawned() then return end
	local now = os.clock()
	if phase == "ready" and now >= nextAt then
		if pending then
			local d = pending
			pending, phase, deadline = nil, "wait_result", now + 6
			sampSendDialogResponse(d.id, 1, d.item, "")
		elseif not sampIsDialogActive() then   -- чужой открытый диалог не перебиваем
			phase, deadline = "wait_dialog", now + 6
			sampSendChat("/eat")
		end
	elseif phase == "manual" and now > deadline then
		stop("Еда не выбрана. Выбрать её можно в меню: /aeat", math.huge)
	elseif (phase == "wait_dialog" or phase == "wait_result") and now > deadline then
		fails = fails + 1
		if foodMax and satiety and satiety + gain > foodMax then
			stop("Готово, сытость: " .. satiety .. " (предел для этой еды " .. foodMax .. ")")
		elseif fails >= 3 then
			stop("Сервер не отвечает на /eat (нет еды или нельзя есть сейчас). Остановился.")
		else
			phase, nextAt = "ready", now + 3
		end
	end
end

function sampev.onServerMessage(color, text)
	local t = strip(text)
	if t:find("^%s*Вы проголодались") then
		-- сервер пишет это уже на 20, поэтому здесь не едим, а следим за худом
		if cfg.main.enabled and not readHud() then msg("Не могу прочитать сытость из samp-rp.dll, автоеда не сработает. Поесть: /ago") end
		return
	end
	local food, value = t:match("^%s*Вы съели '(.-)'.-Сытость пополнена до (%d+)")
	if food then
		local before = satiety
		satiety = tonumber(value)
		if not active then return end
		fails = 0
		if candidate then
			cfg.main.food, cfg.main.eaten, candidate = candidate, key(food), nil
			foodTop = foodMax and foodMax - math.max(gain, 1)
			inicfg.save(cfg, INI)
			msg("Запомнил еду: {6AB1FF}" .. food .. "{FFFFFF}. Сменить: /aeat")
		end
		if satiety >= math.min(cfg.main.limit, foodMax or cfg.main.limit) or (before and satiety <= before) then
			stop("Готово, сытость: " .. satiety)
		else
			phase, nextAt = "ready", os.clock() + cfg.main.delay
		end
	elseif active and isFull(t) then
		stop("Готово, персонаж сыт.")
	end
end

function sampev.onShowDialog(id, style, title, button1, button2, text)
	local rows = parseRows(style, text)
	if scan and not scan.closeId then
		if rows then
			foods, foodsNote = rows, #rows == 0 and "Список пуст." or nil
			scan.closeId, scan.closeAt = id, os.clock() + 0.4
			return false
		end
		if isFull(strip(text)) then foodsNote = "Персонаж сыт, сервер не показывает список." else foodsNote = "Сервер не прислал список еды." end
		scan = nil
		return
	end
	if not active or phase == "manual" then return end
	if not rows and phase == "wait_result" and key(button1) == "съесть" then   -- окно подтверждения
		local t = strip(text)
		gain = tonumber(t:match("Сытость:%s*(%d+)")) or 0
		foodMax = tonumber(t:match("Максимальная сытость:%s*(%d+)"))
		if foodMax and not candidate then foodTop = foodMax - math.max(gain, 1) end
		pending, phase, nextAt = {id = id, item = -1}, "ready", os.clock() + 0.4
		return false
	end
	if rows and phase == "wait_dialog" then foods, foodsNote = rows, nil end
	local item = rows and findFood(rows)
	if item then
		pending = {id = id, item = item}
		if phase == "wait_dialog" then phase, nextAt = "ready", os.clock() + 0.4 end
		return false
	end
	if phase == "ready" then return end    -- диалог не от нашей команды
	if not rows and isFull(strip(text)) then
		stop("Готово, персонаж сыт.")
		return
	end
	if rows and phase == "wait_dialog" then
		msg(cfg.main.food == "" and "Выберите еду, я запомню выбор." or "Запомненной еды нет в списке, выберите другую.")
	end
	manual, phase, deadline = {id = id, rows = rows}, "manual", os.clock() + 120
	window.v = false                       -- меню не должно закрывать игровой диалог
end

function sampev.onSendDialogResponse(id, button, item, input)
	if phase ~= "manual" or not manual or manual.id ~= id then return end
	if button ~= 1 then
		stop("Выбор отменён. Меню: /aeat", math.huge)
		return
	end
	if manual.rows and manual.rows[item + 1] and not candidate then candidate = key(manual.rows[item + 1]) end
	manual, phase, deadline = nil, "wait_result", os.clock() + 6
end

-- Значки и переключатель свои: библиотеки faIcons и imgui_addons у всех разных версий
local iconFile = getWorkingDirectory() .. "\\resource\\fonts\\fontawesome-webfont.ttf"
local hasIcons = doesFileExist(iconFile)
local fa = {
	ICON_CUTLERY = "\239\131\181",
	ICON_REFRESH = "\239\128\161",
	ICON_STOP = "\239\129\141",
	ICON_TIMES = "\239\128\141",
	ICON_TRASH = "\239\135\184",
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
	if t.name == cfg.main.theme then theme = t end
end

local function themeCombo()            -- список стилей
	local index = imgui.ImInt(0)
	for i, t in ipairs(builtinThemes) do
		if t == theme then index.v = i - 1 end
	end
	imgui.PushItemWidth(170)
	if imgui.Combo("##theme", index, themeNames) and builtinThemes[index.v + 1] then
		theme, themeDirty = builtinThemes[index.v + 1], true
		cfg.main.theme = theme.name
		inicfg.save(cfg, INI)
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

local function changed()               -- настройку подвинули в меню
	cfg.main.from = math.min(cfg.main.from, cfg.main.limit - 1)
	saveAt, retryAt = os.clock() + 1, 0
end

local function slider(label, name, min, max)
	local value = imgui.ImInt(cfg.main[name])
	imgui.TextUnformatted(u8(label))
	imgui.PushItemWidth(-1)
	if imgui.SliderInt("##" .. name, value, min, max) then
		cfg.main[name] = math.max(min, math.min(max, value.v))   -- Ctrl+клик позволяет ввести любое число
		changed()
	end
	imgui.PopItemWidth()
end

local function statusText()
	if phase == "manual" then return "выберите еду в диалоге" end
	if active then return "ем" end
	return cfg.main.enabled and "жду голода" or "автоеда выключена"
end

local function centerText(text)
	imgui.SetCursorPosX((imgui.GetWindowWidth() - imgui.CalcTextSize(text).x) / 2)
	imgui.TextUnformatted(text)
end

function imgui.OnDrawFrame()
	if not window.v then return end
	if themeDirty then
		themeDirty = false
		applyTheme()
	end
	local sw, sh = getScreenResolution()
	imgui.SetNextWindowPos(imgui.ImVec2(sw / 2, sh / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
	imgui.SetNextWindowSize(imgui.ImVec2(380, 520), imgui.Cond.Always)
	imgui.Begin("##autoeat", window, imgui.WindowFlags.NoResize + imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoTitleBar)
	imgui.PushStyleColor(imgui.Col.Text, pal.disabled)
	centerText(fa.ICON_CUTLERY .. " AutoEat")
	imgui.PopStyleColor()
	imgui.BeginChild("##main", imgui.ImVec2(0, -32), true)

	local enabled = imgui.ImBool(cfg.main.enabled)
	if toggleButton("##enabled", enabled) then setEnabled(enabled.v) end
	imgui.SameLine()
	imgui.TextUnformatted(u8("Есть автоматически"))
	imgui.TextUnformatted(u8("Сытость: " .. (readHud() or "не читается") .. "   Сейчас: " .. statusText()))
	if active then
		if imgui.Button(fa.ICON_STOP .. u8(" Остановить"), imgui.ImVec2(-1, 26)) then stop("Остановлено.", math.huge) end
	elseif imgui.Button(fa.ICON_CUTLERY .. u8(" Покушать сейчас"), imgui.ImVec2(-1, 26)) and not scan then
		eatNow()
	end
	imgui.Spacing()
	imgui.Separator()
	imgui.Spacing()

	slider("Начинать есть при сытости", "from", 0, 99)
	slider("Есть до сытости", "limit", 1, 100)
	slider("Пауза между порциями, сек", "delay", 1, 15)
	if foodTop and threshold() < cfg.main.from then
		imgui.TextWrapped(u8("Выбранную еду можно есть только при сытости " .. threshold() .. " и ниже, начну с неё."))
	end
	imgui.Spacing()
	imgui.Separator()
	imgui.Spacing()

	imgui.TextUnformatted(u8("Еда: " .. (cfg.main.food == "" and "не выбрана" or cfg.main.food)))
	if imgui.Button(fa.ICON_REFRESH .. u8(" Обновить список"), imgui.ImVec2(170, 22)) then requestFoods() end
	imgui.SameLine()
	if imgui.Button(fa.ICON_TRASH .. u8(" Сбросить выбор"), imgui.ImVec2(-1, 22)) and not active then setFood("") end
	if foodsNote then imgui.TextWrapped(u8(foodsNote)) end
	imgui.BeginChild("##foods", imgui.ImVec2(0, 0), true)
	for i, row in ipairs(foods) do
		local label = strip(row):gsub("\t", "   "):gsub("##", "# #")
		if imgui.Selectable(u8(label) .. "##" .. i, key(row) == cfg.main.food) and not active and key(row) ~= "" then
			setFood(key(row))
		end
	end
	imgui.EndChild()

	imgui.EndChild()
	themeCombo()
	imgui.SameLine()
	if imgui.Button(fa.ICON_TIMES .. u8(" Закрыть"), imgui.ImVec2(-1, 24)) then window.v = false end
	imgui.End()
end

function onWindowMessage(message, wparam)
	if window.v and wparam == 0x1B and (message == 0x100 or message == 0x101)       -- Esc закрывает меню
	and not sampIsDialogActive() and not sampIsChatInputActive() then
		consumeWindowMessage(true, false)
		if message == 0x101 then window.v = false end   -- на отпускании, чтобы игра не увидела Esc
	end
end

local function toggleMenu(arg)
	if not hasImgui then               -- управление командами
		local from = tonumber(arg)
		if from then
			cfg.main.from = math.max(0, math.min(math.floor(from), cfg.main.limit - 1))
			inicfg.save(cfg, INI)
			retryAt = 0
			msg("Начинаю есть при сытости " .. cfg.main.from .. ".")
		else
			setEnabled(not cfg.main.enabled)
			msg((cfg.main.enabled and "Включён" or "Выключен") .. ". /aeat 20 - начинать есть при сытости 20.")
		end
		return
	end
	window.v = not window.v
	if window.v and #foods == 0 then requestFoods() end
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
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	if not hasEvents then return installEvents() end
	if not hasImgui then msg("Нет библиотеки imgui, работаю без меню: /aeat - вкл/выкл, /aeat 20 - с какой сытости есть.") end
	sampRegisterChatCommand("autoeat", toggleMenu)
	sampRegisterChatCommand("aeat", toggleMenu)
	sampRegisterChatCommand("ago", eatNow)
	sampRegisterChatCommand("areset", function()
		setFood("")
		msg("Выбор еды сброшен, спрошу заново.")
	end)
	msg((cfg.main.enabled and "Включён" or "Выключен") .. ". /aeat - меню, /ago - поесть сейчас")
	while true do
		wait(0)
		imgui.Process = window.v
		freeCursor(window.v)
		watch()
		tick()
		if saveAt and os.clock() >= saveAt then
			saveAt = nil
			inicfg.save(cfg, INI)
		end
	end
end
