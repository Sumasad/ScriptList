script_author("snowman aka 1lyad")
script_name("squad v2")
script_version("2.2")
script_version_number(2)
script_dependencies("SAMP.lua") -- https://blast.hk/threads/14624/
script_url("https://blast.hk/threads/47655/")

local sampev, inicfg = require 'lib.samp.events', require 'inicfg'
local res_x, res_y = getScreenResolution()

local set = inicfg.load(nil, "squad v2")
if set == nil then
    ini = {settings = {x = 5, y = res_y * 0.358333333, font = "Trebuchet MS", text = "{ffcece}MY SQUAD:", text_size = 13, text_style = 13, isactive = true, chatcolor = 13551615, connectcolor = 2680998399, type = 1, autoupdate = 30, chat_text = nil, squadid = -1}}
    inicfg.save(ini, "squad v2")
    set = inicfg.load(nil, "squad v2")
end

local squadmembers = {}
local squadbool = false
local squad_font = renderCreateFont(set.settings.font, set.settings.text_size, set.settings.text_style)
local dialog_text = "{ffcece}/squad.active\t{ffffff}Включить / Выключить скрипт\
{ffcece}/squad.pos\t{ffffff}Переместить список\
{ffcece}/squad.text\t{ffffff}Изменить текст шапки\
{ffcece}/squad.style\t{ffffff}Изменить флаги\
{ffcece}/squad.size\t{ffffff}Изменить размер шрифта\
{ffcece}/squad.font\t{ffffff}Изменить сам шрифт\
{ffcece}/squad.reset\t{ffffff}Вернуть стандартные настройки\
{ffcece}/squad.chat\t{ffffff}Сменить цвет чата /fs\
{ffcece}/squad.notf\t{ffffff}Сменить цвет оповещений о подключении и отключении игроков в сообщество\
{ffcece}/squad.type\t{ffffff}Сменить принцип работы | textdraw или /squad members\
{ffcece}/squad.update\t{ffffff}Обновить список, если принцип по /squad members\
{ffcece}/squad.update_time\t{ffffff}Установить время автообновления списка\
{ffcece}/squad.chat_text\t{ffffff}Изменить текст рации"

-- Меню /squad.help: выбранная строка сразу выполняет свою команду. Порядок такой же, как в dialog_text.
-- Второе значение - подсказка для команд, которым нужно что-то ввести
local menu = {
	id = 27510, input = 27511, confirm = 27512,
	{ "active" },
	{ "pos" },
	{ "text", "Введите новый текст шапки:" },
	{ "style", "Введите флаги шрифта числом (стандартно 13):" },
	{ "size", "Введите размер шрифта числом (стандартно 13):" },
	{ "font", "Введите название шрифта (стандартно Trebuchet MS):" },
	{ "reset" },
	{ "chat", "Введите код цвета чата /fs, например 00CEC7:" },
	{ "notf", "Введите код цвета оповещений, например 9FCCC9:" },
	{ "type" },
	{ "update" },
	{ "update_time", "Введите время автообновления в секундах, от 5 до 300. -1 выключает:" },
	{ "chat_text", "Введите новый текст рации. 0 убирает его:" },
}

register_chat_command = {
	["type"] = function()
		if set.settings.type == 2 then
			AddInfoText("Вы сменили принцип работы скрипта на", "1 (по текстдраву)")
			set.settings.type = 1
		else
			AddInfoText("Вы сменили принцип работы скрипта на", "2 (по /squad members)")
			set.settings.type = 2
			lua_thread.create(function() updateSquadMembers(2) end)
		end
		inicfg.save(set, "squad v2")
	end,
	["update"] = function()
		if set.settings.type ~= 2 then AddInfoText("Сначала смените принцип работы скрипта на 2, введите", "/squad.type")
		else lua_thread.create(function() updateSquadMembers(2) end) end
	end,
	["update_time"] = function(param)
		local num = tonumber(param)
        if num ~= nil then
			if set.settings.type ~= 2 then AddInfoText("Сначала смените принцип работы скрипта на 2, введите", "/squad.type")
			else
				if num == nil or (num ~= -1 and not (num >= 5 and num <= 300)) then
					AddInfoText("Используй", "/squad.update_time {ffffff}[-1 | от 5 до 300]")
					set.settings.autoupdate = num
				elseif num == -1 then
					AddInfoText("Вы успешно выключили автообновление списка squad")
					set.settings.autoupdate = num
				elseif num >= 5 and num <= 300 then
					AddInfoText("Список будет обновляться каждые", num.." sec")
					set.settings.autoupdate = num
				end
				lua_thread.create(function() updateSquadMembers(2) end) 
			end
			inicfg.save(set, "squad v2")
		else AddInfoText("Используй", "/squad.update_time {ffffff}[-1 | от 5 до 300]")
		end
	end,
    ["active"] = function()
		set.settings.isactive = not set.settings.isactive
		if set.settings.isactive then 
			AddInfoText("Скрипт включён")
		else 
			AddInfoText("Скрипт выключён")
			sampTextdrawSetPos(set.settings.squadid, 1, 172)
		end
		inicfg.save(set, "squad v2")
    end,
    ["pos"] = function()
		reserve_x, reserve_y = set.settings.x, set.settings.y
		AddInfoText("Для сохранения положения нажмите", "ЛКМ")
		AddInfoText("Чтобы отменить нажмите", "ПКМ")
        showCursor(true, true)
        pos = true
    end,
    ["text"] = function(param)
        local text = tostring(param)
        if text ~= "" then
            set.settings.text = text
            inicfg.save(set, "squad v2")
			AddInfoText("Текст успешно изменён")
        else
			AddInfoText("Используй", "/squad.text {ffffff}[text]")
        end
    end,
    ["chat_text"] = function(param)
        local text = tostring(param)
        if text ~= "" then
			if tonumber(text) == 0 then
				set.settings.chat_text = nil
				AddInfoText("Текст рации успешно удалён")
				inicfg.save(set, "squad v2")
			else
            set.settings.chat_text = text
            inicfg.save(set, "squad v2")
			AddInfoText("Текст рации успешно изменён")
			end
        else
			AddInfoText("Используй", "/squad.chat_text {ffffff}[0 | text]")
        end
    end,
    ["style"] = function(param)
		local param = tonumber(param)
        if param ~= nil then
            set.settings.text_style = param
			squad_font = renderCreateFont(set.settings.font, set.settings.text_size, set.settings.text_style)
			inicfg.save(set, "squad v2")
			AddInfoText("Стиль текста успешно изменён")
        else
			AddInfoText("Используй", "/squad.style {ffffff}[number]")
        end
    end,
    ["size"] = function(param)
        local param = tonumber(param)
        if param ~= nil then
            set.settings.text_size = param
			squad_font = renderCreateFont(set.settings.font, set.settings.text_size, set.settings.text_style)
            inicfg.save(set, "squad v2")
			AddInfoText("Размер текста успешно изменён")
        else
			AddInfoText("Используй", "/squad.size {ffffff}[number]")
        end
    end,
    ["font"] = function(param)
        local font = tostring(param)
        if font ~= "" then
			AddInfoText("Шрифт успешно изменён")
            set.settings.font = font
			squad_font = renderCreateFont(set.settings.font, set.settings.text_size, set.settings.text_style)
            inicfg.save(set, "squad v2")
        else
			AddInfoText("Используй", "/squad.font {ffffff}[название шрифта]")
        end
    end,
    ["reset"] = function()
		AddInfoText("Все настройки сброшены")
		set.settings.x = 5
		set.settings.y = res_y * 0.358333333
		set.settings.font = "Trebuchet MS"
		set.settings.text = "{ffcece}MY SQUAD:"
		set.settings.text_size = 13
		set.settings.text_style = 13
		set.settings.isactive = true
		set.settings.chatcolor = 13551615
		set.settings.connectcolor = 2680998399
		set.settings.type = 1
		set.settings.autoupdate = -1
		set.settings.chat_text = nil
		squad_font = renderCreateFont(set.settings.font, set.settings.text_size, set.settings.text_style)
		inicfg.save(set, "squad v2")
    end,
    ["chat"] = function(param)
		if param:len() == 6 and not param:match("[%WGHIJKLMNOPQRSTUVWXYZghijklmnopqrstuvwxyz]") then
			AddInfoText("Цвет /fs чата успешно изменён на {"..param.."}"..param.."{FFFFFF}")
			set.settings.chatcolor = tonumber(param.."FF", 16)
			
			inicfg.save(set, "squad v2")
		else
			AddInfoText("Используй", "/squad.chat {ffffff}[код цвета], {ffcece}например {00CEC7}00CEC7")
		end
    end,
    ["notf"] = function(param)
		if param:len() == 6 and not param:match("[%WGHIJKLMNOPQRSTUVWXYZghijklmnopqrstuvwxyz]") then
			AddInfoText("Цвет подключения / отключения в сообщество успешно изменён на {"..param.."}"..param.."{FFFFFF}")
			set.settings.connectcolor = tonumber(param.."FF", 16)
			inicfg.save(set, "squad v2")
		else
			AddInfoText("Используй", "/squad.notf {ffffff}[код цвета], {ffcece}например {9FCCC9}9FCCC9")
		end
    end,
    ["help"] = function(param)
        sampShowDialog(menu.id, "[samp-rp] new squad list by ilyad.", dialog_text, "Выбрать", "Закрыть", 4)
    end
}

function main()
    if not isSampLoaded() or not isSampfuncsLoaded() then return end
    while not isSampAvailable() do wait(100) end
    register_command(register_chat_command)
	AddInfoText("Скрипт успешно запущен. Открыть меню:", "/squad.help")
	AddInfoText("Примечание: если список не работает, переподключитесь в сквад (выйдите и зайдите снова)")
	lua_thread.create(function()
		while true do
		wait(0)
			if sampTextdrawIsExists(set.settings.squadid) then
				if set.settings.isactive and sampIsChatVisible() and not sampIsScoreboardOpen() and not isKeyDown(0x79) and not isKeyDown(0x74) then
					local x, y = listPlace()
					if set.settings.type == 1 then 
						renderFontDrawText(squad_font, set.settings.text, x, y, 0xFFFFFFFF)
						for i, val in ipairs(squadmembers) do
							local playerid, nick = tonumber(squadmembers[i][1]), squadmembers[i][2]
							if playerid ~= nil then
								local hex = ('%x'):format(sampGetPlayerColor(playerid)):sub(3)
								if hex == "ffff" then hex = "ffffff" end
								local text = "{"..hex.."}"..nick.." ("..playerid..")"
								renderFontDrawText(squad_font, text, x, y + (set.settings.text_size + 6) * i, 0xFFFFFFFF)
							end
						end
						renderFontDrawText(squad_font, "online: "..#squadmembers, x, y + (set.settings.text_size + 6) * (#squadmembers + 1), 0xFFFFFFFF)
					else
						renderFontDrawText(squad_font, set.settings.text, x, y, 0xFFFFFFFF)
						for i, val in ipairs(squadmembers) do
							local playerid, nick, sleep, afk = tonumber(squadmembers[i][1]), squadmembers[i][2], tonumber(squadmembers[i][3]), tonumber(squadmembers[i][4])
							if playerid ~= nil then
								local hex = ('%x'):format(sampGetPlayerColor(playerid)):sub(3)
								if hex == "ffff" then hex = "ffffff" end
								local text = "{"..hex.."}"..nick.." ("..playerid..")"
								if sleep > 0 then
									text = text.." s: "..sleep
								end
								if afk > 0 then
									text = text.." afk: "..afk
								end
								renderFontDrawText(squad_font, text, x, y + (set.settings.text_size + 6) * i, 0xFFFFFFFF)
							end
						end
						renderFontDrawText(squad_font, "online: "..#squadmembers, x, y + (set.settings.text_size + 6) * (#squadmembers + 1), 0xFFFFFFFF)
					end
				end
			end
		end
	end)
	while true do
		wait(0)
		local dialog_title = sampGetDialogCaption()
		menu.check()
		findSquad()
		if dialog_title == "Сфотографировать рабочих" or dialog_title == "Сфотографировать гос. служащих" then
			local result, button, list, input = sampHasDialogRespond(0)
			if button == 0 then show_dialog(0) end
		end
		if set.settings.isactive and not isGamePaused() then
			if pos then
				local int_posX, int_posY = getCursorPos()
				set.settings.x, set.settings.y = int_posX, int_posY
				if isKeyDown(0x01) then
					showCursor(false, false)
					AddInfoText("Положение сохранено")
					pos = false
					inicfg.save(set, "squad v2")
				elseif isKeyDown(0x02) then
					showCursor(false, false)
					pos = false
					set.settings.x, set.settings.y = reserve_x, reserve_y
					AddInfoText("Изменение отменено")
				end
			end
			if sampTextdrawIsExists(set.settings.squadid) then
				local posX, posY = sampTextdrawGetPos(set.settings.squadid)
				if posX ~= 9999 and posY ~= 9999 then 
					sampTextdrawSetPos(set.settings.squadid, 9999, 9999)
				end
				if set.settings.type == 1 then
					local text = sampTextdrawGetString(set.settings.squadid)
					updateSquadMembers(1, text)
				end
				if set.settings.type == 2 then
					if #squadmembers == 0 then
						updateSquadMembers(2)
						wait(1000)
					end
					if set.settings.autoupdate ~= -1 then
						if math.floor(os.clock()) % set.settings.autoupdate == 0 then
							updateSquadMembers(2)
							wait(1000)
						end
					end
				end
			end
		end
	end
end

-- Место списка: если сохраненная точка за краем экрана (сменилось разрешение), сдвигает список внутрь. Настройку не меняет
function listPlace()
	local width, height = getScreenResolution()
	local w = renderGetFontDrawTextLength(squad_font, (tostring(set.settings.text):gsub("{%x%x%x%x%x%x}", "")))
	for _, val in ipairs(squadmembers) do
		local text = val[2].." ("..tostring(val[1])..")"
		if (tonumber(val[3]) or 0) > 0 then text = text.." s: "..val[3] end
		if (tonumber(val[4]) or 0) > 0 then text = text.." afk: "..val[4] end
		w = math.max(w, renderGetFontDrawTextLength(squad_font, text))
	end
	local h = (set.settings.text_size + 6) * (#squadmembers + 2)
	return math.max(0, math.min(set.settings.x, width - w - 5)), math.max(0, math.min(set.settings.y, height - h - 5))
end

-- Сервер присылает список один раз, при входе в сквад. Если скрипт загрузили позже, ищем уже показанный
local searchAt = 0
function findSquad()
	if os.clock() < searchAt then return end
	searchAt = os.clock() + 1
	local function isSquad(id) return sampTextdrawIsExists(id) and tostring(sampTextdrawGetString(id)):find("SQUAD", 1, true) end
	if isSquad(set.settings.squadid) then return end
	for id = 0, 2303 do
		if isSquad(id) then
			set.settings.squadid = id
			squadmembers = {}
			inicfg.save(set, "squad v2")
			return
		end
	end
end

function menu.run(command, param)
	-- кнопка мыши, которой выбрали строку, еще может быть зажата: /squad.pos принял бы ее за сохранение
	repeat wait(100) until not isKeyDown(0x01)
	if command == "pos" and not set.settings.isactive then return AddInfoText("Сначала включите скрипт:", "/squad.active") end
	register_chat_command[command](param or "")
end

function menu.check()
	local result, button, list = sampHasDialogRespond(menu.id)
	if result then
		local item = menu[list + 1]
		if button ~= 1 then
			sampShowDialog(1, "[samp-rp] new squad list by 1lyad.", "{FFFFFF}DA POJALUYSTA DRUJIWE!) LIKE EBANI NA POST NA BH\nA TO SKACHAL, A LIKE NE POSTAVIL((( KTO TAK DELAET?", "NU OK)", "", 0)
		elseif item and item[2] then
			menu.command = item[1]
			sampShowDialog(menu.input, "/squad."..item[1], "{FFFFFF}"..item[2], "Готово", "Назад", 1)
		elseif item and item[1] == "reset" then
			sampShowDialog(menu.confirm, "/squad.reset", "{FFFFFF}Вернуть стандартные настройки?", "Да", "Назад", 0)
		elseif item then
			menu.run(item[1])
		end
	end
	local result, button, _, input = sampHasDialogRespond(menu.input)
	if result then
		if button == 1 then menu.run(menu.command, input) else register_chat_command.help() end
	end
	local result, button = sampHasDialogRespond(menu.confirm)
	if result then
		if button == 1 then menu.run("reset") else register_chat_command.help() end
	end
end

function AddInfoText(text, text2)
	if text2 == nil then sampAddChatMessage("[squad v2 by ilyad]{ffffff} "..text..".", 0xffcece)
	else sampAddChatMessage("[squad v2 by ilyad]{ffffff} "..text.." {ffcece}"..text2.."{ffffff}.", 0xffcece)
	end
end

function sampev.onShowTextDraw(id, data)
	if string.find(data.text, "~w~SQUAD") then 
		set.settings.squadid = id
		lua_thread.create(function() updateSquadMembers(set.settings.type, data.text) end)
		inicfg.save(set, "squad v2")
		squadmembers = {}
		return true
	end
end

function updateSquadMembers(num, text)
	if num == 1 then
		local str2 = text
		squadmembers = {}
		while text:match("(%a+_%a+)") do
			local nick = text:match("(%a+_%a+)")
			text = string.gsub(text, nick, "")
			local playerid = sampGetPlayerIdByNickname(nick)
			table.insert(squadmembers, {playerid, nick, 0, 0})
		end
	elseif num == 2 then
		if not squadbool then
			wait(300)
			squadbool = true
			sampSendChat("/squad members")
			wait(1000)
			squadbool = false
		end
	end
end

function sampev.onServerMessage(color, msg)
	if color == 13551615 then 
		if set.settings.chat_text ~= nil then
			msg = msg:match("%[Рация%](.+)")
			msg = set.settings.chat_text..msg
		end
		return { set.settings.chatcolor, msg }
	elseif color == -1613968897 then
		if set.settings.type == 2 then
			squadmembers = {}
		end
		if string.find(msg, "{9FCCC9} ") then
			local hex = string.format("%08X", set.settings.connectcolor)
			hex = hex:sub(1, 6)
			msg = msg:gsub("{9FCCC9} ", "{"..hex.."} ")
		end
		return { set.settings.connectcolor, msg }
	elseif color == 94098346 then
		if msg:find("%[(%d+)%] (%a+_%a+)") then
			local id, nickname, sleep, afk, checkbool = 0, "", 0, 0, false
			if not msg:find("AFK") and not msg:find("SLEEP") then
				id, nickname = msg:match("%[(%d+)%] (%a+_%a+)")
			elseif msg:find("AFK") and not msg:find("SLEEP") then
			    id, nickname, afk = msg:match("%[(%d+)%] (%a+_%a+).+( %d+)")
			elseif not msg:find("AFK") and msg:find("SLEEP") then
			    id, nickname, sleep = msg:match("%[(%d+)%] (%a+_%a+).+( %d+)")
			elseif msg:find("AFK") and msg:find("SLEEP") then
			    id, nickname, sleep, afk = msg:match("%[(%d+)%] (%a+_%a+).+( %d+)|(%d+)")
			end
			for i, val in ipairs(squadmembers) do
				if squadmembers[i][2] == nickname then
					table.remove(squadmembers, i)
					table.insert(squadmembers, i, {id, nickname, sleep, afk})
					checkbool = true
					break
				end
			end
			if not checkbool then 
				table.insert(squadmembers, {id, nickname, sleep, afk})
			end
		end
		if squadbool then return false
		else return true end
	end
end

function sampGetPlayerIdByNickname(nick) -- https://blast.hk/threads/13380/page-2#post-164090
    local _, myid = sampGetPlayerIdByCharHandle(playerPed)
    if tostring(nick) == sampGetPlayerNickname(myid) then return myid end
    for i = 0, 1000 do if sampIsPlayerConnected(i) and sampGetPlayerNickname(i) == tostring(nick) then return i end end
end

function register_command(tbl) -- https://blast.hk/threads/24764/
    for key, val in pairs(tbl) do
        sampRegisterChatCommand("squad."..key, val)
    end
end