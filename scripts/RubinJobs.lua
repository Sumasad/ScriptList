script_name("Rubin Jobs")
script_version("1.3")
script_authors("TWIX EMPIRES", "Serhiy_Rubin")
script_description("Помощники для работ Samp-Rp в одном скрипте. Меню: /jobs")

local COMMAND = "jobs" -- команда, которая открывает меню

------------------------------------------- Установка библиотек --------------------------------------------
-- Недостающие библиотеки и папки для них скачиваются сами, затем скрипт перезапускается. Имеющиеся файлы
-- не трогаем. Любой библиотеки может не быть, поэтому до конца этого блока нельзя подключать ничего, кроме bit.
-- Ссылки ведут на конкретный коммит, sha - git-хеш файла: измененный или битый файл не установится.
do
	local dir = getWorkingDirectory()
	local essentials = "https://raw.githubusercontent.com/ins1x/samp-essentials/3e30e3b3397846a84a534c8b7d692352243167f1/moonloader/lib/"
	-- Копии всех библиотек лежат в папке libs нашего репозитория, essentials - запасной источник
	local mirror = "https://raw.githubusercontent.com/Sumasad/ScriptList/main/libs/"
	local libs = {
		{ name = "moonloader.lua", sha = "25e30b711b1a8023d533e186d9ff27e9ec5220da" },
		{ name = "vkeys.lua", sha = "0ebf1e72aa907a1569784c2657d056b6e8d0984b" },
		{ name = "encoding.lua", sha = "b9de176ac50fe7f9c5d425f190ce1fbb57c6346d" },
		{ name = "iconv.dll", sha = "16623fb13553716dbf20d4f1614c43f97cd8139a" },
		{ name = "bitex.lua", sha = "7c6075d5b828ce98d60c67903e335c68e3fe4dc6" },
		{ name = "vector3d.lua", sha = "872cbc1c524e2f5d58309e6f73ba6b9d2da5f0ca" },
		{ name = "sampfuncs.lua", sha = "1babb9ecf385cbab4058c79336704e2fc8d60db0" },
		{ name = "samp/events.lua", sha = "a3067c8d7cf51772af4ddd96faa7f78b9ec289d9" },
		{ name = "samp/raknet.lua", sha = "cb67cf991b527afd773b501d38db407bf21f3eb1" },
		{ name = "samp/synchronization.lua", sha = "74b80c09d34bea66f2b900d17af88b0821e4d70a" },
		{ name = "samp/events/bitstream_io.lua", sha = "a7d5965cde339eda5ce160d932c0381d24536ad5" },
		{ name = "samp/events/core.lua", sha = "68eebd56657478ab4a1e953f4462189d6a419693" },
		{ name = "samp/events/extra_types.lua", sha = "39d1d89c92727f7e5e88bfbd61a9c69e5b26bf8b" },
		{ name = "samp/events/handlers.lua", sha = "62c60cc3b567d0bf6266075c7dbfa532fc459690" },
		{ name = "samp/events/utils.lua", sha = "58510c7cf0f3740c0afcf1425ff61c57c3c4dde3" },
		{ name = "windows/message.lua", sha = "73b74ef5b7381f56aa2363ffa95848e09fe80d97" },
		{ name = "imgui.lua", sha = "578d5d383c85206641f6c12b6c04131fed57d3df" },
		{ name = "MoonImGui.dll", sha = "340f8c208b70b8a4e42bed002359e3f68849ea12" },
		-- шрифт с иконками
		{ name = "fontawesome-webfont.ttf", sha = "35acda2fa1196aad98c2adf4378a7611dd713aa3", path = "resource\\fonts\\fontawesome-webfont.ttf",
			url = "https://raw.githubusercontent.com/FortAwesome/Font-Awesome/v4.7.0/fonts/fontawesome-webfont.ttf" },
	}
	for _, lib in ipairs(libs) do lib.path = lib.path or "lib\\"..lib.name:gsub("/", "\\") end

	local missing = {}
	for _, lib in ipairs(libs) do
		if not doesFileExist(dir.."\\"..lib.path) then missing[#missing + 1] = lib end
	end

	if #missing > 0 then
		local bit = require 'bit'
		local band, bor, bxor, rol, tobit = bit.band, bit.bor, bit.bxor, bit.rol, bit.tobit

		-- SHA-1 в том виде, в каком его считает git
		local function gitHash(data)
			data = "blob "..#data.."\0"..data
			local bits = #data * 8
			data = data.."\128"..("\0"):rep((55 - #data) % 64).."\0\0\0\0"
				..string.char(math.floor(bits / 2^24) % 256, math.floor(bits / 2^16) % 256, math.floor(bits / 2^8) % 256, bits % 256)
			local h0, h1, h2, h3, h4 = tobit(0x67452301), tobit(0xEFCDAB89), tobit(0x98BADCFE), tobit(0x10325476), tobit(0xC3D2E1F0)
			local w = {}
			for pos = 1, #data, 64 do
				for i = 0, 15 do
					local b1, b2, b3, b4 = data:byte(pos + i * 4, pos + i * 4 + 3)
					w[i] = tobit(b1 * 2^24 + b2 * 2^16 + b3 * 2^8 + b4)
				end
				for i = 16, 79 do w[i] = rol(bxor(w[i - 3], w[i - 8], w[i - 14], w[i - 16]), 1) end
				local a, b, c, d, e = h0, h1, h2, h3, h4
				for i = 0, 79 do
					local f, k
					if i < 20 then f, k = bxor(d, band(b, bxor(c, d))), 0x5A827999
					elseif i < 40 then f, k = bxor(b, c, d), 0x6ED9EBA1
					elseif i < 60 then f, k = bor(band(b, c), band(d, bor(b, c))), 0x8F1BBCDC
					else f, k = bxor(b, c, d), 0xCA62C1D6 end
					a, b, c, d, e = tobit(rol(a, 5) + f + e + k + w[i]), a, rol(b, 30), c, d
				end
				h0, h1, h2, h3, h4 = tobit(h0 + a), tobit(h1 + b), tobit(h2 + c), tobit(h3 + d), tobit(h4 + e)
			end
			return bit.tohex(h0)..bit.tohex(h1)..bit.tohex(h2)..bit.tohex(h3)..bit.tohex(h4)
		end

		-- Русские буквы из UTF-8 в CP1251 без библиотеки encoding
		local function ansi(text)
			return (text:gsub("[\208\209][\128-\191]", function(c)
				local code = (c:byte(1) - 192) * 64 + c:byte(2) - 128
				if code == 0x401 then return "\168" elseif code == 0x451 then return "\184" end
				return string.char(code - 0x410 + 192)
			end))
		end
		local function log(text) print(ansi(text)) end
		local function say(text)
			log(text)
			if isSampLoaded() and isSampfuncsLoaded() and isSampAvailable() then
				sampAddChatMessage(ansi("[Rubin Jobs] {FFFFFF}"..text), 0x6AB1FF)
			end
		end

		-- Возвращает текст ошибки или nil, если файл установлен
		local function install(lib, url)
			local path = dir.."\\"..lib.path
			local temp = path..".rj.tmp"
			os.remove(temp)
			local finished = false
			downloadUrlToFile(url, temp, function(id, status)
				if status == 58 then finished = true end -- STATUSEX_ENDDOWNLOAD
			end)
			local deadline = os.clock() + 120
			while not finished and os.clock() < deadline do wait(100) end
			if not finished then return "сервер не отвечает" end
			local f = io.open(temp, "rb")
			if not f then return "файл не скачался" end
			local data = f:read("*a")
			f:close()
			if gitHash(data) ~= lib.sha then
				os.remove(temp)
				return "файл поврежден или изменен"
			end
			if not os.rename(temp, path) and not doesFileExist(path) then -- файл мог поставить другой скрипт
				os.remove(temp)
				return "нет доступа к папке"
			end
		end

		function main()
			say("Не хватает библиотек: "..#missing..". Загрузка...")
			for _, name in ipairs({ "lib", "lib\\windows", "lib\\samp", "lib\\samp\\events", "resource", "resource\\fonts" }) do
				if not doesDirectoryExist(dir.."\\"..name) then createDirectory(dir.."\\"..name) end
			end
			local failed = {}
			for _, lib in ipairs(missing) do
				local problem
				for try = 1, 4 do
					-- нечетные попытки - наш репозиторий, четные - запасной источник
					problem = install(lib, try % 2 == 1 and mirror..lib.name or lib.url or essentials..lib.name)
					if not problem then break end
					wait(1000)
				end
				log(lib.path..": "..(problem or "установлен"))
				if problem then failed[#failed + 1] = lib.path.." ("..problem..")" end
			end
			-- антивирус может удалить файл сразу после установки
			wait(2000)
			if #failed == 0 then
				for _, lib in ipairs(missing) do
					if not doesFileExist(dir.."\\"..lib.path) then failed[#failed + 1] = lib.path.." (удален, проверьте антивирус)" end
				end
			end
			if #failed == 0 then
				say("Библиотеки установлены, перезапуск скрипта.")
				thisScript():reload()
				wait(-1)
			end
			while not isSampLoaded() or not isSampfuncsLoaded() or not isSampAvailable() do wait(500) end
			say("Не удалось установить библиотеки:")
			for _, text in ipairs(failed) do say(text) end
			say("Проверьте интернет и антивирус, затем перезапустите скрипт (Ctrl+R).")
		end

		return -- без библиотек остальной код не запускаем
	end
end

-------------------------------------- Скрипты Serhiy_Rubin (Rubin Mods) ------------------------------------
-- Код автора, из него убрано только автообновление: оно записало бы один скрипт поверх всего файла.
-- Каждая функция - отдельный скрипт, запускает их runner. Стоят в начале файла, чтобы не видеть наших переменных.

local modules = {}

---- ELC-Helper
function modules.elc()
sampev = require 'lib.samp.events'
local clicker, clickTo = false, ''
local textFind = {
	['~g~PRESS ~b~~<~'] = { int = -128, state = 0 },
	['~g~PRESS ~b~~>~'] = { int = 128, state = 0 },
	['~g~PRESS ~b~~d~'] = { int = 128, state = 1 },
	['~g~PRESS ~b~~u~'] = { int = -128, state = 1 },
}

-- All coords
local elc = {
	['0'] = { x = -1104.331909, y = -567.341492, z = 32.007801 },
	['1'] = { x = -1077.794800, y = -491.753601, z = 33.599998 },
	['2'] = { x = -1014.914978, y = -426.580994, z = 35.903599 },
	['3'] = { x = -935.354675, y = -439.494293, z = 31.882401 },
	['4'] = { x = -859.774109, y = -445.960907, z = 22.442499 },
	['5'] = { x = -758.562988, y = -428.085907, z = 16.898199 },
	['6'] = { x = -653.296082, y = -388.661713, z = 21.879999 },
	['7'] = { x = -549.377380, y = -380.896515, z = 20.814400 },
	['8'] = { x = -485.881714, y = -388.453400, z = 15.727700 },
	['9'] = { x = -428.684296, y = -426.659088, z = 16.976000 },
	['10'] = { x = -387.264893, y = -495.948486, z = 18.944599 },
	['11'] = { x = -398.373505, y = -582.661011, z = 13.323400 },
	['12'] = { x = -389.853302, y = -654.319824, z = 18.979099 },
	['13'] = { x = -344.914490, y = -741.440491, z = 29.074100 },
	['14'] = { x = -320.770691, y = -844.482422, z = 46.822102 },
	['15'] = { x = -262.015289, y = -902.897827, z = 44.432301 },
	['16'] = { x = -174.610703, y = -967.806030, z = 26.328800 },
	['17'] = { x = -63.377800, y = -1042.779053, z = 21.430401 },
	['18'] = { x = -51.720798, y = -1163.174316, z = 2.320600 },
	['19'] = { x = -113.767998, y = -1235.249756, z = 2.845500 },
	['20'] = { x = -169.756302, y = -1359.168701, z = 3.440400 },
	['21'] = { x = -193.762497, y = -1464.588867, z = 8.275500 },
	['22'] = { x = -288.023895, y = -1570.307495, z = 7.806900 },
	['23'] = { x = -339.940704, y = -1655.700562, z = 24.048599 },
	['24'] = { x = -389.260986, y = -1752.241577, z = 7.697800 },
	['25'] = { x = -419.796509, y = -1838.661499, z = 4.080700 },
	['26'] = { x = -358.228790, y = -1951.040161, z = 23.837999 },
	['27'] = { x = -344.295990, y = -2064.343262, z = 28.396000 },
	['28'] = { x = -316.336914, y = -2171.259766, z = 30.801201 },
	['29'] = { x = -270.967987, y = -2267.407227, z = 29.564199 },
	['30'] = { x = -217.863098, y = -2339.325684, z = 29.681101 },
	['31'] = { x = -136.158707, y = -2401.682373, z = 32.559399 },
	['32'] = { x = -58.888901, y = -2473.226074, z = 35.679100 },
	['33'] = { x = -3.143900, y = -2559.429443, z = 38.541100 },
	['34'] = { x = -6.957400, y = -2651.159180, z = 41.038898 },
	['35'] = { x = -12.995700, y = -2738.689941, z = 41.000702 },
	['36'] = { x = -23.667700, y = -2829.716309, z = 40.370701 },
	['37'] = { x = -126.678802, y = -2857.243408, z = 39.614899 },
	['38'] = { x = -267.705505, y = -2841.586426, z = 40.976002 },
	['39'] = { x = -445.303986, y = -2829.941162, z = 45.715000 },
	['40'] = { x = -543.530884, y = -2805.615967, z = 48.332600 },
	['41'] = { x = -711.281311, y = -2805.405762, z = 52.295601 },
	['42'] = { x = -849.160400, y = -2861.775146, z = 59.313400 },
	['43'] = { x = -931.370483, y = -2858.956299, z = 67.531303 },
	['44'] = { x = -1763.198364, y = 2014.453491, z = 13.556700 },
	['45'] = { x = -1698.598633, y = 1943.565552, z = 22.545200 },
	['46'] = { x = -1575.728882, y = 1878.375244, z = 28.165001 },
	['47'] = { x = -1440.701294, y = 1870.320923, z = 34.562599 },
	['48'] = { x = -1322.254150, y = 1843.133423, z = 37.222900 },
	['49'] = { x = -1187.746582, y = 1782.895996, z = 41.117401 },
	['50'] = { x = -1038.812012, y = 1809.137695, z = 77.366898 },
	['51'] = { x = -957.644226, y = 1889.460938, z = 121.607803 },
	['52'] = { x = -581.472595, y = 1918.467529, z = 88.697197 },
	['53'] = { x = -521.539673, y = 1931.194336, z = 87.137703 },
	['54'] = { x = -444.481598, y = 1920.897095, z = 71.329102 },
	['55'] = { x = -399.571198, y = 1846.085205, z = 53.370602 },
	['56'] = { x = -364.793091, y = 1754.438843, z = 42.717400 },
	['57'] = { x = -305.384094, y = 1674.501953, z = 28.072599 },
	['58'] = { x = -232.631607, y = 1634.096191, z = 26.055901 },
	['59'] = { x = -149.847198, y = 1596.154907, z = 17.450899 },
	['60'] = { x = -90.625397, y = 1536.142090, z = 16.790400 },
	['61'] = { x = -60.822300, y = 1439.812744, z = 10.314700 },
	['62'] = { x = 23.446301, y = 1410.260376, z = 11.047700 },
	['63'] = { x = 86.292198, y = 1310.421509, z = 19.193899 },
	['64'] = { x = 166.207108, y = 1282.666260, z = 20.749701 },
	['65'] = { x = 258.909485, y = 1246.690552, z = 15.847900 },
	['66'] = { x = 357.425293, y = 1231.764404, z = 9.767100 },
	['67'] = { x = 441.994110, y = 1192.831177, z = 8.936100 },
	['68'] = { x = 539.765076, y = 1228.740356, z = 11.718800 },
	['69'] = { x = 629.228271, y = 1279.594849, z = 11.711300 },
	['70'] = { x = 702.744507, y = 1335.106812, z = 11.155000 },
	['71'] = { x = 750.903381, y = 1424.915161, z = 19.854000 },
	['72'] = { x = 760.752380, y = 1527.967773, z = 10.595100 },
	['73'] = { x = 720.342102, y = 1616.343994, z = 4.554700 },
	['74'] = { x = 761.481812, y = 1710.047119, z = 5.281300 },
	['75'] = { x = 719.631409, y = 1794.416748, z = 5.469200 },
	['76'] = { x = 753.783386, y = 1884.292480, z = 5.400000 },
	['77'] = { x = 752.830688, y = 1997.735718, z = 5.576700 },
	['78'] = { x = 2633.082764, y = -2136.504395, z = 13.546900 },
	['79'] = { x = 2758.852539, y = -2124.570313, z = 11.452900 },
	['80'] = { x = 2536.020020, y = -2132.716064, z = 13.546900 },
	['81'] = { x = 2533.886719, y = -2073.559570, z = 13.546900 },
	['82'] = { x = 2557.985107, y = -2194.915283, z = 13.544100 },
	['83'] = { x = 2632.775635, y = -2073.442139, z = 13.546900 },
	['84'] = { x = 2632.882568, y = -2033.400269, z = 13.506700 },
	['85'] = { x = 2632.691650, y = -1954.779419, z = 13.546900 }
}
local messages = {
	[1] = 'Вас ударило током. Повторите снова',
	[2] = 'Ограбление закончено! Перетащите груз в фургон',
	[3] = 'Опора нуждается',
	[4] = 'Капитальный ремонт успешно завершён!',
	[5] = 'Работа провалена! {FFFF00}Виновник:'
}
local markers, checkGPS, keyDist = false, false, '-1'

--------------------------------------------------------------------------

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(0) end
	while true do
		wait(0)
		-- Markers
		for id, coord in pairs(elc) do
			if markers then
				nid = tonumber(id:match('(%d+)'))
				local dist = math.floor(getDistanceBetweenCoords3d(coord.x, coord.y, coord.z, getCharCoordinates(playerPed)))
				color = ( coord.color == nil and 0xFFFFFFFF or coord.color)
				if isPauseMenuActive() then
					if elc[id].handle == nil then
						elc[id].handle = addBlipForCoord(coord.x, coord.y, coord.z)
						changeBlipScale(elc[id].handle, 1)
						changeBlipColour(elc[id].handle, color)
					end
				else
					if dist < 300 then
						if elc[id].handle == nil then
							elc[id].handle = addBlipForCoord(coord.x, coord.y, coord.z)
							changeBlipScale(elc[id].handle, 1)
						end
						changeBlipColour(elc[id].handle, color)
						if dist < 20 then
							keyDist = id
						end
					else
						if elc[id].handle ~= nil then
							removeBlip(elc[id].handle)
							elc[id].handle = nil
						end
					end
				end
			else
				if elc[id].handle ~= nil then
					removeBlip(elc[id].handle)
					elc[id].handle = nil
				end
			end
		end
		if clicker and clickTo ~= '' then
			setGameKeyState(textFind[clickTo].state, textFind[clickTo].int)
			wait(100)
		end
	end
end

function onExitScript()
	if markers then
		markers = false
		for id, coord in pairs(elc) do
			if elc[id].handle ~= nil then
				removeBlip(elc[id].handle)
				elc[id].handle = nil
			end
		end
	end
end

function sampev.onSendCommand(cmd)
	local command, params = string.match(cmd, "^%/([^ ]*)(.*)")
	if command:lower() == "elc" then
		if params:lower() == " map" then
			markers = not markers
			if markers then
				checkGPS = true
				sampSendChat('/elcrob')
			end
			printStringNow(markers and '~G~ELC MAP - ON' or '~G~ELC MAP - OFF',  1000)
			return false
		end
		if params:lower() == ' clicker' then
			clicker = not clicker
			printStringNow(clicker and '~G~ELC Clicker - ON' or '~G~ELC Clicker - OFF',  1000)
			return false
		end
	end
end

function sampev.onDisplayGameText(style, time, text)
  	if clicker then
	  for k,v in pairs(textFind) do
	  	if k == text then 
	  		clickTo = text
	  	end
	  end
	  if text == '~g~Good!' or text == '~r~Miss!' then
	  	clickTo = ''
	  end
	end
end

function sampev.onServerMessage(color, message)
	if clicker then
		for i = 1, #messages do
			if message:find(messages[i]) then
				if keyDist ~= nil and elc[tostring(keyDist)] ~= nil then
					if elc[tostring(keyDist)].handle ~= nil then
						changeBlipColour(elc[tostring(keyDist)].handle, 4281940396)	
					end	
					elc[tostring(keyDist)].color = 4281940396 
				end
				clickTo = ''
			end
		end
	end
end


function sampev.onShowDialog(id, style, title, button1, button2, text)
	if checkGPS and title == 'GPS грабителей ЛЭП' then
		lua_thread.create(elc_text_read, text, id)
		return false
	end
end

function elc_text_read(text, dialogID)
	local list = 0
	if not text:find('Пред') then el = {} end
	for string in string.gmatch(text, '[^\n]+') do
		if string:find('%[%d+%] ЛЭП #(%d+)') then
			local key = string:match('%[%d+%] ЛЭП #(%d+)')
			el[tostring(key)] = true
		elseif string:find('След') then
			sampSendDialogResponse(dialogID, 1, list, string)
		end
		list = list + 1
	end
	if not text:find('След') then
		for k,v in pairs(elc) do
			elc[k].color = ( el[k] == nil and 4281940396 or 161743018 )
		end
		checkGPS = false
	end
end

utf8({ "sampSendDialogResponse" }, "Utf8ToAnsi")
utf8({ "sampev", "onServerMessage" }, "AnsiToUtf8", "Utf8ToAnsi")
utf8({ "sampev", "onShowDialog" }, "AnsiToUtf8", "Utf8ToAnsi")
end

---- ProdHUD, версия 23.11.2024
function modules.prod()
samp = require 'samp.events'
local inicfg = require 'inicfg'
dlstatus = require("moonloader").download_status

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	iniLoad()
	font = renderCreateFont(ini.settings.font_name, ini.settings.font_size, ini.settings.font_flag)
    loadEvents()
	while true do
		wait(0)
		doRenderMenu()
		doBuyMode()
		doSendDialog()
		doCheckMonMode()
	end
end

function loadEvents()
	function samp.onServerMessage(color, message)
		if message:find("Вы должны находиться на складе, с выбранным вами типом бизнеса") or
		message:find("Неверно указано количество") or
		message:find("В фургоне нет места") or
		message:find("У вас нет продуктов") or
		message:find("Нужно находиться рядом с бизнесом, которому хотите продать") or
		message:find("У вас недостаточно денег") or
		(isCar() and message:find("Вы заработали %d+ вирт, из которых %d+ вирт будет добавлено к вашей зарплате")) then
			if buyMode ~= nil then scip = true end
			buyMode = nil
			if checkMon ~= nil then
				return false
			end
		end
		if string.find(message, " Еда: (%d+) / (%d+)") then
			prod.food, prod_count = string.match(message, " Еда: (%d+) / (%d+)")
			if prod_count == prod.food and buyMode then scip = true end
			if prod.food == "0" and buyMode then scip = true end
			buyMode = nil
		end
		if string.find(message, " Бензин: (%d+) / (%d+)") then
			prod.benz, prod_count = string.match(message, " Бензин: (%d+) / (%d+)")
			if prod_count == prod.benz and buyMode then scip = true end
			if prod.benz == "0" and buyMode then scip = true end
			buyMode = nil
		end
		if string.find(message, " Товары: (%d+) / (%d+)") then
			prod.products, prod_count = string.match(message, " Товары: (%d+) / (%d+)")
			if prod_count == prod.products and buyMode then scip = true end
			if prod.products == "0" and buyMode then scip = true end
			buyMode = nil
		end
		if string.find(message, " Алкоголь: (%d+) / (%d+)") then
			prod.alcohol, prod_count = string.match(message, " Алкоголь: (%d+) / (%d+)")
			if prod_count == prod.alcohol and buyMode then scip = true end
			if prod.alcohol == "0" and buyMode then scip = true end
			buyMode = nil
		end
	end

	function samp.onShowDialog(DdialogId, Dstyle, Dtitle, Dbutton1, Dbutton2, Dtext)
		dialogActiveTime = os.clock() * 1000
		if buyMode ~= nil or (buyMode == nil and scip ~= nil) then
			if Dtitle:find("Развозчик продуктов") then
				if scip == nil then
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = (sell and 1 or 0), input = "" }
				end
				return false
			end
			if Dtext:find("Бары и клубы") and Dtext:find("Заправки") then
				if scip == nil then
					local list = { alcohol = 0, benz = 1, products = 3, food = 2 }
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = list[buyMode], input = "" }
					exit_time = os.clock() * 1000
				end
				return false
			end
			if Dtitle:find("Ввод параметра") and Dtext:find("Введите количество продуктов от %d+ до (%d+)") then
				if scip == nil then
					local count = tonumber(Dtext:match("Введите количество продуктов от %d+ до (%d+)")) - prod[buyMode]
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = 0, input = tostring(count) }
				end
				return false
			end
			if Dtitle:find("Сообщение") and Dtext:find("Стоимость")and Dtext:find("Количество") then
				if scip == nil then
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = 0, input = "" }
				end
				return false
			end
		elseif exit_time ~= nil then
			if (Dtext:find("Бары и клубы") and Dtext:find("Заправки")) or Dtitle:find("Развозчик продуктов") then
				if os.clock() * 1000 - exit_time < 1000 then
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 0, listitem = 0, input = "" }
				end
			end
		end
		if DdialogId == 22 and Dstyle == 0 and Dtitle == "Сообщение" and string.find(Dtext, "Бизнес") and string.find(Dtext, "Сколько может купить") then
			if string.find(Dtext, "Cluc") or string.find(Dtext, "Pizza") or string.find(Dtext, "Cluck") or string.find(Dtext, "Burger") then
				monArray["food"] = Dtext
			elseif string.find(Dtext, "24%-7") then
				monArray["products"] = Dtext
			elseif string.find(Dtext, "gas") or string.find(Dtext, "Gas") or string.find(Dtext, "Gsa") then
				monArray["benz"] = Dtext
			else
				monArray["alcohol"] = Dtext
			end
			if checkMon ~= nil then
				send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 0, listitem = 0, input = "" }
				return false
			end
		end
		if checkMon ~= nil then
			if Dtitle:find("Развозчик продуктов") then
				if scip == nil then
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = 2, input = "" }
				end
				return false
			end
			if Dtitle:find("Мониторинг") then
				if checkMon == "" then
					checkMon = nil
					return false
				end
				if scip == nil then
					local arr_sled = { alcohol = "benz", benz = "food", food = "products", products = "" }
					local arr_button = { alcohol = 0, benz = 1, food = 2, products = 3 }
					send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = arr_button[checkMon], input = "" }
					checkMon = arr_sled[checkMon]
				end
				return false
			end
		end
		if Dtitle:find("GPS") and bizname ~= nil then
			local arr_sled = { alcohol = 2, benz = 8, food = 10, products = 9 }
			send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = arr_sled[monMode], input = "" }
			return false
		end
		if (bizname ~= nil or ( bizname == nil and scip ~= nil)) and (Dtitle:find("Бензозаправки") or Dtitle:find("Магазины") or Dtitle:find("Бары") or Dtitle:find("Закусочные") ) then
			if scip ~= nil then
				scip = nil
				return false
			end
			local arr = split(Dtext, "\n")
			local result = -1
			for i = 1, #arr do
				local str = arr[i]:gsub("%-", " ")
				local findText = bizname:gsub("%-", " ")

				if monMode == "benz" and not findText:find("Emerald") and not findText:find("Tierra") then
					bizname = string.gsub(bizname, " ", "")
				end

				if str:gsub("%-", " "):find(findText) then
					result = i - 1
					break
				end
			end
			if result ~= -1 then
				scip = true
				send_dialog = { time = os.clock() * 1000, id = DdialogId, button = 1, listitem = result, input = "" }
			else
				sampAddChatMessage(bizname, -1)
			end
			bizname = nil
			return false
		end

		scip = nil
	end

	utf8({ "samp", "onShowDialog" }, "AnsiToUtf8", "Utf8ToAnsi")
	utf8({ "samp", "onServerMessage" }, "AnsiToUtf8", "Utf8ToAnsi")
end

function isCar()
	if isCharInModel(PLAYER_PED, 455) or isCharInModel(PLAYER_PED, 459) or isCharInModel(PLAYER_PED, 552) or isCharInModel(PLAYER_PED, 414) or isCharInModel(PLAYER_PED, 456) then
		return true
	end
end

-->> RENDER MENU
function doRenderMenu()
	if not isCar() or sampIsDialogActive() or sampIsChatInputActive() or not isKeyDown(2) then
		if control then
			sampSetCursorMode(0)
		end
		panel:hide()
		control = false
		return
	end
	if not control then
		control = true
		panel:center()
	end
	sampSetCursorMode(3)
	local kinds = { { "alcohol", "GLASS", "Бар" }, { "benz", "TINT", "Заправка" }, { "products", "BASKET", "Магазин" }, { "food", "CUTLERY", "Закусочная" } }
	panel:open()
	panel:box("DOWNLOAD", "Купить")
	for _, kind in ipairs(kinds) do
		if panel:row("buy_"..kind[1], kind[2], kind[3]) then sell, buyMode = false, kind[1] end
	end
	panel:section("UPLOAD", "Продать")
	for _, kind in ipairs(kinds) do
		if panel:row("sell_"..kind[1], kind[2], kind[3]) then sell, buyMode = true, kind[1] end
	end
	panel:home()

	panel:box("MONEY", "Цены бизнесов")
	if panel:row("refresh", "REFRESH", checkMon and "Обновляем..." or "Обновить цены") then checkMon = "alcohol" end
	local tabs = {}
	for i, kind in ipairs(kinds) do tabs[i] = { kind[1], kind[3] } end
	monMode = panel:tabs(tabs, monMode) or monMode
	-- колесико тоже переключает вкладки
	local delta = getMousewheelDelta()
	if delta ~= 0 then
		for i, kind in ipairs(kinds) do
			if kind[1] == monMode then
				monMode = kinds[(i - 1 + (delta < 0 and 1 or -1)) % #kinds + 1][1]
				break
			end
		end
	end
	local arr = split(monArray[monMode], "\n")
	for i = 1, #arr do
		local string = arr[i]
		if string:find("{FFFFFF}(.+)  {6AB1FF}%d+  {00A86B}%d+") then
			if panel:row("biz"..i, "MARKER", string) then
				bizname = string:match("{FFFFFF}(.+)  {6AB1FF}%d+  {00A86B}%d+")
				local replace = {
					[" Cluck"] = "",
					[" Pizza"] = "",
					[" Burger"] = "",
					[" 24%-7"] = "",
					[" Gas"] = "",
					[" Gsa"] = "",
					["Four dragon"] = "Склад бара 4Драконов",
					["Caligula"] = "Склад бара Калигулы",
					[" Bar"] = "",
					[" bar"] = "",
					["Quebrados"] = "Guebrabos"
				}
				for k,v in pairs(replace) do
					bizname = string.gsub(bizname, k, v)
				end
				sampSendChat("/gps")
			end
		elseif string:find("%S") then
			panel:note(string == "Пусто" and "Цен пока нет, нажмите «Обновить цены»" or string, "INFO")
		end
	end
end

-->> BuyMode
function doBuyMode()
	if buyMode == nil or prod[buyMode] == nil then return end
	if dialogActiveTime == nil then dialogActiveTime = 0 end
	if sampIsDialogActive() then dialogActiveTime = os.clock() * 1000 return end

	if os.clock() * 1000 - dialogActiveTime > 500 then
		dialogActiveTime = os.clock() * 1000
		sampSendChat("/prodmenu")
	end
end

-->> CHECK MODE
function doCheckMonMode()
	if checkMon == nil then return end
	if dialogActiveTime == nil then dialogActiveTime = 0 end
	if sampIsDialogActive() then dialogActiveTime = os.clock() * 1000 return end

	if os.clock() * 1000 - dialogActiveTime > 500 then
		dialogActiveTime = os.clock() * 1000
		sampSendChat("/prodmenu")
	end
end

-->> SEND DIALOG
function doSendDialog()
	if send_dialog == nil then return end
	if os.clock() * 1000 - send_dialog.time < 300 then return end
	sampSendDialogResponse(send_dialog.id,send_dialog.button,send_dialog.listitem,send_dialog.input)
	send_dialog = nil
end

-->> INIFILES
function iniLoad()
    ini = inicfg.load({
    	settings = {
    		font_name = "SegoeUI",
			font_size = 10,
			font_flag = 13,
			color1 = "2f72f7",
			color2 = "ffffff"
    	}
    }, "ProdHUD.ini")
    inicfg.save(ini, "ProdHUD.ini")

	prod = { alcohol = 0, benz = 0, products = 0, food = 0 }
	monMode = "alcohol"
	monArray = { alcohol = "Пусто", benz = "Пусто", products = "Пусто", food = "Пусто" }
end

-->> New Func
function split(str, delim, plain)
    local tokens, pos, plain = {}, 1, not (plain == false) --[[ delimiter is plain text by default ]]
    repeat
        local npos, epos = string.find(str, delim, pos, plain)
        table.insert(tokens, string.sub(str, pos, npos and npos - 1))
        pos = epos and epos + 1
    until not pos
    return tokens
end

function start_dialog(_menu, put) -- module by trefa & modify (put & list in [])
    function _dialog(_menu, id, outs, put)
        sampShowDialog(id, _menu.settings.title, tbl_split(_menu.settings.style, _menu, _menu.settings.forward ,_menu.settings.backwards ,_menu.settings.score), _menu.settings.btn1, (_menu.settings.btn2 ~= nil and _menu.settings.btn2 or _), _menu.settings.style)
        repeat
            wait(0)
            if put ~= nil and sampIsDialogActive() then
                sampSetCurrentDialogEditboxText(put)
                put = nil
            end
            local result, button, list, input = sampHasDialogRespond(id)
            if result then
                local out, outs = _menu[((_menu.settings.style == 0 or _menu.settings.style == 1 or _menu.settings.style == 3) and 1 or ((list + 1) > #_menu[1] and 2 or 1))][((_menu.settings.style == 0 or _menu.settings.style == 1 or _menu.settings.style == 3) and 1 or ((list + 1) > #_menu[1] and (list - #_menu[1]) + 1  or list + 1))].click(button, list, input, outs)
                if type(out) == "table" then
                    return _dialog(out, id - 1, outs, put)
                elseif type(out) == "boolean" then
                    if not out then
                        return out
                    end
                        return _dialog(_menu, id, outs, put)
                end
            end
        until result or menu.show[1]
    end

    function tbl_split(style, tbl, forward ,backwards ,score)
        if style == 2 or style == 4 or style == 5 then
            text = (style == 5 and tbl[1].text.."\n" or "")
            for i, val in ipairs(tbl[1]) do
                text = text..""..forward..""..(score and "["..(i-1).."] " or "")..""..val.title..""..backwards
            end
            if tbl[2] ~= nil then
                for _, val in ipairs(tbl[2]) do
                    text = text..""..forward..""..val.title..""..backwards
                end
            end
            return text
        end
        return tbl[1].text
    end

    return _dialog(_menu, 1337, outs, put)
end

function addChatMessage(text)
    local tag = string.format("{667dff}[%s]{FFFFFF} ", thisScript().name)
    sampAddChatMessage(tag..text, 0xFFFFFFFF)
end

utf8({ "sampShowDialog" }, "Utf8ToAnsi")
utf8({ "sampSendChat" }, "Utf8ToAnsi")
utf8({ "sampAddChatMessage" }, "Utf8ToAnsi")
utf8({ "print" }, "Utf8ToAnsi")
utf8({ "sampHasDialogRespond" }, nil, "AnsiToUtf8")
utf8({ "renderFontDrawText" }, "Utf8ToAnsi")
utf8({ "renderGetFontDrawTextLength" }, "Utf8ToAnsi")
end

---- corn-hud, версия 28.06.2026
function modules.corn()
require 'lib.sampfuncs'
require 'lib.moonloader'
dlstatus = require("moonloader").download_status
vkeys = require "lib.vkeys"
sampev, inicfg = require 'lib.samp.events', require 'inicfg'
render, antiflood = false, 0
zerno, urojai, narko, priceZerno, priceUrojai, priceNarko, finfoCheck = 0, 0, 0, 0, 0, 0, 0
coord = {
	['Farm 0'] = {x = -379.220367, y = -1425.855591, z = 25.862316 },
	['Farm 1'] = {x = -116.514381, y = 2.906076, z = 3.227722 },
	['Farm 2'] = {x = -1055.663330, y = -1203.198486, z = 129.136978 },
	['Farm 3'] = {x = -0.693013, y = 74.493423, z = 3.231136 },
	['Farm 4'] = {x = 1912.754150, y = 176.559540, z = 37.375542 },
	['Narko'] = {x = 2182.483887, y = -1657.505615, z = 15.201279 },
	['Zerno'] = {x = 2206.272949, y = -2245.668457, z = 13.661810 },
	['Urojai'] = {x = 972.86, y = 2105.53, z = 10.94 }
}

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(0) end
    repeat wait(0) until sampGetCurrentServerName() ~= "SA-MP"
    repeat wait(0) until sampGetCurrentServerName():find("Samp%-Rp.Ru") or sampGetCurrentServerName():find("SRP")
    server = sampGetCurrentServerName():gsub("|", "")
    server =
        (server:find("02") and "Two" or
        (server:find("Revo") and "Revolution" or
            (server:find("Legacy") and "Legacy" or (server:find("Classic") and "Classic" or
        (server:find("Zero Two") and "Two" or
        (server:find("TEST") and "TEST" or
        (server:find("Renaissance") and "Renaissance" or 
        (server:find("Home") and "Home" or "" ))))))))
    if server == "" then
        thisScript():unload()
    end
	iniName = string.format("corn-%s", server)
	local x1, y1 = convertGameScreenCoordsToWindowScreenCoords(14.992679595947, 274.75)
	ini = inicfg.load({
		['Farm 0'] = {
			corn = 0,
			cornPrice = 0,
			product = 0,
			productPrice = 0,
			bank = 0
		},
		['Farm 1'] = {
			corn = 0,
			cornPrice = 0,
			product = 0,
			productPrice = 0,
			bank = 0
		},
		['Farm 2'] = {
			corn = 0,
			cornPrice = 0,
			product = 0,
			productPrice = 0,
			bank = 0
		},
		['Farm 3'] = {
			corn = 0,
			cornPrice = 0,
			product = 0,
			productPrice = 0,
			bank = 0
		},
		['Farm 4'] = {
			corn = 0,
			cornPrice = 0,
			product = 0,
			productPrice = 0,
			bank = 0
		},
		price = {
			zerno = 0,
			urojai = 0,
			narko = 0
		},
		Render = {
			FontName='Segoe UI',
			FontSize=10,
			FontFlag=15,
			Color1='2f72f7',
			Color2='FFFFFF'
		},
		Settings = {
			Key1='VK_RBUTTON',
			Key2='VK_MENU',
			X=x1,
			Y=y1,
			Auto=0,
			AutoLoad=0,
			AutoYes=1
		},
	}, iniName)
	home = { X = x1, Y = y1 }
	inicfg.save(ini, iniName)
	sampfuncsLog(' {FFFFFF}corn-hud loaded. CMD: /corn | /corn hud. | Key combo: '..ini.Settings.Key1:gsub("VK_", '')..' + '..ini.Settings.Key2:gsub("VK_", ''))
	font = renderCreateFont(ini.Render.FontName, ini.Render.FontSize, ini.Render.FontFlag)
	lua_thread.create(menu.loop)
	while true do
		wait(0)
		points = ''
		for k,v in pairs(coord) do
			local dist = math.floor(getDistanceBetweenCoords3d(v.x, v.y, v.z, getCharCoordinates(playerPed)))
			if dist <= 30 then
				points = k
			end
		end
		if os.clock() - (lookedAt or -1) > 1 then
			lookedAt = os.clock()
			look()
		end
		points = nearSign() or points
		if finfoCheck == 2 and os.clock() - (finfoAt or 0) > 4 then finfoCheck = 0 end -- ферма не ответила
		-- подсказка есть, а место незнакомое: скорее всего, это еще один склад
		if points == "" and hint.active() then points = "Urojai" end
		if points == "" then gavePos = nil end
		if trade then
			local passed = os.clock() - trade.at
			-- об остальных сделках сервер может ничего не написать: отказа нет, значит, прошла
			if not trade.done and trade.action ~= "2" and passed > 2 then settle(trade.amount) end
			-- урожай носят грузчики, и сервер отвечает, только когда они закончат
			if passed > (trade.action == "2" and not trade.done and 900 or 6) then trade = nil end
		end
		-- приехали на ферму: сами узнаем, сколько там урожая, окно /finfo при этом не появится
		if points ~= lastPoint then
			if points:find("Farm") and finfoCheck == 0 and isCharInModel(PLAYER_PED, 440) then finfoCheck = 1 end
			lastPoint = points
		end
		autoGive()
		if finfoCheck == 1 then
			if points:find('Farm') then
				if math.ceil(os.clock() * 1000 - antiflood) > 999 then
					finfoCheck, finfoAt = 2, os.clock()
					sampSendChat('/finfo')
				end
			else
				finfoCheck = 0
			end
		end
		if render then
			renderText = {
				[1] = '{ebf0f7}Цена покупки зерна: '..ini.price.zerno..'$',
				[2] = '{ebf0f7}Цена продажи урожая: '..ini.price.urojai..'$',
				[3] = '{ebf0f7} ',
				[4] = string.format('{ebf0f7}Ферма №0 | Баланс: %d$ | Зерно: %d [%d$] | Урожай: %d [%d$]', ini['Farm 0'].bank,  ini['Farm 0'].corn, ini['Farm 0'].cornPrice, ini['Farm 0'].product, ini['Farm 0'].productPrice),
				[5] = string.format('{ebf0f7}Ферма №1 | Баланс: %d$ | Зерно: %s [%s$] | Урожай: %s [%s$]', ini['Farm 1'].bank,  ini['Farm 1'].corn, ini['Farm 1'].cornPrice, ini['Farm 1'].product, ini['Farm 1'].productPrice),
				[6] = string.format('{ebf0f7}Ферма №2 | Баланс: %d$ | Зерно: %s [%s$] | Урожай: %s [%s$]', ini['Farm 2'].bank,  ini['Farm 2'].corn, ini['Farm 2'].cornPrice, ini['Farm 2'].product, ini['Farm 2'].productPrice),
				[7] = string.format('{ebf0f7}Ферма №3 | Баланс: %d$ | Зерно: %s [%s$] | Урожай: %s [%s$]', ini['Farm 3'].bank,  ini['Farm 3'].corn, ini['Farm 3'].cornPrice, ini['Farm 3'].product, ini['Farm 3'].productPrice),
				[8] = string.format('{ebf0f7}Ферма №4 | Баланс: %d$ | Зерно: %s [%s$] | Урожай: %s [%s$]', ini['Farm 4'].bank, ini['Farm 4'].corn, ini['Farm 4'].cornPrice, ini['Farm 4'].product, ini['Farm 4'].productPrice),
			}
			if mover.start("corn", ini.Settings, "X", "Y", mouse == 1) then placed = true end
			local X, Y = ini.Settings.X, ini.Settings.Y
			for i = 1, #renderText do
				renderFontDrawText(font, renderText[i], X, Y, -1)
				if i ~= 3 then
					Y = Y + (renderGetFontDrawHeight(font) - (renderGetFontDrawHeight(font) / 5))
				else
					Y = Y + (renderGetFontDrawHeight(font) / 5)
				end
			end
			mover.finish(mouse == 1)
		end
		if isKeyDown(vkeys[ini.Settings.Key1]) and (isCharInModel(PLAYER_PED, 440) or isKeyDown(vkeys[ini.Settings.Key2])) and not sampIsDialogActive() then
			if mouse ~= 1 then
				panel:center()
			end
			sampSetCursorMode(3)
			mouse = 1
			panel:open()
			panel:box("LEAF", "Зерновоз")
			if panel:switch("hud", "TABLE", "Табличка цен", render) then
				render = not render
			end
			-- Показываем только то, что можно сделать здесь. Берем, сколько влезет, сдаем все, что есть
			if points:find("Farm") then
				panel:section("DOWNLOAD", "Загрузить")
				if panel:row("harvest", "LEAF", "Урожай") then
					local free, stock = urojai < 1500 and 1500 - urojai or 1500, tonumber(ini[points].product) or 0
					order("/cornmenu 2 "..(stock > 0 and math.min(free, stock) or free))
					finfoCheck = 1
				end
				if panel:row("illegal", "BOLT", "Нелегал") then
					order("/cornmenu 3 "..(narko < 1500 and 1500 - narko or 1500))
					finfoCheck = 1
				end
				panel:section("UPLOAD", "Разгрузить")
				if panel:row("seeds", "UPLOAD", "Зерно") then
					local free = 10000 - (tonumber(ini[points].corn) or 0)
					order("/cornmenu 1 "..math.min(zerno > 0 and zerno or 1500, free > 0 and free or 1500))
					finfoCheck = 1
				end
				panel:section("COG", "Остальное")
			elseif points == "Zerno" then
				if panel:row("load", "DOWNLOAD", "Загрузить зерно") then order("/cornmenu 0 "..(zerno < 1500 and 1500 - zerno or 1500)) end
			elseif points == "Urojai" then
				if panel:row("unload", "UPLOAD", "Сдать урожай") then order("/cornmenu 4 "..(urojai > 0 and urojai or 1500)) end
			elseif points == "Narko" then
				if panel:row("unload", "UPLOAD", "Сдать нелегал") then order("/cornmenu 4 "..(narko > 0 and narko or 1500)) end
			end
			if panel:row("info", "INFO", "Информация о ферме") then
				sampSendChat('/finfo')
			end
			if panel:row("update", "REFRESH", "Обновить информацию") then
				finfoCheck = 1
			end
			if panel:row("settings", "COG", "Настройки") then
				showMenu = true
			end
			if panel:home(mover.away(ini.Settings, home)) then
				ini.Settings.X, ini.Settings.Y, placed = home.X, home.Y, true
			end
			panel:section("TRUCK", "В фургоне")
			panel:note("Зерно: {ffffff}"..zerno.."{969ca8} / 1500")
			panel:note("Урожай: {ffffff}"..urojai.."{969ca8} / 1500")
			panel:note("Нелегал: {ffffff}"..narko.."{969ca8} / 1500")
			panel:section("MARKER", "Место")
			local places = { Narko = "Наркопритон", Zerno = "Загрузка зерна", Urojai = "Разгрузка урожая" }
			panel:note(places[points] or points:find("Farm") and "Ферма №"..points:match("%d") or "Рядом нет склада")
		else
			panel:hide()
			if mouse ~= nil and mouse == 1 then
				sampSetCursorMode(0)
				if placed then
					placed = false
					inicfg.save(ini, iniName)
				end
				mouse = nil
			end
		end
	end
end

-- Груз считаем по команде /cornmenu <действие> <сколько> и ответу сервера. Если придет чек с точным числом, верим ему.
-- trade - последняя сделка; before - сколько было до нее
function deal(action, amount)
	local kind = ({ ["0"] = "zerno", ["1"] = "zerno", ["2"] = "urojai", ["3"] = "narko", ["4"] = points == "Narko" and "narko" or "urojai" })[action]
	if not kind then return end
	trade = { kind = kind, action = action, amount = (action == "1" or action == "4") and -amount or amount, at = os.clock(), from = points,
		before = kind == "zerno" and zerno or kind == "narko" and narko or urojai }
end

function note(command)
	local action, amount = command:match("^/cornmenu (%d) (%d+)")
	if action then deal(action, tonumber(amount)) end
end

function order(command)
	note(command)
	sampSendChat(command)
end

-- Нажали "Да" в окне загрузки: груз в фургоне. Перед этим окном сервер пишет, сколько было до загрузки
function finishLoading()
	local kind = question.goods:find("зерн", 1, true) and "zerno" or question.goods:find("урож", 1, true) and "urojai" or nil
	local amount, cost = question.amount, question.cost
	if kind and amount then
		trade = { kind = kind, action = "0", amount = amount, at = os.clock(), from = points, before = kind == "zerno" and zerno or urojai }
		settle(amount)
		if kind == "zerno" and cost and amount > 0 then
			ini.price.zerno = math.floor((cost + question.off) / amount + 0.5)
			inicfg.save(ini, iniName)
		end
	end
	question, loadingAt = nil, nil
end

function settle(amount)
	local value = math.max(0, math.min(1500, trade.before + amount))
	if trade.kind == "zerno" then zerno = value elseif trade.kind == "narko" then narko = value else urojai = value end
	trade.done, trade.at = true, os.clock()
end

-- Склады на сервере переезжают, поэтому место узнаем еще и по надписям вокруг: { надпись, место, сколько метров, что еще в ней есть }
local SIGNS = {
	{ "Хранилище порта", "Zerno", 60 }, { "Загрузка зерна", "Zerno", 30 },
	{ "Склад ", "Urojai", 60, "Еда" }, { "Разгрузка урожая", "Urojai", 30 }, { "Разгрузка наркотиков", "Narko", 30 },
}
for _, sign in ipairs(SIGNS) do sign[1], sign[4] = Utf8ToAnsi(sign[1]), sign[4] and Utf8ToAnsi(sign[4]) end
signs = {}

function look()
	signs = {}
	for id = 0, 2047 do
		if sampIs3dTextDefined(id) then
			local text, _, x, y, z, _, _, player, vehicle = sampGet3dTextInfoById(id)
			local attached = player and player >= 0 and player < 1004 or vehicle and vehicle > 0 and vehicle <= 2000
			if text and x and not attached then
				for _, sign in ipairs(SIGNS) do
					if text:find(sign[1], 1, true) and (not sign[4] or text:find(sign[4], 1, true)) then
						signs[#signs + 1] = { place = sign[2], x = x, y = y, z = z, reach = sign[3] }
					end
				end
			end
		end
	end
end

-- Подсказка "USE LMB TO OPEN LOAD MENU": сервер показывает ее там, где можно грузить и сдавать
hint = { at = -100, draws = {} }
local function hinted(text) return text ~= nil and text:upper():find("LOAD MENU", 1, true) ~= nil end

function hint.active() return next(hint.draws) ~= nil or os.clock() - hint.at < 3 end

function sampev.onDisplayGameText(style, time, text)
	if hinted(text) then hint.at = os.clock() end
end

function sampev.onShowTextDraw(id, data)
	hint.draws[id] = nil
	if hinted(data.text) then hint.draws[id] = true end
end

function sampev.onTextDrawSetString(id, text)
	hint.draws[id] = nil
	if hinted(text) then hint.draws[id] = true end
end

function sampev.onTextDrawHide(id) hint.draws[id] = nil end

-- Что сдать в этом месте: действие /cornmenu и количество, или nil
function toGive()
	if points:find("Farm") then
		local free = 10000 - (tonumber(ini[points].corn) or 0)
		if zerno > 0 and free > 0 then return 1, math.min(zerno, free) end
	elseif points == "Urojai" and urojai > 0 then return 4, urojai
	elseif points == "Narko" and narko > 0 then return 4, narko end
end

-- Что загрузить в этом месте. Груз не смешиваем: пока в фургоне есть другой, ничего не берем
function toTake()
	if narko > 0 then return end
	if points == "Zerno" and urojai == 0 and zerno < 1500 then return 0, 1500 - zerno end
	if points:find("Farm") and zerno == 0 and urojai < 1500 then
		local stock = tonumber(ini[points].product) or 0
		if stock > 0 then return 2, math.min(1500 - urojai, stock) end
	end
end

-- Автосдача и автозагрузка: фургон подъехал и остановился. После отказа ждем, пока он сдвинется хотя бы на 3 метра
function autoGive()
	if not isCharInModel(PLAYER_PED, 440) then satAt = nil else satAt = satAt or os.clock() end
	-- идет загрузка: ничего не покупаем и не сдаем, пока она не закончится или пока не уедем
	if loadingAt and (os.clock() - loadingAt > 900 or points ~= loadingFrom and points ~= "") then loadingAt = nil end
	if loadingAt then return end
	-- уехали в другое место: ответа грузчиков больше не ждем
	if trade and trade.from ~= points and points ~= "" then trade = nil end
	if ini.Settings.Auto ~= 1 and ini.Settings.AutoLoad ~= 1 or trade or sampIsDialogActive() or not isCharInModel(PLAYER_PED, 440) then return end
	-- только что сели: сервер еще не считает нас водителем и может спросить о конце загрузки
	if os.clock() - satAt < 2.5 then return end
	local action, amount
	if ini.Settings.Auto == 1 then action, amount = toGive() end
	if not action and ini.Settings.AutoLoad == 1 then action, amount = toTake() end
	if not action or finfoCheck ~= 0 or os.clock() - (gaveAt or -100) < 4 or os.clock() * 1000 - antiflood < 1200 then return end
	local car = storeCarCharIsInNoSave(PLAYER_PED)
	if getDriverOfCar(car) ~= PLAYER_PED or getCarSpeed(car) > 1 then return end
	local x, y, z = getCharCoordinates(playerPed)
	if gavePos and gavePos.place == points and gavePos.action == action and getDistanceBetweenCoords3d(x, y, z, gavePos.x, gavePos.y, gavePos.z) < 3 then return end
	gaveAt, gavePos = os.clock(), { x = x, y = y, z = z, place = points, action = action }
	order("/cornmenu "..action.." "..amount)
	if action == 1 or action == 2 then finfoCheck = 1 end
end
function nearSign()
	local best, place = 100, nil
	local px, py, pz = getCharCoordinates(playerPed)
	for _, sign in ipairs(signs) do
		local distance = getDistanceBetweenCoords3d(px, py, pz, sign.x, sign.y, sign.z)
		if distance <= sign.reach and distance <= best then best, place = distance, sign.place end
	end
	return place
end

function sampev.onServerMessage(color, message)
	-- сели в фургон, и сервер сказал, сколько в нем груза: чек прибавим к этому числу
	local goods, count = message:match("^%s*(%S+): (%d+) / 1500")
	local kind = ({ ["Зерно"] = "zerno", ["Урожай"] = "urojai", ["Наркотики"] = "narko" })[goods or ""]
	if kind and trade and trade.kind == kind then trade.before = tonumber(count) end
	if message:find("Машина на месте", 1, true) then loadingAt, loadingFrom = os.clock(), points end
	if trade and not trade.done then
		-- отказы сервер пишет серым цветом
		local r, g, b = math.floor(color / 0x1000000) % 256, math.floor(color / 0x10000) % 256, math.floor(color / 0x100) % 256
		if r == g and g == b and r < 0xD0 and os.clock() - trade.at < 4 then trade = nil
		elseif trade.action == "2" and message:find("Вы можете продать урожай") then settle(trade.amount) end
	end
	if message:find(' Зерно: (%d+) / 1500') then
		zerno = tonumber(message:match(' Зерно: (%d+) / 1500'))
	end
	if message:find(' Урожай: (%d+) / 1500') then
		urojai = tonumber(message:match(' Урожай: (%d+) / 1500'))
	end
	if message:find(' Наркотики: (%d+) / 1500') then
		narko = tonumber(message:match(' Наркотики: (%d+) / 1500'))
	end
end

function sampev.onCreate3DText(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, text)
	if text:find('{FF8000}Разгрузка наркотиков.*Стоимость наркотиков (%d+) вирт') then
		ini.price.narko = text:match('{FF8000}Разгрузка наркотиков.*Стоимость наркотиков (%d+) вирт')
		inicfg.save(ini, iniName)
	end
	if text:find('{FF8000}Загрузка зерна.*Стоимость зерна (%d+) вирт.+') then
		ini.price.zerno = text:match('{FF8000}Загрузка зерна.*Стоимость зерна (%d+) вирт.+')
		inicfg.save(ini, iniName)
	end
	if text:find('{FF8000}Разгрузка урожая.*Стоимость урожая (%d+) вирт') then
		ini.price.urojai = text:match('{FF8000}Разгрузка урожая.*Стоимость урожая (%d+) вирт')
		inicfg.save(ini, iniName)
	end
end

function sampev.onShowDialog(dialogId, style, title, button1, button2, text)
	if text:find(".FBDD7E.Баланс фермы:.FFFFFF.\t\t\t(%d+).+FBDD7E.Семена в амбаре:.FFFFFF.\t\t\t(%d+) / %d+.+FBDD7E.Урожая на поле:{FFFFFF}\t\t\t(%d+) / %d+.+FBDD7E.Продукции в амбаре:.FFFFFF.\t\t\t(%d+) / %d+.+FBDD7E.Цена за семена:.FFFFFF.\t\t\t(%d+).+FBDD7E.Цена на продукцию:.FFFFFF.\t\t\t(%d+)") then
		local S0 = CheckCoord()
		if S0 ~= '' then
			ini[S0].bank, ini[S0].corn, ini[S0].product, ini[S0].cornPrice, ini[S0].productPrice = text:match(".FBDD7E.Баланс фермы:.FFFFFF.\t\t\t(%d+).+FBDD7E.Семена в амбаре:.FFFFFF.\t\t\t(%d+) / %d+.+FBDD7E.Урожая на поле:{FFFFFF}\t\t\t%d+ / %d+.+FBDD7E.Продукции в амбаре:.FFFFFF.\t\t\t(%d+) / %d+.+FBDD7E.Цена за семена:.FFFFFF.\t\t\t(%d+).+FBDD7E.Цена на продукцию:.FFFFFF.\t\t\t(%d+)")
			inicfg.save(ini, iniName)
			if finfoCheck ~= 0 then
				finfoCheck = 0
				return false
			end
		end
	end
	if text:find("[0] Покупка зерна", 1, true) then menuId, choice = dialogId, nil end
	-- сели в фургон: "Загружено: 1500 зерна ... Вы желаете завершить загрузку зерна?" Остальные окна не трогаем
	local plain = text:gsub("{%x+}", "")
	question = nil
	if style == 0 and plain:find("завершить загрузку", 1, true) then
		local amount, goods = plain:match("Загружено: (%d+) (%S+)")
		question = { id = dialogId, amount = tonumber(amount), goods = goods or "", cost = tonumber(plain:match("стоимость: (%d+)")), off = tonumber(plain:match("Скидка: (%d+)")) or 0 }
		if ini.Settings.AutoYes == 1 and button1:gsub("{%x+}", ""):match("^%s*(.-)%s*$") == "Да" then
			finishLoading()
			sampSendDialogResponse(dialogId, 1, 0, "")
			return false
		end
	end
	if trade and (text:find("уплено: {%x+}%d") or text:find("родано: {%x+}%d")) then
		settle(0) -- ниже к прежнему грузу прибавится число из чека
		trade = nil
	end
	-- чеки: "Урожая куплено: {цвет}1500", ниже "Цена: {цвет}82500 вирт" за все
	local function number(words) return tonumber(text:match(words..": {%x+}(%d+)")) end
	local function limit(amount) return math.max(0, math.min(1500, amount)) end
	local bought, sold = number("Зерна куплено"), number("Зерна продано")
	if bought or sold then zerno = limit(zerno + (bought or 0) - (sold or 0)) end
	local price = number("Цена")
	if bought and bought > 0 and price then ini.price.zerno = math.floor((price + (number("Скидка") or 0)) / bought + 0.5) end
	bought, sold = number("Урожая куплено"), number("Урожая продано")
	if bought or sold then urojai = limit(urojai + (bought or 0) - (sold or 0)) end
	if sold and sold > 0 and price then ini.price.urojai = math.floor((price - (number("Бонус") or 0)) / sold + 0.5) end
	bought, sold = number("Наркотиков куплено") or number("родукции куплено"), number("Наркотиков продано") or number("родукции продано")
	if bought or sold then narko = limit(narko + (bought or 0) - (sold or 0)) end
	-- сам чек закрываем, а то, что в нем написано, выводим одной строкой в чат
	local plain = text:gsub("{%x+}", "")
	if plain:find("куплено: %d") or plain:find("продано: %d") then
		inicfg.save(ini, iniName)
		if ini.Settings.AutoYes == 1 and style == 0 and not button2:find("%S") then
			local line = plain:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s*\n%s*", ", ")
			sampAddChatMessage("{667dff}[Зерновоз]{FFFFFF} "..line, 0xFFFFFFFF)
			sampSendDialogResponse(dialogId, 1, 0, "")
			return false
		end
	end
end
function sampev.onSendChat(message) antiflood = os.clock() * 1000 end
function sampev.onSendCommand(cmd)
	antiflood = os.clock() * 1000
	note(cmd)
end

-- То же самое, но через окно сервера: /cornmenu, пункт списка, затем число
function sampev.onSendDialogResponse(id, button, item, input)
	if question and id == question.id then
		if button == 1 then finishLoading() else question = nil end
	end
	if id == menuId then
		menuId, choice = nil, button == 1 and tostring(item) or nil
	elseif choice then
		local amount = button == 1 and tonumber(input)
		if amount then deal(choice, amount) end
		choice = nil
	end
end

function CheckCoord()
	for k,v in pairs(coord) do
		local dist = math.floor(getDistanceBetweenCoords3d(v.x, v.y, v.z, getCharCoordinates(playerPed)))
		if dist <= 30 then
			return k
		end
	end
	return ''
end

-->> MENU
menu = {}

function menu.get()
	return {
		{
			settings = {title = "corn-hud" ,style = 4 ,btn1 = "Выбрать" ,btn2 = "Закрыть" ,forward =  "{ffffff}" ,backwards = "\n" ,score = true},
			{
				{
					title = 'HUD\t'..(render and "ON" or "OFF"),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						render = not render
						showMenu = true
					end
				},
				{
					title = 'Сдавать груз автоматически\t'..(ini.Settings.Auto == 1 and "ON" or "OFF"),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						ini.Settings.Auto = ini.Settings.Auto == 1 and 0 or 1
						gavePos = nil
						inicfg.save(ini, iniName)
						showMenu = true
					end
				},
				{
					title = 'Загружать автоматически\t'..(ini.Settings.AutoLoad == 1 and "ON" or "OFF"),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						ini.Settings.AutoLoad = ini.Settings.AutoLoad == 1 and 0 or 1
						gavePos = nil
						inicfg.save(ini, iniName)
						showMenu = true
					end
				},
				{
					title = 'Закрывать окна сервера самому\t'..(ini.Settings.AutoYes == 1 and "ON" or "OFF"),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						ini.Settings.AutoYes = ini.Settings.AutoYes == 1 and 0 or 1
						inicfg.save(ini, iniName)
						showMenu = true
					end
				},
				{
					title = 'Сменить позицию\t',
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						if not render then
							render = true
						end
						wait(200)
						repeat
							wait(0)
							sampSetCursorMode(3)
							local X, Y = getCursorPos()
							ini.Settings.X = X
							ini.Settings.Y = Y
						until isKeyJustPressed(1)
							inicfg.save(ini, iniName)
						sampSetCursorMode(0)
						showMenu = true
					end
				},
				{
					title = 'Клавиша №1\t'..ini.Settings.Key1:gsub("VK_", ""),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						wait(200)
						local key = ""
						repeat
							wait(0)
							if not sampIsDialogActive() then
								sampShowDialog(0, "Смена активации", "Нажмите на любую клавишу", "Выбрать", "Закрыть", 0)
							end
							for k, v in pairs(vkeys) do
								if wasKeyPressed(v) and k ~= "VK_ESCAPE" and k ~= "VK_RETURN" then
									key = k
								end
							end
						until key ~= ""
						ini.Settings.Key1 = key
						inicfg.save(ini, iniName)
						showMenu = true
					end
				},
				{
					title = 'Клавиша №2\t'..ini.Settings.Key2:gsub("VK_", ""),
					click = function(button, list, input , outs)
						if button ~= 1 then return end
						wait(200)
						local key = ""
						repeat
							wait(0)
							if not sampIsDialogActive() then
								sampShowDialog(0, "Смена активации", "Нажмите на любую клавишу", "Выбрать", "Закрыть", 0)
							end
							for k, v in pairs(vkeys) do
								if wasKeyPressed(v) and k ~= "VK_ESCAPE" and k ~= "VK_RETURN" then
									key = k
								end
							end
						until key ~= ""
						ini.Settings.Key2 = key
						inicfg.save(ini, iniName)
						showMenu = true
					end
				},
			}
		}
	}
end

function menu.loop()
	showMenu = false
	sampRegisterChatCommand('corn', function(param)
		showMenu = true
	end)
	while true do
		wait(0)
		if showMenu then
			showMenu = false
			menu.dialog = menu.get()
			start_dialog(menu.dialog[1])
		end
	end
end

function start_dialog(menu) -- module by trefa
    function _dialog(menu, id,  outs)
        sampShowDialog(id, menu.settings.title, tbl_split(menu.settings.style, menu, menu.settings.forward ,menu.settings.backwards ,menu.settings.score), menu.settings.btn1, (menu.settings.btn2 ~= nil and menu.settings.btn2 or _), menu.settings.style)
            repeat
                wait(0)
                local result, button, list, input = sampHasDialogRespond(id)
                if result then
                    local out, outs = menu[((menu.settings.style == 0 or menu.settings.style == 1 or menu.settings.style == 3) and 1 or ((list + 1) > #menu[1] and 2 or 1))][((menu.settings.style == 0 or menu.settings.style == 1 or menu.settings.style == 3) and 1 or ((list + 1) > #menu[1] and (list - #menu[1]) + 1  or list + 1))].click(button, list, input, outs)
                    if type(out) == "table" then
                        return _dialog(out, id - 1, outs)
                    elseif type(out) == "boolean" then
                        if not out then
                            return out
                        end
                            return _dialog(menu, id, outs)
                    end
                end
            until result
    end

    function tbl_split(style, tbl, forward ,backwards ,score)
        if style == 2 or style == 4 or style == 5 then
            text = (style == 5 and tbl[1].text.."\n" or "")
            for i, val in ipairs(tbl[1]) do
                text = text..""..forward..""..(score and "["..(i-1).."] " or "")..""..val.title..""..backwards
            end
            if tbl[2] ~= nil then
                for _, val in ipairs(tbl[2]) do
                    text = text..""..forward..""..val.title..""..backwards
                end
            end
            return text
        end
        return tbl[1].text
    end

    return _dialog(menu, 1337, outs)
end

function addChatMessage(text)
    local tag = string.format("{667dff}[%s]{FFFFFF} ", thisScript().name)
    sampAddChatMessage(tag..text, 0xFFFFFFFF)
end

utf8({ "sampShowDialog" }, "Utf8ToAnsi")
utf8({ "sampSendChat" }, "Utf8ToAnsi")
utf8({ "sampAddChatMessage" }, "Utf8ToAnsi")
utf8({ "print" }, "Utf8ToAnsi")
utf8({ "renderGetFontDrawTextLength" }, "Utf8ToAnsi")
utf8({ "renderFontDrawText" }, "Utf8ToAnsi")
utf8({ "sampHasDialogRespond" }, nil, "AnsiToUtf8")
utf8({ "sampev", "onShowDialog" }, "AnsiToUtf8", "Utf8ToAnsi")
utf8({ "sampev", "onServerMessage" }, "AnsiToUtf8", "Utf8ToAnsi")
utf8({ "sampev", "onCreate3DText" }, "AnsiToUtf8", "Utf8ToAnsi")
end

---- TaxiHUD, версия 21.01.03.1
function modules.taxi()
function try(f, catch_f)
  local status, exception = pcall(f)
  if not status then
    catch_f(exception)
  end
end

try(function()
 sampev, inicfg, dlstatus, vkeys, ffi =
    require "lib.samp.events",
    require "inicfg",
    require("moonloader").download_status,
    require "lib.vkeys",
    require("ffi")
	
  end, function(e)
    sampAddChatMessage(">> Произошла ошибка на этапе загрузки библиотек. Возможно у вас нет SAMP.Lua", 0xff0000)
    sampAddChatMessage(">> Официальная страница Taxi HUD: https://vk.com/rubin.mods",0xff0000)
	sampAddChatMessage(e, -1)
	thisScript():unload()
  end)

ffi.cdef [[ bool SetCursorPos(int X, int Y); ]]
local id, antiflood, checkSkill, payCheck, count, passajir, chai, driver, hud, checkGPS, farm, GPS, GPStime, passj = 0, 0, 1, 1, 0, {}, 0, false, false, 1,{}, false, 0, 0
local noobQuest, QuestRead = {}, 0
local call_coord = { x = 0.0, y = 0.0, z = 0.0 }


function check_server_name()
	local result = ""
	local server = sampGetCurrentServerName()
	local servers = { "Two", "Revo", "Legacy", "Classic", "Underground" }
	if server:find("Samp%-Rp%.Ru") then
		result = "NONE"
	end
	for k,v in pairs(servers) do
		if server:find(v) then
			result = v
		end
	end
	return result
end

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end

	repeat wait(0) until sampGetCurrentServerName() ~= 'SA-MP'

	local _, my_id = sampGetPlayerIdByCharHandle(PLAYER_PED)
	server = check_server_name()
    if server == "" then thisScript():unload() end
	nickname = sampGetPlayerNickname(my_id)
	adress = { 
		player = string.format("TaxiHUD\\%s-%s.ini", server, nickname),
		binder = string.format("%s\\moonloader\\config\\TaxiHUD\\Binder.txt", getGameDirectory()),
		general = string.format("TaxiHUD\\Settings.ini"),
	}
	local folder = getGameDirectory().."\\moonloader\\config\\TaxiHUD"
	if not doesDirectoryExist(folder) then createDirectory(folder) end
	local x1, y1 = convertGameScreenCoordsToWindowScreenCoords(14.992679595947, 274.75)
    local x2, y2 = convertGameScreenCoordsToWindowScreenCoords(146.17861938477, 345.91665649414)
    home = { X = x1, Y = y1, XX = x2, YY = y2, MX1 = -1, MY1 = -1, MX2 = -1, MY2 = -1 }
    ini1 =
        inicfg.load(
        {
            Settings = {
               Key1 = 'VK_RBUTTON',
               Key2 = 'VK_X',
               FontName = 'Segoe UI',
               FontSize = 10,
               FontFlag = 13,
               X = x1,
               Y = y1,
               XX = x2,
               YY = y2,
               MX1 = -1, MY1 = -1, MX2 = -1, MY2 = -1,
               GPSkd = 30000,
               check_update = true
            }
        },
        adress.general
    )
    inicfg.save(ini1, adress.general)
    panel.at = {}
    for i = 1, 2 do
        local x, y = ini1.Settings["MX"..i], ini1.Settings["MY"..i]
        if x >= 0 and y >= 0 then panel.at[i] = { x, y } end
    end
    ini2 =
        inicfg.load(
        {
            Settings = {
               Skill = 1,
               SkillPrc = 1.1,
               Rank = 1,
               RankPrc = 1.1,
               OgranZP = 0
            }
        },
        adress.player
    )
    inicfg.save(ini2, adress.player)
	if not doesFileExist(adress.binder) then
		local text = "/service\nКуда?\nУдачи\n/t !id Ваш вызов актуален? Мне до вас !dist км\n/t !id Еду, мне до вас !dist км\n/t !id К сожалению я не могу приехать\n"
		file = io.open(adress.binder, "a")	
		file:write(text)
		file:flush()
		io.close(file)
	end
	font = renderCreateFont(ini1.Settings.FontName, ini1.Settings.FontSize, ini1.Settings.FontFlag)
	lua_thread.create(menu)
	while true do
		wait(0)
			ms = math.ceil(os.clock() * 1000 - antiflood)
			msGPS = math.ceil(os.clock() * 1000 - GPStime)
			if (now_upd ~= nil or (hud or control)) and ms > 2000 and not sampIsDialogActive() and not sampIsChatInputActive() then
				now_upd = 1
				if checkSkill == 1 then
					checkSkill = 2
					sampSendChat("/jskill")
				end
				if checkSkill == 0 and payCheck == 1 then
					payCheck = 2
					sampSendChat("/paycheck")
				end
				if checkSkill == 0 and payCheck == 0 and GPS and checkGPS == 1 then
					checkGPS = 2
					sampSendChat("/taxigps")
				end
				if GPS and checkGPS == 0 then
					if tonumber(msGPS) > tonumber(ini1.Settings.GPSkd) then
						checkGPS = 1
					end
				end
			end
	end
end

function menu()
	lua_thread.create(function()
		while true do
			wait(0)
			Noob = 0
			if hud or control then
				local Noobs = 0
				for id = 0, 999 do
					if sampIsPlayerConnected(id) then
						local score = sampGetPlayerScore(id)
						if score == 1 then 
							Noobs = Noobs + 1
						end
					end
				end
				if Noob ~= Noobs then Noob = Noobs end
			end
		end
	end)
	while true do
		wait(0)
		if sampIsChatVisible() and sampGetChatInputText() == "/q" and wasKeyPressed(13) then off = 1 end
		if off == nil and (hud or control) and not sampIsScoreboardOpen() and sampIsChatVisible() and not isKeyDown(116) and not isKeyDown(121) then
			local text = string.format("Скилл: %s (%s) (%s)\nРанг: %s (%s)\nЗарплата: %s / %s\nЧаевые: %s$", ini2.Settings.Skill, ini2.Settings.SkillPrc, passj, ini2.Settings.Rank, ini2.Settings.RankPrc, count, ini2.Settings.OgranZP, chai)
			if mover.start("taxi stats", ini1.Settings, "X", "Y", control and not STpos) then placed = true end
			local X = ini1.Settings.X
			local Y = ini1.Settings.Y
			if Click(font, string.format("Скилл: %s (%s) (%s)", ini2.Settings.Skill, ini2.Settings.SkillPrc, passj), X, Y) then
				if checkSkill == 0 then checkSkill = 1 end
			end
			Y = Y + renderGetFontDrawHeight(font)
			Click(font, string.format("Ранг: %s (%s)", ini2.Settings.Rank, ini2.Settings.RankPrc), X, Y)
			Y = Y + renderGetFontDrawHeight(font)
			if Click(font, string.format("Зарплата: %s$ / %s$", count, ini2.Settings.OgranZP), X, Y) then
				if payCheck == 0 then payCheck = 1 end
			end
			Y = Y + renderGetFontDrawHeight(font)
			if Click(font, string.format("Чаевые: %s$", chai), X, Y) then
				if payCheck == 0 then payCheck = 1 end
			end
			Y = Y + renderGetFontDrawHeight(font)
			if control and Click(font, "[Сменить позицию]", X, Y) then
				lua_thread.create(function() 
					STpos = true
					wait(100)
					repeat
						wait(0)
						sampSetCursorMode(1)
						local X, Y = getCursorPos()
						ini1.Settings.X = X
						ini1.Settings.Y = Y
					until wasKeyPressed(1) 
					wait(100)
					STpos = false
					inicfg.save(ini1, adress.general)
					sampSetCursorMode(0)
				end)
			end
			mover.finish(control)
			if GPS and #farm > 0 then
				if mover.start("taxi gps", ini1.Settings, "XX", "YY", control and not GPSpos) then placed = true end
				local X = ini1.Settings.XX
				local Y = ini1.Settings.YY
				local ind = 0
				for k,string in pairs(farm) do
					local color = ""
					if msGPS < 1000 then color = "{12a61a}" end
					if msGPS > 2000 and msGPS < 3000 then color = "{12a61a}" end
					if Click(font, color..string, X, Y) and (GPSpos == nil or not GPSpos) then
						sampSendChat(string)
					end
					ind = ind + 1
					Y = Y + renderGetFontDrawHeight(font)
				end
				if control then
					if Click(font, "[Сменить позицию]", X, Y) then
						lua_thread.create(function() 
							wait(100)
							GPSpos = true
							repeat
								wait(0)
								sampToggleCursor(false)
								local X, Y = getCursorPos()
								ini1.Settings.XX = X
								ini1.Settings.YY = Y
								inicfg.save(ini1, adress.general)
							until wasKeyPressed(1) 
							wait(100)
							GPSpos = false
							sampToggleCursor(false)
						end)
					end
					Y = Y + renderGetFontDrawHeight(font)
					if Click(font, "[Обновить]", X, Y) then
						checkGPS = 1
					end
				end
				mover.finish(control)
			end
		end
		if isKeyDown(vkeys[ini1.Settings.Key1]) and (isTaxi() or isKeyDown(vkeys[ini1.Settings.Key2])) and not sampIsScoreboardOpen() and sampIsChatVisible() and not sampIsDialogActive() and not isKeyDown(116) and not isKeyDown(121) then
			sampSetCursorMode(3)
			if not control then
				panel:center()
				local f = io.open(adress.binder, 'r')
				if f then
					io.close(f)
					BindText = bind_read()
				end
			end
			control = true
			panel:open()
			if panel.moved then
				panel.moved, placed = nil, true
				for i, at in pairs(panel.at) do ini1.Settings["MX"..i], ini1.Settings["MY"..i] = at[1], at[2] end
			end
			panel:box("TAXI", "Таксист")
			if panel:switch("hud", "TABLE", "TaxiHUD", hud) then
				hud = not hud
			end
			if panel:switch("gps", "MARKER", "TaxiGPS", GPS) then
				GPS = not GPS
			end
			if panel:row("noobs", "USERS", "Новички сервера", tostring(Noob ~= nil and Noob or 0)) then
				DialogNoob(1)
			end
			if panel:row("settings", "COG", "Настройки") then
				DialogText(0)
			end
			if panel:home(mover.away(ini1.Settings, home)) then
				for k, v in pairs(home) do ini1.Settings[k] = v end
				placed = true
			end
			panel:box("COMMENT", "Быстрые фразы")
			local distance = getDistanceBetweenCoords3d(call_coord.x, call_coord.y, call_coord.z, getCharCoordinates(playerPed))
			local chosen, action
			for i = 1, #BindText do
				local strings = (id == 0 and BindText[i] or BindText[i]:gsub("!id", id)):gsub("!dist", math.ceil(distance) / 1000)
				local pressed = panel:row("say"..i, "COMMENT", strings, nil, { { "edit", "PENCIL", "6bcc5e" }, { "delete", "TIMES", "ff6b5e" } })
				if pressed == true and strings:find("!id") then
					-- вызов еще не принят: SMS ушла бы чужому игроку с ID 0
					sampAddChatMessage("[TaxiHUD] {FFFFFF}Сначала примите вызов, чтобы знать ID клиента.", 0x6AB1FF)
				elseif pressed == true then
					sampSendChat(strings)
				elseif pressed then
					chosen, action = BindText[i], pressed
				end
			end
			if chosen then
				DialogText(action == "delete" and 3 or 4, chosen)
			end
			if panel:row("add", "PLUS", "Добавить строку") then
				DialogText(2)
			end
		else
			panel:hide()
		end
		if control and not isKeyDown(vkeys[ini1.Settings.Key1]) then
			control = false
			if placed then
				placed = false
				inicfg.save(ini1, adress.general)
			end
			sampSetCursorMode(0)
		end
	end
end

function sampev.onShowDialog(DdialogId, Dstyle, Dtitle, Dbutton1, Dbutton2, Dtext)
	if Dstyle == 2 and string.find(Dtitle, "Управление квестами") then
		if QuestRead ~= nil and QuestRead == 1 then
			QuestRead = 2
			sampSendDialogResponse(DdialogId, 1, 3, "")
			return false
		end
		if QuestRead ~= nil and QuestRead == 3 then
			QuestRead = 0
			DialogNoob(1)
			return false
		end
	end
	if Dstyle == 0 and Dtitle == 'Статистика' and QuestRead == 3 then
		local name, sl, qn, etap, progress = string.match(Dtext, '	Имя: {FFCC00}(.+){996633}.*================================.*.*{CC9933}%[Выполняется%].*{FFFFFF}	С.линия:{FFCC00} (.+){FFFFFF}.*	Квест:{FFCC00} (.+){FFFFFF}.*	Этап:{FFCC00} (.+){FFFFFF}.*	Прогресс:{FFCC00} (.+){FFFFFF}')
		if name ~= nil then
			local result = ''
			if sl:find('Гость') then
				local quest_list = {
					['1 / 5'] = 'Грузчики: '..progress,
					['2 / 5'] = 'Автошкола',
					['3 / 5'] = 'Ферма: '..progress,
					['4 / 5'] = 'Одежда',
					['5 / 5'] = 'Мэрия',
				}
				if quest_list[qn] ~= nil then
					result = 'Квест: '..quest_list[qn]
				end
			end
			noobQuest[name] = result
		end
		sampSendDialogResponse(DdialogId, 1, 0, '')
		return false
	end
	if Dstyle == 1 and string.find(Dtext, "Введите ID или Ник игрока") and string.find(Dtitle, "Ввод ID") then
		if QuestRead ~= nil and QuestRead == 2 then
			sampSendDialogResponse(DdialogId, 1, 0, NdialogID)
			QuestRead = 3
			return false
		end
	end
	if Dstyle == 0 and string.find(Dtext, "{00AB06}Таксист{CECECE}") then
		local line = 0
		for string in string.gmatch(Dtext, '[^\n]+') do
			line = line + 1
			if line == 5 then
				ini2.Settings.Skill, ini2.Settings.SkillPrc = string.match(string, "Скилл: (%d+)	Опыт: .+ (%d+%.%d+)%%")
				passj = math.ceil((100 - ini2.Settings.SkillPrc) / (((9600 / 100 * (1.1 ^ (50 - ini2.Settings.Skill))) * 100) / (10000 * (1.1 ^ ini2.Settings.Skill))))
			end
			if line == 6 then
				ini2.Settings.Rank, ini2.Settings.RankPrc = string.match(string, "{CECECE}Ранг: (%d+)  	Опыт: .+ (%d+%.%d+)%%")
			end
		end
		ini2.Settings.OgranZP = math.ceil(15000 + (500 * (1.1 ^ ini2.Settings.Skill)) + (500 * (1.1 ^ ini2.Settings.Rank)))
		inicfg.save(ini2, adress.player)
		if checkSkill == 2 then
			checkSkill = 0
			return false
		end
	end
	if Dstyle == 2 and string.find(Dtext, "{00AB06}Фермеров") and string.find(Dtext, "{00AB06}Прорабов") then
		local line = 0
		farm = {}
		for string in string.gmatch(Dtext, '[^\n]+') do
			line = line + 1
			if line == 1 then
				Prorab, Gruzchik = string.match(string, "%[0%] {FFFFFF}%[Грузчики%]  {00AB06}Прорабов (.+)  Рабочих (.+)")
				farm[#farm + 1] = string.format("Прорабов %s | Рабочих %s\n", Prorab, Gruzchik)
			else
				local numb, rab, cost = string.match(string, "%[.+%] {FFFFFF}%[Ферма №(.+)%]  {00AB06}Фермеров (.+)  {FFFF00}Цена за куст (.+)$")
				farm[#farm + 1] = string.format("Ферма №%s | Куст %s | Рабочих %s\n", numb, cost, rab)
			end
		end
		if checkGPS == 2 then
			checkGPS = 0
			GPStime = os.clock() * 1000
			return false
		end
	end
end
function sampev.onSendChat(message) antiflood = os.clock() * 1000 end
function sampev.onSendCommand(cmd)  antiflood = os.clock() * 1000 
	if cmd:lower() == "/taxi" then
		lua_thread.create(function() DialogText(0) end)
		return false
	end
end

function sampev.onSetRaceCheckpoint(type, position)
	call_coord = position
end

function sampev.onServerMessage(color, message) 
	local taker, client = message:match(" Диспетчер: ([^%[%s]+)%[%d+%] принял.- вызов от .+%[(%d+)%]")
	if taker and taker == nickname then id = client end
	if message == " Не флуди!" then
		if checkSkill == 2 then checkSkill = 1 end
		if payCheck == 2 then payCheck = 1 end
		if checkGPS == 2 then checkGPS = 1 end
		if QuestRead ~= 0 then DialogNoob(1) QuestRead = 0 end
	end
	if string.find(message, " Вы заработали (.+) вирт%. Деньги будут зачислены на ваш банковский счет в .+") then
		local string = string.match(message, " Вы заработали (.+) вирт%. Деньги будут зачислены на ваш банковский счет в .+")
		count = string:find('/') and string:match('(%d+) /') or string
		if payCheck == 2 then
			payCheck = 0
			return false
		end 
	end
	if string.find(message, "Пассажир.- вы[^ ]+ из такси") then
		if checkSkill == 0 then checkSkill = 1 end
		if payCheck == 0 then payCheck = 1 end
	end
	if string.find(message, " Пассажир .+ се[^ ]+ в ваше Такси. Довезите его и государство заплатит вам") then
		local name = string.match(message, " Пассажир (.+) се[^ ]+ в ваше Такси. Довезите его и государство заплатит вам")
		passajir[name] = 1
	end
	if string.find(message, " Вы получили .+ вирт, от .+") then
		local money, name = string.match(message, " Вы получили (.+) вирт, от (.+)%[.+")
		if passajir[name] ~= nil then
			chai = chai + money
		end
	end
	if string.find(message, " Сейчас времени: (%d+):(%d+) часов") then 
		chai = 0
		count = 0
	end 
	if message == " Вы не таксист или не на службе" then
		if GPS then GPS = false end
		checkGPS = 0
	end
	if string.find(message, " Поздравляем! Ваш навык таксиста повышен до .+") then
		checkSkill = 1
	end
end

function DialogText(A1, A2)
	wait(100)
	if A1 == 0 then
		dialogText = string.format("Настройки активации\n- Кнопка отображения меню: %s\n- Кнопка для работы меню без такси: %s\nИнтервал обновления TaxiGPS: %s\n \nНастройки шрифта\n- Название шрифта: %s\n- Размер шрифта: %s\n- Стиль шрифта: %s", ini1.Settings.Key1:gsub("VK_", ''), ini1.Settings.Key2:gsub("VK_", ''), ini1.Settings.GPSkd, ini1.Settings.FontName, ini1.Settings.FontSize, ini1.Settings.FontFlag)
		ShowDialog("Настройки TAXI HUD", dialogText, "Выбрать", "Закрыть", 2, A1)
	end
	if A1 == 1 then
		if string.find(A2, "Key") then 
			ShowDialog("Настройки TAXI HUD", "{FFFFFF}Нажмите на нужную клавишу", "Выбрать", "Назад", 0, A1, A2)
			lua_thread.create(function() 
				stopThread = true
				wait(100)
				stopThread = false
				local key = ""
				repeat
					wait(0)
					for k, v in pairs(vkeys) do
						if wasKeyPressed(v) and k ~= "VK_ESCAPE" and k ~= "VK_RETURN" then 
							key = k 
						end
					end
				until key ~= "" 
				ini1.Settings[A2] = key
				inicfg.save(ini1, adress.general)
				wait(100)
				DialogText(0)
			end)
		else 
			local text = " "
			if A2 == "GPSkd" then text = "{FFFFFF}Введите интервал в МС!\n1 секунда это 1000 мс" end
			ShowDialog("Настройки TAXI HUD", text, "Выбрать", "Назад", 1, A1, A2)
		end
	end
	if A1 == 2 then
		ShowDialog("Биндер TAXI HUD", "{FFFFFF}Введите текст для биндера\n!id - заменится на ID человека чей вызов Вы приняли\n!dist - заменится на дистанцию до метки вызова", "Выбрать", "Закрыть", 1, A1)
	end
	if A1 == 3 then
		local file = io.open(adress.binder, "r")
		local fileText = ""
		if file ~= nil then
			for line in file:lines() do
				if line ~= A2 and AnsiToUtf8(line) ~= A2 then
					fileText = fileText..line.."\n"
				end
			end	
			io.close(file)
		end
		file = io.open(adress.binder, "w") 
		file:write(fileText)
		file:flush()
		io.close(file)
		local f = io.open(adress.binder, 'r')
		if f then
			BindText = bind_read()
		end
	end
	if A1 == 4 then
		ShowDialog("Биндер TAXI HUD", " ", "Выбрать", "Закрыть", 1, A1, A2)
	end
end

function bind_read()
	local f = io.open(adress.binder, 'r')
	local array = {}
	if f then
		for line in f:lines() do
			array[#array + 1] = line:find("[\208\209][\128-\191]") and line or AnsiToUtf8(line)
		end
		io.close(f)
	end
	return array
end

function ShowDialog(Caption, dialogText, button1, button2, style, A1, A2, A3)
	sampShowDialog(0, Caption, dialogText, button1, button2, style)
	lua_thread.create(function() 
		stopThread = true
		wait(100)
		stopThread = false
		if A1 == 1 then sampSetCurrentDialogEditboxText(ini1.Settings[A2]) end
		if A1 == 4 then sampSetCurrentDialogEditboxText(A2) end
		repeat
			wait(0)
			local result, button, list, input = sampHasDialogRespond(0)
			if result then
				if A1 == 0 then
					if button == 1 then
						Key = { [1] = "Key1", [2] = "Key2", [3] = "GPSkd", [6] = "FontName", [7] = "FontSize", [8] = "FontFlag" }
						if Key[list] ~= nil then
							DialogText(1, Key[list])
						else
							DialogText(0)
						end
					end
				end
				if A1 == 1 then
					if button == 1 and #input > 0 and A2 ~= nil then 
						ini1.Settings[A2] = input
						inicfg.save(ini1, adress.general)
						font = renderCreateFont(ini1.Settings.FontName, ini1.Settings.FontSize, ini1.Settings.FontFlag)
					end
					DialogText(0)
				end
				if A1 == 2 then
					if button == 1 and #input > 0 then
						local file = io.open(adress.binder, "a")	
						file:write(input.."\n")
						file:flush()
						io.close(file)
					end
				end
				if A1 == 4 then
					if button == 1 and #input > 0 then
						local file = io.open(adress.binder, "r")
						local fileText = ""
						if file ~= nil then
							for line in file:lines() do
								if line == A2 or AnsiToUtf8(line) == A2 then
									line = input
								end
								fileText = fileText..line.."\n"
							end	
							io.close(file)
						end
						file = io.open(adress.binder, "w") 
						file:write(fileText)
						file:flush()
						io.close(file)
					end
				end
			end
		until not sampIsDialogActive() or stopThread
	end)
end

function DialogNoob(int)
	if int == 1 then
		stopThread = true
		local text = ""
		Ndialog = {}
		NdialogInput = {}
		for id = 0, 999 do
			if sampIsPlayerConnected(id) then
				local score = sampGetPlayerScore(id)
				if score == 1 then
					local name = sampGetPlayerNickname(id)
					NdialogInput[#NdialogInput + 1] = id
					text = text..name.."("..id..")\t"..(noobQuest[name] ~= nil and noobQuest[name] or ' ')..'\n'
				end
			end
		end
		sampShowDialog(2894, "Новички сервера", text, "Выбрать", "Закрыть", 4)
		lua_thread.create(function()
			wait(100)
			stopThread = false
			repeat
				wait(0)
				local result, button, list, input = sampHasDialogRespond(2894)
				if result and sampGetDialogCaption() == "Новички сервера"  then
					if button == 1 and NdialogInput[list + 1] ~= nil then
						NdialogID = NdialogInput[list + 1]
						QuestRead = 1
						sampSendChat("/quest")
					end
				end
			until not sampIsDialogActive() or stopThread
		end)
	end
end

function Click(font, text, posX, posY)
   renderFontDrawText(font, "{ebf0f7}"..text, posX, posY, 0xFFFFFFFF)
   local textLenght = renderGetFontDrawTextLength(font, text)
   local textHeight = renderGetFontDrawHeight(font)
   local curX, curY = getCursorPos()
   if curX >= posX and curX <= posX + textLenght and curY >= posY and curY <= posY + textHeight and control then
   	 renderFontDrawText(font, "{6ab1ff}"..text, posX, posY, 0xFFFFFFFF)	
     if mover.hit(posX, posY, textLenght, textHeight) then
       return true
     end
   end
end

function isTaxi()
	if (isCharInModel(PLAYER_PED, 420) or isCharInModel(PLAYER_PED, 438) or isCharInModel(PLAYER_PED, 405) or isCharInModel(PLAYER_PED, 560) or isCharInModel(PLAYER_PED, 402)) and getDriverOfCar(getCarCharIsUsing(playerPed)) == playerPed then 
		local Vehicle = storeCarCharIsInNoSave(PLAYER_PED)
		local Color1, Color2 = getCarColours(Vehicle)
		if Color1 == 6 then
			return true
		else
			return false
		end
	else 
		return false 
	end
end

utf8({ "sampShowDialog" }, "Utf8ToAnsi")
utf8({ "sampSendChat" }, "Utf8ToAnsi")
utf8({ "sampAddChatMessage" }, "Utf8ToAnsi")
utf8({ "sampSetCurrentDialogEditboxText" }, "Utf8ToAnsi")
utf8({ "sampSendDialogResponse" }, "Utf8ToAnsi")
utf8({ "sampHasDialogRespond" }, nil, "AnsiToUtf8")
utf8({ "sampGetDialogCaption" }, nil, "AnsiToUtf8")
utf8({ "renderFontDrawText" }, "Utf8ToAnsi")
utf8({ "renderGetFontDrawTextLength" }, "Utf8ToAnsi")
utf8({ "sampev", "onShowDialog" }, "AnsiToUtf8", "Utf8ToAnsi")
utf8({ "sampev", "onServerMessage" }, "AnsiToUtf8", "Utf8ToAnsi")
end

---- TruckHUD, версия 27.07.2026
function modules.truck()
local inicfg = require "inicfg"
local dlstatus = require("moonloader").download_status
local vkeys = require "lib.vkeys"
local ffi = require("ffi")
ffi.cdef [[ bool SetCursorPos(int X, int Y); ]]

local encoding = require "encoding"
encoding.default = "CP1251"
local u8 = encoding.UTF8

function try(f, catch_f)
  local status, exception = pcall(f)
  if not status then
    catch_f(exception)
  end
end

------- 3d text
local id_3D_text = os.time()
local what_is_uploaded = {[0] = "Нет", [1] = "Нефть", [2] = "Уголь", [3] = "Дерево"}
local texts_of_reports = {
    ["n1"] = "Нефтезаводе №1",
    ["n2"] = "Нефтезаводе №2",
    ["y1"] = "Складе Угля №1",
    ["y2"] = "Складе Угля №2",
    ["l1"] = "Лесопилке №1",
    ["l2"] = "Лесопилке №2",
    ["lsn"] = "Нефть в ЛС",
    ["lsy"] = "Уголь в ЛС",
    ["lsl"] = "Дерево в ЛС",
    ["sfn"] = "Нефть в СФ",
    ["sfy"] = "Уголь в СФ",
    ["sfl"] = "Дерево в СФ"
}
local dop_chat_light = {
    "Нефтезавод №1", "Нефтезавод №2", "Склад Угля №1", "Склад Угля №2", "Лесопилку №1", "Лесопилку №2", "Нефть в Порт ЛС", "Нефть в Порт СФ", "Уголь в Порт ЛС", "Уголь в Порт СФ", "Дерево в Порт ЛС", "Дерево в Порт СФ", " в Порт ЛС", " в Порт СФ"
}
for k,v in pairs(texts_of_reports) do
    dop_chat_light[#dop_chat_light+1] = v
end

local find_3dText = {
    ["n1"] = "Нефтезавод №1.*Цена груза: 0.(%d+)",
    ["n2"] = "Нефтезавод №2.*Цена груза: 0.(%d+)",
    ["y1"] = "Склад угля №1.*Цена груза: 0.(%d+)",
    ["y2"] = "Склад угля №2.*Цена груза: 0.(%d+)",
    ["l1"] = "Лесопилка №1.*Цена груза: 0.(%d+)",
    ["l2"] = "Лесопилка №2.*Цена груза: 0.(%d+)",
    ["ls"] = "Порт ЛС.*Нефть: 0.(%d+).*Уголь: 0.(%d+).*Дерево: 0.(%d+)",
    ["sf"] = "Порт СФ.*Нефть: 0.(%d+).*Уголь: 0.(%d+).*Дерево: 0.(%d+)"
}

local menu = {
    [1] = {[1] = "TruckHUD: {06940f}ON", [2] = "TruckHUD: {d10000}OFF", run = false},
    [2] = {[1] = "Load/Unload: {06940f}ON", [2] = "Load/Unload: {d10000}OFF", run = false},
    [3] = {[1] = "Авто-Доклад: {06940f}ON", [2] = "Авто-Доклад: {d10000}OFF", run = false},
    [4] = {[1] = "SMS » Serhiy_Rubin[777]", [2] = "Режим пары: {d10000}OFF", run = false},
    [5] = {[1] = "Соло-Чекер: ", [2] = "Соло-Чекер: ", run = false},
    [6] = {[1] = "Дальнобойщики онлайн", [2] = "Дальнобойщики онлайн", run = false},
    [7] = {[1] = "Дальнобойщики со скриптом", [2] = "Дальнобойщики со скриптом", run = false},
    [8] = {[1] = "Настройки", [2] = "Настройки", run = false},
    [9] = {[1] = "Мониторинг цен", [2] = "Мониторинг цен", run = false},
    [10] = {[1] = "Купить груз", [2] = "Купить груз", run = false},
    [11] = {[1] = "Продать груз", [2] = "Продать груз", run = false},
    [12] = {[1] = "Восстановить груз", [2] = "Восстановить груз", run = false}
}


local pair_afk_stop = {
    player_live = 0,
    pair_live = 0,
    auto_stop = 0
}


local pair_mode, sms_pair_mode, report_text, pair_mode_id, pair_mode_name, BinderMode = false, "", "", -1, "Нет", true

local script_run, control, auto, autoh, wait_auto, pos = false, false, false, true, 0, {[1] = false, [2] = false, [3] = false}

local price_frozen, timer, antiflood, current_load, load_location, unload_location = false, 0, 0, 0, false, false

local my_nick, server, timer_min, timer_sec, workload = "", "", 0, 0, 0

local mon_life, mon_time, mon_ctime = 0, 0, 0

local prices_3dtext_pos = {}
local prices_3dtext_id = {}
local prices_3dtext = { n1 = 0, n2 = 0, y1 = 0, y2 = 0, l1 = 0, l2 = 0, lsn = 0, lsy = 0, lsl = 0, sfn = 0, sfy = 0, sfl = 0 }
local prices_mon = { n1 = 0, n2 = 0, y1 = 0, y2 = 0, l1 = 0, l2 = 0, lsn = 0, lsy = 0, lsl = 0, sfn = 0, sfy = 0, sfl = 0 }
local prices_smon = { n1 = 0, n2 = 0, y1 = 0, y2 = 0, l1 = 0, l2 = 0, lsn = 0, lsy = 0, lsl = 0, sfn = 0, sfy = 0, sfl = 0 }

local delay, d = {chatMon = 0, chat = 0, skill = -1, mon = 0, load = 0, unload = 0, sms = 0, dir = 0, paycheck = 0, boostinfo = 0}, {[3] = ""}
local pickupLoad = {
    [1] = {251.32167053223, 1420.3039550781, 11.5}, -- N1
    [2] = {839.09020996094, 880.17510986328, 14.3515625}, -- Y1
    [3] = {-1048.6430664063, -660.54699707031, 33.012603759766}, -- N2
    [4] = {-2913.8544921875, -1377.0952148438, 12.762256622314}, -- y2
    [5] = {-1963.6184082031, -2438.9055175781, 31.625}, -- l2
    [6] = {-457.45620727539, -53.193939208984, 60.938865661621} -- l1
}
local newMarkers = {}
local pair_table = {}
local pair_timestamp = 0
local pair_status = 0
local response_timestamp = 0
local transponder_delay = 500
local ScriptTerminate = false
local msk_timestamp = 0
local responce_delay = 0
local timer_secc = 0
local base = {}
local payday = 0
local chat_mon = {}
local _3dTextplayers = {}
local live = os.time()

--- pair mode new
parking_pair = {
    {
        [1] = { 251.32167053223, 1420.3039550781, 11.5, 15.0 }, -- N1
        [2] = { -1048.6430664063, -660.54699707031, 33.012603759766, 10.0 } -- N2
    },
    {
        [1] = { 839.09020996094, 880.17510986328, 14.3515625, 15.0 }, -- У1
        [2] = { -2913.8544921875, -1377.0952148438, 12.762256622314, 25.0 } -- У2
    },
    {
        [1] = { -457.45620727539, -53.193939208984, 60.938865661621, 15.0 }, -- Л1
        [2] = { -1963.6184082031, -2438.9055175781, 31.625, 25.0 } -- Л2
    },
    {
        [1] = { 2507.0256, -2234.2151, 13.5469, 30.0 }, -- ЛС
        [2] = { -1731.5022, 118.8936, 3.5547, 30.0 } -- СФ
    }
}
pair_ready = false
player_ready = false

location_pos = {
    ["Нефть 1"] = {x = 256.02127075195, y = 1414.8492431641, z = 10.232398033142},
    ["Уголь 1"] = {x = 832.10766601563, y = 864.03668212891, z = 11.643839836121},
    ["Лес 1"] = {x = -448.91455078125, y = -65.951385498047, z = 58.959014892578},
    ["Нефть 2"] = {x = -1046.7521972656, y = -670.66937255859, z = 31.885597229004},
    ["Уголь 2"] = {x = -2913.8544921875, y = -1377.0952148438, z = 10.762256622314},
    ["Лес 2"] = {x = -1978.8649902344, y = -2434.9421386719, z = 30.192840576172},
    ["Порт ЛС"] = {x = 2507.02, y = -2234.05, z = 13.55},
    ["Порт СФ"] = {x = -1731.5022, y = 118.8936, z = 3.5547},
    ["Аренда"] = {x = 2239.8333, y = 2779.6016, z = 10.8203}
}
location_keys = {
    ["n1"] = {x = 256.02127075195, y = 1414.8492431641, z = 10.232398033142, },
    ["y1"] = {x = 832.10766601563, y = 864.03668212891, z = 11.643839836121},
    ["l1"] = {x = -448.91455078125, y = -65.951385498047, z = 58.959014892578},
    ["n2"] = {x = -1046.7521972656, y = -670.66937255859, z = 31.885597229004},
    ["y2"] = {x = -2913.8544921875, y = -1377.0952148438, z = 10.762256622314},
    ["l2"] = {x = -1978.8649902344, y = -2434.9421386719, z = 30.192840576172},
    ["ls"] = {x = 2507.02, y = -2234.05, z = 13.55},
    ["sf"] = {x = -1731.5022, y = 118.8936, z = 3.5547}
}
cargo_replace = { "n", "y", "l" }

binder_mode_sms = false

stop_downloading_1, stop_downloading_2, stop_downloading_3, stop_downloading_4, stop_downloading_5 = false, false, false, false, false

threads = {}
threads_save = {}
afk_solo_message_false = 0

function main()
    if not isSampLoaded() or not isSampfuncsLoaded() then return end
    while not isSampAvailable() do wait(0) end

    try(function()
        sampev = require "lib.samp.events"
    end, function(e)
        sampAddChatMessage(">> TruckHUD: Отсутствует модуль 'samp.events'  (SAMP.lua)", 0xff0000)
        sampAddChatMessage(">> Официальная страница TruckHUD: https://vk.com/rubin.mods",0xff0000)
        thisScript():unload()
    end)
    loadEvents()
    loadPtt()

    repeat wait(0) until sampGetCurrentServerName() ~= "SA-MP"
    repeat wait(0) until sampGetCurrentServerName():find("Samp%-Rp.Ru") or sampGetCurrentServerName():find("SRP")

    local _, my_id = sampGetPlayerIdByCharHandle(PLAYER_PED)
    my_nick = sampGetPlayerNickname(my_id)
    server = sampGetCurrentServerName():gsub("|", "")
    server =
        (server:find("02") and "Two" or
        (server:find("Revo") and "Revolution" or
            (server:find("Legacy") and "Legacy" or (server:find("Classic") and "Classic" or
        (server:find("Zero Two") and "Two" or
        (server:find("TEST") and "TEST" or
        (server:find("Renaissance") and "Renaissance" or 
        (server:find("Home") and "Home" or "" ))))))))
    if server == "" then
        thisScript():unload()
    end
    AdressConfig = string.format("%s\\moonloader\\config ", getGameDirectory())
    AdressFolder = string.format("%s\\moonloader\\config\\TruckHUD", getGameDirectory())
    AdressJson = string.format("%s\\moonloader\\config\\TruckHUD\\%s-%s.json", getGameDirectory(), server, my_nick)

    if not doesDirectoryExist(AdressConfig) then
        createDirectory(AdressConfig)
    end
    if not doesDirectoryExist(AdressFolder) then
        createDirectory(AdressFolder)
    end
    settings_load()
    lua_thread.create(get_time)
    logAvailable()
    for k,v in pairs(prices_mon) do
        prices_mon[k] = inifiles.tmonitor[k]
    end
    mon_time = inifiles.tmonitor.time

    menu[3].run = inifiles.Settings.Report
    font = renderCreateFont(inifiles.Render.FontName, inifiles.Render.FontSize, inifiles.Render.FontFlag)

    --gmap area
    lua_thread.create(transponder)
    lua_thread.create(fastmap)
    lua_thread.create(renderTruckers)
    lua_thread.create(luChecker.checker)
    lua_thread.create(doCruise)

    platinum_check()

    repeat
        wait(0)
    until msk_timestamp ~= 0
    while true do
        wait(0)
        if os.time() - live > 3 then
            afk_solo_message_false = os.time()
        end
        live = os.time()
        logAvailable()
        doControl()
        doSendCMD()
        doDialog()
        doPair()
        doPickup()
        doPtt()
        if script_run then
            if not sampIsScoreboardOpen() and sampIsChatVisible() and not isKeyDown(116) and not isKeyDown(121) and fastmapshow == nil then
                doPair_G()
                doRenderStats()
                doRenderMon()
                doRenderBind()
            end
        end
    end
end

maxload_int = 0
function maxload()
    if maxload_int == 0 then
        addChatMessage("Пересядь в фуру чтобы понять сколько груза брать!")
    else
        sampSendChat("/truck load "..maxload_int)
    end
end

function settings_load()
    wait(0)
    local x1, y1 = convertGameScreenCoordsToWindowScreenCoords(14.992679595947, 274.75)
    local x2, y2 = convertGameScreenCoordsToWindowScreenCoords(146.17861938477, 345.91665649414)
    local x3, y3 = convertGameScreenCoordsToWindowScreenCoords(529.42901611328, 158.08332824707)
    defaultMon =
[[!mn!Скилл: {FFFFFF}!skill! [!skill_poc!%] [!skill_reys!]!n!Ранг: {FFFFFF}!rang! [!rang_poc!%] [!rang_reys!]!n!!mn!Зарплата:{FFFFFF} !zp_hour!/!max_zp!!n!Прибыль: {FFFFFF}!profit!!n!Рейсы: {FFFFFF}!reys_hour!/!reys_day! [!left_reys!] ]]
        home = { X1 = x1, Y1 = y1, X2 = x2, Y2 = y2 }
        local table_std = {
            Settings = {
                binder_sms_mode = false,
                auto_load_unload_kd_pair_use = true,
                TruckRender = true,
                Cruise = false,
                chat_in_truck = false,
                blacklist_inversion = false,
                pairinfo = true,
                transponder = false, -- у автора true: отправляет ник и координаты на th.deadpoo.net
                fastmap = true,
                ad = true,
                AutoWait = true,
                highlight_jf = true,
                Stop = false,
                ChatOFF = false,
                ChatDoklad = false,
                X1 = x1,
                Y1 = y1,
                X2 = x2,
                Y2 = y2,
                X3 = x3,
                Y3 = y3,
                AutoOFF = false,
                Tuning = true,
                Report = true,
                Key = 90,
                Key1 = "VK_RBUTTON",
                Key2 = "VK_Z",
                Key3 = "VK_LBUTTON",
                Key4 = 'VK_LSHIFT',
                Binder = true,
                SMSpara = false,
                ColorPara = "ff9900",
                LightingPara = true,
                LightingPrice = true,
                girl = false,
                pickup = true,
                markers = false,
                stats_text = defaultMon,
                renderTruck = true,
                AutoClear = true,
                NewPairMSG = true,
                luCheckerCargo = 0
            },
            Render = {
                FontName = "Segoe UI",
                FontSize = 10,
                FontFlag = 9,
                Color1 = "6ab1ff",
                Color2 = "FFFFFF",
                look = 1
            },
            Trucker = {
                Skill = 1,
                ReysSkill = 0,
                Rank = 1,
                ReysRank = 0,
                ProcSkill = 100.0,
                ProcRank = 100.0,
                MaxZP = 197000
            },
            Price = {
                Load = 500,
                UnLoad = 800
            },
            tmonitor = {
                time = 0,
                n1 = 0, n2 = 0, y1 = 0, y2 = 0, l1 = 0, l2 = 0, lsn = 0, lsy = 0, lsl = 0, sfn = 0, sfy = 0, sfl = 0
            },
            binder = { '/r На месте', '/r Загружаюсь', '/r Задержусь', '/r Разгружаюсь' },
            binder_sms = { '/sms !ИдПары На месте', '/sms !ИдПары Загружаюсь', '/sms !ИдПары Задержусь', '/sms !ИдПары Разгружаюсь' },
            blacklist = {},
            version = thisScript().version,
            platinum = {
                status = false,
                time = 0
            },
            boostinfo = {
                pay = 1.0,
                exp = 1.0,
                date = 0
            }
        }
    if not doesFileExist(AdressJson) then
        local file, error = io.open(AdressJson, "w")
        if file ~= nil then
            file:write(encodeJson(table_std))
            file:flush()
            io.close(file)
        else
            sampAddChatMessage(error, -1)
        end
    end

    local readJson = function()
        local file, error = io.open(AdressJson, "r")
        if file then
            local fileText = file:read("*a")
            inifiles = decodeJson(fileText)
            if inifiles["version"] == nil then
                inifiles = decodeJson(u8(fileText))
                inifiles["version"] = thisScript().version
                os.remove(AdressJson)
                addChatMessage("Конфиг был перезаписан в UTF-8!")
                local file, error = io.open(AdressJson, "w")
                if file ~= nil then
                    file:write(encodeJson(inifiles))
                    file:flush()
                    io.close(file)
                end
            else
                inifiles["version"] = thisScript().version
            end
            if inifiles == nil then
                sampAddChatMessage("[TruckHUD] Ошибка чтения конфига! Сбрасываю конфиг!", 0xff0000)
                local file, error = io.open(AdressJson, "w")
                if file ~= nil then
                    file:write(encodeJson(table_std))
                    file:flush()
                    io.close(file)
                end
            end
            io.close(file)
        end
    end
    local result = pcall(readJson)
    if not result then
        sampAddChatMessage("[TruckHUD] Ошибка чтения конфига! Сбрасываю конфиг!", 0xff0000)
        local file, error = io.open(AdressJson, "w")
        if file ~= nil then
            file:write(encodeJson(table_std))
            file:flush()
            io.close(file)
        end
    end


    if inifiles ~= nil then
        if error_ini ~= nil then
            sampAddChatMessage("[TruckHUD] Конфиг был успешно загружен!", 0xff0000)
            error_ini = nil
        end
        -- старый вид по умолчанию (синий курсив) один раз меняем на новый; свои цвета и шрифт игрока не трогаем
        local old = inifiles.Render
        if old and old.look == nil then
            if tonumber(old.FontFlag) == 15 then old.FontFlag = 9 end
            if tostring(old.Color1):lower() == "2f72f7" then old.Color1 = "6ab1ff" end
        end
        for k,v in pairs(table_std) do
            if inifiles[k] == nil then
                inifiles[k] = v
            end
            if k ~= "binder" and k ~= "binder_sms" and type(v) == "table" then
                for i, s in pairs(v) do
                    if inifiles[k][i] == nil then
                        inifiles[k][i] = s
                    end
                end
            end
        end
        settings_save()
    else
        error_ini = true
        sampAddChatMessage("[TruckHUD] Ошибка чтения конфига! Пробую ещё раз прочесть", 0xff0000)
        settings_load()
    end
end

function settings_save()
    local file, error = io.open(AdressJson, "w")
    if file ~= nil then
        file:write(encodeJson(inifiles))
        file:flush()
        io.close(file)
    else
        sampAddChatMessage(error, -1)
    end
end

function doControl()
    if
        isKeyDown(vkeys[inifiles.Settings.Key1]) and
            (isTruckCar() or (isKeyDown(vkeys[inifiles.Settings.Key2] or pos[1] or pos[2] or pos[3]))) and
            not sampIsDialogActive() and
            not sampIsScoreboardOpen()
    then
        dialogActiveClock = os.time()
        sampSetCursorMode(3)
        if not control then
            panel:center()
        end
        control = true
        panel:open()
        panel:box("TRUCK", "Дальнобойщик")
        local icons = { "TABLE", "RANDOM", "BULLHORN", "USERS", "SEARCH", "PHONE", "MARKER", "COG", "MONEY", "DOWNLOAD", "UPLOAD", "HISTORY" }
        for _, i in ipairs({ 1, 2, 3, 4, 5, 10, 11, 12, 9, 6, 7, 8 }) do
            if i == 10 then panel:section("BASKET", "Груз") end
            if i == 6 then panel:section("USERS", "Дальнобойщики") end
            local string_render = menu[i].run and menu[i][1] or menu[i][2]
            if i == 5 then
                local text = { "{d10000}OFF", "{06940f}Нефть", "{06940f}Уголь", "{06940f}Дерево", "{06940f}Все" }
                if text[inifiles.Settings.luCheckerCargo+1] ~= nil then
                    string_render = string.format("%s%s", string_render, text[inifiles.Settings.luCheckerCargo+1])
                end
            end
            -- «название: {цвет}состояние» показываем в двух колонках, цвета светлее: фон темный
            local title, state = string_render:match("^(.-): ({.+)$")
            state = state and state:gsub("06940f", "6bcc5e"):gsub("d10000", "ff6b5e")
            local pressed = panel:row("menu"..i, icons[i], title or string_render, state, i == 4 and pair_mode and { { "stop", "TIMES", "ff6b5e" } } or nil)
            if pressed == "stop" then
                pair_mode = false
                menu[4].run = false
            elseif pressed then
                if i == 1 then
                    script_run = not script_run
                    if script_run then
                        delay.paycheck = 1
                    end
                    menu[i].run = script_run
                end
                if i == 2 then
                    auto = not auto
                    menu[i].run = auto
                end
                if i == 3 then
                    inifiles.Settings.Report = not inifiles.Settings.Report
                    settings_save()
                    menu[i].run = inifiles.Settings.Report
                end
                if i == 4 then
                    if pair_mode then
                        sampSetChatInputText("/sms " .. pair_mode_id .. " ")
                        sampSetChatInputEnabled(true)
                    else
                        ShowDialog1(8)
                    end
                end
                if i == 5 then
                    inifiles.Settings.luCheckerCargo = inifiles.Settings.luCheckerCargo + 1
                    if inifiles.Settings.luCheckerCargo >= 5 then
                        inifiles.Settings.luCheckerCargo = 0
                    end
                    luChecker.load_position.x, luChecker.load_position.y, luChecker.load_position.z = 7777.0, 7777.0, 7777.0
                    settings_save()
                end
                if i == 6 then
                    delay.dir = 1
                end
                if i == 7 and script_run then
                    lua_thread.create(showTruckers)
                end
                if i == 8 then
                    ShowDialog1(1)
                end
                if i == 9 then
                    sampSendChat("/truck mon")
                end
                if i == 10 then
                    maxload()
                end
                if i == 11 then
                    sampSendChat("/truck unload")
                end
                if i == 12 then
                    sampSendChat("/truck trailer")
                end
            end
        end
        if panel:home(mover.away(inifiles.Settings, home)) then
            for k, v in pairs(home) do inifiles.Settings[k] = v end
            placed = true
        end
    else
        panel:hide()
        if control and not isKeyDown(vkeys[inifiles.Settings.Key1]) and not pos[1] and not pos[2] and not pos[3] then
            control = false
            if placed then
                placed = false
                settings_save()
            end
            sampSetCursorMode(0)
        end
    end
end

function doSendCMD()
    local ms = math.ceil(os.clock() * 1000 - antiflood)
    if ms >= 1150 then
        if delay.mon == 1 then
            sampSendChat("/truck mon")
            delay.mon = 2
        end
        if delay.mon == 0 then
            if delay.chat == 1 then
                sampSendChat("/jf chat " .. report_text)
                delay.chat = 2
            end
            if delay.chat == 0 then
                if delay.chatMon == 1 then
                    sampSendChat("/jf chat " .. SendMonText)
                    delay.chatMon = 2
                end
                if delay.chatMon == 0 then
                    if delay.sms == 1 then
                        sampSendChat("/sms " .. pair_mode_id .. " " .. sms_pair_mode)
                        delay.sms = 2
                    end
                    if delay.sms == 0 then
                        if delay.load == 1 then
                            maxload()
                            delay.load = 2
                        end
                        if delay.load == 0 then
                            if delay.unload == 1 then
                                sampSendChat("/truck unload")
                                delay.unload = 2
                            end
                            if delay.unload == 0 then
                                if delay.dir == 1 then
                                    sampSendChat("/dir")
                                    delay.dir = 2
                                end
                                if delay.dir == 0 then
                                    if delay.skill == 1 then
                                        sampSendChat("/jskill")
                                        delay.skill = 2
                                    end
                                    if delay.skill == 0 then
                                        if delay.paycheck == 1 then
                                            sampSendChat("/paycheck")
                                            delay.paycheck = 2
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

function doDialog()
    local result, button, list, input = sampHasDialogRespond(222)
    local caption = sampGetDialogCaption()
    if caption:find('Truck%-HUD: Блокировка') then
        if result then
            doLocalBlock(button, list, input, caption)
        end
    end
    if string.find(caption, 'Truck%-HUD: Настройки') then
        if result and button == 1 then
            if dialogLine ~= nil and dialogLine[list + 1] ~= nil then
                local str = dialogLine[list + 1]
                if str:find("TruckHUD") then
                    script_run = not script_run
                    if script_run then
                        delay.paycheck = 1
                    end
                    menu[1].run = script_run
                    ShowDialog1(1)
                end
                if str:find("Сменить позицию статистики с таймером") then
                    wait(100)
                    pos[1] = true
                end
                if str:find("Сменить позицию мониторинга цен") then
                    wait(100)
                    pos[2] = true
                end
                if str:find("Сменить позицию биндера") then
                    wait(100)
                    pos[3] = true
                end
                if str:find("Доклады по клику на цены") then
                    inifiles.Settings.binder_sms_mode = not inifiles.Settings.binder_sms_mode
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Редактировать формат статистики") then
                    editbox_stats = true
                    ShowDialog1(9)
                end
                if str:find("Cruise Control") then
                    if str:find("Кнопка") then
                        ShowDialog1(4, 4)
                    else
                        inifiles.Settings.Cruise = not inifiles.Settings.Cruise
                        if inifiles.Settings.Cruise then
                            sampAddChatMessage('Для активации когда едете нажмите '..inifiles.Settings.Key4:gsub('VK_', '')..'. Чтобы отключить нажмите W.', -1)
                        end
                        settings_save()
                        ShowDialog1(1)
                    end
                 end
                if str:find("Информация о напарнике на HUD") then
                    inifiles.Settings.pairinfo = not inifiles.Settings.pairinfo
                    settings_save()
                    ShowDialog1(9)
                end
                if str:find("Доклады в рацию") then
                    inifiles.Settings.Report = not inifiles.Settings.Report
                    menu[3].run = inifiles.Settings.Report
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Доклады от") then
                    inifiles.Settings.girl = not inifiles.Settings.girl
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Авто загрузка/разгрузка") then
                    auto = not auto
                    menu[2].run = auto
                    ShowDialog1(1)
                end
                if str:find("Учитывать КД напарника") then
                    inifiles.Settings.auto_load_unload_kd_pair_use = not inifiles.Settings.auto_load_unload_kd_pair_use
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Режим авто загрузки/разгрузки") then
                    inifiles.Settings.AutoOFF = not inifiles.Settings.AutoOFF
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Информация на фурах дальнобойщиков") then
                    inifiles.Settings.TruckRender = not inifiles.Settings.TruckRender
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Убрать тюнинг колес с фур") then
                    inifiles.Settings.Tuning = not inifiles.Settings.Tuning
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Биндер") then
                    inifiles.Settings.Binder = not inifiles.Settings.Binder
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Режим пары ") then
                    if pair_mode then
                        pair_mode = false
                        menu[4].run = false
                        ShowDialog1(9)
                    else
                        ShowDialog1(8)
                    end
                end
                if str:find("Соло") then
                    inifiles.Settings.luCheckerCargo = inifiles.Settings.luCheckerCargo + 1
                    if inifiles.Settings.luCheckerCargo >= 5 then
                        inifiles.Settings.luCheckerCargo = 0
                    end
                    luChecker.load_position.x, luChecker.load_position.y, luChecker.load_position.z = 7777.0, 7777.0, 7777.0
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Доклады в SMS") then
                    inifiles.Settings.SMSpara = not inifiles.Settings.SMSpara
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Подсветка напарника в чате") then
                    inifiles.Settings.LightingPara = not inifiles.Settings.LightingPara
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Остановка фуры после разгрузки") then
                    inifiles.Settings.Stop = not inifiles.Settings.Stop
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Синхронизация") then
                    inifiles.Settings.transponder = not inifiles.Settings.transponder
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Карта с позицией") then
                    inifiles.Settings.fastmap = not inifiles.Settings.fastmap
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Скрывать чат профсоюза") then
                    inifiles.Settings.ChatOFF = not inifiles.Settings.ChatOFF
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("только в фуре") then
                    inifiles.Settings.chat_in_truck = not inifiles.Settings.chat_in_truck
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Отправка мониторинга в чат") then
                    inifiles.Settings.ChatDoklad = not inifiles.Settings.ChatDoklad
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Выделение Портов") then
                    inifiles.Settings.highlight_jf = not inifiles.Settings.highlight_jf
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Выделение цены") then
                    inifiles.Settings.LightingPrice = not inifiles.Settings.LightingPrice
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Цвет подсветки напарника") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(
                            2,
                            dialogTextToList[list + 1],
                            inifiles.Settings.ColorPara,
                            true,
                            "Settings",
                            "ColorPara"
                        )
                    end
                end
                if str:find("Platinum VIP") then
                    inifiles.platinum.status = not inifiles.platinum.status
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Шрифт") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(2, dialogTextToList[list + 1], inifiles.Render.FontName, true, "Render", "FontName")
                    end
                end
                if str:find("Размер") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(
                            2,
                            dialogTextToList[list + 1],
                            inifiles.Render.FontSize,
                            false,
                            "Render",
                            "FontSize"
                        )
                    end
                end
                if str:find("Стиль") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(
                            2,
                            dialogTextToList[list + 1],
                            inifiles.Render.FontFlag,
                            false,
                            "Render",
                            "FontFlag"
                        )
                    end
                end
                if str:find("Цвет первый") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(2, dialogTextToList[list + 1], inifiles.Render.Color1, true, "Render", "Color1")
                    end
                end
                if str:find("Цвет второй") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(2, dialogTextToList[list + 1], inifiles.Render.Color2, true, "Render", "Color2")
                    end
                end
                if str:find("Цена авто%-загрузки") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(2, dialogTextToList[list + 1], inifiles.Price.Load, false, "Price", "Load")
                    end
                end
                if str:find("Цена авто%-разгрузки") then
                    if dialogTextToList[list + 1] ~= nil then
                        ShowDialog1(2, dialogTextToList[list + 1], inifiles.Price.UnLoad, false, "Price", "UnLoad")
                    end
                end
                if str:find("Кнопка отображения меню") then
                    ShowDialog1(4, 1)
                end
                if str:find("Задержка") then
                    inifiles.Settings.AutoWait = not inifiles.Settings.AutoWait
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Кнопка для работы без фуры") then
                    ShowDialog1(4, 2)
                end
                if str:find("Кнопка для отображения карты") then
                    ShowDialog1(4, 3)
                end
                if str:find("Локальная блокировка участников") then
                    LocalBlock(1)
                end
                if str:find("Уведомления когда Вас установили напарником") then
                    inifiles.Settings.NewPairMSG = not inifiles.Settings.NewPairMSG
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Авто%-Очистка неиспользуемой памяти скрипта") then
                    inifiles.Settings.AutoClear = not inifiles.Settings.AutoClear
                    settings_save()
                    ShowDialog1(1)
                end
                if str:find("Очистить неиспользуемую память скрипта") then
                    local mem_do = string.format('%0.2f MB', (tonumber(gcinfo()) / 1000))
                    collectgarbage("step")
                    sampAddChatMessage('Памяти очищена. Было: '..mem_do..'. Стало: '..string.format('%0.2f MB', (tonumber(gcinfo()) / 1000)), -1)
                    ShowDialog1(1)
                end
                if str:find("Подробная статистика") then
                    ShowStats(1)
                end
                if str:find("Контакты автора") then
                    ShowDialog1(3)
                end
                if str:find("Перезагрузка скрипта") then
                    thisScript():reload()
                end
            end
        end
    end
    if caption == "Truck-HUD: Изменение настроек" then
        if d[7] then
            d[7] = false
            sampSetCurrentDialogEditboxText(inifiles[d[5]][d[6]])
        end
        if result then
            if button == 1 then
                local gou = (d[4] and (#input > 0 and true or false) or (input:find("%d+") and true or false))
                if gou then
                    d[3] = (d[4] and tostring(input) or tonumber(input))
                    inifiles[d[5]][d[6]] = d[3]
                    settings_save()
                    if d[5]:find("Render") then
                        renderReleaseFont(font)
                        font =
                            renderCreateFont(
                            inifiles.Render.FontName,
                            inifiles.Render.FontSize,
                            inifiles.Render.FontFlag
                        )
                    end
                    ShowDialog1(1)
                else
                    ShowDialog1(d[1], d[2], d[3], d[4], d[5], d[6])
                end
            else
                ShowDialog1(1)
            end
        end
    end
    if caption == "Truck-HUD: Редактор HUD" then
        if result then
            if button == 1 then
                local text = getClipboardText()
                if #text > 1 then
                    inifiles.Settings.stats_text = text
                    settings_save()
                else
                    inifiles.Settings.stats_text = defaultMon
                    settings_save()
                end
            end
            ShowDialog1(1)
        end
    end
    if caption == "Truck-HUD: Контакты автора" then
        if result then
            if button == 1 then
                if list == 0 then
                    setClipboardText("Serhiy_Rubin")
                end
                if list == 1 then
                    setClipboardText("https://vk.com/id353828351")
                end
                if list == 2 then
                    setClipboardText("https://vk.com/club161589495")
                end
                if list == 3 then
                    setClipboardText("serhiyrubin")
                end
                if list == 4 then
                    setClipboardText("Serhiy_Rubin#3391")
                end
                ShowDialog1(3)
            else
                ShowDialog1(1)
            end
        end
    end
    if caption == 'Truck-HUD: Биндер' then
        if result then
            if button == 1 and #input > 0 then
                if d[2] == 1 then
                    if not binder_mode_sms then
                        inifiles.binder[#inifiles.binder + 1] = input
                    else
                        inifiles.binder_sms[#inifiles.binder_sms + 1] = input
                    end
                    settings_save()
                elseif d[2] == 2 then
                    if not binder_mode_sms then
                        inifiles.binder[d[3]] = input
                    else
                        inifiles.binder_sms[d[3]] = input
                    end
                    settings_save()
                end
            end
        end
    end
    if caption == "Truck-HUD: Статистика" then
        if result then
           WhileShowStats(button, list)
        end
    end
    if caption == "Truck-HUD: Режим пары" then
        if result then
            if button == 1 then
                if string.find(input, "(%d+)") then
                    pair_mode_id = tonumber(string.match(input, "(%d+)"))
                    if sampIsPlayerConnected(pair_mode_id) then
                        error_message(1, '')
                        para_message_send = nil
                        pair_mode_name = sampGetPlayerNickname(pair_mode_id)
                        menu[4][1] = "SMS » " .. pair_mode_name .. "[" .. pair_mode_id .. "]"
                        pair_mode = true
                        menu[4].run = true
                        transponder_delay = 100
                    else
                        pair_mode_id = -1
                        pair_mode = false
                        menu[4].run = false
                        sampAddChatMessage("Ошибка! Игрок под этим ID не в сети.", -1)
                    end
                end
            else
                pair_mode = false
                menu[4].run = false
            end
        end
    end
end

function doPair()
    if pair_mode then
        if not sampIsPlayerConnected(pair_mode_id) or sampGetPlayerNickname(pair_mode_id) ~= pair_mode_name then
            pair_mode = false
            menu[4].run = false
            sampAddChatMessage(
                "Напарник " .. pair_mode_name .. "[" .. pair_mode_id .. "]" .. " вышел из игры. Режим пары выключен.",
                -1
            )
            if auto then
                auto = false
                menu[2].run = false
                sampAddChatMessage("Режим АВТО TruckHUD выключен!", -1)
            end
        end

        if pair_table["pos"] ~= nil then
            local x, y, z = getCharCoordinates(playerPed)
            local result_find = false
            for i = 1, #parking_pair do
                for k,v in pairs(parking_pair[i]) do
                    local not_i = (k == 1 and 2 or 1)
                    local pair_dist = getDistanceBetweenCoords3d(pair_table["pos"]["x"], pair_table["pos"]["y"], pair_table["pos"]["z"], parking_pair[i][not_i][1], parking_pair[i][not_i][2], parking_pair[i][not_i][3])
                    local player_dist = getDistanceBetweenCoords3d(x, y, z, v[1], v[2], v[3])

                    if player_dist <= v[4] then
                        pair_ready = (pair_dist <= parking_pair[i][not_i][4] and true or false)
                        player_ready = (player_dist <= v[4] and true or false)
                        result_find = true
                        break
                    end
                end
            end
            if not result_find then
                pair_ready = false
                player_ready = false
            end
        else
            pair_ready = false
            player_ready = false
        end
    end
end

function doPickup()
    if script_run then
        for k, v in pairs(pickupLoad) do
            local X, Y, Z = getDeadCharCoordinates(PLAYER_PED)
            local distance = getDistanceBetweenCoords3d(X, Y, Z, v[1], v[2], v[3])
            if inifiles.Settings.pickup and distance <= 15.0 and isTruckCar() then
                if v.pickup == nil then
                    result, v.pickup = createPickup(19135, 1, v[1], v[2], v[3])
                end
            else
                if v.pickup ~= nil then
                    if doesPickupExist(v.pickup) then
                        removePickup(v.pickup)
                        v.pickup = nil
                    end
                end
            end
        end
    else
        for k, v in pairs(pickupLoad) do
            if v.pickup ~= nil then
                if doesPickupExist(v.pickup) then
                    removePickup(v.pickup)
                    v.pickup = nil
                end
            end
        end
    end
end

function check_press_key(table)
    local result = false
    local result_key_text = ""
    for i = 1, #table do
        if isKeyDown(vkeys[table[i]]) then
            result = true
            result_key_text = table[i]:gsub("VK_", "")
            break
        end
    end
    return result, result_key_text
end

cruise = false
function doCruise()
    while true do
        wait(0)
        if inifiles.Settings.Cruise and script_run then
            additional_key_stop =  { "VK_W", "VK_S" }
            if not isCharInAnyCar(playerPed) or not isCarEngineOn(storeCarCharIsInNoSave(playerPed)) then
                if cruise then
                    cruise = false
                    printStringNow('~R~cruise control - OFF', 1500)
                end
            end
            if isCharInAnyCar(playerPed) and not sampIsChatInputActive() and not sampIsDialogActive() and not sampIsCursorActive() then
                if not cruise and isKeyDown(vkeys["VK_W"]) and isKeyDown(vkeys[inifiles.Settings.Key4]) then
                    cruise = true
                    printStringNow('~G~cruise control - ON', 1500)
                    repeat
                        wait(100)
                    until not isKeyDown(vkeys["VK_W"])
                elseif cruise and (isKeyDown(vkeys[inifiles.Settings.Key4]) or select(1, check_press_key(additional_key_stop))) then
                    cruise = false
                    printStringNow('~R~cruise control - OFF', 1500)
                end
            end
            if cruise then
                setGameKeyState(16, 255)
            end
        end
    end
end

function doRenderStats()
    local busy = pos[1]
    boostinfo.start()
    if pos[1] then
        sampSetCursorMode(3)
        local X, Y = getCursorPos()
        inifiles.Settings.X1, inifiles.Settings.Y1 = X, Y + 15
        if isKeyJustPressed(1) then
            settings_save()
            pos[1] = false
            sampSetCursorMode(0)
        end
    end

    if pair_timestamp ~= nil then
        local afk_wait = (live-pair_afk_stop.player_live > 3 and live-pair_afk_stop.player_live or
        (pair_timestamp-pair_afk_stop.pair_live > 3 and pair_timestamp-pair_afk_stop.pair_live or 0))
        if afk_wait > 0 then
            pair_afk_stop.auto_stop = os.time()
        end
        pair_afk_stop.player_live = live
        pair_afk_stop.pair_live = pair_timestamp
    end

    if mover.start("truck stats", inifiles.Settings, "X1", "Y1", control and not busy) then placed = true end
    local X, Y, c1, c2 = inifiles.Settings.X1, inifiles.Settings.Y1, inifiles.Render.Color1, inifiles.Render.Color2
    local down = (renderGetFontDrawHeight(font) / 6)
    local height = (renderGetFontDrawHeight(font) - (renderGetFontDrawHeight(font) / 20))
    if control then
        if drawClickableText("{" .. c2 .. "}[Смена позиции]", X, Y) then
            pos[1] = true
        end
    end
    Y = Y + height
    sec_timer = (inifiles.platinum.status and 120 or 180)
    timer_secc = sec_timer - os.difftime(msk_timestamp, timer)
    local ost_time = 3600 - (os.date("%M", msk_timestamp) * 60) + (os.date("%S", msk_timestamp))
    local greys = 0
    if workload == 1 then
        if timer_secc > 0 then
            if ost_time > timer_secc then
                ost_time = ost_time - timer_secc
                greys = 1
            else
                greys = 0
            end
        end
    end
    greys = greys + math.floor(ost_time / 360)
    if timer_secc >= (sec_timer - 3) and workload == 0 and isTruckCar() and inifiles.Settings.Stop then
        setGameKeyState(6, 255)
    end
    timer_min, timer_sec = math.floor(timer_secc / 60), timer_secc % 60
    strok =
        (timer_secc >= 0 and
        (workload == 1 and
            string.format(
                "{%s}До разгрузки {%s}%d:%02d",
                inifiles.Render.Color1,
                (timer_secc <= 10 and "ff6b5e" or inifiles.Render.Color2),
                timer_min,
                timer_sec
            ) or
            string.format(
                "{%s}До загрузки {%s}%d:%02d",
                inifiles.Render.Color1,
                (timer_secc <= 10 and "ff6b5e" or inifiles.Render.Color2),
                timer_min,
                timer_sec
            )) or
        (workload == 1 and string.format("{%s}Можно разгружать", inifiles.Render.Color1) or
            string.format("{%s}Можно загружать", inifiles.Render.Color1)))
    if auto then
        if control then
            local delta = getMousewheelDelta()
            if delta ~= 0 then
                ChangeCena(delta)
            end
        end
        local autoColor = (autoh and inifiles.Render.Color2 or "ff6b5e")
        str =
            (inifiles.Price[(workload == 1 and "UnLoad" or "Load")] ~= 0 and
            " {" ..
                autoColor ..
                    "}[" ..
                        (workload == 1 and "Un" or "") ..
                            "Load: " .. inifiles.Price[(workload == 1 and "UnLoad" or "Load")] .. "] " or
            " {" .. autoColor .. "}[" .. (workload == 1 and "Un" or "") .. "Load] ")


        if os.difftime(msk_timestamp, timer) > 178 and isPairModeActive() and os.time() - pair_afk_stop.auto_stop <= 3 and (unload_location or load_location) then
            printStyledString("Wait afk " .. (3 - (os.time() - pair_afk_stop.auto_stop)), 1111, 5)
        end

        if
         os.difftime(msk_timestamp, timer) > sec_timer and
         autoh and
         (not isPairModeActive() or (isPairModeActive() and os.time() - pair_afk_stop.auto_stop >= 3)) and
         (not isPairModeActive() or (isPairModeActive() and (msk_timestamp - pair_timestamp) < 5)) and
         (not isPairModeActive() or (isPairModeActive() and (pair_ready and player_ready))) and
         not (isPairModeActive() and inifiles.Settings.auto_load_unload_kd_pair_use and base[pair_mode_name].gruz == current_load and os.difftime(msk_timestamp, base[pair_mode_name].timer) <= sec_timer)
        then
            if workload == 1 then
                if unload_location then
                    local dp = {ls = "sf", sf = "ls"} -- определить порт
                    local dport, ds = string.match(current_warehouse, "(..)(.)") -- место загрузки
                    local dcena =
                        (inifiles.tmonitor[dp[dport] .. ds] + inifiles.tmonitor[current_warehouse]) - prices_3dtext[current_warehouse]
                        -- цена в другом порту f= цена груза в другом порту + цена в этом порту - цена на 3D тексте этом порту
                    if inifiles.Price.UnLoad ~= 0 then
                        if price_frozen then
                            if tonumber(prices_3dtext[current_warehouse]) == tonumber(inifiles.Price.UnLoad) then
                                autoh, delay.unload = (dcena ~= 900 and true or false), (dcena ~= 900 and 1 or delay.unload)
                            end
                        else
                            if tonumber(prices_3dtext[current_warehouse]) >= tonumber(inifiles.Price.UnLoad) then
                                autoh, delay.unload = (dcena ~= 900 and true or false), (dcena ~= 900 and 1 or delay.unload)
                            end
                        end
                    else
                        autoh, delay.unload = (dcena ~= 900 and true or false), (dcena ~= 900 and 1 or delay.unload)
                    end
                end
            else
                if load_location then
                    if inifiles.Price.Load ~= 0 then
                        if
                            (price_frozen and
                                tonumber(prices_3dtext[current_warehouse]) == tonumber(inifiles.Price.Load)) or
                                (not price_frozen and
                                    tonumber(prices_3dtext[current_warehouse]) <= tonumber(inifiles.Price.Load))
                         then
                            if inifiles.Settings.AutoWait then
                                if (msk_timestamp - wait_auto) <= 3 then
                                    printStyledString("Wait load " .. (3 - (msk_timestamp - wait_auto)), 1111, 5)
                                end
                                if (msk_timestamp - wait_auto) > 3 then
                                    delay.load, autoh = 1, false
                                end
                            else
                                delay.load, autoh = 1, false
                            end
                        end
                    else
                        delay.load, autoh = 1, false
                    end
                end
            end
        end
        if drawClickableText(str, (X + renderGetFontDrawTextLength(font, strok)), Y) then
            if autoh then
                if workload == 1 then
                    inifiles.Price.UnLoad = 0
                else
                    inifiles.Price.Load = 0
                end
                settings_save()
            else
                delay.load = 0
                delay.unload = 0
                autoh = true
            end
        end
        if price_frozen or control then
            if drawClickableText("=", (X + renderGetFontDrawTextLength(font, strok .. str)), Y) then
                price_frozen = not price_frozen
            end
        end
        if isKeyDown(vkeys[inifiles.Settings.Key1]) and (isTruckCar() or isKeyDown(90)) then
            if
                drawClickableText(
                    "+",
                    (X + renderGetFontDrawTextLength(font, strok) + (renderGetFontDrawTextLength(font, str) / 3)),
                    (Y - height)
                )
             then
                ChangeCena(1)
            end
            if
                drawClickableText(
                    "-",
                    (X + renderGetFontDrawTextLength(font, "+" .. strok) + (renderGetFontDrawTextLength(font, str) / 2)),
                    (Y - height)
                )
             then
                ChangeCena(0)
            end
        end
    end
    drawClickableText(strok, X, Y)
    local stats_array = split(inifiles.Settings.stats_text,'!n!')
    local stats_info = {
        ['!m!'] = string.format('%0.2f mb', (tonumber(gcinfo()) / 1000)),
        ['!skill!'] = inifiles.Trucker.Skill,
        ['!skill_poc!'] = inifiles.Trucker.ProcSkill,
        ['!skill_reys!'] = inifiles.Trucker.ReysSkill,
        ['!rang!'] = inifiles.Trucker.Rank,
        ['!rang_poc!'] = inifiles.Trucker.ProcRank,
        ['!rang_reys!'] = inifiles.Trucker.ReysRank,
        ['!zp_hour!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp,
        ['!max_zp!'] = inifiles.Trucker.MaxZP,
        ['!profit!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day.pribil,
        ['!reys_hour!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].razgruzkacount,
        ['!reys_day!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day.razgruzkacount,
        ['!left_reys!'] = greys,
        ['!profit_hour!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].pribil,
        ['!all_zp!'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day.zp
    }

    -- значения стоят ровным столбцом: "Название: {FFFFFF}значение"
    local function parts(line)
        local name, value = line:gsub("!mn!", ""):match("^%s*([^{}]-):?%s*{FFFFFF}%s*(.+)$")
        if name and name ~= "" and not name:find("!") then return name, value end
    end
    local valueX = 0
    for _, v in ipairs(stats_array) do
        local name = parts(v)
        if name then valueX = math.max(valueX, renderGetFontDrawTextLength(font, name .. "    ")) end
    end
    for k, v in ipairs(stats_array) do
        for i, s in pairs(stats_info) do
            if v:find(i) then
                v = v:gsub(i, s)
            end
        end
        if v:find('!mn!') then
            v = v:gsub('!mn!', '')
            Y = Y + down + height
        else
            Y = Y + height
        end
        local name, value = parts(v)
        if name then
            drawClickableText(string.format("{%s}%s", c1, name), X, Y)
            drawClickableText(string.format("{%s}%s", c2, value), X + valueX, Y)
        else
            drawClickableText(v, X, Y)
        end
    end
    if inifiles.Settings.pairinfo and pair_mode and pair_status == 200 and pair_table ~= nil and pair_table["pos"] ~= nil and base[pair_mode_name] ~= nil then
        local afk = msk_timestamp - pair_timestamp
        local timer_d = sec_timer - (base[pair_mode_name].timer > 1000 and os.difftime(msk_timestamp, base[pair_mode_name].timer) or (sec_timer+1))
        local color = ( not player_ready and "" or (
            pair_ready and "{6bcc5e}" or "{ff6b5e}"
        ))
        string_render, Y = string.format(" {%s}%s%s[%s]%s", c2, color, pair_mode_name, pair_mode_id, (afk > 5 and ' [AFK: '..math.ceil(afk)..']' or '')), Y + height + down
        drawClickableText(string_render, X, Y)
        local para_pos = FindSklad(pair_table["pos"]["x"], pair_table["pos"]["y"], pair_table["pos"]["z"])
        string_render, Y = string.format("{%s} [{%s}%s{%s}] %s (%s m)", c2, (timer_d < 11 and (timer_d > 0 and 'b50000' or c2) or c2), (timer_d > 0 and string.format('%d:%02d', math.floor(timer_d / 60), timer_d % 60) or '0:00'), c2, para_pos.text, math.ceil(para_pos.dist)), Y + height
        drawClickableText(string_render, X, Y)
    end

    mover.finish(control)

    if delay.skill == -1 then
        delay.skill = 1
    end
end

function isPairModeActive()
    if pair_mode and pair_status == 200 and pair_table ~= nil and pair_table["pos"] ~= nil and base[pair_mode_name] ~= nil then
        return true
    end
end

function renderStringMON(X, Y, dist, text1, text2, sendtext1, sendtext2, dist2, text3, text4, sendtext3, sendtext4)
    if drawClickableText(text1, X, Y) then
        sampSendChat( string.format("%s %s м.", sendtext1, dist) )
    end
    local x = (X + renderGetFontDrawTextLength(font, text1))
    if drawClickableText(text2, x, Y) then
        sampSendChat( string.format("%s", sendtext2) )
    end

    local x = x + renderGetFontDrawTextLength(font, text2)
    if drawClickableText(text3, x, Y) then
        sampSendChat( string.format("%s %s м.", sendtext3, dist2) )
    end
    if drawClickableText(text4, x + renderGetFontDrawTextLength(font, text3), Y) then
        sampSendChat( string.format("%s", sendtext4) )
    end
end

function doRenderMon()
    local busy = pos[2]
    if pos[2] then
        sampSetCursorMode(3)
        local X, Y = getCursorPos()
        inifiles.Settings.X2, inifiles.Settings.Y2 = X, Y
        if isKeyJustPressed(1) then
            settings_save()
            pos[2] = false
            sampSetCursorMode(0)
        end
    end

    if mover.start("truck prices", inifiles.Settings, "X2", "Y2", control and not busy) then placed = true end
    local X, Y, c1, c2 = inifiles.Settings.X2, inifiles.Settings.Y2, inifiles.Render.Color1, inifiles.Render.Color2
    local height = renderGetFontDrawHeight(font)

    local A1 = os.difftime(msk_timestamp, mon_time)
    local A2 = os.difftime(msk_timestamp, mon_ctime)
    stimer = (A2 >= A1 and A1 or A2)
    local hour, minute, second = stimer / 3600, math.floor(stimer / 60), stimer % 60
    send_time_mon = (hour >= 1 and string.format("%02d:%02d:%02d", math.floor(hour), minute - (math.floor(hour) * 60), second) or string.format("%02d:%02d", minute, second))
    rdtext = string.format("{%s}Склады  {969ca8}%s", c2, send_time_mon)
    if drawClickableText(rdtext, X, Y) then
        transponder_delay = 100
    end

    local secund = os.difftime(msk_timestamp, mon_life)
    if secund == 3 or secund == 1 then c2 = "ff0000" end
    local pX, pY, pZ = getDeadCharCoordinates(PLAYER_PED)

    local replace_location = {
        ["Н1"] = { "Нефтезавод №1", "n1", "Нефть 1" },
        ["Н2"] = { "Нефтезавод №2", "n2", "Нефть 2" },
        ["У1"] = { "Склад Угля №1", "y1", "Уголь 1" },
        ["У2"] = { "Склад Угля №2", "y2", "Уголь 2" },
        ["Л1"] = { "Лесопилку №1", "l1", "Лес 1" },
        ["Л2"] = { "Лесопилку №2", "l2", "Лес 2" }
    }

    local text_chat = "/jf chat "
    if inifiles.Settings.binder_sms_mode and binder_mode_sms then
        text_chat = "/sms "..pair_mode_id.." "
    end

    -- склады: три ровных столбца. Нажатие на название - "Еду на...", на цену - "Кто едет на...?"
    local label = renderGetFontDrawTextLength(font, "Л20")
    local column = label + renderGetFontDrawTextLength(font, "00000")
    local text_render_mon = { "Н1", "У1", "Л1", "Н2", "У2", "Л2" }
    Y = Y + height * 1.2
    for i = 1, #text_render_mon do
        local pos = location_pos[replace_location[text_render_mon[i]][3]]
        local newX = X + (i - 1) % 3 * column
        local text_send_1 = string.format("%sЕду на %s. До цели: %d м.", text_chat, replace_location[text_render_mon[i]][1], math.ceil(getDistanceBetweenCoords3d(pX, pY, pZ, pos.x, pos.y, pos.z)) )
        local text_send_2 = string.format("%sКто едет на %s?", text_chat, replace_location[text_render_mon[i]][1])

        if drawClickableText(string.format("{%s}%s", c1, text_render_mon[i]), newX, Y) then
            sampSendChat(text_send_1)
        end
        if drawClickableText(string.format("{%s}%03d", c2, prices_mon[replace_location[text_render_mon[i]][2]]), newX + label, Y) then
            sampSendChat(text_send_2)
        end
        if i % 3 == 0 then
            Y = Y + height
        end
    end

    -- порты: нажатие на любую надпись - "Везу..." или "Еду в порт"
    for _, port in ipairs({ { "Порт ЛС", "ls", text_chat, "ЛС" }, { "Порт СФ", "sf", "/jf chat ", "СФ" } }) do
        Y = Y + height * 0.2
        local clicked = drawClickableText(string.format("{%s}%s", c1, port[1]), X, Y)
        if control and workload == 1 then
            if drawClickableText(string.format("{%s}[?]", c2), X + renderGetFontDrawTextLength(font, port[1] .. "   "), Y) then
                sampSendChat(port[3] .. what_is_uploaded[current_load] .. " в " .. port[4] .. " едет?")
            end
        end
        Y = Y + height
        for n, cargo in ipairs({ { "Н", "n" }, { "У", "y" }, { "Л", "l" } }) do
            local newX = X + (n - 1) * column
            clicked = drawClickableText(string.format("{%s}%s", c1, cargo[1]), newX, Y) or clicked
            clicked = drawClickableText(string.format("{%s}%03d", c2, prices_mon[port[2] .. cargo[2]]), newX + label, Y) or clicked
        end
        Y = Y + height
        if clicked then
            local dist = getDistanceBetweenCoords3d(pX, pY, pZ, location_pos[port[1]].x, location_pos[port[1]].y, location_pos[port[1]].z)
            if workload ~= 0 then
                local text = string.format("%sВезу %s в %s. До цели: %0.2d м.", text_chat, what_is_uploaded[current_load], port[1], dist)
                sampSendChat(text)
            else
                local text = string.format("%sЕду в %s. До цели: %0.2d м.", text_chat, port[1], dist)
                sampSendChat(text)
            end
        end
    end
    if control then
        Y = Y + height * 0.2
        if drawClickableText("{" .. inifiles.Render.Color2 .. "}[Смена позиции]", X, Y) then
            pos[2] = true
        end
        Y = Y + height
        if drawClickableText("{" .. inifiles.Render.Color2 .. "}[Отправить в чат]", X, Y) then
            if (unload_location or load_location) then
                delay.mon = 1
                delay.chatMon = -1
            else
                SendMonText = string.format("/jf chat [ЛС H:%d У:%d Л:%d] [1 H:%d У:%d Л:%d] [2 H:%d У:%d Л:%d] [CФ H:%d У:%d Л:%d] [%s]", (prices_mon.lsn / 100), (prices_mon.lsy / 100), (prices_mon.lsl / 100), (prices_mon.n1 / 100), (prices_mon.y1 / 100), (prices_mon.l1 / 100), (prices_mon.n2 / 100), (prices_mon.y2 / 100), (prices_mon.l2 / 100), (prices_mon.sfn / 100), (prices_mon.sfy / 100), (prices_mon.sfl / 100), send_time_mon)
                sampSendChat(SendMonText)
            end
        end
    end
    mover.finish(control)
end

function doRenderBind()
    if pos[3] then
        sampSetCursorMode(3)
        local X, Y = getCursorPos()
        inifiles.Settings.X3, inifiles.Settings.Y3 = X, Y + 15
        if isKeyJustPressed(1) then
            settings_save()
            pos[3] = false
            sampSetCursorMode(0)
        end
    end
    if script_run and inifiles.Settings.Binder and control and panel.building then
        panel:box("COMMENT", "Быстрые фразы")
        if pair_mode and panel:switch("sms", "PHONE", "SMS напарнику", binder_mode_sms) then
            binder_mode_sms = not binder_mode_sms
        end
        local array = (binder_mode_sms and inifiles.binder_sms or inifiles.binder)
        local remove
        for k, string in ipairs(array) do
            old_string = string
            if string.find(string, "!НикПары") then
                local nick = " "
                if sampIsPlayerConnected(pair_mode_id) then
                    nick = sampGetPlayerNickname(pair_mode_id):gsub("_", " ")
                end
                string = string:gsub("!НикПары", nick)
            end
            if string.find(string, "!ИдПары") then
                string = string:gsub("!ИдПары", pair_mode_id)
            end
            if string.find(string, "!КД") then
                local min, sec = timer_min, timer_sec
                if min < 0 then min, sec = 0, 0 end
                string = string:gsub("!КД", string.format("%d:%02d", min, sec))
            end
            if string.find(string, "!Груз") then
                string = string:gsub("!Груз", what_is_uploaded[current_load])
            end
            if string.find(string, "!Место") then
                local x, y, z = getCharCoordinates(playerPed)
                local pos = FindSklad(x, y, z)
                string = string:gsub("!Место", string.format("%s (%s m)", pos.text, math.ceil(pos.dist)))
            end
            local pressed = panel:row("say"..k, "COMMENT", string, nil, { { "edit", "PENCIL", "6bcc5e" }, { "delete", "TIMES", "ff6b5e" } })
            if pressed == true then
                sampSendChat(string)
            elseif pressed == "delete" then
                remove = k
            elseif pressed == "edit" then
                binder_read = old_string
                ShowDialog1(7, 2, k)
            end
        end
        if remove then
            table.remove(array, remove)
            settings_save()
        end
        if panel:row("add", "PLUS", "Добавить строку") then
            ShowDialog1(7, 1)
        end
    end
end

function doLocalBlock(button, list, input, caption)
    if caption:find('1') then
        if button == 1 then
            if list == 0 then
                LocalBlock(2)
            elseif list == 1 then
                LocalBlock(3)
            elseif list == 2 then
                inifiles.Settings.blacklist_inversion = not inifiles.Settings.blacklist_inversion
                settings_save()
                LocalBlock(1)
            end
        else
            ShowDialog1(1)
        end
    end
    if caption:find('2') then
        if button == 1 then
            if dialogFunc[list + 1] ~= nil then
                dialogFunc[list + 1]()
            end
            LocalBlock(2)
        else
            LocalBlock(1)
        end
    end
    if caption:find('3') then
        if button == 1 then
            if dialogFunc[list + 1] ~= nil then
                dialogFunc[list + 1]()
            end
            LocalBlock(3)
        else
            LocalBlock(1)
        end
    end
end

function LocalBlock(int, param)
    if int == 1 then
        dialogText = 'Блокировка мониторинга от пользователей\nБлокировка мониторинга с хостинга\nБлокировка мониторинга из чата\nРежим: '..(inifiles.Settings.blacklist_inversion and 'Как белый список' or 'Как черный список')
        sampShowDialog(222, 'Truck-HUD: Блокировка [1]', dialogText, 'Выбрать', 'Закрыть', 5)
    end
    if int == 2 then
        dialogFunc = {}
        dialogText = '' -- fa3620
        for k, v in pairs(base) do
            if v.tmonitor ~= nil and v.tmonitor.lsn ~= nil then
                local color = ( inifiles.blacklist[k] == nil and 'FFFFFF' or ( inifiles.blacklist[k] == true and 'fa3620' or 'FFFFFF'))
                dialogText = string.format('%s{%s}Игрок: %s\tВремя мониторинга: %s\n', dialogText, color, k, (msk_timestamp - v.tmonitor.time))
                dialogFunc[#dialogFunc + 1] = function()
                    if inifiles.blacklist[k] == nil then
                        inifiles.blacklist[k] = false
                    end
                    inifiles.blacklist[k] = not inifiles.blacklist[k]
                end
                dialogText = string.format('%s{%s}[ЛС Н:%s У:%s Л:%s] [1 Н:%s У:%s Л:%s] [2 Н:%s У:%s Л:%s] [CФ Н:%s У:%s Л:%s\n', dialogText, color, v.tmonitor.lsn, v.tmonitor.lsy,v.tmonitor.lsl,v.tmonitor.n1,v.tmonitor.y1,v.tmonitor.l1,v.tmonitor.n2,v.tmonitor.y2, v.tmonitor.l2, v.tmonitor.sfn,v.tmonitor.sfy,v.tmonitor.sfl)
                dialogFunc[#dialogFunc + 1] = dialogFunc[#dialogFunc]
                dialogText = string.format('%s \n', dialogText)
                dialogFunc[#dialogFunc + 1] = dialogFunc[#dialogFunc]
            end
        end
        settings_save()
        sampShowDialog(222, 'Truck-HUD: Блокировка [2]', dialogText, 'Выбрать', 'Назад', 2)
    end
    if int == 3 then
        dialogFunc = {}
        dialogText = '' -- fa3620
        for k, v in pairs(chat_mon) do
            if v ~= nil and v.lsn ~= nil then
                local color = ( inifiles.blacklist[k] == nil and 'FFFFFF' or ( inifiles.blacklist[k] == true and 'fa3620' or 'FFFFFF'))
                dialogText = string.format('%s{%s}Игрок: %s\tВремя мониторинга: %s\n', dialogText, color, k, (msk_timestamp - v.time))
                dialogFunc[#dialogFunc + 1] = function()
                    if inifiles.blacklist[k] == nil then
                        inifiles.blacklist[k] = false
                    end
                    inifiles.blacklist[k] = not inifiles.blacklist[k]
                end
                dialogText = string.format('%s{%s}[ЛС Н:%s У:%s Л:%s] [1 Н:%s У:%s Л:%s] [2 Н:%s У:%s Л:%s] [CФ Н:%s У:%s Л:%s\n', dialogText, color, v.lsn, v.lsy,v.lsl,v.n1,v.y1,v.l1,v.n2,v.y2, v.l2, v.sfn,v.sfy,v.sfl)
                dialogFunc[#dialogFunc + 1] = dialogFunc[#dialogFunc]
                dialogText = string.format('%s \n', dialogText)
                dialogFunc[#dialogFunc + 1] = dialogFunc[#dialogFunc]
            end
        end
        settings_save()
        sampShowDialog(222, 'Truck-HUD: Блокировка [3]', dialogText, 'Выбрать', 'Назад', 2)
    end
end

function ShowStats(int, param)
    dialogINT = int
    if int == 1 then
        dialogKeytoList = { '1' }
        dialogText = 'Статистика за всё время\n'
        local array = {}
        for k,v in pairs(inifiles.log) do
            local day, month, year = string.match(k, '(%d+)%.(%d+)%.%d%d(%d+)')
            local keydate = tonumber( string.format('%02d%02d%02d', year, month, day) )
            array[keydate] = k
        end
        for i = tonumber(os.date('%y%m%d', msk_timestamp)), 1, -1 do
            if array[i] ~= nil then
                dialogText = string.format('%s%s\n', dialogText, array[i])
                dialogKeytoList[#dialogKeytoList + 1] = array[i]
            end
        end
        dialogKeytoList[#dialogKeytoList + 1] = 'nil'
        dialogKeytoList[#dialogKeytoList + 1] = 'del'
        dialogText = string.format('%s\n \nУдалить всю статистику', dialogText)
        sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 2)
    end
    if int == 2 then
        dialogKeytoList = { param[1], param[1], param[1] }
        dialogText = 'Дата: '..param[1]..'\nСтатистика\nУдалить статистику'
        sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 5)
    end
    if int == 3 then
        dialogKeytoList = {}
        dialogText = ''
        local v = inifiles.log[param[1]][param[2]]
            if param[2] == 'day' then
                dialogKeytoList[1] = param[1]
                dialogText = string.format('Дата: %s{FFFFFF}\nПодсчет:\n %d фур на сумму %d вирт\n %d загрузок на сумму %d вирт\n %d разгрузок на сумму %d вирт\n %d заправок на сумму %d вирт\n %d починок на сумму %d вирт\n %d канистр на сумму %d вирт\n %d штрафов на сумму %d вирт\nИтоги:\n Зарплата: %d вирт\n Затраты: %d вирт\n Прибыль: %d вирт', param[1],
                    v.arendacount, v.arenda,
                    v.zagruzkacount, v.zagruzka,
                    v.razgruzkacount, v.razgruzka,
                    v.refillcount, v.refill,
                    v.repaircount, v.repair,
                    v.kanistrcount, v.kanistr,
                    v.shtrafcount, v.shtraf,
                    v.zp, (v.arenda + v.refill + v.repair + v.kanistr + v.shtraf), v.pribil)
                    dialogText = string.format('%s\n  \n Лог действий:\n', dialogText, v)
                    for k, v in pairs(inifiles.log[param[1]].event) do
                        dialogText = string.format('%s%s\n', dialogText, v)
                    end
                    sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 5)
            else
                local dd = {}
                local list = 0
                for k,v in pairs(v) do
                    dd[tonumber(k) + 1] = string.format('%s%02d:00\n', dialogText, tonumber(k) )
                    list = list + 1
                end
                for i = 1, 25 do
                    if dd[i] ~= nil then
                        dialogText = dd[i]..dialogText
                        dialogKeytoList[list] = { param[1], param[2],  string.format('%02d', i - 1) }
                        list = list -1
                    end
                end
                sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 2)
            end
    end
    if int == 4 then
        dialogKeytoList = {}
        dialogText = ''
        local v = inifiles.log[param[1]][param[2]][param[3]]
        dialogKeytoList[1] = { param[1], param[2] }
        dialogText = string.format('{FFFFFF}%02d:00 | %s\n\nПодсчет:\n %d фур на сумму %d вирт\n %d загрузок на сумму %d вирт\n %d разгрузок на сумму %d вирт\n %d заправок на сумму %d вирт\n %d починок на сумму %d вирт\n %d канистр на сумму %d вирт\n %d штрафов на сумму %d вирт\nИтоги:\n Зарплата: %d вирт\n Затраты: %d вирт\n Прибыль: %d вирт',
            tonumber(param[3]), param[1],
            v.arendacount, v.arenda,
            v.zagruzkacount, v.zagruzka,
            v.razgruzkacount, v.razgruzka,
            v.refillcount, v.refill,
            v.repaircount, v.repair,
            v.kanistrcount, v.kanistr,
            v.shtrafcount, v.shtraf,
            v.zp, (v.arenda + v.refill + v.repair + v.kanistr + v.shtraf), v.pribil)
        sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 5)
    end
    if int == 5 then
        local all = {
            arenda = 0,
            arendacount = 0,
            zagruzka = 0,
            zagruzkacount = 0,
            razgruzka = 0,
            razgruzkacount = 0,
            pribil = 0,
            shtraf = 0,
            shtrafcount = 0,
            repair = 0,
            repaircount = 0,
            refill = 0,
            refillcount = 0,
            reys = 0,
            kanistr = 0,
            kanistrcount = 0,
            zp = 0
        }
        local day = 0
        for k,v in pairs(inifiles.log) do
            day = day + 1
            for i,s in pairs(v.day) do
                all[i] = all[i] + s
            end
        end
        dialogText = string.format('Статистика за %d суток{FFFFFF}\nПодсчет:\n %d фур на сумму %d вирт\n %d загрузок на сумму %d вирт\n %d разгрузок на сумму %d вирт\n %d заправок на сумму %d вирт\n %d починок на сумму %d вирт\n %d канистр на сумму %d вирт\n %d штрафов на сумму %d вирт\nИтоги:\n Зарплата: %d вирт\n Затраты: %d вирт\n Прибыль: %d вирт', day,
                    all.arendacount, all.arenda,
                    all.zagruzkacount, all.zagruzka,
                    all.razgruzkacount, all.razgruzka,
                    all.refillcount, all.refill,
                    all.repaircount, all.repair,
                    all.kanistrcount, all.kanistr,
                    all.shtrafcount, all.shtraf,
                    all.zp, (all.arenda + all.refill + all.repair + all.kanistr + all.shtraf), all.pribil)
        sampShowDialog(222, 'Truck-HUD: Статистика', dialogText, 'Выбрать', 'Назад', 5)
    end
end

function WhileShowStats(button, list)
    if dialogINT == 1 then
        if button == 1 and dialogKeytoList[list + 1] ~= nil then
            if list == 0 then
                ShowStats(5)
            else
                if dialogKeytoList[list + 1] == 'nil' then
                    ShowStats(1)
                elseif  dialogKeytoList[list + 1] == 'del' then
                    inifiles.log = {}
                    logAvailable()
                    settings_save()
                    ShowStats(1)
                else
                    ShowStats(2, { dialogKeytoList[list + 1] })
                end
            end
        else
            ShowDialog1(1)
        end
        return
    end
    if dialogINT == 2 then
        if button == 1 and dialogKeytoList[list + 1] ~= nil then
            if list == 1 then
                inifiles.log[dialogKeytoList[list + 1]] = nil
                logAvailable()
                settings_save()
                ShowStats(1)
            else
                ShowStats(3, { dialogKeytoList[list + 1], 'day'})
            end
        else
            ShowStats(1)
        end
        return
    end
    if dialogINT == 3 then
        if type(dialogKeytoList[1]) == 'table' then
            if button == 1 then
                ShowStats(4, { dialogKeytoList[list + 1][1], dialogKeytoList[list + 1][2], dialogKeytoList[list + 1][3] })
            else
                ShowStats(2, { dialogKeytoList[list + 1][1] })
            end
        else
            if button == 1 then
                ShowStats(2, { dialogKeytoList[1] })
            else
                ShowStats(2, { dialogKeytoList[1] })
            end
        end
        return
    end
    if dialogINT == 4 then
        if button == 1 then
            ShowStats(3, dialogKeytoList[1])
        else
            ShowStats(3, dialogKeytoList[1])
        end
        return
    end
    if dialogINT == 5 then
        ShowStats(1)
    end
end

function ShowDialog1(int, dtext, dinput, string_or_number, ini1, ini2)
    d[1], d[2], d[3], d[4], d[5], d[6] = int, dtext, dinput, string_or_number, ini1, ini2
    if int == 1 then
        local new = "{59fc30}[NEW]{ffffff} "
        dialogLine, dialogTextToList, iniName = {}, {}, {}
        dialogLine[#dialogLine + 1] = (script_run and "TruckHUD\t{59fc30}ON" or "TruckHUD\t{ff0000}OFF")

        if script_run then
            dialogLine[#dialogLine + 1] = "Сменить позицию статистики с таймером\t"
            dialogLine[#dialogLine + 1] = "Сменить позицию мониторинга цен\t"
            if inifiles.Settings.Binder then
                dialogLine[#dialogLine + 1] = "Сменить позицию биндера\t"
            end
        end

        dialogLine[#dialogLine + 1] =
            "Редактировать формат статистики\t"

        dialogLine[#dialogLine + 1] =
            "Cruise Control\t" .. (inifiles.Settings.Cruise == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Информация о напарнике на HUD\t" .. (inifiles.Settings.pairinfo == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Биндер\t" .. (inifiles.Settings.Binder == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Доклады по клику на цены > в СМС напарнику\t" .. (inifiles.Settings.binder_sms_mode == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Авто загрузка/разгрузка\t" .. (auto and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Режим авто загрузки/разгрузки\t" ..
            (inifiles.Settings.AutoOFF == true and "{59fc30}Разовая" or "{59fc30}Постоянная")

        dialogLine[#dialogLine + 1] =
            "Учитывать КД напарника в режиме авто загрузка/разгрузка\t" ..
            (inifiles.Settings.auto_load_unload_kd_pair_use == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Задержка перед авто-загрузкой\t" .. (inifiles.Settings.AutoWait == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Остановка фуры после разгрузки\t" .. (inifiles.Settings.Stop == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Авто Доклады в рацию\t" .. (inifiles.Settings.Report == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Доклады от?\t" .. (inifiles.Settings.girl == true and "{59fc30}Женщины" or "{59fc30}Мужчины")

        dialogLine[#dialogLine + 1] =
            "Авто Отправка мониторинга в чат\t" .. (inifiles.Settings.ChatDoklad and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            (pair_mode and "Режим пары\t{59fc30}" .. pair_mode_name .. "[" .. pair_mode_id .. "]" or
            "Режим пары\t{ff0000}OFF")

        local text = { "{ff0000}OFF", "{59fc30}Нефть", "{59fc30}Уголь", "{59fc30}Дерево", "{59fc30}Все" }
        if text[inifiles.Settings.luCheckerCargo+1] ~= nil then
            dialogLine[#dialogLine + 1] =
                "Соло-чекер\t" .. (text[inifiles.Settings.luCheckerCargo+1])
        end

        dialogLine[#dialogLine + 1] =
            "Авто Доклады в SMS (режим пары)\t" .. (inifiles.Settings.SMSpara == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Подсветка напарника в чате (режим пары)\t" ..
            (inifiles.Settings.LightingPara == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Выделение Портов/Складов/Цен в докладах\t" ..
            (inifiles.Settings.highlight_jf == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Выделение цены текущего груза в порту\t" ..
            (inifiles.Settings.LightingPrice == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Скрывать чат профсоюза\t" .. (inifiles.Settings.ChatOFF == true and "{59fc30}ON" or "{ff0000}OFF")

        if inifiles.Settings.ChatOFF == false then
            dialogLine[#dialogLine + 1] =
                "Чат профсоюза только в фуре\t" .. (inifiles.Settings.chat_in_truck == true and "{59fc30}ON" or "{ff0000}OFF")
        end

        dialogLine[#dialogLine + 1] =
            "Информация на фурах дальнобойщиков\t" .. (inifiles.Settings.TruckRender == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Убрать тюнинг колес с фур\t" .. (inifiles.Settings.Tuning == false and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] =
            "Синхронизация с другими пользователями\t" ..
            (inifiles.Settings.transponder == true and "{59fc30}ON" or "{ff0000}OFF")

        if inifiles.Settings.transponder then
            dialogLine[#dialogLine + 1] =
            "Карта с позицией напарника\t"..
            (inifiles.Settings.fastmap == true and "{59fc30}ON" or "{ff0000}OFF")
        end

        dialogLine[#dialogLine + 1] =
            "Цвет подсветки напарника\t{" .. inifiles.Settings.ColorPara .. "}" .. inifiles.Settings.ColorPara -- 6
        dialogTextToList[#dialogLine] =
            "{FFFFFF}Введите новый цвет в HEX\nПодобрать цвет можно через браузер\nЧтобы скопировать ссылку введите /truck url"

        dialogLine[#dialogLine + 1] = new.."Platinum VIP (2 мин кд)\t" .. (inifiles.platinum.status == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Шрифт\t" .. inifiles.Render.FontName -- 7
        dialogTextToList[#dialogLine] = "{FFFFFF}Введите название шрифта"

        dialogLine[#dialogLine + 1] = "Размер\t" .. inifiles.Render.FontSize -- 8
        dialogTextToList[#dialogLine] = "{FFFFFF}Введите размер шрифта"

        dialogLine[#dialogLine + 1] = "Стиль\t" .. inifiles.Render.FontFlag -- 9
        dialogTextToList[#dialogLine] =
            "{FFFFFF}Устанавливайте стиль путем сложения.\n\nТекст без особенностей = 0\nЖирный текст = 1\nНаклонность(Курсив) = 2\nОбводка текста = 4\nТень текста = 8\nПодчеркнутый текст = 16\nЗачеркнутый текст = 32\n\nСтандарт: 13"

        dialogLine[#dialogLine + 1] = "Цвет первый\t{" .. inifiles.Render.Color1 .. "}" .. inifiles.Render.Color1 -- 10
        dialogTextToList[#dialogLine] =
            "{FFFFFF}Введите новый цвет в HEX\nПодобрать цвет можно через браузер\nЧтобы скопировать ссылку введите /truck url"

        dialogLine[#dialogLine + 1] = "Цвет второй\t{" .. inifiles.Render.Color2 .. "}" .. inifiles.Render.Color2 -- 11
        dialogTextToList[#dialogLine] =
            "{FFFFFF}Введите новый цвет в HEX\nПодобрать цвет можно через браузер\nЧтобы скопировать ссылку введите /truck url"

        dialogLine[#dialogLine + 1] = "Цена авто-загрузки\t" .. inifiles.Price.Load -- 12
        dialogTextToList[#dialogLine] = "{FFFFFF}Введите цену Авто-Загрузки"

        dialogLine[#dialogLine + 1] = "Цена авто-разгрузки\t" .. inifiles.Price.UnLoad -- 13
        dialogTextToList[#dialogLine] = "{FFFFFF}Введите цену Авто-Разгрузки"

        dialogLine[#dialogLine + 1] = "Кнопка отображения меню\t" .. inifiles.Settings.Key1:gsub("VK_", "") -- 14

        dialogLine[#dialogLine + 1] = "Кнопка для работы без фуры\t" .. inifiles.Settings.Key2:gsub("VK_", "") -- 15

        dialogLine[#dialogLine + 1] = "Кнопка для отображения карты\t" .. inifiles.Settings.Key3:gsub("VK_", "") -- 16

        dialogLine[#dialogLine + 1] = "Кнопка для Cruise Control\t" .. inifiles.Settings.Key4:gsub("VK_", "") -- 16

        dialogLine[#dialogLine + 1] = "Локальная блокировка участников"

        dialogLine[#dialogLine + 1] = "Уведомления когда Вас установили напарником\t" .. (inifiles.Settings.NewPairMSG == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Авто-Очистка неиспользуемой памяти скрипта\t" .. (inifiles.Settings.AutoClear == true and "{59fc30}ON" or "{ff0000}OFF")

        dialogLine[#dialogLine + 1] = "Очистить неиспользуемую память скрипта\t" .. string.format('%0.2f MB', (tonumber(gcinfo()) / 1000))

        dialogLine[#dialogLine + 1] = "Подробная статистика"

        dialogLine[#dialogLine + 1] = "Контакты автора"

        dialogLine[#dialogLine + 1] = "Перезагрузка скрипта"
        local text, list = "", 0
        for k, v in pairs(dialogLine) do
            text = text .. "[" .. list .. "] " .. v .. "\n"
            list = list + 1
        end
        sampShowDialog(222, "Truck-HUD: Настройки", text, "Выбрать", "Закрыть", 4)
    end
    if int == 2 then
        d[7] = true
        sampShowDialog(222, "Truck-HUD: Изменение настроек", dtext, "Выбрать", "Назад", 1)
    end
    if int == 3 then
        sampShowDialog(
            222,
            "Truck-HUD: Контакты автора",
            "{FFFFFF}Выбери что скопировать\t\nНик на Samp-Rp\tSerhiy_Rubin\nСтраничка {4c75a3}VK{FFFFFF}\tvk.com/id353828351\nГруппа {4c75a3}VK{FFFFFF} с модами\tvk.com/club161589495\n{10bef2}Skype{FFFFFF}\tserhiyrubin\n{7289da}Discord{FFFFFF}\tSerhiy_Rubin#3391\nПромокод\t#rubin",
            "Копировать",
            "Назад",
            5
        )
    end
    if int == 4 then
        lua_thread.create(
            function()
                wait(100)
                local key = ""
                repeat
                    wait(0)
                    if not sampIsDialogActive() then
                        sampShowDialog(
                            222,
                            "LUA Truck-HUD: Смена активации",
                            "Нажмите на любую клавишу",
                            "Выбрать",
                            "Закрыть",
                            0
                        )
                    end
                    for k, v in pairs(vkeys) do
                        if wasKeyPressed(v) and k ~= "VK_ESCAPE" and k ~= "VK_RETURN" then
                            key = k
                        end
                    end
                until key ~= ""
                local ini__name = string.format("Key%d", dtext)
                inifiles.Settings[ini__name] = key
                settings_save()
                ShowDialog1(1)
            end
        )
    end
    if int == 7 then
        sampShowDialog(
            222,
            "Truck-HUD: Биндер",
            "{FFFFFF}Поддерживает замены\n!НикПары - Заменится ником напарника\n!ИдПары - Заменится на ID напарника\n!КД - Заменится на время до загрузки/разгрузки\n!Груз - Заменится на [Без груза/Нефть/Уголь/Дерево]\n!Место - Заменится на склад/порт который ближе",
            "Сохранить",
            "Закрыть",
            1
        )

        if binder_read ~= nil then
            repeat wait(0) until sampIsDialogActive()
            sampSetCurrentDialogEditboxText(binder_read)
            binder_read = nil
        end

        if dtext == 2 then
            d[7] = true
        end
    end
    if int == 8 then
        sampShowDialog(
            222,
            "Truck-HUD: Режим пары",
            "\t{FFFFFF}Введите ID напарника\nЕму будут отсылаться SMS сообщения о ваших загрузках/разгрузках",
            "Выбрать",
            "Закрыть",
            1
        )
    end
    if int == 9 then
        setClipboardText(inifiles.Settings.stats_text..'\n\n!n! - Для новой строки\n!mn! - Используется для двойного отступа, после !n!\n!skill! - Скилл\n!skill_poc! - Проценты скилла\n!skill_reys! - Остаток рейсов до нового скилла\n!rang! - Ранг\n!rang_poc! - Проценты ранга\n!rang_reys! - Остаток рейсов для нового ранга\n!reys_hour! - Рейсов в этом часу\n!reys_day! - Рейсов за сутки\n!zp_hour! - Зарплата в этом часу\n!all_zp! - Зарплата за сутки\n!profit_hour! - Прибыль в этом часу\n!profit! - Прибыль за сутки')
        sampShowDialog(
            222,
            "Truck-HUD: Редактор HUD",
            [[{ffffff}Замены для составления HUD статистики

{ff0000}ТЕКУЩИЙ ТЕКСТ HUD ПОМЕЩЕН В ВАШ БУФЕР ОБМЕНА
СВЕРНИТЕ ИГРУ
{ff0000}ОТКРОЙТЕ БЛОКНОТ В WINDOWS И ВСТАВЬТЕ ТУДА ТЕКСТ CTRL + V
{ff0000}ПОСЛЕ ВНЕСЕНИЯ ИЗМЕНЕНИЙ СКОПИРУЙТЕ КОД СТАТИСТИКИ
РАЗВЕРНИТЕ ИГРУ И НАЖМИТЕ CОХРАНИТЬ В ДИАЛОГЕ
{FFFFFF}

ЧТОБЫ ВЕРНУТЬ ВСЕ ПО УМОЛЧАНИЮ СКОПИРУЙТЕ ЦИФРУ 0 И НАЖМИТЕ CОХРАНИТЬ
ЕСЛИ КОПИРУЮТСЯ ИЕРОГЛИФЫ ВМЕСТО РУССКИХ БУКВ - ПОВТОРИТЕ ВСЕ ТОЖЕ САМОЕ С РУССКОЙ РАКЛАДКОЙ

!n! - Для новой строки
!mn! - Используется для двойного отступа, после !n!

!skill! - Скилл
!skill_poc! - Проценты скилла
!skill_reys! - Остаток рейсов до нового скилла

!rang! - Ранг
!rang_poc! - Проценты ранга
!rang_reys! - Остаток рейсов для нового ранга

!reys_hour! - Рейсов в этом часу
!reys_day! - Рейсов за сутки

!zp_hour! - Зарплата в этом часу
!all_zp! - Зарплата за сутки

!zatrat_hour! - Затраты в этом часу
!zatrat_day! - Затраты за сутки

!profit_hour! - Прибыль в этом часу
!profit! - Прибыль за сутки]],
            "Сохранить",
            "Назад",
            0
        )
    end
end

function FindSklad(x, y, z)
    local minDist, minResult = 1000000, ""
    for name, cord in pairs(location_pos) do
        local distance = getDistanceBetweenCoords3d(x, y, z, cord.x, cord.y, cord.z)
        if distance < minDist then
            minDist = distance
            minResult = name
        end
    end
    return { text = minResult, dist = minDist }
end

function loadEvents()

    time_send_trailer_sync = 0
    function sampev.onSendVehicleSync()
        time_send_trailer_sync = os.time()
    end
    function sampev.onSendTrailerSync()
        if os.time() - time_send_trailer_sync >= 2 then
            local data = samp_create_sync_data("vehicle")
            data.send()
        end
    end
    function sampev.onVehicleSync(playerId, vehicleId, data)
       luChecker.vehicleSync(playerId, vehicleId, data)
    end
    function sampev.onTrailerSync(playerId, data)
        luChecker.trailerSync(playerId, data)
    end
    function sampev.onVehicleStreamOut(vehicleId)
        luChecker.vehicleStream(false, vehicleId)
    end
    function sampev.onSendChat(message)
        antiflood = os.clock() * 1000
    end
    function sampev.onSendCommand(cmd)
        local command, params = string.match(cmd, "^%/([^ ]*)(.*)")
        if command ~= nil and params ~= nil and command:lower() == "truck" then
            if params:lower() == " menu" then
                ShowDialog1(1)
                return false
            end
            if params:lower() == " cmd" then
                local text =
                    " /truck hud\tВкл/Выкл скрипт\n /truck auto\tВкл/Выкл Auto-Load/Unload\n /truck chat\tВкл/Выкл доклады в рацию\n /truck para\tВкл/Выкл режим пары\n /truck menu\tМеню настроек скрипта\n /truck play\tДополнительное меню управления скриптом\n /truck mon [ID]\tОтправить мониторинг другому игроку в СМС"
                sampShowDialog(222, "Команды скрипта TruckHUD", text, "Закрыть", "", 4)
                return false
            end
            if params:lower() == " hud" then
                script_run = not script_run
                if script_run then
                    delay.paycheck = 1
                end
                menu[1].run = script_run
                return false
            end
            if params:lower() == " auto" then
                auto = not auto
                menu[2].run = auto
                return false
            end
            if params:lower() == " chat" then
                inifiles.Settings.Report = not inifiles.Settings.Report
                menu[3].run = inifiles.Settings.Report
                sampAddChatMessage(
                    string.format("Авто Доклад в рацию %s", (inifiles.Settings.Report and "активирован" or "деактивирован")),
                    0xFF2f72f7
                )
                settings_save()
                return false
            end
            if params:lower() == " para" then
                if pair_mode then
                    pair_mode = false
                else
                    ShowDialog1(8)
                end
                return false
            end
            if params:lower() == " url" then
                setClipboardText("https://colorscheme.ru/color-converter.html")
                return false
            end
            if params:lower() == " users" then
                showUsers()
                return false
            end
            if params:lower():find(" mon (%d+)") then
                local id = params:lower():match(" mon (%d+)")
                return {
                    string.format(
                        "/sms %s [ЛС H:%d У:%d Л:%d][1 H:%d У:%d Л:%d][2 H:%d У:%d Л:%d][CФ H:%d У:%d Л:%d]",
                        id,
                        (prices_mon.lsn / 100),
                        (prices_mon.lsy / 100),
                        (prices_mon.lsl / 100),
                        (prices_mon.n1 / 100),
                        (prices_mon.y1 / 100),
                        (prices_mon.l1 / 100),
                        (prices_mon.n2 / 100),
                        (prices_mon.y2 / 100),
                        (prices_mon.l2 / 100),
                        (prices_mon.sfn / 100),
                        (prices_mon.sfy / 100),
                        (prices_mon.sfl / 100)
                    )
                }
            end
        end
        if params:lower():find(" server_help") then
            sampShowDialog(0, 'TruckHUD: Server Help', [[{FFFFFF}   << Основные причины проблем соединения с сервером >>

    1. Сервер отключился. Поспрашивайте других дальнобойщиков нет ли у них такой проблемы
    Если у всех такая проблема - значит сервер упал. Сообщите в группу разработчику.

    2. У скрипта нет доступа в интернет. Установлен антистиллер.]], 'Закрыть', '', 0)
            return false
        end
        antiflood = os.clock() * 1000
    end
    function sampev.onVehicleStreamIn(vehicleId, data)
        luChecker.vehicleStream(true, vehicleId, data)
        if inifiles ~= nil and not inifiles.Settings.Tuning and (data.type == 403 or data.type == 515) then
            data.modSlots[8] = 0
            return {vehicleId, data}
        end
    end

    function sampev.onServerMessage(color, message)
        if message:find("У вас .E5E4E2.PLATINUM VIP.EAC700. до %d+/%d+/%d+ %d+:%d+") then
            local year, mounth, day, hour, min = message:match("У вас .E5E4E2.PLATINUM VIP.EAC700. до (%d+)/(%d+)/(%d+) (%d+):(%d+)")
            datetime = {
                year = tonumber(year),
                month = tonumber(mounth),
                day = tonumber(day),
                hour = tonumber(hour),
                min = tonumber(min),
                sec = 5
            }
            if os.time(datetime) ~= inifiles.platinum.time then
                inifiles.platinum.time = os.time(datetime)
                settings_save()
            end
            if not inifiles.platinum.status then
                inifiles.platinum.status = true
                settings_save()
            end
        end
        if string.find(message, " Нефть: %d+ / (%d+)$") then
            maxload_int = tonumber(string.match(message, " Нефть: %d+ / (%d+)$"))
        end
        if message == " У вас бан чата!" then
            delay.chatMon = 0
            delay.chat = 0
        end
        if script_run and string.find(message, " Вы заработали (.+) вирт%. Деньги будут зачислены на ваш банковский счет в .+") then
            local string = string.match(message, " Вы заработали (.+) вирт%. Деньги будут зачислены на ваш банковский счет в .+")
            inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp = string:find('/') and string:match('(%d+) /') or string
            if delay.paycheck == 2 then
                delay.paycheck = 0
                return false
            end
        end
        if string.find(message, " .+<.+>: .+") and not string.find(message, "%->Вопрос") and inifiles ~= nil then
            if string.find(message, my_nick) then
                if string.find(message, "ЛС Н") then
                    delay.chatMon = 0
                else
                    delay.chat = 0
                end
            end
            if inifiles.Settings.ChatOFF then
                return false
            else
                if inifiles.Settings.chat_in_truck and not isTruckCar() then
                    return false
                end
            end

            if pair_mode and inifiles.Settings.LightingPara and string.find(message, pair_mode_name) then
                paraColor = "{"..inifiles.Settings.ColorPara.."}"
                color = "0xFF" .. inifiles.Settings.ColorPara
            else
                paraColor = "{30A0A7}"
                color = "0xFF30A0A7"
            end

            local result = false
            if string.find(message, " Serhiy_Rubin%[%d+%]<.+>: .+") or string.find(message, " Rafael_Moreno%[%d+%]<.+>: .+") or string.find(message, " Warren_Ix%[%d+%]<.+>: .+") then
                result = true
                local text = message:match(" (.+)%[%d+%]<")
                message = message:gsub(" "..text.."%[", " {FFFFFF}[DEV]"..paraColor.." "..text.."[")
            end


            if script_run then
                if inifiles.Settings.highlight_jf then
                    local result = ""
                    for i = 1, #dop_chat_light do
                        if message:find(dop_chat_light[i]) then
                            result = dop_chat_light[i]
                            break
                        end
                    end
                    if result ~= "" then
                        message = message:gsub(result, "{ffffff}"..result..paraColor)
                        if message:find("(по %d+)") then
                            local text = message:match("по (%d+)")
                            message = message:gsub(" по "..text, " по {ffffff}"..text..paraColor)
                        end
                        if message:find(" в ") then
                            local text = message:match(" в (.+)")
                            if text:find(paraColor) then
                                message = message:gsub(" в ", paraColor.." в {ffffff}")
                            end
                        end
                        sampAddChatMessage(message, color)
                        return false
                    end
                end
                if pair_mode and inifiles.Settings.LightingPara and string.find(message, pair_mode_name) then
                    sampAddChatMessage(message, color)
                    return false
                end
            end
            if result then
                sampAddChatMessage(message, 0xFF30A0A7)
                return false
            end
        end
        if
            string.find(
                message,
                " (.*)<(.*)>: %[ЛС Н:(%d+) У:(%d+) Л:(%d+)%] %[1 Н:(%d+) У:(%d+) Л:(%d+)%] %[2 Н:(%d+) У:(%d+) Л:(%d+)%] %[CФ Н:(%d+) У:(%d+) Л:(%d+)%]"
            )
        then
            if (string.find(message, "Купил") or string.find(message, "Продал")) then
                nick,
                    rank,
                    prices_smon.lsn,
                    prices_smon.lsy,
                    prices_smon.lsl,
                    prices_smon.n1,
                    prices_smon.y1,
                    prices_smon.l1,
                    prices_smon.n2,
                    prices_smon.y2,
                    prices_smon.l2,
                    prices_smon.sfn,
                    prices_smon.sfy,
                    prices_smon.sfl,
                    _ =
                    string.match(
                    message,
                    " (.*)%[.+%]<(.*)>: %[ЛС Н:(%d+) У:(%d+) Л:(%d+)%] %[1 Н:(%d+) У:(%d+) Л:(%d+)%] %[2 Н:(%d+) У:(%d+) Л:(%d+)%] %[CФ Н:(%d+) У:(%d+) Л:(%d+)%] %[(.*)%]"
                )
            else
                nick,
                    rank,
                    prices_smon.lsn,
                    prices_smon.lsy,
                    prices_smon.lsl,
                    prices_smon.n1,
                    prices_smon.y1,
                    prices_smon.l1,
                    prices_smon.n2,
                    prices_smon.y2,
                    prices_smon.l2,
                    prices_smon.sfn,
                    prices_smon.sfy,
                    prices_smon.sfl =
                    string.match(
                    message,
                    " (.*)%[.+%]<(.*)>: %[ЛС Н:(%d+) У:(%d+) Л:(%d+)%] %[1 Н:(%d+) У:(%d+) Л:(%d+)%] %[2 Н:(%d+) У:(%d+) Л:(%d+)%] %[CФ Н:(%d+) У:(%d+) Л:(%d+)%]"
                )
            end
            chat_mon[nick] = prices_smon
            chat_mon[nick].time = msk_timestamp
            if inifiles.blacklist[nick] == nil then
                inifiles.blacklist[nick] = false
            end
            if (not inifiles.Settings.blacklist_inversion and inifiles.blacklist[nick] == false) or (inifiles.Settings.blacklist_inversion and inifiles.blacklist[nick] == true) then
                mon_life = msk_timestamp
                mon_ctime = msk_timestamp
                prices_mon.lsn = prices_smon.lsn * 100
                prices_mon.lsy = prices_smon.lsy * 100
                prices_mon.lsl = prices_smon.lsl * 100
                prices_mon.sfn = prices_smon.sfn * 100
                prices_mon.sfy = prices_smon.sfy * 100
                prices_mon.sfl = prices_smon.sfl * 100
                prices_mon.n1 = prices_smon.n1 * 100
                prices_mon.n2 = prices_smon.n2 * 100
                prices_mon.y1 = prices_smon.y1 * 100
                prices_mon.y2 = prices_smon.y2 * 100
                prices_mon.l1 = prices_smon.l1 * 100
                prices_mon.l2 = prices_smon.l2 * 100
            end
        end

        if string.find(message, " Нефть: (%d+) / (%d+)") then
            if current_load ~= 0 then
                check_noLoad = true
            end
            local S1, S2 = string.match(message, " Нефть: (%d+) / (%d+)")
            if tonumber(S1) ~= 0 then
                current_load = 1
                check_noLoad = false
            end
        end
        if string.find(message, " Уголь: (%d+) / (%d+)") then
            local S1, S2 = string.match(message, " Уголь: (%d+) / (%d+)")
            if tonumber(S1) ~= 0 then
                current_load = 2
                check_noLoad = false
            end
        end
        if string.find(message, " Дерево: (%d+) / (%d+)") then
            local S1, S2 = string.match(message, " Дерево: (%d+) / (%d+)")
            if tonumber(S1) ~= 0 then
                current_load = 3
                check_noLoad = false
            end
            if check_noLoad and current_load ~= 0 then
                current_load = 0
            end
        end
        if string.find(message, " Извините, мы вас немного задержим, нужно подготовить груз. Осталось (%d+) секунд") then
            local S1 =
                string.match(message, " Извините, мы вас немного задержим, нужно подготовить груз. Осталось (%d+) секунд")
            if tonumber(S1) > 3 then
                delay.load = 0
                delay.unload = 0
            end
        end

        if
            message == " У вас недостаточно денег" or message == " Нужно находиться у склада" or
                message == " Нужно находиться в порту" or
                message == " У вас нет продуктов" or
                message == " Вы прибыли без прицепа" or
                message == " Вы не в служебной машине. Нужно быть водителем" or
                message == " Вы должны находиться в порту, или на складе" or
                message == " Вы должны устроиться на работу дальнобойщика"
        then
            delay.mon, delay.chatMon = 0, 0
            delay.load = 0
            delay.unload = 0
            if auto then
                auto = false
                autoh = true
                menu[2].run = false
                message = message..". Режим АВТО TruckHUD выключен!"
                return { color, message }
            end
        end -- /truck load unload error


        if message == " Вам не доступен этот чат!" or message == " Введите: /r или /f [text]" then
            delay.chat = 0
            delay.chatMon = 0
        end -- /jf chat error

        if string.find(message, "===============%[(%d+):(%d+)%]===============") then
            payday = msk_timestamp
            write_table_log('payday', {0}, 9)
            settings_save()
        end -- Log update

        if
            message == " Сообщение доставлено" or message == " Игрок оффлайн" or
                message == " Введите: /sms [playerid / phonenumber] [текст]" or
                message == " Телефон вне зоны доступа сети"
        then
            delay.sms = 0
        end

        if string.find(message, "Загружено %d+ груза, на сумму (%d+) вирт. Скидка: %d+ вирт") and isTruckCar() then
            timer = msk_timestamp
            local Z1, Z2, Z3 = string.match(message, " Загружено (%d+) груза, на сумму (%d+) вирт. Скидка: (%d+) вирт")
            gruzLOAD = Z1
            if texts_of_reports[current_warehouse] ~= nil then
                local cena = (Z2 + Z3) / (Z1 / 1000)
                local sklad = texts_of_reports[current_warehouse]
                local modelId = getCharModel(PLAYER_PED)
                report_text =
                    (not inifiles.Settings.girl and "Загрузился" or "Загрузилась") .. " на " .. sklad .. " по " .. cena
                sms_pair_mode = report_text
                if inifiles.Settings.Report then
                    delay.chat = 1
                end
                if pair_mode and inifiles.Settings.SMSpara then
                    delay.sms = 1
                end
            end
            write_table_log('zagruzka', {Z2}, 1)
            delay.load = 0
            if script_run then
                if inifiles.Settings.ChatDoklad then
                    delay.chatMon = -1
                end
                delay.mon = 1
            end
            workload = 1
            autoh = true
            if inifiles.Settings.AutoOFF then
                auto = false
            end
        end

        if string.find(message, "Вы заработали (%d+) вирт, из которых (%d+) вирт будет добавлено к вашей зарплате") and isTruckCar() then
            pttModule()
            timer = msk_timestamp
            local Z1, Z2 = string.match(message, " Вы заработали (%d+) вирт, из которых (%d+) вирт будет добавлено к вашей зарплате")
            if texts_of_reports[current_warehouse] ~= nil and gruzLOAD ~= nil then
                local cena = Z1 / (gruzLOAD / 1000)
                local sklad = texts_of_reports[current_warehouse]
                local modelId = getCharModel(PLAYER_PED)
                report_text = "Разгрузил" .. (not inifiles.Settings.girl and " " or "а ") .. sklad .. " по " .. cena
                sms_pair_mode = report_text
                if inifiles.Settings.Report then
                    delay.chat = 1
                end
                if pair_mode and inifiles.Settings.SMSpara then
                    delay.sms = 1
                end
            end
            if inifiles.boostinfo.pay > 1.0 then 
                local cena_gruz = tonumber(Z1) - tonumber(Z2)
                Z2 = tonumber(Z2) * inifiles.boostinfo.pay
                Z1 = cena_gruz + Z2
            end
            if inifiles.Trucker.MaxZP > tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp + Z2) then
                write_table_log('razgruzka', {Z1, Z2, (Z1 - Z2)}, 2)
            else
                if tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp) ~= inifiles.Trucker.MaxZP then
                    local param4 = ((tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp) + Z2) -
                        inifiles.Trucker.MaxZP - Z2)
                    local param5 = string.match(param4, "-(.*)")
                    write_table_log('razgruzka', {param5, param5, 0}, 2)
                end
            end
            delay.unload = 0
            if script_run then
                if inifiles.Settings.ChatDoklad then
                    delay.chatMon = -1
                end
                delay.mon = 1
                delay.skill = 1
            end
            workload = 0
            current_load = 0
            autoh = true
            if inifiles.Settings.AutoOFF then
                auto = false
            end
            delay.paycheck = 1
            if inifiles.boostinfo.pay > 1.0 then
                text = string.format(" Вы заработали %d вирт, из которых %d вирт будет добавлено к вашей зарплате", Z1, Z2)
                return {color, text}
            end
        end
        if message == " Не флуди!" then
            if delay.skill == 2 then
                delay.skill = 1
            end
            if delay.load == 2 then
                delay.load = 1
            end
            if delay.unload == 2 then
                delay.unload = 1
            end
            if delay.sms == 2 then
                delay.sms = 1
            end
            if delay.chat == 2 then
                delay.chat = 1
            end
            if delay.chatMon == 2 then
                delay.chatMon = 1
            end
            if delay.dir == 2 then
                delay.dir = 1
            end
        end
        if message == " У вас нет телефонного справочника!" then
            delay.dir = 0
        end
        if string.find(message, " Вы арендовали транспортное средство") and isTruckCar() then
            local message = sampGetDialogText()
            if string.find(message, "Стоимость") then
                local Z1 = string.match(message, "Стоимость аренды: {FFFF00}(%d+) вирт")
                write_table_log('arenda', {Z1}, 3)
            end
        end
        if string.find(message, " Вы заплатили штраф (%d+) вирт, Офицеру (%g+)") then
            local Z1, Z2 = string.match(message, " Вы заплатили штраф (%d+) вирт, Офицеру (%g+)")
            write_table_log('shtraf', {Z1, message}, 4)
        end
        if string.find(message, " Вашу машину отремонтировал%(а%) за (%d+) вирт, Механик (%g+)") and isTruckCar() then
            local Z1, Z2 = string.match(message, " Вашу машину отремонтировал%(а%) за (%d+) вирт, Механик (%g+)")
            write_table_log('repair', {Z1}, 5)
        end
        if string.find(message, " Автомеханик (%g+) заправил[^ ]* ваш автомобиль на 300 за (%d+) вирт") and isTruckCar() then
            local Z1, Z2 = string.match(message, " Автомеханик (%g+) заправил[^ ]* ваш автомобиль на 300 за (%d+) вирт")
            write_table_log('refill', {Z2}, 6)
        end
        if string.find(message, " Машина заправлена, за: (%d+) вирт") and isTruckCar() then
            local Z1 = string.match(message, " Машина заправлена, за: (%d+) вирт")
            write_table_log('refill', {Z1}, 7)
        end
        if string.find(message, " Вы купили канистру с 50 литрами бензина за (%d+) вирт") and isTruckCar() then
            local Z1 = string.match(message, " Вы купили канистру с 50 литрами бензина за (%d+) вирт")
            write_table_log('kanistr', {Z1}, 8)
        end

        if boostinfo.onServerMessage(color, message) then 
            return false
        end
    end

    function sampev.onShowDialog(DdialogId, Dstyle, Dtitle, Dbutton1, Dbutton2, Dtext)
        if Dstyle == 0 and string.find(Dtext, "{00AB06}Дальнобойщик{CECECE}") and string.find(Dtext, "{00AB06}Механик{CECECE}") then
            local Skill, SkillP, Rank, RankP = string.match( Dtext, ".+{00AB06}Дальнобойщик{CECECE}.*Скилл: (%d+)\tОпыт: .+ (%d+%.%d+)%%.*{CECECE}Ранг: (%d+)  \tОпыт: .+ (%d+%.%d+)%%")
            if Skill ~= nil then
                SkillP = tonumber(SkillP)
                RankP = tonumber(RankP)
                Skill = tonumber(Skill)
                Rank = tonumber(Rank)
                local gruzs =
                    (Skill < 10 and 10000 or
                    (Skill < 20 and 20000 or (Skill < 30 and 30000 or (Skill < 40 and 40000 or (Skill >= 40 and 50000)))))
                local S1 = gruzs / 100 * (1.1 ^ (50 - inifiles.Trucker.Skill))
                local S2 = 10000 * (1.1 ^ inifiles.Trucker.Skill)
                local S3 = (S1 * 100) / S2
                inifiles.Trucker.ReysSkill = math.ceil((100.0 - SkillP) / S3) / inifiles.boostinfo.exp
                inifiles.Trucker.ProcSkill = SkillP
                -- if inifiles.Trucker.ProcRank ~= RankP then
                --     inifiles.Trucker.ReysRank = math.ceil((100.0 - RankP) / (RankP - inifiles.Trucker.ProcRank))
                --     inifiles.Trucker.ProcRank = RankP
                -- end

                local currentRankExp = gruzs * (1.1 ^ Rank) -- Сколько опыта нужно всего для текущего ранга
                local expPerTrip = 10000 / 100 * (1.1 ^ (50 - Rank)) -- Опыта в ранг дает один рейс
                local percentPerTrip = expPerTrip / currentRankExp * 100 -- В процентах один рейс 
                -- 0.27  0.135
                local trips = (100 - RankP) / percentPerTrip -- Кол-во рейсов осталось до нового ранга
                inifiles.Trucker.ReysRank = math.ceil(trips / inifiles.boostinfo.exp) 
                inifiles.Trucker.ProcRank = RankP
                inifiles.Trucker.Skill = Skill
                inifiles.Trucker.Rank = Rank
                inifiles.Trucker.MaxZP = math.ceil( 50000 + (2500 * (1.1 ^ Skill)) + (2500 * (1.1 ^ Rank)) )
                settings_save()
            end
            if delay.skill ~= 0 then
                delay.skill = 0
                return false
            end
        end

        if DdialogId == 22 and Dstyle == 0 and string.find(Dtext, "Заводы") then
            delay.mon = 0
            mon_life = msk_timestamp
            mon_time = msk_timestamp
            prices_mon.n1, prices_mon.n2, prices_mon.y1, prices_mon.y2, prices_mon.l1, prices_mon.l2, prices_mon.lsn, prices_mon.lsy, prices_mon.lsl, prices_mon.sfn, prices_mon.sfy, prices_mon.sfl = string.match( Dtext, "[Заводы].*Нефтезавод №1.*.*Нефть: 0.(%d+) вирт.*Нефтезавод №2.*.*Нефть: 0.(%d+) вирт.*Склад угля №1.*.*Уголь: 0.(%d+) вирт.*Склад угля №2.*.*Уголь: 0.(%d+) вирт.*Лесопилка №1.*.*Дерево: 0.(%d+) вирт.*Лесопилка №2.*.*Дерево: 0.(%d+) вирт.*[Порты].*Порт ЛС.*.*Нефть: 0.(%d+) вирт.*.*Уголь: 0.(%d+) вирт.*.*Дерево: 0.(%d+) вирт.*Порт СФ.*.*Нефть: 0.(%d+) вирт.*.*Уголь: 0.(%d+) вирт.*.*Дерево: 0.(%d+) вирт" )

            for k, v in pairs(prices_mon) do
                if string.find(tostring(prices_mon[k]), "99") then
                    prices_mon[k] = tonumber(prices_mon[k]) + 1
                end
            end

            inifiles.tmonitor = {
                n1 = prices_mon.n1,
                n2 = prices_mon.n2,
                y1 = prices_mon.y1,
                y2 = prices_mon.y2,
                l1 = prices_mon.l1,
                l2 = prices_mon.l2,
                lsn = prices_mon.lsn,
                lsy = prices_mon.lsy,
                lsl = prices_mon.lsl,
                sfn = prices_mon.sfn,
                sfy = prices_mon.sfy,
                sfl = prices_mon.sfl,
                time = msk_timestamp
            }
            settings_save()

            if delay.chatMon == -1 then
                SendMonText =
                    string.format(
                    "[ЛС Н:%d У:%d Л:%d] [1 Н:%d У:%d Л:%d] [2 Н:%d У:%d Л:%d] [CФ Н:%d У:%d Л:%d]",
                    (prices_mon.lsn / 100),
                    (prices_mon.lsy / 100),
                    (prices_mon.lsl / 100),
                    (prices_mon.n1 / 100),
                    (prices_mon.y1 / 100),
                    (prices_mon.l1 / 100),
                    (prices_mon.n2 / 100),
                    (prices_mon.y2 / 100),
                    (prices_mon.l2 / 100),
                    (prices_mon.sfn / 100),
                    (prices_mon.sfy / 100),
                    (prices_mon.sfl / 100)
                )
                delay.chatMon = 1
            end
            if script_run then
                transponder_delay = 100
                return false
            end
        end

        if delay.dir ~= 0 then
            if string.find(Dtitle, "справочник") and delay.dir == 2 then
                sampSendDialogResponse(DdialogId, 1, 1, "Работы")
                delay.dir = 3
                return false
            end

            if string.find(Dtitle, "Работы") and delay.dir == 3 then
                if Dtext:find("Дальнобойщик") then 
                    local arr = split(Dtext, "\n")
                    dir_list = 0
                    dir_list_text = ""
                    for i = 1, #arr do 
                        if arr[i]:find("Дальнобойщик") then 
                            dir_list = i 
                            dir_list_text = arr[i]
                            break
                        end
                    end
                    lua_thread.create(
                        function()
                            repeat
                                wait(0)
                            until delay.dir == 4
                            wait(550)
                            sampSendDialogResponse(DdialogId, 1, dir_list - 1, "Дальнобойщик")
                        end
                    )
                else
                    sampShowDialog(0,"Дальнобойщик","{ffffff}Список пуст","Закрыть","",0)
                end
                delay.dir = 4
                return false
            end

            if string.find(Dtitle, "Дальнобойщик") and string.find(Dtext, "AFK секунд") and delay.dir == 4 then
                delay.dir = 0
                sampShowDialog(222, Dtitle, Dtext, Dbutton1, Dbutton2, Dstyle)
                return false
            end
        end

        if boostinfo.dialog(DdialogId, Dstyle, Dtitle, Dbutton1, Dbutton2, Dtext) then 
            return false
        end 
    end

    function sampev.onCreate3DText(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, text)
        lua_thread.create(
            function(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, textt)
                for k, v in pairs(find_3dText) do

                    if string.find(text, v) then
                        if (msk_timestamp - id_3D_text) > 1 then
                            wait_auto = msk_timestamp
                        end
                        id_3D_text = id
                        if text:find("Порт") then
                            unload_location = true
                            local one_plus = function(price)
                                for i = 1, #price do
                                    if string.find(tostring(price[i]), "99") then
                                        price[i] = tonumber(price[i]) + 1
                                    end
                                end
                                return price[1], price[2], price[3]
                            end
                            local cargoN, cargoY, cargoL = string.match(text, v)
                            cargoN, cargoY, cargoL = one_plus({cargoN, cargoY, cargoL})
                            luChecker.set3Dtext("Порт", {prices_3dtext[k .. "n"], prices_3dtext[k .. "y"], prices_3dtext[k .. "l"]}, {cargoN, cargoY, cargoL}, position)
                            prices_3dtext[k .. "n"], prices_3dtext[k .. "y"], prices_3dtext[k .. "l"] = cargoN, cargoY, cargoL
                            prices_3dtext_id[k .. "n"], prices_3dtext_id[k .. "y"], prices_3dtext_id[k .. "l"] = id, id, id
                            prices_3dtext_pos[k .. "n"], prices_3dtext_pos[k .. "y"], prices_3dtext_pos[k .. "l"] = position, position, position
                            local port = (text:find("ЛС") and "ЛС" or "СФ")
                            local ctext =
                                string.format(
                                "Порт %s\nНефть: 0.%s\nУголь: 0.%s\nДерево: 0.%s ",
                                port,
                                prices_3dtext[k .. "n"],
                                prices_3dtext[k .. "y"],
                                prices_3dtext[k .. "l"]
                            )
                            current_warehouse =
                                (current_load == 1 and k .. "n" or
                                (current_load == 2 and k .. "y" or (current_load == 3 and k .. "l" or "")))
                            repeat
                                wait(0)
                            until sampIs3dTextDefined(id)
                            if inifiles.Settings.LightingPrice then
                                if current_load == 1 then
                                    ctext = ctext:gsub("Нефть:", "{FFFFFF}Нефть:")
                                    ctext = ctext:gsub("Уголь:", "{FFFF00}Уголь:")
                                elseif current_load == 2 then
                                    ctext = ctext:gsub("Уголь:", "{FFFFFF}Уголь:")
                                    ctext = ctext:gsub("Дерево:", "{FFFF00}Дерево:")
                                elseif current_load == 3 then
                                    ctext = ctext:gsub("Дерево:", "{FFFFFF}Дерево:")
                                end
                            end
                            sampCreate3dTextEx(
                                id,
                                ctext,
                                0xFFFFFF00,
                                position.x,
                                position.y,
                                position.z,
                                distance,
                                testLOS,
                                attachedPlayerId,
                                attachedVehicleId
                            )
                        else
                            local cargo_save = string.match(text, v)
                            luChecker.set3Dtext("Склад", {prices_3dtext[k], k}, {cargo_save, k}, position)
                            prices_3dtext[k] = cargo_save
                            prices_3dtext_id[k] = id
                            prices_3dtext_pos[k] = position
                            load_location = true
                            current_warehouse = k
                        end
                    end
                end
            end,
            id,
            color,
            position,
            distance,
            testLOS,
            attachedPlayerId,
            attachedVehicleId,
            text
        )
    end

    function sampev.onRemove3DTextLabel(Cid) -- f3d2
        lua_thread.create(function(Cid)
            if id_3D_text == Cid then
                id_3D_text = msk_timestamp
                load_location = false
                unload_location = false
                current_warehouse = "none"
            end
            local result, key = isTruck3dTextDefined(Cid)
            if result then
                for i = 1, #key do
                    prices_3dtext_id[key[i]] = nil
                    prices_3dtext[key[i]] = 0
                end
            end
        end, Cid)
    end
    utf8({ "sampev", "onShowDialog" }, "AnsiToUtf8", "Utf8ToAnsi")
    utf8({ "sampev", "onServerMessage" }, "AnsiToUtf8", "Utf8ToAnsi")
    utf8({ "sampev", "onCreate3DText" }, "AnsiToUtf8", "Utf8ToAnsi")
end

function isTruck3dTextDefined(id)
    local result = false
    local delete = {}
    local x, y, z = getCharCoordinates(PLAYER_PED)
    for k,v in pairs(prices_3dtext_id) do
        local dist = getDistanceBetweenCoords3d(x, y, z, prices_3dtext_pos[k].x, prices_3dtext_pos[k].y, prices_3dtext_pos[k].z)
        if id == v and v ~= -1 and dist > 20 then
            result = true
            delete[#delete+1] = k
        end
    end
    return result, delete
end

function say(text)
    sampAddChatMessage(tostring(text),-1)
end

function write_table_log(key, param, Log)
    if Log >= 3 and Log ~= 9 then
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] - tonumber(param[1])
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] - tonumber(param[1])

        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] + tonumber(param[1])
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] + tonumber(param[1])
    end
    if inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key..'count'] ~= nil then
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key..'count'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key..'count'] + 1
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key..'count'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key..'count'] + 1
    end

    if key == 'zagruzka' then
        inifiles.Settings.DataLoad = os.date("%d.%m.%Y", msk_timestamp)
        inifiles.Settings.HourLoad = os.date("%H", msk_timestamp)
        if inifiles.Trucker.MaxZP > tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp) then
            inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] - tonumber(param[1])
            inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] - tonumber(param[1])

            inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] + tonumber(param[1])
            inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] + tonumber(param[1])
        end
    end

    if key == 'razgruzka' then
        if inifiles.Trucker.MaxZP > tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp)then
            if inifiles.Settings.HourLoad ~= os.date("%H", msk_timestamp) or inifiles.Settings.DataLoad ~= os.date("%d.%m.%Y", msk_timestamp)  then
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['zp'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['zp'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['zp'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['zp'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] + tonumber(param[1])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] + tonumber(param[1])
            else
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['zp'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['zp'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['zp'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['zp'] + tonumber(param[2])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)]['pribil'] + tonumber(param[1])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day['pribil'] + tonumber(param[1])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)][key] + tonumber(param[1])
                inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] = inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].day[key] + tonumber(param[1])
            end
            inifiles.Settings.HourLoad = os.date("%H", msk_timestamp)
            inifiles.Settings.DataLoad = os.date("%d.%m.%Y", msk_timestamp)
        end
    end

    local text_to_log = {
        [1] = { string.format('Загрузка за %s$ %s', param[1], (inifiles.Trucker.MaxZP < tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp) and ' [Достигнут лимит зарплаты]' or '') )},
        [2] = { string.format('Разгрузка за %s$ | Заработано %s$ %s', param[1], param[2], (inifiles.Trucker.MaxZP < tonumber(inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)].zp) and ' [Достигнут лимит зарплаты]' or '')) },
        [3] = { string.format('Аренда фуры за %s$', param[1]) },
        [4] = { string.format('Штраф %s$ офицеру %s', param[1], param[2]) },
        [5] = { string.format('Починка фуры за %s$', param[1]) },
        [6] = { string.format('Заправка фуры за %s$', param[1]) },
        [7] = { string.format('Заправка фуры за %s$', param[1]) },
        [8] = { string.format('Покупка канистры за %s$', param[1]) },
        [9] = { string.format('PayDay') }
    }
    for k, v in pairs(text_to_log[Log]) do
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].event[#inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].event + 1] = os.date("%X", msk_timestamp).." | "..v
    end
    settings_save()
end

function logAvailable()
    if msk_timestamp == 0 then return end
    if inifiles.log == nil then
        inifiles.log = {}
        settings_save()
    end
    if inifiles.log[os.date("%d.%m.%Y", msk_timestamp)] == nil then
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)] = {
            event = {},
            hour = {},
            day = {
                arenda = 0,
                arendacount = 0,
                zagruzka = 0,
                zagruzkacount = 0,
                razgruzka = 0,
                razgruzkacount = 0,
                pribil = 0,
                shtraf = 0,
                shtrafcount = 0,
                repair = 0,
                repaircount = 0,
                refill = 0,
                refillcount = 0,
                kanistr = 0,
                kanistrcount = 0,
                zp = 0
            }
        }
        settings_save()
    end
    if inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)] == nil then
        inifiles.log[os.date("%d.%m.%Y", msk_timestamp)].hour[os.date("%H", msk_timestamp)] = {
            arenda = 0,
            arendacount = 0,
            zagruzka = 0,
            zagruzkacount = 0,
            razgruzka = 0,
            razgruzkacount = 0,
            pribil = 0,
            shtraf = 0,
            shtrafcount = 0,
            repair = 0,
            repaircount = 0,
            refill = 0,
            refillcount = 0,
            kanistr = 0,
            kanistrcount = 0,
            zp = 0
        }
        settings_save()
    end
end

function isTruckCar()
    if isCharInModel(PLAYER_PED, 403) or isCharInModel(PLAYER_PED, 514) or isCharInModel(PLAYER_PED, 515) then --463 ubrat or isCharInModel(PLAYER_PED, 463)
        if getDriverOfCar(getCarCharIsUsing(playerPed)) == playerPed then
            return true
        else
            return false
        end
    else
        return false
    end
end

function ChangeCena(st)
    if st > 0 then
        if workload == 1 then
            if inifiles.Price.UnLoad >= 0 and inifiles.Price.UnLoad < 900 then
                inifiles.Price.UnLoad = inifiles.Price.UnLoad + 100
                settings_save()
            end
        else
            if inifiles.Price.Load >= 0 and inifiles.Price.Load < 900 then
                inifiles.Price.Load = inifiles.Price.Load + 100
                settings_save()
            end
        end
    else
        if workload == 1 then
            if inifiles.Price.UnLoad > 0 and inifiles.Price.UnLoad <= 900 then
                inifiles.Price.UnLoad = inifiles.Price.UnLoad - 100
                settings_save()
            end
        else
            if inifiles.Price.Load > 0 and inifiles.Price.Load <= 900 then
                inifiles.Price.Load = inifiles.Price.Load - 100
                settings_save()
            end
        end
    end
end

function drawClickableText(text, posX, posY)
    if text ~= nil and posX ~= nil and posY ~= nil then
        local textLenght = renderGetFontDrawTextLength(font, text)
        local textHeight = renderGetFontDrawHeight(font)
        local curX, curY = getCursorPos()
        if (control or sampIsChatInputActive()) and curX >= posX and curX <= posX + textLenght and curY >= posY and curY <= posY + textHeight then
            renderDrawBox(posX - 3, posY, textLenght + 6, textHeight, 0x556AB1FF)
        end
        renderFontDrawText(font, text, posX, posY, "0xFF" .. inifiles.Render.Color1)
        if curX >= posX and curX <= posX + textLenght and curY >= posY and curY <= posY + textHeight then
            if control or sampIsChatInputActive() then
                renderFontDrawText(font, text, posX, posY, "0x70" .. inifiles.Render.Color2)
                if control and mover.hit(posX, posY, textLenght, textHeight) or not control and isKeyJustPressed(1) then
                    return true
                else
                    return false
                end
            end
        end
    else
        return false
    end
end

--------------------------------------------------------------------------------
--------------------------------------GMAP--------------------------------------
--------------------------------------------------------------------------------
delay_start = 0

function clearSoloMessage()
    solo_message_send = {
        name = "",
        id = -1,
        action = "",
        cargo = "",
        time = 0
    }
end

function doPair_G()
    if pair_yes ~= nil then
        if os.time() - pair_yes.time < 60 then
            if wasKeyPressed(vkeys["VK_G"]) then
                pair_mode_id = tonumber(pair_yes.id)
                if sampIsPlayerConnected(pair_mode_id) then
                    error_message(1, '')
                    para_message_send = nil
                    pair_mode_name = sampGetPlayerNickname(pair_mode_id)
                    menu[4][1] = "SMS » " .. pair_mode_name .. "[" .. pair_mode_id .. "]"
                    pair_mode = true
                    menu[4].run = true
                    transponder_delay = 100
                else
                    pair_mode_id = -1
                    pair_mode = false
                    menu[4].run = false
                    sampAddChatMessage("Ошибка! Игрок под этим ID не в сети.", -1)
                end
                pair_yes = nil
            end
        else
            pair_yes = nil
        end
    end
end

function transponder()
    new_pair = {}
    error_array = {}
    solo_data_antiflood = {}
    clearSoloMessage()
    while true do
        wait(0)
        if script_run and inifiles.Settings.transponder then
            delay_start = os.clock()
            repeat
                wait(0)
            until os.clock() * 1000 - (delay_start * 1000) > transponder_delay
            if inifiles.Settings.transponder then
                local request_table = {}
                request_table["request"] = 1
                local ip, port = sampGetCurrentServerAddress()
                local _, myid = sampGetPlayerIdByCharHandle(PLAYER_PED)
                local x, y, z = getCharCoordinates(playerPed)
                local result, myid = sampGetPlayerIdByCharHandle(PLAYER_PED)
                local myname = sampGetPlayerNickname(myid)

                if (os.time() - afk_solo_message_false < 7 or os.time() - live > 7) or (solo_message_send.time ~= 0 and os.time() - solo_message_send.time > 5) then -- Очистить если данные устарели
                    clearSoloMessage()
                end

                request_table["info"] = {
                    server = ip .. ":" .. tostring(port),
                    sender = myname,
                    pos = {x = x, y = y, z = z, heading = getCharHeading(playerPed)},
                    data = {
                        pair_mode_name = pair_mode_name,
                        is_truck = isTruckCar(),
                        gruz = current_load,
                        skill = inifiles.Trucker.Skill,
                        rank = inifiles.Trucker.Rank,
                        id = myid,
                        paraid = pair_mode_id,
                        timer = timer,
                        tmonitor = inifiles.tmonitor,
                        version = inifiles.version,
                        platinum = inifiles.platinum.status
                    },
                    solo_message = solo_message_send
                }
                request_table['random'] = tostring(os.clock()):gsub('%.', '')

                if pair_mode and pair_mode_name ~= nil then
                    request_table["info"]['data']["pair_mode_name"] = pair_mode_name
                else
                    request_table["info"]['data']["pair_mode_name"] = "____"
                end

                download_call = 0
                collecting_data = false
                wait_for_response = true
                local response_path = os.tmpname()
                down = false
                download_id_4 = downloadUrlToFile(
                    "http://th.deadpoo.net/" .. encodeJson(request_table),
                    response_path,
                    function(id, status, p1, p2)
                        if stop_downloading_4 then
                            stop_downloading_4 = false
                            download_id_4 = nil
                            return false
                        end
                        if status == dlstatus.STATUS_ENDDOWNLOADDATA then
                            down = true
                            download_id_4 = nil
                        end
                        if status == dlstatus.STATUSEX_ENDDOWNLOAD then
                            wait_for_response = false
                            download_id_4 = nil
                        end
                    end
                )
                while wait_for_response do
                    wait(10)
                end
                processing_response = true

                if down and doesFileExist(response_path) then
                    local f = io.open(response_path, "r")
                    if f then
                        local fileText = f:read("*a")
                        if fileText ~= nil and #fileText > 0 then
                            try(function()
                                info = decodeJson(fileText)
                            end, function(e)
                                sampfuncsLog(fileText)
                                sampAddChatMessage("[TruckHUD]: Ошибочный ответ сервера!",-1)
                                info = nil
                            end)
                            if info == nil then
                                print("{ff0000}[" .. string.upper(thisScript().name) .. "]: Был получен некорректный ответ от сервера.")
                            else
                                if download_call == 0 then
                                    if request_table["info"]["solo_message"]["name"] == solo_message_send.name then
                                        clearSoloMessage()
                                    end
                                    transponder_delay = info.delay
                                    response_timestamp = info.timestamp
                                    if info.base ~= nil then
                                        transponder_solo_message(info)
                                        base = info.base
                                        error_message('2', '')
                                        local minKD = 1000000
                                        local dialogText = 'Имя[ID]\tСкилл\tФура/Груз\tНапарник\n'
                                        local tmonitor = {}
                                        for k,v in pairs(base) do
                                            if v.pair_mode_name == myname then
                                                if new_pair[k] == nil then
                                                    if sampIsPlayerConnected(v.id) and sampGetPlayerNickname(v.id) == k then
                                                        new_pair[k] = true
                                                        sampAddChatMessage('TruckHUD: Игрок '..k..'['..v.id..'] добавил Вас в режим пары.', -1)
                                                        if pair_mode_id ~= v.id then
                                                            sampAddChatMessage('TruckHUD: Нажмите {e63939}"G"{FFFFFF} чтобы принять его в напарники.', -1)
                                                            pair_yes = {
                                                                time = os.time(),
                                                                id = v.id
                                                            }
                                                        end
                                                    end
                                                end
                                            end
                                            if new_pair[k] ~= nil and v.pair_mode_name ~= myname then
                                                sampAddChatMessage('TruckHUD: Игрок '..k..'['..v.id..'] убрал Вас из режима пары.', -1)
                                                new_pair[k] = nil
                                            end
                                            if inifiles.blacklist[k] == nil then
                                                inifiles.blacklist[k] = false
                                            end
                                            if (not inifiles.Settings.blacklist_inversion and inifiles.blacklist[k] == false) or (inifiles.Settings.blacklist_inversion and inifiles.blacklist[k] == true) then
                                                if v.tmonitor ~= nil and v.tmonitor.lsn ~= nil and tonumber(v.tmonitor.lsn) ~= 0 then
                                                    local monKD = msk_timestamp - v.tmonitor.time
                                                    if monKD > 0 then
                                                        if monKD < minKD then
                                                            minKD = monKD
                                                            tmonitor = v.tmonitor
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                        if minKD ~= 1000000 then
                                            if mon_ctime < tmonitor.time then
                                                mon_time = tmonitor.time
                                                for k, v in pairs(prices_mon) do
                                                    if tmonitor[k] ~= nil then
                                                        prices_mon[k] = tmonitor[k]
                                                    end
                                                end
                                            end
                                        end
                                    end

                                    if info.result == "para" then
                                        error_message('2', '')
                                        pair_timestamp = info.data.timestamp
                                        base[pair_mode_name].pos = { x = info.data.x, y = info.data.y, z = info.data.z }
                                        base[pair_mode_name].heading = info.data.heading
                                        pair_table = base[pair_mode_name]
                                        pair_status = 200
                                        if para_message_send == nil then
                                            para_message_send = 1
                                            sampAddChatMessage("Установлен напарник "..pair_mode_name.."["..pair_mode_id.."]"..". Теперь вы можете пользоваться картой.", -1)
                                            sampAddChatMessage(string.format("Активация в фуре: %s. Без фуры: %s + %s.", inifiles.Settings.Key3:gsub("VK_", ""), inifiles.Settings.Key3:gsub("VK_", ""), inifiles.Settings.Key2:gsub("VK_", "")), -1)
                                        end
                                    elseif info.result == "error" then
                                        if info.reason ~= nil then
                                            if info.reason == 403 then
                                                error_message('2', '')
                                                pair_status = info.reason
                                                error_message('1', pair_mode_name.."["..pair_mode_id.."] пока не установил Вас напарником в своем TruckHUD.")
                                            elseif info.reason == 404 then
                                                error_message('2', '')
                                                pair_status = info.reason
                                                error_message('1', pair_mode_name.."["..pair_mode_id.."] не найден в базе игроков TruckHUD")
                                            elseif info.reason == 425 then
                                                error_message('2', 'Слишком частые запросы на хостинг. Разберитесь с этим или обратитесь за помощью в группу vk.com/rubin.mods')
                                            end
                                        end
                                    end
                                end
                                wait_for_response = false
                                info = nil
                            end
                        end
                        fileText = nil
                        f:close()
                        f = nil
                    end
                else
                    error_message('2', 'Не получил ответа от хостинга. Найдите причину с помощью /truck server_help или напишите о проблеме в группу vk.com/rubin.mods.')
                end
                if doesFileExist(response_path) then
                    os.remove(response_path)
                end
                request_table = nil
                processing_response = false
            end
        end
    end
end

function fix_l(symbol, cargo_msg)
    if symbol == "l" then
        if cargo_msg == "lsn" or cargo_msg == "lsy" then
            return false
        end
    end
    return true
end

solo_antiflood_message = {}
function transponder_solo_message(info)
    if info.solo_data ~= nil then
        for sender, solo_data in pairs(info.solo_data) do
            if (inifiles.blacklist[sender] ~= nil and not inifiles.blacklist[sender]) and info.timestamp - solo_data.time < 5 and getNameById(tonumber(solo_data.id)) == solo_data.name then
                if solo_data_antiflood[sender] == nil then
                    solo_data_antiflood[sender] = {}
                end
                local result_find = false -- Отклонить показ сообщения
                local check_label = { "id", "name", "action", "cargo" }

                local cargo_symbol = (inifiles.Settings.luCheckerCargo == 1 and "n" or (inifiles.Settings.luCheckerCargo == 2 and "y" or (inifiles.Settings.luCheckerCargo == 3 and "l" or "")))

                if cargo_symbol ~= "" or inifiles.Settings.luCheckerCargo == 4 then
                    if (solo_data["cargo"]:find(cargo_symbol) and fix_l(cargo_symbol, solo_data["cargo"])) or inifiles.Settings.luCheckerCargo == 4 then
                        for i = 1, #solo_data_antiflood[sender] do -- Поиск дубликата
                            local counter = 0
                            for s = 1, #check_label do
                                if solo_data[s] == solo_data_antiflood[sender][i][s] then
                                    counter = counter + 1
                                end
                            end
                            if counter == 4 and os.time() - solo_data_antiflood[sender][i]["antiflood"] < 10 then
                                result_find = true
                                break
                            else
                                if af_say == nil then
                                    af_say = {}
                                end
                                local key = string.format("%s%s", solo_data_antiflood[sender][i]["name"], solo_data_antiflood[sender][i]["time"])

                                if af_say[key] == nil then
                                    af_say[key] = true
                                end
                            end
                        end
                        if not result_find then
                            if texts_of_reports[solo_data["cargo"]] ~= nil then
                                local text1 = string.format("%s[%s] %s %s.", solo_data.name, solo_data.id, (solo_data.action == "load" and "загрузился на" or "разгрузил"), texts_of_reports[solo_data["cargo"]])
                                local text = string.format("%s Отправил: %s", text1, sender)
                                if solo_antiflood_message[text1] == nil or (os.time() - solo_antiflood_message[text1] > 3) then
                                    solo_antiflood_message[text1] = os.time()
                                    addChatMessage(text)
                                end
                            end
                        end
                        solo_data_antiflood[sender][#solo_data_antiflood[sender]+1] = solo_data
                        solo_data_antiflood[sender][#solo_data_antiflood[sender]]["antiflood"] = os.time()
                    end
                end
            end
        end
    end
end


function error_message(key, text)
    if text ~= '' then
        if error_array[key] == nil then
            error_array[key] = true
            sampAddChatMessage(text, -1)
        end
    else
        if error_array[key] ~= nil then
            if key == '2' or key == '3' then
                sampAddChatMessage('Связь с сервером TruckHUD возобновлена.', -1)
            end
            error_array[key] = nil
        end
    end
end

function count_next()
        local count = (transponder_delay - (os.clock() * 1000 - delay_start * 1000)) / 1000
        if count >= 0 then
            return string.format("%0.3fс", count)
        elseif wait_for_response then
            return "Ожидание ответа" -- WAITING FOR RESPONSE
        elseif processing_response then
            return "Обработка ответа" -- PROCESSING RESPONSE
        else
            return "Выполнение запроса" -- PERFOMING REQUEST
        end
end

function dn(nam)
    file = getGameDirectory() .. "\\moonloader\\resource\\TruckHUD\\" .. nam
    if not doesFileExist(file) then
        local target, temp = file, file .. ".tmp"
        downloadUrlToFile("http://th.deadpoo.net/download/" .. nam, temp, function(id, status)
            if status ~= dlstatus.STATUSEX_ENDDOWNLOAD then return end
            local f = io.open(temp, "rb")
            local good = f and f:read(4) == "\137PNG"
            if f then f:close() end
            if not good or not os.rename(temp, target) then os.remove(temp) end
        end)
    end
end

-- Картинки карты могут еще скачиваться. Возвращает true, когда загружены все три
function textures()
    local function picture(loaded, name)
        local path = getGameDirectory() .. "\\moonloader\\resource\\TruckHUD\\" .. name
        return loaded or doesFileExist(path) and renderLoadTextureFromFile(path) or nil
    end
    player, truck, map = picture(player, "pla.png"), picture(truck, "truck.png"), picture(map, "map.png")
    return player ~= nil and truck ~= nil and map ~= nil
end

function init()
    if not doesDirectoryExist(getGameDirectory() .. "\\moonloader\\resource") then
        createDirectory(getGameDirectory() .. "\\moonloader\\resource")
    end
    if not doesDirectoryExist(getGameDirectory() .. "\\moonloader\\resource\\TruckHUD") then
        createDirectory(getGameDirectory() .. "\\moonloader\\resource\\TruckHUD")
    end
    dn("truck.png")
    dn("pla.png")
    dn("map.png")

    textures()

    font10 = renderCreateFont("Segoe UI", 10, 13)
    resX, resY = getScreenResolution()

    if resX > 1024 and resY >= 1024 then
        bX = (resX - 1024) / 2
        bY = (resY - 1024) / 2
        size = 1024
        iconsize = 32
    elseif resX > 720 and resY >= 720 then
        bX = (resX - 720) / 2
        bY = (resY - 720) / 2
        size = 720
        iconsize = 24
    else
        bX = (resX - 512) / 2
        bY = (resY - 512) / 2
        size = 512
        iconsize = 16
    end
end

function fastmap()
    init()
    dialogActiveClock = os.time()
    while true do
        wait(0)
        if inifiles.Settings.transponder and inifiles.Settings.fastmap then
            if sampIsDialogActive() then
                dialogActiveClock = os.time()
            end

            if pair_mode and
                pair_status == 200 and
                not sampIsDialogActive() and
                (os.time() - dialogActiveClock) > 1 and
                not sampIsScoreboardOpen() and
                not isSampfuncsConsoleActive() and
               ( (isKeyDown(vkeys[inifiles.Settings.Key3]) and isKeyDown(vkeys[inifiles.Settings.Key2]) or (isTruckCar() and isKeyDown(vkeys[inifiles.Settings.Key3])))) and textures()
            then
                fastmapshow = true
                local x, y = getCharCoordinates(playerPed)
                renderDrawTexture(map, bX, bY, size, size, 0, 0xFFFFFFFF)

                if isTruckCar() then
                    renderDrawTexture( truck, getX(x), getY(y), iconsize, iconsize, -getCharHeading(playerPed) + 90, -1 )
                else
                    renderDrawTexture( player, getX(x), getY(y), iconsize, iconsize, -getCharHeading(playerPed), -1 )
                end

                if pair_table ~= nil and pair_table["pos"] ~= nil and pair_table["pos"]["x"] ~= nil then
                    color = 0xFFdedbd2
                    if pair_table["is_truck"] then
                        renderDrawTexture(truck, getX(pair_table["pos"]["x"]), getY(pair_table["pos"]["y"]), iconsize, iconsize, -pair_table["heading"] + 90, -1 )
                    else
                        renderDrawTexture(player, getX(pair_table["pos"]["x"]), getY(pair_table["pos"]["y"]), iconsize, iconsize, -pair_table["heading"], -1 )
                    end
                end
            else
                fastmapshow = nil
            end
        end
    end
end

function getX(x)
    x = math.floor(x + 3000)
    return bX + x * (size / 6000) - iconsize / 2
end

function getY(y)
    y = math.floor(y * -1 + 3000)
    return bY + y * (size / 6000) - iconsize / 2
end

function onScriptTerminate(LuaScript, quitGame)
    if LuaScript == thisScript() then
        stop_downloading_1 = true
        stop_downloading_2 = true
        stop_downloading_3 = true
        stop_downloading_4 = true
        stop_downloading_5 = true
        for k, v in pairs(pickupLoad) do
            if v.pickup ~= nil then
                if doesPickupExist(v.pickup) then
                    removePickup(v.pickup)
                    v.pickup = nil
                end
            end
        end
        delete_all__3dTextplayers()
        if (pttBlip or 0) ~= 0 then removeBlip(pttBlip) end
        if (ptt3dText or 0) ~= 0 and sampIs3dTextDefined(ptt3dText) then
            sampDestroy3dText(ptt3dText)
        end
        deleteActor(999)
    end
end

function get_time()
    _time = os.time()
    if inifiles.Settings.transponder then
        local adress = os.getenv('TEMP')..'\\truck-timestamp'
        local url = 'http://th.deadpoo.net/timestamp'
        downloadUrlToFile(url, adress, function(id, status, p1, p2)
            if status == dlstatus.STATUSEX_ENDDOWNLOAD then
                if doesFileExist(adress) then
                local f = io.open(adress, 'r')
                    if f then
                      local time = f:read('*a')
                      msk_timestamp = tonumber(time)
                      f:close()
                      os.remove(adress)
                    else
                        msk_timestamp = os.time()
                        sampAddChatMessage('TruckHUD: Ошибка получения точного времени. Используется локальное.', -1)
                    end
                end
            end
            if status == 58 then
                if msk_timestamp == 0 then
                    msk_timestamp = os.time()
                    sampAddChatMessage('TruckHUD: Ошибка получения точного времени. Используется локальное.', -1)
                end
            end
        end)
    else
        msk_timestamp = os.time()
        sampAddChatMessage('TruckHUD: Ошибка получения точного времени. Используется локальное.', -1)
    end

    repeat wait(0) until msk_timestamp > 0

    while true do
        wait(500)
        msk_timestamp = msk_timestamp + (os.time() - _time)
        _time = os.time()
        if inifiles.Settings.AutoClear then
            collectgarbage("step")
        end
    end
end

function split(str, delim, plain)
    local tokens, pos, plain = {}, 1, not (plain == false) --[[ delimiter is plain text by default ]]
    repeat
        local npos, epos = string.find(str, delim, pos, plain)
        table.insert(tokens, string.sub(str, pos, npos and npos - 1))
        pos = epos and epos + 1
    until not pos
    return tokens
end

function showUsers()
    local dialogText = 'Имя[ID] AFK\tВерсия скрипта\n'
    local trucker_count = 0
    local _, myid = sampGetPlayerIdByCharHandle(PLAYER_PED)
    for k,v in pairs(base) do
        if v.pair_mode_name ~= nil and v.is_truck ~= nil and v.gruz ~= nil and v.skill ~= nil and v.id ~= nil and v.paraid ~= nil and v.timer ~= nil and v.tmonitor ~= nil then
            if (sampIsPlayerConnected(v.id) or myid == v.id) and sampGetPlayerNickname(v.id) == k then
                trucker_count = trucker_count + 1
                local afk = math.ceil(msk_timestamp - v.timestamp)
                dialogText = string.format('%s%s[%s] %s\t%s\n', dialogText, k, v.id, (afk > 10 and '[AFK: '..afk..']' or ''), (v.version ~= nil and v.version or "Неизвестно"))
            end
        end
    end
    sampShowDialog(0, 'Дальнобойщики со скриптом в сети: '..trucker_count, (#dialogText == 0 and 'Список пуст' or dialogText), 'Выбрать', 'Закрыть', 5)
end

function showTruckers()
    local dialogText = 'Имя[ID] AFK\tСкилл / Ранг\tФура / Груз\tНапарник\n'
    local trucker_count = 0

    local _, myid = sampGetPlayerIdByCharHandle(PLAYER_PED)
    for k,v in pairs(base) do
        if v.pair_mode_name ~= nil and v.is_truck ~= nil and v.gruz ~= nil and v.skill ~= nil and v.id ~= nil and v.paraid ~= nil and v.timer ~= nil and v.tmonitor ~= nil then
            if (sampIsPlayerConnected(v.id) or myid == v.id) and sampGetPlayerNickname(v.id) == k then
                trucker_count = trucker_count + 1
                local afk = math.ceil(msk_timestamp - v.timestamp)
                local platinum = ""
                if v.platinum then
                    platinum = "[VIP] "
                end
                dialogText = string.format('%s%s%s[%s] %s\t%s / %s\t%s\t%s\n', dialogText, platinum, k, v.id, (afk > 10 and '[AFK: '..afk..']' or ''), v.skill, v.rank, ( (v.is_truck and 'Да ' or 'Нет ')..(v.gruz == 0 and '/ Нет' or (v.gruz == 1 and '/ Нефть' or (v.gruz == 2 and '/ Уголь' or (v.gruz == 3 and '/ Дерево' or '/ Нет')))) ), ( v.pair_mode_name == '____' and 'Нет' or v.pair_mode_name..'['..v.paraid..']'))
            end
        end
    end
    sampShowDialog(0, 'Дальнобойщики со скриптом в сети: '..trucker_count, (#dialogText == 0 and 'Список пуст' or dialogText), 'Выбрать', 'Закрыть', 5)
end

function renderTruckers()
    font_t = renderCreateFont(inifiles.Render.FontName, inifiles.Render.FontSize, inifiles.Render.FontFlag)
    _3dTextplayers = {}
    while true do
        wait(0)
        if script_run and inifiles.Settings.TruckRender then
            for id = 0, 999 do
                if sampIsPlayerConnected(id) then
                    local nickname = sampGetPlayerNickname(id)
                    if base[nickname] ~= nil then
                        local stream, ped = sampGetCharHandleBySampPlayerId(id)
                        if stream then
                            if (isCharInModel(ped, 403) or isCharInModel(ped, 514) or isCharInModel(ped, 515)) then
                                sec_timer = (base[nickname].platinum and 120 or 180)
                                local car = storeCarCharIsInNoSave(ped)
                                local result, idcar = sampGetVehicleIdByCarHandle(car)
                                if _3dTextplayers[id] == nil and result then
                                    _3dTextplayers[id] = sampCreate3dText(' ', -1, 0.0, 0.0, 0.0, 30.0, false, -1, idcar)
                                end
                                if _3dTextplayers[id] ~= nil and result then
                                    local timer_player = sec_timer - (base[nickname].timer > 1000 and os.difftime(msk_timestamp, base[nickname].timer) or (sec_timer+1))
                                    local color = (timer_player <= 0 and inifiles.Render.Color2 or (timer_player <= 10 and 'b50000' or inifiles.Render.Color2))
                                    local kd_player = (timer_player > 0
                                        and
                                        string.format('{%s}<< {%s}%d:%02d {%s}>>', inifiles.Render.Color1, color, math.floor(timer_player / 60), timer_player % 60, inifiles.Render.Color1)
                                        or
                                        string.format('{%s}<< {%s}0:00 {%s}>>', inifiles.Render.Color1, inifiles.Render.Color2, inifiles.Render.Color1)
                                    )
                                    local gruz_player = string.format('{%s}%s', inifiles.Render.Color2,
                                    (base[nickname].gruz == 0 and 'Нет груза' or (base[nickname].gruz == 1 and 'Нефть' or (base[nickname].gruz == 2 and 'Уголь' or (base[nickname].gruz == 3 and 'Дерево' or 'Нет'))))
                                    )
                                    local para_player = string.format('{%s}%s', inifiles.Render.Color2,
                                    (base[nickname].pair_mode_name ~= '____' and base[nickname].pair_mode_name..'['..base[nickname].paraid..']' or 'Нет напарника')
                                    )
                                    local pair_kd = ''
                                    if base[nickname].pair_mode_name ~= '____' and base[base[nickname].pair_mode_name] ~= nil then
                                    local timer_d = sec_timer - (base[base[nickname].pair_mode_name].timer > 1000 and os.difftime(msk_timestamp, base[base[nickname].pair_mode_name].timer) or (sec_timer+1))
                                    local color = (timer_d <= 0 and inifiles.Render.Color2 or (timer_d <= 10 and 'b50000' or inifiles.Render.Color2))
                                    pair_kd = string.format('(%s{%s})', (timer_d > 0 and string.format('{%s}%d:%02d', color, math.floor(timer_d / 60), timer_d % 60) or string.format('{%s}0:00', inifiles.Render.Color2)), inifiles.Render.Color2)
                                    end

                                    sampSet3dTextString(_3dTextplayers[id], string.format('%s\n%s\n%s %s', kd_player, gruz_player, para_player, pair_kd))
                                end
                                if not result and _3dTextplayers[id] ~= nil then
                                    sampDestroy3dText(_3dTextplayers[id])
                                    _3dTextplayers[id] = nil
                                end
                            else
                                if _3dTextplayers[id] ~= nil then
                                    sampDestroy3dText(_3dTextplayers[id])
                                    _3dTextplayers[id] = nil
                                end
                            end
                        else
                            if _3dTextplayers[id] ~= nil then
                                sampDestroy3dText(_3dTextplayers[id])
                                _3dTextplayers[id] = nil
                            end
                        end
                    end
                else
                    if _3dTextplayers[id] ~= nil then
                        sampDestroy3dText(_3dTextplayers[id])
                        _3dTextplayers[id] = nil
                    end
                end
            end
        else
            delete_all__3dTextplayers()
        end
    end
end

function delete_all__3dTextplayers()
    for k, v in pairs(_3dTextplayers) do
        sampDestroy3dText(_3dTextplayers[k])
        _3dTextplayers[k] = nil
    end
end




--->>>

function loadPtt()
    pttCreate = false
    pttManStatus = false
    pttTime = 0
    ptt3dText = 0
    pttBlip = 0

    pttStatus = 1
    pttArr = {
        [1] = {
            skins = { 63, 64, 85, 87, 152, 178, 207, 237, 238, 243, 244, 245, 246, 256, 257 },
            names = { "Rachel", "Sara", "Cindy", "Clover", "Cleo", "Lisa", "Melissa", "Jessica", "Samantha", "Susan", "Rose", "April", "Ashley", "Amelia", "Emily", "Angela", "Annabel", "Abby", "Abigail", "Elise", "Milly", "Stacey", "Gloria", "Courtney", "Patricia", "Penelope" },
            message = {
                "А вот и король дорог приехал",
                "Разгрузил тележку? Потанцуй со мной",
                "От тебя воняет бензином, фии",
                "Руками не трогать",
                "Отойди на 3 метра, противный",
                "Иди ко мне, мой тигр!",
                "Я сейчас тебе покажу такое, чего ты никогда не видел в жизни",
                "Ну иди сюда, ты заслужил",
                "Хочешь поразвлекаться?",
                "Я могу поднять твое настроение, если ты понимаешь о чем я",
                "Первый час бесплатно, за второй ты еще не отработал",
                "Хочеть выпить кофе со мной?",
                "К тебе или ко мне?"
            }
        }, -- shluxi
        [2] = {
            skins = { 10, 39, 53, 54, 75, 77, 88, 89, 129, 130, 196, 197, 199, 218, 231, 232 },
            names = { "Rachel", "Sara", "Cindy", "Clover", "Cleo", "Lisa", "Melissa", "Jessica", "Samantha", "Susan", "Rose", "April", "Ashley", "Amelia", "Emily", "Angela", "Annabel", "Abby", "Abigail", "Elise", "Milly", "Stacey", "Gloria", "Courtney", "Patricia", "Penelope" },
            message = {
                "Ээх, встряхнем стариной",
                "Давай танцуй внучок",
                "Деньги только крупными купюрами, все таки пенсия понимаешь",
                "Бутылочку от пива не выбрасывай",
                "И что как работа, внучок? Платят хоть?",
                "Иди ко мне, мой тигр!",
                "Иди сюда, мой милый, не бойся",
                "До тебя пол страны обслужила, а все такая же красивая",
                "Как говорится \"В 45 - баба ягодка опять\"",
                "Можешь оплатить пустыми банками",
                "Ты прям как мой внучек, такой же стеснительный",
                "Трахни меня, я тебе заплачу",
                "Да ты не пугайся, я просто не накрашена"
            }
        }, -- bomjixi
        [3] = {
            skins = { 78, 79, 134, 135, 136, 137, 160, 162, 200, 212, 213, 230, 239 },
            names = { "Ivan", "Vanya", "Dmitry", "Dima", "Mikhail", "Vladimir", "Vova", "Evgeny", "Zhenya", "Alexei", "Lyosha", "Slava" },
            anim = {
                { "VENDING", "VEND_EAT1_P" },
                { "ATTRACTORS", "STEPSIT_LOOP" },
                { "BAR", "DNK_STNDF_LOOP" },
                { "BASEBALL", "BAT_BLOCK" },
                { "BD_FIRE", "BD_PANIC_01" },
                { "BENCHPRESS", "GYM_BP_CELEBRATE" },
                { "FREEWEIGHTS", "GYM_FREE_CELEBRATE" }
            },
            message = {
                "Ну ты и долгий, я ее уже во все щели отымел пока ты полз на своем корыте",
                "У твоей бабочки отвалились крылышки",
                "Садись в свое корыто и вали отсюда",
                "Свободен!",
                "Шо, и тебе колено прострелить?",
                "Если ты ищешь даму своего сердца, то ты опоздал",
                "Ищешь кого-то? Тут ты никого не найдешь",
                "А ты что тут забыл?",
                "Ты потерялся? Показать дорогу нахуй?",
                "Я конечно не баба, но можно попробовать"
            }
        } -- bomji


    }
    pttAnim = { "PLY_CASH", "PUN_CASH", "PUN_HOLLER", "PUN_LOOP", "strip_A", "strip_B", "strip_C", "strip_D", "strip_E", "strip_F", "strip_G", "STR_A2B", "STR_B2C", "STR_C1", "STR_C2", "STR_Loop_A", "STR_Loop_B", "STR_Loop_C"}
    pttCoord = {
        {
            { 2329.87, -2315.49, 13.55, 129.32 },
            { 2281.67, -2364.62, 13.55, 316.15 },
            { 2506.76, -2205.70, 13.55, 94.71 },
            { 2380.22, -2265.17, 13.55, 312.31 },
            { 2364.69, -2285.37, 14.31, 295.64 }
        },
        {
            { -1742.690918, 36.748432, 3.554688, 90.169365 },
            { -1811.328369, -135.691116, 6.141476, 271.798401 },
            { -1722.343262, -117.837288, 3.548919, 119.073662 },
            { -1862.199219, -144.499191, 11.898438, 12.920449 },
            { -1712.599976, -65.256927, 3.554688, 95.030235 }

        }
    }
end

function pttStart()
    if not pttCreate then
        pttCreate = true
        pttMessage = false
        math.randomseed(os.time())
        pttStatus = (math.random(1, 5) == 3 and 2 or 1)
        local x, y, z = getCharCoordinates(PLAYER_PED)

        local dist_portLS = getDistanceBetweenCoords3d(x, y, z, 2507.02, -2234.05, 13.55)
        local dist_portSF = getDistanceBetweenCoords3d(x, y, z, -1733.18, 120.08, 3.11)
        local pttPos = (dist_portLS < dist_portSF and 1 or 2)
        local randPos = math.random(1, #pttCoord[pttPos])
        pttX, pttY, pttZ, pttHeading = pttCoord[pttPos][randPos][1], pttCoord[pttPos][randPos][2], pttCoord[pttPos][randPos][3], pttCoord[pttPos][randPos][4]

        createActor(999, pttArr[pttStatus].skins[math.random(1, #pttArr[pttStatus].skins)], pttX, pttY, pttZ + 0.5, pttHeading, 100.0)
        animActor(999, "STRIP", pttAnim[math.random(1, #pttAnim)], 4.1, 0, 0, 0, 0, 0)
        pttName = pttArr[pttStatus].names[math.random(1, #pttArr[pttStatus].names)]
        create3DtextPtt(pttName, pttX, pttY, pttZ)
        pttTime = os.time()
        local text = string.format(" SMS: %s ждёт Вас! Дистанция: %0.2d м. Отправитель: Prostitute_Radar", pttName, getDistanceBetweenCoords3d(x, y, z, pttX, pttY, pttZ))
        sampAddChatMessage(text, 0xFFFFFF00)
        removeBlip(pttBlip)
        pttBlip = addBlipForCoord(pttX, pttY, pttZ)
        changeBlipScale(pttBlip, 1)
        changeBlipColour(pttBlip, 0xFFFFFFFF)
    end
end

function pttCMD(param)
    pttStart()
end

function doPtt()
    if pttCreate and pttX ~= nil then
        local x, y, z = getCharCoordinates(PLAYER_PED)
        local dist = getDistanceBetweenCoords3d(x, y, z, pttX, pttY, pttZ)
        if dist < 10.0 then
            pttTime = 0
            if pttBlip ~= 0 then
                removeBlip(pttBlip)
                pttBlip = 0
            end
            if wasKeyPressed(vkeys["VK_H"]) then
                if pttStatus ~= 3 then
                    anim = pttAnim[math.random(1, #pttAnim)]
                    animActor(999, "STRIP", anim, 4.1, 0, 0, 0, 0, 0)
                else
                    local rands = math.random(1, #pttArr[pttStatus].anim)
                    animActor(999, pttArr[pttStatus].anim[rands][1], pttArr[pttStatus].anim[rands][2], 4.1, 0, 0, 0, 0, 0)
                end
                local rands = math.random(1, #pttArr[pttStatus].message)
                local text = pttArr[pttStatus].message[rands]
                if not pttMessage then
                    pttMessage = true
                    sampAddChatMessage(string.format("- %s: %s", pttName, text), 0xFFC8C8C8)
                end
            end
        elseif dist > 1000 and os.time() - pttTime > 180 then
            if pttBlip ~= 0 then
                removeBlip(pttBlip)
                pttBlip = 0
            end
        end

        if pttTime ~= 0 and os.time() - pttTime > 60 and pttStatus ~= 3 then
            pttStatus = 3
            createActor(999, pttArr[pttStatus].skins[math.random(1, #pttArr[pttStatus].skins)], pttX, pttY, pttZ, pttHeading, 100.0)
            pttName = pttArr[pttStatus].names[math.random(1, #pttArr[pttStatus].names)]
            create3DtextPtt(pttName, pttX, pttY, pttZ)
            local text = string.format(" SMS: Слишком долго. Отправитель: Prostitute_Radar")
            sampAddChatMessage(text, 0xFFFFFF00)
        end

        if dist < 100 then
            if afptt == nil or os.time() - afptt > 3 then
                afptt = os.time()
                setActorPos(999, pttX, pttY, pttZ)
            end
        end
    end
end


function createActor(actorId, skinId, x, y, z, rotation, health)
    deleteActor(actorId)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt16(bs,actorId) -- actorId
    raknetBitStreamWriteInt32(bs,skinId) -- skinId
    raknetBitStreamWriteFloat(bs,x) -- PosX
    raknetBitStreamWriteFloat(bs,y) -- PosY
    raknetBitStreamWriteFloat(bs,z) -- PosZ
    raknetBitStreamWriteFloat(bs,rotation) -- rotation
    raknetBitStreamWriteFloat(bs,health) -- health
    raknetEmulRpcReceiveBitStream(171,bs)
    raknetDeleteBitStream(bs)
end

function clearAnimActor(actorId)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt16(bs,actorId)
    raknetEmulRpcReceiveBitStream(174,bs)
    raknetDeleteBitStream(bs)
end

function animActor(actorId, animLib, animName, frameDelta, loop, lockX, lockY, freeze, time)
    clearAnimActor(actorId)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt16(bs,actorId)
    raknetBitStreamWriteInt8(bs, #animLib)
    raknetBitStreamWriteString(bs, animLib)
    raknetBitStreamWriteInt8(bs, #animName)
    raknetBitStreamWriteString(bs, animName)
    raknetBitStreamWriteFloat(bs,frameDelta)
    raknetBitStreamWriteBool(bs,loop)
    raknetBitStreamWriteBool(bs,lockX)
    raknetBitStreamWriteBool(bs,lockY)
    raknetBitStreamWriteBool(bs,freeze)
    raknetBitStreamWriteInt32(bs,time)
    raknetEmulRpcReceiveBitStream(173,bs)
    raknetDeleteBitStream(bs)
end

function deleteActor(actorId)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt16(bs,actorId)
    raknetEmulRpcReceiveBitStream(172,bs)
    raknetDeleteBitStream(bs)
end

function setActorPos(actorId, x, y, z)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt16(bs,actorId)
    raknetBitStreamWriteFloat(bs,x)
    raknetBitStreamWriteFloat(bs,y)
    raknetBitStreamWriteFloat(bs,z)
    raknetEmulRpcReceiveBitStream(176,bs)
    raknetDeleteBitStream(bs)
end

function create3DtextPtt(text, x, y, z)
    sampDestroy3dText(ptt3dText)
    text = text.."\n\n\n\n\n\n\n\n\n\n\n\n{028c00}PRESS 'H'"
    ptt3dText = sampCreate3dText(text, 0xFFFFFFFF, x, y, z + 1.0, 8.0, true, -1, -1)
end

function pttModule()
    if pttMax == nil then
        math.randomseed(os.time())
        pttMax = math.random(11, 20)
        pttCount = 0
    end
    pttCount = pttCount + 1
    if pttCount ~= -1 and pttCount >= pttMax then
        pttCount = -1
        pttStart()
    end
end

-->> boostinfo checker 
boostinfo = {}
boostinfo.wait = 0
boostinfo.start = function()
    if delay.boostinfo == 1 then 
        if os.clock() * 1000 - antiflood > 3000 then 
            boostinfo.wait = os.time()
            sampSendChat("/boostinfo")
        end
    end
    if delay.boostinfo == 0 then 
        delay.boostinfo = 1
    end
    if inifiles.boostinfo.date ~= 0 then 
        if os.time() > inifiles.boostinfo.date then 
            inifiles.boostinfo.pay = 1.0
            inifiles.boostinfo.exp = 1.0
            inifiles.boostinfo.date = 0
            settings_save()
        end
    end
end
boostinfo.dialog = function(DdialogId, Dstyle, Dtitle, Dbutton1, Dbutton2, Dtext)
    if delay.boostinfo > 0 then
        if Dtitle:find("Бонусы") then 
            sampSendDialogResponse(DdialogId,(delay.boostinfo == 1 and 1 or 0),0,"[0] Общие бонусы")
            delay.boostinfo = 2
            return true
        end
        if Dtitle:find("Общие бонусы") then 
            local arr = split(Dtext, "\n")
            for k,v in pairs(arr) do 
                if v:find("Зарплаты") then
                    inifiles.boostinfo.pay = tonumber(v:match("(%d+%.%d+)"))
                end
                if v:find("Дальнобойщика") then
                    inifiles.boostinfo.exp = tonumber(v:match("(%d+%.%d+)"))
                end
            end
            settings_save()
            sampSendDialogResponse(DdialogId,0,0,"[0] Общие бонусы")
            return true
        end
    end
    if os.time() - boostinfo.wait < 4 and Dtitle:find("онусы") then 
        sampSendDialogResponse(DdialogId,0,0,"[0] Общие бонусы")
        return true
    end
end
boostinfo.onServerMessage = function(color, message)
    if delay.boostinfo > 0 then
        if message:find("Действует до: (....)/(..)/(..) (..):(..):(..)") then 
            local year, month, day, hour, min, sec = message:match("Действует до: (....)/(..)/(..) (..):(..):(..)")
            datetime = { year = year, month = month, day = day, hour = hour, min = min, sec = sec }
            inifiles.boostinfo.date = os.time(datetime)
            settings_save()
            delay.boostinfo = -1
            return true
        end
        if message:find("Бонусы отключены") then 
            inifiles.boostinfo.pay = 1.0
            inifiles.boostinfo.exp = 1.0
            inifiles.boostinfo.date = 0
            settings_save()
            delay.boostinfo = -1
            return true
        end
    end
    if os.time() - boostinfo.wait < 4 and (message:find("Действует до: (....)/(..)/(..) (..):(..):(..)") or message:find("Бонусы отключены")) then 
        return true
    end
end


--> LOAD & UNLOAD CHECKER

luChecker = {
    vehicles = {},
    truckers = {}, -- Игроки не в скрипте
    price_set = {},
    trailer_delete = {},
    load_position = { x = 0.0, y = 0.0, z = 0.0 }
}

--[[

 разгрузил эвент
 сменился 3д текст эвент
 разгрузил эвент
 сменился 3д текст эвент

]]

function isPlayerHaveTruckHUD(playerId)
    local result = false
    for k,v in pairs(base) do
        if v.id == playerId then
            result = true
            break
        end
    end
    return result
end

function isVehicleTruckersDelete(table, vehicleId)
    local result = false
    local playerId = -1
    local isTrailer = false
    for k,v in pairs(table) do
        if v["trailerData"] ~= nil and v["trailerData"].trailerId == vehicleId then
            result = true
            playerId = k
            isTrailer = true
            break
        end
        if v.vehicleId == vehicleId then
            result = true
            playerId = k
            break
        end
    end
    return result, playerId, isTrailer
end

function luChecker.vehicleStream(stream, vehicleId, data)
    if stream then
        luChecker.vehicles[vehicleId] = {}
        luChecker.vehicles[vehicleId]["type"] = data["type"]
    else
        local result, playerId, isTrailer = isVehicleTruckersDelete(luChecker.truckers, vehicleId)
        if result then
            if isTrailer then
                luChecker.trailer_delete[#luChecker.trailer_delete + 1] = { time = os.clock() * 1000, playerId = playerId, position = luChecker.truckers[playerId]["data"]["position"] }
                luChecker.truckers[playerId]["trailerData"] = {
                    trailerId = -1
                }
            else
                luChecker.truckers[playerId] = nil
            end
        end
        luChecker.vehicles[vehicleId] = nil
    end
end

function luChecker.vehicleSync(playerId, vehicleId, data)
    if luChecker.vehicles[vehicleId] ~= nil and not isPlayerHaveTruckHUD(playerId) then
        if luChecker.vehicles[vehicleId] ~= nil and (luChecker.vehicles[vehicleId].type == 403 or luChecker.vehicles[vehicleId].type == 514 or luChecker.vehicles[vehicleId].type == 515) then
            if luChecker.truckers[playerId] == nil then
                luChecker.truckers[playerId] = {}
                luChecker.truckers[playerId]["data"] = {}
                luChecker.truckers[playerId]["data"]["position"] = data["position"]
                luChecker.truckers[playerId]["vehicleId"] = vehicleId
                luChecker.truckers[playerId]["vehicleDataTime"] = os.time()
                luChecker.truckers[playerId]["trailerDataTime"] = 0
                luChecker.truckers[playerId]["trailerData"] = {
                    trailerId = -1
                }
            else
                luChecker.truckers[playerId]["data"] = {}
                luChecker.truckers[playerId]["data"]["position"] = data["position"]
                luChecker.truckers[playerId]["vehicleId"] = vehicleId
                if os.time() - luChecker.truckers[playerId]["trailerDataTime"] > 5 and os.time() - luChecker.truckers[playerId]["vehicleDataTime"] < 5 and os.time() - live == 0 then
                    luChecker.truckers[playerId]["trailerData"]["trailerId"] = -1
                end
                luChecker.truckers[playerId]["vehicleDataTime"] = os.time()
            end
        end
    end
end

function luChecker.trailerSync(playerId, data)
    if not isPlayerHaveTruckHUD(playerId) and luChecker.truckers[playerId] ~= nil then
        if luChecker.vehicles[data["trailerId"]] ~= nil then
            luChecker.truckers[playerId]["trailerDataTime"] = os.time()
            luChecker.checkerLoad(playerId, data, luChecker.truckers[playerId]["data"]["position"])
            luChecker.truckers[playerId]["trailerData"]["trailerId"] = data["trailerId"]
        end
    end
end

function luChecker.checkerLoad(playerId, data, position) -- Проверка когда игрок получил груз
    if luChecker.truckers[playerId]["trailerData"]["trailerId"] ~= data["trailerId"] then
        if getLocalPlayerId() ~= playerId then
            local trucker_x, trucker_y, trucker_z = position.x, position.y, position.z
            local key, x, y, z = getKeysPoint(trucker_x, trucker_y, trucker_z)
            local cargoNow = (key:find("n") and 1 or (key:find("y") and 2 or (key:find("l") and 3 or 0)))
            local local_x, local_y, local_z = getCharCoordinates(PLAYER_PED)
            local dist_localPlayer_storage = getDistanceBetweenCoords3d(local_x, local_y, local_z, x, y, z)
            local dist_trucker_storage = getDistanceBetweenCoords3d(trucker_x, trucker_y, trucker_z, x, y, z)

            if dist_localPlayer_storage <= 120.0 and dist_trucker_storage <= 50.0 then
                solo_message_send = {
                    name = getNameById(playerId),
                    id = playerId,
                    action = "load",
                    cargo = key,
                    time = os.time()
                }
            end
        end
    end
end

function luChecker.set3Dtext(type, data_old, data, position)
    if type == "Порт" then
        for key = 1, 3 do
            if tonumber(data_old[key]) ~= 0 and not (tonumber(data_old[key]) == tonumber(data[1])) then
                if tonumber(data_old[key]) > tonumber(data[key]) then
                    luChecker.price_set[#luChecker.price_set + 1] = { type = "unload", old_price = tonumber(data_old[key]), new_price = tonumber(data[key]), time = os.clock() * 1000, position = position, key = key }
                end
            end
        end
    elseif type == "Склад" then
        local cargoName = data[2]
        local cargoId = (cargoName:find("n") and 1 or (cargoName:find("y") and 2 or (cargoName:find("l") and 3 or 0)))
        if cargoId ~= 0 then
            luChecker.load_position = { x = position.x, y = position.y, z = position.z }
        end
    end
end

function luChecker.checker()
    while true do
        wait(0)
        clear_old_value("price_set")
        clear_old_value("trailer_delete")

        if luChecker.price_set[1] ~= nil and luChecker.trailer_delete[1] ~= nil then
            playerId = luChecker.trailer_delete[1].playerId
            old_price = luChecker.price_set[1].old_price
            new_price = luChecker.price_set[1].new_price
            position_3dtext = luChecker.price_set[1].position
            position_trailer = luChecker.trailer_delete[1].position

            if getLocalPlayerId() ~= playerId then
                local dist = getDistanceBetweenCoords3d(position_3dtext.x,position_3dtext.y,position_3dtext.z,position_trailer.x,position_trailer.y,position_trailer.z)
                if dist < 50 then
                    local key = getPort(position_trailer.x,position_trailer.y,position_trailer.z)
                    key = key..cargo_replace[luChecker.price_set[1].key]
                    solo_message_send = {
                        name = getNameById(playerId),
                        id = playerId,
                        action = "unload",
                        cargo = key,
                        time = os.time()
                    }
                end
            end

            table.remove(luChecker.trailer_delete, 1)
            table.remove(luChecker.price_set, 1)
        end
    end
end

-- platinum
function platinum_check()
    if inifiles.platinum.status and inifiles.platinum.time < os.time() then
        addChatMessage("'Platinum VIP' закончился. Теперь у Вас кд сново 3 минуты")
        inifiles.platinum.status = false
        settings_save()
    end
end

function getLocalPlayerId()
    return select(2,sampGetPlayerIdByCharHandle(PLAYER_PED))
end

function getNameById(i)
    local name = ""
    if sampIsPlayerConnected(i) or i == select(2,sampGetPlayerIdByCharHandle(PLAYER_PED)) then
        name = sampGetPlayerNickname(i)
    end
    return name
end

function clear_old_value(key)
    local delete = {}
    for i = 1, #luChecker[key] do
        if os.clock() * 1000 - luChecker[key][i].time > 500 then
            delete[#delete+1] = i
        end
    end
    for i = 1, #delete do
        table.remove(luChecker[key], delete[i])
    end
end

function getKeysPoint(x, y, z)
    local minDist, minResult = 1000000, ""
    local resX, resY, resZ = 0.0, 0.0, 0.0
    for name, cord in pairs(location_keys) do
        if not name:find("ls") and not name:find("sf") then
            local distance = getDistanceBetweenCoords3d(x, y, z, cord.x, cord.y, cord.z)
            if distance < minDist then
                minDist = distance
                minResult = name
                resX, resY, resZ = cord.x, cord.y, cord.z
            end
        end
    end
    return minResult, resX, resY, resZ
end

function getPort(x, y, z)
    local coords = {
        ["ls"] = {x = 2507.02, y = -2234.05, z = 13.55},
        ["sf"] = {x = -1731.5022, y = 118.8936, z = 3.5547}
    }
    local minDist, minResult = 1000000, ""
    local resX, resY, resZ = 0.0, 0.0, 0.0
    for name, cord in pairs(coords) do
        local distance = getDistanceBetweenCoords3d(x, y, z, cord.x, cord.y, cord.z)
        if distance < minDist then
            minDist = distance
            minResult = name
            resX, resY, resZ = cord.x, cord.y, cord.z
        end
    end
    return minResult, resX, resY, resZ
end

function samp_create_sync_data(sync_type, copy_from_player)
    local ffi = require "ffi"
    local sampfuncs = require "sampfuncs"
    local raknet = require "samp.raknet"

    copy_from_player = copy_from_player or true
    local sync_traits = {
        player = {"PlayerSyncData", raknet.PACKET.PLAYER_SYNC, sampStorePlayerOnfootData},
        vehicle = {"VehicleSyncData", raknet.PACKET.VEHICLE_SYNC, sampStorePlayerIncarData},
        passenger = {"PassengerSyncData", raknet.PACKET.PASSENGER_SYNC, sampStorePlayerPassengerData},
        aim = {"AimSyncData", raknet.PACKET.AIM_SYNC, sampStorePlayerAimData},
        trailer = {"TrailerSyncData", raknet.PACKET.TRAILER_SYNC, sampStorePlayerTrailerData},
        unoccupied = {"UnoccupiedSyncData", raknet.PACKET.UNOCCUPIED_SYNC, nil},
        bullet = {"BulletSyncData", raknet.PACKET.BULLET_SYNC, nil},
        spectator = {"SpectatorSyncData", raknet.PACKET.SPECTATOR_SYNC, nil}
    }
    local sync_info = sync_traits[sync_type]
    local data_type = "struct " .. sync_info[1]
    local data = ffi.new(data_type, {})
    local raw_data_ptr = tonumber(ffi.cast("uintptr_t", ffi.new(data_type .. "*", data)))
    if copy_from_player then
        local copy_func = sync_info[3]
        if copy_func then
            local _, player_id
            if copy_from_player == true then
                _, player_id = sampGetPlayerIdByCharHandle(playerPed)
            else
                player_id = tonumber(copy_from_player)
            end
            copy_func(player_id, raw_data_ptr)
        end
    end
    local func_send = function()
        local bs = raknetNewBitStream()
        raknetBitStreamWriteInt8(bs, sync_info[2])
        raknetBitStreamWriteBuffer(bs, raw_data_ptr, ffi.sizeof(data))
        raknetSendBitStreamEx(bs, sampfuncs.HIGH_PRIORITY, sampfuncs.UNRELIABLE_SEQUENCED, 1)
        raknetDeleteBitStream(bs)
    end
    local mt = {
        __index = function(t, index)
            return data[index]
        end,
        __newindex = function(t, index, value)
            data[index] = value
        end
    }
    return setmetatable({send = func_send}, mt)
end

function addChatMessage(text)
    local tag = string.format("{667dff}[%s]{FFFFFF} ", thisScript().name)
    sampAddChatMessage(tag..text, 0xFFFFFFFF)
end

utf8({ "sampShowDialog" }, "Utf8ToAnsi")
utf8({ "sampSendChat" }, "Utf8ToAnsi")
utf8({ "sampAddChatMessage" }, "Utf8ToAnsi")
utf8({ "print" }, "Utf8ToAnsi")
utf8({ "renderGetFontDrawTextLength" }, "Utf8ToAnsi")
utf8({ "renderFontDrawText" }, "Utf8ToAnsi")
utf8({ "sampSetCurrentDialogEditboxText" }, "Utf8ToAnsi")
utf8({ "sampCreate3dTextEx" }, "Utf8ToAnsi")
utf8({ "sampCreate3dText" }, "Utf8ToAnsi")
utf8({ "sampSet3dTextString" }, "Utf8ToAnsi")
utf8({ "sampGetDialogText" }, nil, "AnsiToUtf8")
utf8({ "sampGetDialogCaption" }, nil, "AnsiToUtf8")
utf8({ "sampHasDialogRespond" }, nil, "AnsiToUtf8")
utf8({ "sampSendDialogResponse" }, "Utf8ToAnsi")
end

local imgui, ffi, sampev = require "imgui", require "ffi", require "lib.samp.events"

-- Файл в кодировке UTF-8. Чату, игре и логу нужна CP1251, поэтому текст для них проходит через u8:decode
local encoding = require "encoding"
encoding.default = "CP1251"
local u8 = encoding.UTF8

ffi.cdef [[
	void* GetForegroundWindow();
	int ClientToScreen(void* window, int* point);
	bool SetCursorPos(int X, int Y);
]]

local function chat(text) sampAddChatMessage(u8:decode("[Rubin Jobs] {FFFFFF}"..text), 0x6AB1FF) end

--------------------------------------------- Переводы ---------------------------------------------

local languages = { { id = "uk", name = "Українська" }, { id = "ru", name = "Русский" }, { id = "en", name = "English" } }

local texts = {
	ru = {
		loaded = "Загружен, версия %s. Меню: /%s",
		jobs = "Работы", other = "Скрипт", look = "Надписи и язык", about = "О скрипте",
		crashed = "%s остановлен из-за ошибки. Подробности в меню /jobs", stopped = "Скрипт остановился из-за ошибки:", restart = "Запустить снова",
		unloaded = "Скрипт выключился сам: он работает только на серверах Samp-Rp.", double = "Отдельный скрипт %s тоже запущен, они будут мешать друг другу. Выключите его.",
		commandlist = "Список команд", commands = "Команды", boards = "Фон под табличками работ",
		c_hud = "Табличка TruckHUD", c_auto = "Автозагрузка и разгрузка", c_chat = "Доклады в рацию", c_para = "Режим пары", c_users = "Дальнобойщики со скриптом",
		t_cruise = "Круиз-контроль", t_afk = "Ждем напарника", t_load = "Загрузка через",
		elc = "Электрик", elc_about = "Метки опор линий электропередачи на карте.",
		elc1 = "/elc map показывает опоры и отмечает нужные по /elcrob.", elc2 = "/elc clicker сам нажимает клавиши в мини-игре.", elc3 = "Кликер играет вместо вас, на сервере за это могут наказать.",
		elcmap = "Метки на карте", elcclick = "Кликер",
		prod = "Развозчик продуктов", prod_about = "Покупка и продажа продуктов в два клика, цены бизнесов и метка GPS.",
		prod1 = "В рабочем фургоне держите правую кнопку мыши.", prod2 = "Выберите, что купить или продать.", prod3 = "Рядом цены: нажмите на бизнес, чтобы поставить метку. Колесико меняет вкладку.",
		corn = "Развозчик зерна", corn_about = "Цены и склады ферм на экране, загрузка и разгрузка в один клик.",
		corn1 = "В фургоне держите правую кнопку мыши, без него - вместе с Alt.", corn2 = "Табличку включает строка «Табличка цен».", corn3 = "Клавиши и место таблички - в настройках.",
		taxi = "Таксист", taxi_about = "Скилл, ранг, зарплата и чаевые на экране, загрузка ферм и быстрые фразы.",
		taxi1 = "В такси держите правую кнопку мыши, без него - вместе с X.", taxi2 = "Нажмите TaxiHUD или TaxiGPS, чтобы включить табличку.", home = "Сбросить окна",
		movable = "Пока меню открыто, его окна можно перетащить левой кнопкой за заголовок, а таблички - за любое место.", taxi3 = "Там же можно добавить свои фразы для чата.",
		truck = "Дальнобойщик", truck_about = "Цены складов, загрузка и разгрузка, режим пары, карта дальнобойщиков и круиз.",
		truck1 = "В фуре держите правую кнопку мыши, без нее - вместе с Z.", truck2 = "Нажмите TruckHUD, чтобы включить табличку.", truck3 = "«Транспондер» отправляет ваш ник и координаты на сервер автора. Он нужен для карты и пары, выключается в настройках.",
		auto = "Автовыбор работы", autoon = "Выбирать помощника по /stats", autoabout = "Работает только помощник вашей текущей работы",
		autohow = "После входа скрипт сам отправит /stats и прочитает строку «Работа», окно при этом не появится. Сменили работу - введите /stats или нажмите кнопку ниже. Когда вы устраиваетесь на работу или садитесь в рабочую машину, проверка идет сама.",
		yourjob = "Ваша работа", checknow = "Проверить сейчас", checking = "Проверяем...", notread = "Еще не прочитана",
		failed = "Не удалось прочитать /stats. Пока работают все включенные помощники.",
		helper = "Помощник", nohelper = "Для этой работы помощника пока нет", waits = "Помощник ждет: ваша работа по /stats не подходит.",
		picked = "Работа «%s»: помощник включен.", dropped = "Работа «%s»: помощник прошлой работы выключен.",
		enabled = "Помощник включен", on = "Включен", off = "Выключен",
		mechanic = "Механик", mechabout = "Быстрая заправка и ремонт машин рядом с вашим эвакуатором.",
		how = "Как пользоваться",
		how1 = "Сядьте в эвакуатор и держите правую кнопку мыши.",
		how2 = "Выберите пункт левой кнопкой. Водители показаны, если они не дальше 7 метров.",
		how3 = "Нажатие на имя над машиной сразу заправляет и чинит.",
		skin = "Кнопки над машинами", skinabout = "Имя, заправка и ремонт прямо возле водителя",
		clients = "Список клиентов", contract = "Контракт с заправкой", calls = "Список вызовов", menu = "Настройки",
		refill = "Заправить", ["repair"] = "Починить", both = "Заправить и починить", empty = "Рядом никого нет",
		original = "Отдельный скрипт Mechanic тоже запущен, надписи будут двоиться. Выключите его.",
		language = "Язык", hud = "Надписи на экране",
		aboutscript = "Помощники для работ Samp-Rp, собранные в одном скрипте. Включайте только те, которые нужны.",
		thanks = "Основа", credit = "Mechanic, ELC-Helper, ProdHUD, CornHUD, TaxiHUD, TruckHUD: Serhiy_Rubin (Rubin Mods)", made = "Сборка", version = "Версия", changes = "Что изменилось",
	},
	uk = {
		loaded = "Завантажено, версія %s. Меню: /%s",
		jobs = "Роботи", other = "Скрипт", look = "Написи та мова", about = "Про скрипт",
		crashed = "%s зупинено через помилку. Подробиці в меню /jobs", stopped = "Скрипт зупинився через помилку:", restart = "Запустити знову",
		unloaded = "Скрипт вимкнувся сам: він працює лише на серверах Samp-Rp.", double = "Окремий скрипт %s теж запущено, вони заважатимуть один одному. Вимкніть його.",
		commandlist = "Список команд", commands = "Команди", boards = "Фон під табличками робіт",
		c_hud = "Табличка TruckHUD", c_auto = "Автозавантаження й розвантаження", c_chat = "Доповіді в рацію", c_para = "Режим пари", c_users = "Далекобійники зі скриптом",
		t_cruise = "Круїз-контроль", t_afk = "Чекаємо напарника", t_load = "Завантаження через",
		elc = "Електрик", elc_about = "Мітки опор ліній електропередачі на карті.",
		elc1 = "/elc map показує опори й позначає потрібні за /elcrob.", elc2 = "/elc clicker сам натискає клавіші в міні-грі.", elc3 = "Клікер грає замість вас, на сервері за це можуть покарати.",
		elcmap = "Мітки на карті", elcclick = "Клікер",
		prod = "Розвізник продуктів", prod_about = "Купівля та продаж продуктів у два кліки, ціни бізнесів і мітка GPS.",
		prod1 = "У робочому фургоні тримайте праву кнопку миші.", prod2 = "Виберіть, що купити або продати.", prod3 = "Поруч ціни: натисніть на бізнес, щоб поставити мітку. Коліщатко міняє вкладку.",
		corn = "Розвізник зерна", corn_about = "Ціни та склади ферм на екрані, завантаження й розвантаження в один клік.",
		corn1 = "У фургоні тримайте праву кнопку миші, без нього - разом з Alt.", corn2 = "Табличку вмикає рядок «Табличка цен».", corn3 = "Клавіші та місце таблички - у налаштуваннях.",
		taxi = "Таксист", taxi_about = "Скіл, ранг, зарплата й чайові на екрані, завантаженість ферм і швидкі фрази.",
		taxi1 = "У таксі тримайте праву кнопку миші, без нього - разом з X.", taxi2 = "Натисніть TaxiHUD або TaxiGPS, щоб увімкнути табличку.", home = "Скинути вікна",
		movable = "Поки меню відкрите, його вікна можна перетягнути лівою кнопкою за заголовок, а таблички - за будь-яке місце.", taxi3 = "Там само можна додати свої фрази для чату.",
		truck = "Далекобійник", truck_about = "Ціни складів, завантаження й розвантаження, режим пари, карта далекобійників і круїз.",
		truck1 = "У фурі тримайте праву кнопку миші, без неї - разом з Z.", truck2 = "Натисніть TruckHUD, щоб увімкнути табличку.", truck3 = "«Транспондер» надсилає ваш нік і координати на сервер автора. Він потрібен для карти й пари, вимикається в налаштуваннях.",
		auto = "Автовибір роботи", autoon = "Вибирати помічника за /stats", autoabout = "Працює лише помічник вашої поточної роботи",
		autohow = "Після входу скрипт сам надішле /stats і прочитає рядок «Работа», вікно при цьому не з'явиться. Змінили роботу - введіть /stats або натисніть кнопку нижче. Коли ви влаштовуєтеся на роботу або сідаєте в робочу машину, перевірка йде сама.",
		yourjob = "Ваша робота", checknow = "Перевірити зараз", checking = "Перевіряємо...", notread = "Ще не прочитана",
		failed = "Не вдалося прочитати /stats. Поки працюють усі ввімкнені помічники.",
		helper = "Помічник", nohelper = "Для цієї роботи помічника поки немає", waits = "Помічник чекає: ваша робота за /stats не підходить.",
		picked = "Робота «%s»: помічник увімкнено.", dropped = "Робота «%s»: помічник минулої роботи вимкнено.",
		enabled = "Помічник увімкнено", on = "Увімкнено", off = "Вимкнено",
		mechanic = "Механік", mechabout = "Швидка заправка та ремонт машин поруч із вашим евакуатором.",
		how = "Як користуватися",
		how1 = "Сядьте в евакуатор і тримайте праву кнопку миші.",
		how2 = "Виберіть пункт лівою кнопкою. Водіїв видно, якщо вони не далі 7 метрів.",
		how3 = "Натискання на ім'я над машиною відразу заправляє та ремонтує.",
		skin = "Кнопки над машинами", skinabout = "Ім'я, заправка та ремонт просто біля водія",
		clients = "Список клієнтів", contract = "Контракт із заправкою", calls = "Список викликів", menu = "Налаштування",
		refill = "Заправити", ["repair"] = "Полагодити", both = "Заправити й полагодити", empty = "Поруч нікого немає",
		original = "Окремий скрипт Mechanic теж запущено, написи будуть двоїтися. Вимкніть його.",
		language = "Мова", hud = "Написи на екрані",
		aboutscript = "Помічники для робіт Samp-Rp, зібрані в одному скрипті. Вмикайте лише ті, які потрібні.",
		thanks = "Основа", credit = "Mechanic, ELC-Helper, ProdHUD, CornHUD, TaxiHUD, TruckHUD: Serhiy_Rubin (Rubin Mods)", made = "Збірка", version = "Версія", changes = "Що змінилося",
	},
	en = {
		loaded = "Loaded, version %s. Menu: /%s",
		jobs = "Jobs", other = "Script", look = "Labels and language", about = "About",
		crashed = "%s stopped because of an error. Details are in /jobs", stopped = "The script stopped because of an error:", restart = "Start again",
		unloaded = "The script turned itself off: it works only on Samp-Rp servers.", double = "The separate script %s is running too, they will get in each other's way. Turn it off.",
		commandlist = "Command list", commands = "Commands", boards = "Background under job tables",
		c_hud = "TruckHUD table", c_auto = "Automatic loading and unloading", c_chat = "Radio reports", c_para = "Pair mode", c_users = "Truckers with the script",
		t_cruise = "Cruise control", t_afk = "Waiting for the partner", t_load = "Loading in",
		elc = "Electrician", elc_about = "Marks of power line towers on the map.",
		elc1 = "/elc map shows the towers and marks the needed ones by /elcrob.", elc2 = "/elc clicker presses the keys in the mini-game by itself.", elc3 = "The clicker plays instead of you, the server may punish for it.",
		elcmap = "Marks on the map", elcclick = "Clicker",
		prod = "Food delivery", prod_about = "Buying and selling goods in two clicks, prices of businesses and a GPS mark.",
		prod1 = "Hold the right mouse button in a work van.", prod2 = "Choose what to buy or sell.", prod3 = "Prices are next to it: click a business to set a mark. The wheel changes the tab.",
		corn = "Grain delivery", corn_about = "Prices and stocks of farms on the screen, loading and unloading in one click.",
		corn1 = "Hold the right mouse button in the van, or together with Alt without it.", corn2 = "The first line turns the table on.", corn3 = "Keys and the place of the table are in the settings.",
		taxi = "Taxi driver", taxi_about = "Skill, rank, salary and tips on the screen, farm load and quick phrases.",
		taxi1 = "Hold the right mouse button in a taxi, or together with X without it.", taxi2 = "Click TaxiHUD or TaxiGPS to turn the table on.", home = "Reset windows",
		movable = "While the menu is open, drag its windows by the title and the tables by any place with the left button.", taxi3 = "You can add your own chat phrases there.",
		truck = "Trucker", truck_about = "Warehouse prices, loading and unloading, pair mode, a map of truckers and cruise control.",
		truck1 = "Hold the right mouse button in a truck, or together with Z without it.", truck2 = "Click TruckHUD to turn the table on.", truck3 = "The transponder sends your nick and position to the author's server. It is needed for the map and pairs, turn it off in the settings.",
		auto = "Automatic choice", autoon = "Choose the helper by /stats", autoabout = "Only the helper of your current job works",
		autohow = "After login the script sends /stats itself and reads the job line, the window does not appear. Changed your job? Type /stats or press the button below. It also checks by itself when you take a job or get in a work vehicle.",
		yourjob = "Your job", checknow = "Check now", checking = "Checking...", notread = "Not read yet",
		failed = "Could not read /stats. For now all helpers that are on are working.",
		helper = "Helper", nohelper = "There is no helper for this job yet", waits = "The helper is waiting: your job in /stats does not match.",
		picked = "Job \"%s\": the helper is on.", dropped = "Job \"%s\": the helper of the previous job is off.",
		enabled = "Helper is on", on = "On", off = "Off",
		mechanic = "Mechanic", mechabout = "Quick refill and repair of cars next to your tow truck.",
		how = "How to use",
		how1 = "Get in a tow truck and hold the right mouse button.",
		how2 = "Pick an item with the left button. Drivers are shown when they are within 7 metres.",
		how3 = "A click on the name above a car refills and repairs it at once.",
		skin = "Buttons above cars", skinabout = "Name, refill and repair right next to the driver",
		clients = "Clients", contract = "Gas station contract", calls = "Calls", menu = "Settings",
		refill = "Refill", ["repair"] = "Repair", both = "Refill and repair", empty = "Nobody is near",
		original = "The separate Mechanic script is running too, labels will be doubled. Turn it off.",
		language = "Language", hud = "Labels on the screen",
		aboutscript = "Helpers for Samp-Rp jobs in one script. Turn on only those you need.",
		thanks = "Based on", credit = "Mechanic, ELC-Helper, ProdHUD, CornHUD, TaxiHUD, TruckHUD by Serhiy_Rubin (Rubin Mods)", made = "Put together by", version = "Version", changes = "What changed",
	},
}

--------------------------------------------- Настройки --------------------------------------------
-- Плоская таблица: ключ=значение, по строке на каждый. Тип значения берем из defaults

local defaults = {
	lang = "ru",
	auto = true, boards = true, places = "", mechanic = true, mechanic_skin = true,
	elc = true, prod = true, corn = true, taxi = true, truck = true,
}
local cfg = {}
for key, value in pairs(defaults) do cfg[key] = value end

local settings = { path = getWorkingDirectory().."\\config\\RubinJobs.cfg", changedAt = nil }

function settings.changed() settings.changedAt = os.clock() end

function settings.load()
	local f = io.open(settings.path, "rb")
	if not f then return end
	for key, value in f:read("*a"):gmatch("([%w_]+)=([^\r\n]*)") do
		local kind = type(defaults[key])
		if kind == "boolean" then cfg[key] = value == "true"
		elseif kind == "number" then cfg[key] = tonumber(value) or defaults[key]
		elseif kind == "string" and value ~= "" then cfg[key] = value end
	end
	f:close()
	if not texts[cfg.lang] then cfg.lang = defaults.lang end
end

function settings.save()
	settings.changedAt = nil
	local folder = getWorkingDirectory().."\\config"
	if not doesDirectoryExist(folder) then createDirectory(folder) end
	local lines = {}
	for key in pairs(defaults) do lines[#lines + 1] = key.."="..tostring(cfg[key]) end
	table.sort(lines)
	local f = io.open(settings.path, "wb")
	if not f then return print("config\\RubinJobs.cfg: no access") end
	f:write(table.concat(lines, "\r\n"))
	f:close()
end

settings.load()

-- Новую версию дописывать сверху
local changelog = {
	{ "1.3",
		ru = { "Пока открыто меню, клавиши больше не срабатывают в игре, лаунчере и других скриптах" },
		uk = { "Поки відкрите меню, клавіші більше не спрацьовують у грі, лаунчері та інших скриптах" },
		en = { "While the menu is open, keys no longer act in the game, the launcher and other scripts" } },
	{ "1.2",
		ru = { "Курсор больше не остается на экране, если скрипт обновился или перезапустился при открытом меню" },
		uk = { "Курсор більше не залишається на екрані, якщо скрипт оновився або перезапустився при відкритому меню" },
		en = { "The cursor no longer stays on the screen when the script is updated or restarted with the menu open" } },
	{ "1.1",
		ru = {
			"Зерновоз: меню само видит, где вы: порт, ферма или склад урожая, и показывает только нужные кнопки",
			"Зерновоз: учтены новые места на сервере, порт ЛС и склад ЛС",
			"Зерновоз: груз в фургоне считается правильно, раньше оставался 0",
			"Зерновоз: автосдача зерна на ферме и урожая на складе, включается в настройках",
			"Зерновоз: автозагрузка зерна в порту и урожая на ферме, включается в настройках",
			"Зерновоз: окна загрузки и чеки закрываются сами, итог пишется строкой в чат",
			"Зерновоз: цены в табличке берутся из чеков",
			"Механик: надписи у машин стали карточками в стиле меню",
			"Страница «О скрипте» показывает, что изменилось",
		},
		uk = {
			"Зерновоз: меню саме бачить, де ви: порт, ферма чи склад урожаю, і показує лише потрібні кнопки",
			"Зерновоз: враховано нові місця на сервері, порт ЛС і склад ЛС",
			"Зерновоз: вантаж у фургоні рахується правильно, раніше залишався 0",
			"Зерновоз: автоздача зерна на фермі та врожаю на складі, вмикається в налаштуваннях",
			"Зерновоз: автозавантаження зерна в порту та врожаю на фермі, вмикається в налаштуваннях",
			"Зерновоз: вікна завантаження й чеки закриваються самі, підсумок пишеться рядком у чат",
			"Зерновоз: ціни в табличці беруться з чеків",
			"Механік: написи біля машин стали картками в стилі меню",
			"Сторінка «Про скрипт» показує, що змінилося",
		},
		en = {
			"Grain: the menu sees where you are (port, farm or harvest warehouse) and shows only the buttons you need",
			"Grain: new places on the server are supported, the LS port and the LS warehouse",
			"Grain: the cargo in the van is counted correctly, it used to stay at 0",
			"Grain: automatic unloading of seeds at farms and harvest at the warehouse, turned on in the settings",
			"Grain: automatic loading of seeds in the port and harvest at farms, turned on in the settings",
			"Grain: loading windows and receipts close by themselves, the result is written to the chat",
			"Grain: prices in the table are taken from receipts",
			"Mechanic: labels at cars are now cards in the style of the menu",
			"The \"About\" page shows what changed",
		} },
	{ "1.0",
		ru = { "Помощники для шести работ в одном скрипте: механик, электрик, развозчик продуктов, зерновоз, таксист, дальнобойщик", "Нужный помощник включается сам по вашей работе", "Меню и окна в одном стиле, три языка" },
		uk = { "Помічники для шести робіт в одному скрипті: механік, електрик, розвізник продуктів, зерновоз, таксист, далекобійник", "Потрібний помічник вмикається сам за вашою роботою", "Меню та вікна в одному стилі, три мови" },
		en = { "Helpers for six jobs in one script: mechanic, electrician, food delivery, grain, taxi, trucker", "The right helper turns on by itself for your job", "Menus and windows in one style, three languages" } },
}

local function L(key) return texts[cfg.lang][key] end

---------------------------------------- Команды серверу -------------------------------------------
-- Сервер не принимает команды подряд, поэтому шлем их по одной с паузой

local outbox = { list = {}, sentAt = nil }

function outbox.add(command)
	for _, waiting in ipairs(outbox.list) do if waiting == command then return end end
	outbox.list[#outbox.list + 1] = command
end

function outbox.step()
	if outbox.list[1] and (not outbox.sentAt or os.clock() - outbox.sentAt >= 1.1) then
		outbox.sentAt = os.clock()
		sampSendChat(table.remove(outbox.list, 1))
	end
end

------------------------------------------- Выбор работы -------------------------------------------
-- Работу берем из строки «Работа» окна /stats. Читаем каждое такое окно, даже если его открыл игрок
-- или другой скрипт, а свое (мы отправили /stats сами) не показываем.

local jobs = {} -- заполняется ниже, в разделе «Работы»
local who = { name = nil, state = nil, askAt = nil, waiting = nil, tries = 0, inside = {}, vehicle = nil, askedAt = 0 } -- state: nil, "known" или "failed"; vehicle - работа, которую узнали по машине

function who.ask(delay)
	who.askAt, who.waiting, who.tries = os.clock() + (delay or 0), nil, 0
end

local function suits(job)
	if who.vehicle == job then return true end
	for _, part in ipairs(who.name and job.match or {}) do if who.name:find(part, 1, true) then return true end end
	return false
end

-- Должен ли помощник сейчас работать
local function isRunning(job)
	return cfg[job.id] and (not cfg.auto or who.state == "failed" or suits(job))
end

local function helperOf()
	for _, job in ipairs(jobs) do if suits(job) then return job end end
end

function who.step()
	if not cfg.auto then return end
	if sampGetGamestate() ~= 3 then -- нет связи с сервером: после входа персонаж может быть другим
		who.name, who.state, who.askAt, who.waiting, who.vehicle = nil, nil, nil, nil, nil
		return
	end
	if not sampIsLocalPlayerSpawned() then return end
	local now = os.clock()
	if not who.state and not who.askAt and not who.waiting then who.ask(5) end
	-- сел в рабочую машину другой работы: возможно, только что устроился
	for _, job in ipairs(jobs) do
		local inside = false
		for _, model in ipairs(job.vehicles or {}) do inside = inside or isCharInModel(PLAYER_PED, model) end
		if inside and not who.inside[job.id] and who.state == "known" and not suits(job) and not who.askAt and not who.waiting and now - who.askedAt > 30 then
			who.askedAt = now
			who.ask()
		end
		-- наркотики возят и без работы, поэтому здесь хватает машины
		if inside and job.byVehicle and who.state == "known" and not helperOf() then who.vehicle = job end
		who.inside[job.id] = inside
	end
	if who.waiting and now - who.waiting > 10 then
		who.waiting = nil
		if who.tries < 3 then who.askAt = now else who.state = who.name and "known" or "failed" end
	end
	if who.askAt and now >= who.askAt and not sampIsDialogActive() then
		who.askAt, who.waiting, who.tries = nil, now, who.tries + 1
		outbox.add("/stats")
	end
end

-- Возвращает true, если это окно открыли мы и показывать его не нужно
function who.read(title, text)
	if not u8(title):find("Статистика персонажа", 1, true) then return end
	local name
	for line in u8(text):gsub("{%x%x%x%x%x%x}", ""):gmatch("[^\r\n]+") do
		name = name or line:match("^%s*Работа:?%s*\t+%s*(.-)%s*$")
	end
	local ours, before = who.waiting ~= nil, helperOf()
	who.vehicle = nil
	who.name, who.state, who.askAt, who.waiting = name, name and "known" or "failed", nil, nil
	local after = helperOf()
	if cfg.auto and name and after ~= before then
		if after and cfg[after.id] then chat(L"picked":format(name)) elseif before and cfg[before.id] then chat(L"dropped":format(name)) end
	end
	return ours
end

-- Сервер сообщил о новой работе или увольнении: проверяем /stats. Начало строки важно, чтобы не верить чату игроков
function who.hear(message)
	if not cfg.auto then return end
	message = u8(message)
	if message:find("^%s*Вас успешно приняли на работу") or message:find("^%s*Вы .*уволи") then who.ask(1) end
end

------------------------------------- Меню на правую кнопку мыши -------------------------------------
-- Темные плашки с рядами, на которые можно нажать. Работа собирает меню заново каждый кадр:
--   panel:open()  panel:box(значок, заголовок)  if panel:row(ключ, значок, текст) then ... end
-- Рисует его imgui (drawPanel ниже), а нажатия проверяет сам row по месту ряда на прошлом кадре.
-- В тексте можно писать цвета как в чате: {12a61a}ON

local Panel = { all = {} }
local dialog_open -- открыто ли наше окно, задается ниже
Panel.__index = Panel

-- side: "right" - у правого края, "world" - карточки возле машин и людей, иначе по центру
function Panel.new(id, side)
	-- at - места окон меню, заданные игроком: { [номер] = { x, y } }. Хранятся в настройке places
	local at = {}
	for name, i, x, y in cfg.places:gmatch("(%a+)(%d+)=(%d+):(%d+)") do
		if name == id then at[tonumber(i)] = { tonumber(x), tonumber(y) } end
	end
	Panel.all[id] = setmetatable({ id = id, side = side, at = at, rects = {}, boxes = {} }, Panel)
	return Panel.all[id]
end

local function inside(r, x, y) return r and x >= r[1] and x < r[1] + r[3] and y >= r[2] and y < r[2] + r[4] end

-- Перенос окон: взять левой кнопкой и вести. Вызывается каждый кадр с местом окна, handle - высота той части,
-- за которую можно взять. Возвращает новое место, а если окно не двигали - где по нему щелкнули
local mover = { now = nil, sizes = {} }

function mover.step(id, x, y, w, h, handle, free)
	local mx, my, now = getCursorPos()
	now = os.clock()
	local m, pressed = mover.now, false
	if m and now - m.seen > 0.3 then m, mover.now = nil, nil end -- меню закрыли, не отпустив окно
	if not m and free and not dialog_open() and isKeyJustPressed(1) and inside({ x, y, w, handle or h }, mx, my) then
		m, pressed = { id = id, x = mx - x, y = my - y, mx = mx, my = my }, true
		mover.now = m
	end
	if not m or m.id ~= id then return end
	m.seen = now
	local released = not pressed and not isKeyDown(1)
	if released then mover.now = nil end
	if math.abs(mx - m.mx) + math.abs(my - m.my) > 5 then m.moved = true end
	if not m.moved then return nil, nil, released and { m.mx, m.my } or nil end
	local sw, sh = getScreenResolution()
	return math.floor(math.max(0, math.min(mx - m.x, sw - w))), math.floor(math.max(0, math.min(my - m.y, sh - h)))
end

-- Табличка на экране: между start и finish запоминаем, где были строки. Место лежит в s[kx], s[ky].
-- active - можно ли сейчас двигать. Возвращает true, если табличку передвинули
function mover.start(id, s, kx, ky, active)
	local last, moved = mover.sizes[id], false
	mover.click = nil
	if active and last then
		local x, y, click = mover.step(id, s[kx] - 12, s[ky] - 9, last.w + 24, last.h + 18, nil, not Panel.covers(getCursorPos()))
		if x then s[kx], s[ky], moved = x + 12, y + 9, true end
		mover.click = click
	end
	mover.box = { x = s[kx], y = s[ky], w = 0, h = 0 }
	mover.sizes[id] = mover.box
	return moved
end

function mover.grow(font, text, x, y)
	local b = mover.box
	b.w = math.max(b.w, x + renderGetFontDrawTextLength(font, text) - b.x)
	b.h = math.max(b.h, y + renderGetFontDrawHeight(font) - b.y)
end

function mover.finish(active)
	local b = mover.box
	mover.box, mover.click = nil, nil
	if active and b.w > 0 then renderDrawBox(b.x + b.w / 2 - 16, b.y - 6, 32, 2, 0xFF6AB1FF) end
end

-- Щелкнули ли по этому месту. Срабатывает, когда кнопку отпустили, не сдвинув табличку
function mover.hit(x, y, w, h)
	local c = mover.click
	return c ~= nil and c[1] >= x and c[1] <= x + w and c[2] >= y and c[2] <= y + h
end

-- Стоят ли таблички не там, где задумал автор
function mover.away(s, home)
	for k, v in pairs(home) do if math.abs(s[k] - v) > 1 then return true end end
	return false
end

-- Работа, которая перестала собирать меню (открыла диалог, остановилась), через мгновение его теряет
function Panel:visible() return self.shown ~= nil and os.clock() - self.openedAt < 0.3 end

-- Передвинутые окна записываем, когда меню закрыли
function Panel:save()
	self.moved = nil
	local list = {}
	for item in cfg.places:gmatch("[^;]+") do if item:match("^%a+") ~= self.id then list[#list + 1] = item end end
	for i, at in pairs(self.at) do list[#list + 1] = self.id..i.."="..at[1]..":"..at[2] end
	cfg.places = table.concat(list, ";")
	settings.changed()
end

function Panel:hide()
	if self.moved then self:save() end
	self.shown, self.building, self.rects, self.boxes = nil, nil, {}, {}
end

function Panel:open()
	self.shown, self.building, self.openedAt = self.building, {}, os.clock()
	self.mx, self.my = getCursorPos()
	-- если окна лежат друг на друге, мышь достается верхнему
	self.top = nil
	-- карточки лежат под обычными окнами, и руками их не двигают
	if self.side == "world" and Panel.covers(self.mx, self.my, self) then return end
	for _, r in ipairs(self.boxes) do if inside(r, self.mx, self.my) then self.top = r[5] end end
	for _, r in ipairs(self.side ~= "world" and self.boxes or {}) do
		local x, y = mover.step(self.id..r[5], r[1], r[2], r[3], r[4], 34, self.top == r[5])
		if x then
			-- остальные окна остаются там, где стояли, иначе они сдвинутся вслед за изменившимся меню
			for _, other in ipairs(self.boxes) do self.at[other[5]] = self.at[other[5]] or { math.floor(other[1]), math.floor(other[2]) } end
			self.at[r[5]], self.moved = { x, y }, true
		end
	end
end

-- Карточке нужны еще key - по нему узнаем нажатие на заголовок, и точка экрана x, y, под которой она стоит
function Panel:box(icon, title, key, x, y)
	self.building[#self.building + 1] = { icon = icon, title = title, key = key, x = x, y = y, rows = {} }
	return key ~= nil and self:pressed(key)
end

local function add(self, row)
	local rows = self.building[#self.building].rows
	rows[#rows + 1] = row
end

function Panel:section(icon, title) add(self, { kind = "section", icon = icon, text = title }) end

function Panel:note(text, icon) add(self, { kind = "note", icon = icon, text = text }) end

function Panel:over(r) return r and r[5] == self.top and inside(r, self.mx, self.my) end

function Panel:pressed(key) return isKeyJustPressed(1) and self:over(self.rects[key]) end

-- value - текст справа; buttons - кнопки справа, например { { "delete", "TIMES", "ff5b4d" } }
-- Возвращает true или имя нажатой кнопки
function Panel:row(key, icon, text, value, buttons)
	add(self, { kind = "row", key = key, icon = icon, text = text, value = value, buttons = buttons })
	for _, button in ipairs(buttons or {}) do
		if self:pressed(key..":"..button[1]) then return button[1] end
	end
	return self:pressed(key)
end

-- Строка «Сбросить окна». Видна, только если что-то передвинули; moved - то же про таблички
function Panel:home(moved, text)
	if not moved and not next(self.at) or not self:row("home", "HISTORY", text or "Сбросить окна") then return false end
	self.at, self.moved = {}, true
	return true
end

function Panel:switch(key, icon, text, on) return self:row(key, icon, text, on and "ON" or "OFF") end

-- Несколько вариантов в одной строке: list = { { ключ, текст } }. Возвращает нажатый ключ
function Panel:tabs(list, current)
	add(self, { kind = "tabs", list = list, current = current })
	for _, tab in ipairs(list) do if self:pressed("tab:"..tab[1]) then return tab[1] end end
end

function Panel.anyVisible()
	for _, panel in pairs(Panel.all) do if panel:visible() then return true end end
	return false
end

-- Закрывает ли меню эту точку: надписи под ним нажиматься не должны
function Panel.covers(x, y, except)
	for _, panel in pairs(Panel.all) do
		if panel ~= except and panel:visible() then for _, r in ipairs(panel.boxes) do if inside(r, x, y) then return true end end end
	end
	return false
end

---------------------------------------- Окна вместо диалогов SAMP ----------------------------------------
-- Скрипты Рубина показывают настройки через sampShowDialog. Их вызовы попадают сюда, и вместо окна SAMP
-- открывается наше (рисует drawDialog ниже). Скрипт получает такой же ответ, как от обычного диалога.
-- Окна самого сервера не трогаем. Все тексты приходят и уходят в CP1251.

local dialog = { open = nil, answer = nil, caption = nil, real = false, edit = imgui.ImBuffer(512), command = nil }

local function plain(text) return (text:gsub("{%x%x%x%x%x%x}", "")) end

local PAIRS = { { "Мужчины", "Женщины" }, { "Постоянная", "Разовая" } }

local function cellsOf(line, style)
	local cells = {}
	for cell in (line.."\t"):gmatch("([^\t]*)\t") do cells[#cells + 1] = cell end
	if style ~= 5 then cells[1] = cells[1]:gsub("^({%x+})%[%d+%] ", "%1"):gsub("^%[%d+%] ", "") end
	-- «название: значение» показываем в двух столбцах
	if #cells == 1 and style == 2 then
		local name, value = cells[1]:match("^%-? ?([^{}%[]-): (.+)$")
		if name then cells = { name, value } end
	end
	return cells
end

local function rowOf(line, style)
	local cells = cellsOf(line, style)
	local row = { cells = cells }
	local state = #cells > 1 and plain(cells[#cells]):match("^%s*(%u+)%s*$")
	if state == "ON" or state == "OFF" then row.on = state == "ON" cells[#cells] = nil end
	-- выбор из двух вариантов тоже рисуем ползунком
	for _, pair in ipairs(#cells > 1 and PAIRS or {}) do
		local value = plain(cells[#cells])
		if value == pair[1] or value == pair[2] then row.pair, row.on = pair, value == pair[2] cells[#cells] = nil break end
	end
	if not plain(line):find("%S") then row.kind = "space"
	elseif style == 2 and line:find("^Настройки %S+$") then row.kind = "section" end -- подзаголовки TaxiHUD
	return row
end

function dialog.show(run, id, title, text, button1, button2, style)
	dialog.open, dialog.answer = nil, nil
	if sampIsDialogActive() then -- открыто окно сервера: заменить его может только сам SAMP
		dialog.caption, dialog.real = nil, true
		return sampShowDialog(id, title, text, button1, button2, style)
	end
	if run.cursor then run.env.sampSetCursorMode(0) end
	style = style or 0
	local d = { run = run, id = id, title = plain(u8(title)), style = style, keys = {}, version = 0, focusAt = os.clock() + 0.2 }
	d.yes, d.no = u8(button1 or ""), u8(button2 or "")
	d.list, d.input = style == 2 or style == 4 or style == 5, style == 1 or style == 3
	text = u8(text or ""):gsub("\r", "")
	if d.list then
		d.rows = {}
		for line in text:gmatch("[^\n]+") do -- пустые строки SAMP не считает
			if style == 5 and not d.head then d.head = cellsOf(line, style) else d.rows[#d.rows + 1] = rowOf(line, style) end
		end
		-- в списке без второй кнопки выбирать нечего, но команду из него можно выполнить
		for _, row in ipairs(d.rows) do
			if d.no == "" then row.command = plain(row.cells[1]):match("^%s*(/%a+ %a+)%s*$") end
			row.clickable = not row.kind and (d.no ~= "" or row.command ~= nil)
		end
	else
		d.lines = {}
		for line in (text.."\n"):gmatch("([^\n]*)\n") do d.lines[#d.lines + 1] = (line:gsub("^\t+", ""):gsub("\t", "    ")) end
	end
	dialog.edit.v = ""
	dialog.open, dialog.caption, dialog.real = d, title, false
end

-- button: 1 - выбрать, 0 - закрыть
function dialog.finish(button)
	local d = dialog.open
	local row = d.list and d.rows[(d.selected or -1) + 1]
	if button == 1 and row and row.command then dialog.command, button = row.command, 0 end
	dialog.open = nil
	dialog.answer = { run = d.run, id = d.id, button = button, item = d.selected or 0, input = d.input and u8:decode(dialog.edit.v) or "" }
end

function dialog.choose(index)
	dialog.open.selected = index - 1
	dialog.finish(1)
end

function dialog.respond(run, id)
	local a = dialog.answer
	if a and a.run == run and a.id == id then
		dialog.answer = nil
		return true, a.button, a.item, a.input
	end
	if dialog.real then return sampHasDialogRespond(id) end
	return false
end

function dialog.setText(text)
	local d = dialog.open
	if not d then return sampSetCurrentDialogEditboxText(text) end
	dialog.edit.v = u8(tostring(text))
	d.version, d.focused = d.version + 1, nil -- активное поле не заметит новый текст, поэтому создаем его заново
end

function dialog.step()
	-- сервер открыл свое окно: наше закрываем, как это сделал бы SAMP
	if dialog.open and sampIsDialogActive() then
		dialog.finish(0)
		dialog.caption = nil
	end
end

-- Скрипт остановился вместе со своим окном
function dialog.drop(run)
	if dialog.open and dialog.open.run == run then dialog.open = nil end
	if dialog.answer and dialog.answer.run == run then dialog.answer = nil end
	dialog.caption, dialog.real = nil, false
end

-- Enter, Esc и стрелки. Возвращает true, если нажатие предназначалось окну
function dialog.key(message, key)
	local d = dialog.open
	if not d or key ~= 0x0D and key ~= 0x1B and (not d.list or key ~= 0x26 and key ~= 0x28) then return false end
	if message == 0x100 then
		d.keys[key] = true
		if key == 0x26 or key == 0x28 then
			local step = key == 0x28 and 1 or -1
			local i = (d.selected or (step == 1 and -1 or #d.rows)) + step
			while d.rows[i + 1] and not d.rows[i + 1].clickable do i = i + step end
			if d.rows[i + 1] then d.selected, d.reveal = i, true end
		end
		return true
	end
	-- отпускание считаем, только если и нажали при открытом окне: Enter мог остаться от команды в чате
	if message ~= 0x101 or not d.keys[key] then return false end
	d.keys[key] = nil
	if key == 0x1B then dialog.finish(0) elseif key == 0x0D and (not d.list or d.selected or d.no == "") then dialog.finish(1) end
	return true
end

------------------------------------------- Фон под табличками ------------------------------------------
-- Таблички скрипты рисуют сами, строка за строкой. Запоминаем, где были строки, и на следующем кадре
-- подкладываем под каждую группу темную плашку, такую же, как у меню.

local boards = { frame = 0 }

local function roundBox(x, y, w, h, tint)
	x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
	for i = 0, 7 do
		local inset = math.floor(8 - math.sqrt(64 - (7.5 - i) ^ 2) + 0.5)
		renderDrawBox(x + inset, y + i, w - inset * 2, 1, tint)
		renderDrawBox(x + inset, y + h - 1 - i, w - inset * 2, 1, tint)
	end
	renderDrawBox(x, y + 8, w, h - 16, tint)
end

function boards.groups(marks)
	local groups = {}
	for _, m in ipairs(marks) do
		local box = { m[1] - 12, m[2] - 9, m[1] + m[3] + 12, m[2] + m[4] + 9 }
		for i = #groups, 1, -1 do
			local g = groups[i]
			if box[1] <= g[3] + 24 and g[1] <= box[3] + 24 and box[2] <= g[4] and g[2] <= box[4] then
				box = { math.min(box[1], g[1]), math.min(box[2], g[2]), math.max(box[3], g[3]), math.max(box[4], g[4]) }
				table.remove(groups, i)
			end
		end
		groups[#groups + 1] = box
	end
	return groups
end

function boards.note(run, font, text, x, y)
	if run.frame ~= boards.frame then
		if run.frame == boards.frame - 1 then
			for _, g in ipairs(boards.groups(run.marks)) do roundBox(g[1], g[2], g[3] - g[1], g[4] - g[2], 0xE6171A21) end
		end
		run.frame, run.marks = boards.frame, {}
	end
	local height = renderGetFontDrawHeight(font)
	for line in (plain(text).."\n"):gmatch("([^\n]*)\n") do
		line = line:gsub("%s+$", "")
		if line ~= "" then run.marks[#run.marks + 1] = { x, y, renderGetFontDrawTextLength(font, line), height } end
		y = y + height
	end
end

----------------------------------- Сообщения вместо крупных надписей игры ----------------------------------
-- Скрипты пишут посреди экрана через printStringNow и printStyledString. Вместо этого снизу выезжает плашка
-- (рисует drawToast). Подсказки мини-игры присылает сервер, они остаются как были.

local toast = { now = nil }
local TOASTS = {
	{ "^ELC MAP %- (%u+)$", "elcmap", "MARKER" },
	{ "^ELC Clicker %- (%u+)$", "elcclick", "BOLT" },
	{ "^cruise control %- (%u+)$", "t_cruise", "SPEED" },
	{ "^Wait afk (%-?%d+)$", "t_afk", "CLOCK" },
	{ "^Wait load (%-?%d+)$", "t_load", "CLOCK" },
}

function toast.show(text, time)
	text = u8(tostring(text)):gsub("~.-~", "")
	local t = { key = text, name = text, icon = "INFO" }
	for _, known in ipairs(TOASTS) do
		local value = text:match(known[1])
		if value then
			t.key, t.name, t.icon = known[2], L(known[2]), known[3]
			if value == "ON" or value == "OFF" then t.on = value == "ON" else t.value = value end
			break
		end
	end
	local now, old = os.clock(), toast.now
	-- отсчет приходит каждый кадр: плашка остается на месте, меняется только число
	local same = old and old.key == t.key and now < old.till
	t.at = same and old.at or now
	t.changedAt = same and old.on == t.on and old.value == t.value and old.changedAt or now
	t.length = t.value and 1.1 or math.max(2.4, (tonumber(time) or 0) / 1000)
	t.till = now + t.length
	toast.now = t
end

function toast.visible() return toast.now ~= nil and os.clock() < toast.now.till end

---------------------------------------- Запуск скриптов Рубина -------------------------------------
-- Каждый скрипт из modules работает в своем окружении: его глобальные переменные не видны остальным,
-- а команды, потоки, события и курсор проходят через нас, чтобы скрипт можно было запустить и остановить.
-- job.run - запущенная копия, job.failed - почему скрипт остановился сам.

dialog_open = function() return dialog.open ~= nil end

local runner = { texts = {}, command = nil, online = false } -- texts: 3D-надписи на карте, command: команда из меню

local function pack(...) return { n = select("#", ...), ... } end

-- Строки внутри значения, в том числе во вложенных таблицах
local function convert(value, encode)
	if type(value) == "string" then return encode(value) end
	if type(value) == "table" then for k, v in pairs(value) do value[k] = convert(v, encode) end end
	return value
end

local encoders = { AnsiToUtf8 = function(text) return u8(text) end, Utf8ToAnsi = function(text) return u8:decode(text) end }

-- Ошибка в одном скрипте не должна закрывать остальные
local function fail(job, run, problem)
	if job.run ~= run or run.stop then return end
	job.failed, run.stop = tostring(problem), true
	print(job.title..": "..job.failed)
	chat(L"crashed":format(job.title))
end

-- Окружение скрипта: то, чего нет здесь, берется из обычных глобальных функций
local function sandbox(job, run)
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.panel, env.mover = Panel.new(job.id), mover
	-- игрок набирает текст: клавиатура не для скриптов. Мышь - коды до 6
	local function typing(key)
		if type(key) ~= "number" or key < 8 then return false end
		if sampIsDialogActive() then
			local kind = sampGetCurrentDialogType()
			return kind == 1 or kind == 3
		end
		return dialog.open ~= nil and dialog.open.input and true or false
	end
	env.isKeyDown = function(key) return isKeyDown(key) and not typing(key) end
	env.wasKeyPressed = function(key) return wasKeyPressed(key) and not typing(key) end
	env.isKeyJustPressed = function(key) return isKeyJustPressed(key) and not typing(key) and not (key == 1 and (dialog.open or Panel.covers(getCursorPos()))) end	-- окна скрипта вместо диалогов SAMP
	env.sampShowDialog = function(...) return dialog.show(run, ...) end
	env.sampIsDialogActive = function() return dialog.open ~= nil or sampIsDialogActive() end
	env.sampHasDialogRespond = function(id) return dialog.respond(run, id) end
	env.sampSetCurrentDialogEditboxText = dialog.setText
	env.sampGetDialogCaption = function() return dialog.caption or sampGetDialogCaption() end
	env.printStringNow, env.printStyledString = toast.show, toast.show
	env.renderFontDrawText = function(font, text, x, y, ...)
		if cfg.boards then boards.note(run, font, text, x, y) end
		if mover.box then mover.grow(font, text, x, y) end
		return renderFontDrawText(font, text, x, y, ...)
	end
	env.require = function(name)
		if name == "samp.events" or name == "lib.samp.events" then return run.proxy end
		return require(name)
	end
	env.load = function(...)
		local f, problem = load(...)
		if f then setfenv(f, env) end
		return f, problem
	end
	-- Потоки создает main: поток внутри короткого потока может закрыть игру
	env.lua_thread = { create = function(f, ...) run.queue[#run.queue + 1] = { f = f, args = pack(...) } end }
	local me = { name = job.title, version = job.version }
	function me.unload() job.failed, run.stop = "unload", true wait(-1) end
	function me.reload() run.stop, run.again = true, true end
	env.thisScript = function() return me end
	env.AnsiToUtf8, env.Utf8ToAnsi = encoders.AnsiToUtf8, encoders.Utf8ToAnsi
	env.sampRegisterChatCommand = function(name, f)
		run.commands[#run.commands + 1] = name
		return sampRegisterChatCommand(name, function(...)
			local ok, problem = pcall(f, ...)
			if not ok then fail(job, run, problem) end
		end)
	end
	env.sampSetCursorMode = function(mode) run.cursor = mode ~= 0 sampSetCursorMode(mode) end
	env.sampToggleCursor = function(show) run.cursor = show sampToggleCursor(show) end
	-- Игра говорит на CP1251, скрипты записаны в UTF-8: utf8({ "имя функции" }, как перевести аргументы, как результат)
	env.utf8 = function(path, input, output)
		local owner = env
		for i = 1, #path - 1 do owner = owner and owner[path[i]] end
		local name, enter, leave = path[#path], encoders[input], encoders[output]
		local original = owner and owner[name]
		if not original then return end
		owner[name] = function(...)
			local args = pack(...)
			if enter then for i = 1, args.n do args[i] = convert(args[i], enter) end end
			local result = pack(original(unpack(args, 1, args.n)))
			if leave then for i = 1, result.n do result[i] = convert(result[i], leave) end end
			return unpack(result, 1, result.n)
		end
	end
	return env
end

local core = { onServerMessage = true, onShowDialog = true, onCreate3DText = true, onRemove3DTextLabel = true } -- эти события нужны и нам

local function dispatch(name, ...)
	local args = pack(...)
	if name == "onShowDialog" and who.read(args[3], args[6]) then return false end
	if name == "onServerMessage" then who.hear(args[2]) end
	if name == "onCreate3DText" then runner.texts[args[1]] = args elseif name == "onRemove3DTextLabel" then runner.texts[args[1]] = nil end
	local changed
	for _, job in ipairs(jobs) do
		local run = job.run
		local handler = run and run.ready and not run.stop and run.events[name]
		if handler then
			local ok, result = pcall(handler, unpack(args, 1, args.n))
			if not ok then fail(job, run, result)
			elseif result == false then return false
			elseif type(result) == "table" then
				args, changed = pack(unpack(result)), result
			end
		end
	end
	return changed
end

-- Лишние обработчики не ставим: SAMP.Lua разбирает только те пакеты, для которых они есть
local installed = {}
local function refresh()
	local wanted = {}
	for name in pairs(core) do wanted[name] = true end
	for _, job in ipairs(jobs) do
		if job.run then for name in pairs(job.run.events) do wanted[name] = true end end
	end
	for name in pairs(installed) do if not wanted[name] then sampev[name], installed[name] = nil, nil end end
	for name in pairs(wanted) do
		if not installed[name] then
			installed[name] = true
			sampev[name] = function(...) return dispatch(name, ...) end
		end
	end
end

local function start(job)
	local run = { events = {}, queue = {}, threads = {}, commands = {}, cursor = false, startedAt = os.clock() }
	run.proxy = setmetatable({}, { __index = run.events, __newindex = function(_, name, f) run.events[name] = f refresh() end })
	run.env = sandbox(job, run)
	job.run, job.failed = run, nil
	local ok, problem = pcall(setfenv(modules[job.id], run.env))
	if not ok then return fail(job, run, problem) end
	run.env.lua_thread.create(run.env.main)
	refresh()
end

local function farewell(run)
	pcall(rawget(run.env, "onExitScript") or function() end, false)
	pcall(rawget(run.env, "onScriptTerminate") or function() end, run.env.thisScript(), false)
	run.env.panel:hide()
	dialog.drop(run)
	if run.cursor then sampSetCursorMode(0) end
end

local function stop(job)
	local run = job.run
	run.stop = true
	for _, thread in ipairs(run.threads) do if not thread.done then thread.handle:terminate() end end
	for _, name in ipairs(run.commands) do sampUnregisterChatCommand(name) end
	farewell(run)
	job.run = nil
	refresh()
end

function runner.step()
	-- без связи с сервером не работает никто: после входа ник и сервер могут быть другими
	local online = sampGetGamestate() == 3
	if online ~= runner.online then
		runner.online = online
		for _, job in ipairs(jobs) do job.failed = nil end
	end
	if not online then runner.texts = {} end
	boards.frame = boards.frame + 1
	dialog.step()
	if dialog.command then runner.command, dialog.command = dialog.command, nil end
	if runner.command then
		local command = runner.command
		runner.command = nil
		sampProcessChatInput(command)
	end
	for _, job in ipairs(jobs) do
		if modules[job.id] then
			local run, needed = job.run, online and isRunning(job)
			if run and (run.stop or not needed) then
				stop(job)
				if run.again and needed then start(job) end
			elseif not run and not job.failed and needed then
				start(job)
			end
			run = job.run
			-- секунда на загрузку настроек, затем события и надписи, которые появились до запуска
			if run and not run.ready and os.clock() - run.startedAt > 1 then
				run.ready = true
				for _, args in pairs(runner.texts) do
					local handler = run.events.onCreate3DText
					if handler and not run.stop then
						local ok, problem = pcall(handler, unpack(args, 1, args.n))
						if not ok then fail(job, run, problem) end
					end
				end
			end
			if run and #run.queue > 0 then
				local queue, alive = run.queue, {}
				run.queue = {}
				for _, thread in ipairs(run.threads) do if not thread.done then alive[#alive + 1] = thread end end
				run.threads = alive
				for _, item in ipairs(queue) do
					local thread = { done = false }
					run.threads[#run.threads + 1] = thread
					thread.handle = lua_thread.create(function()
						local ok, problem = pcall(item.f, unpack(item.args, 1, item.args.n))
						thread.done = true
						if not ok then fail(job, run, problem) end
					end)
				end
			end
		end
	end
end

----------------------------------------- Надписи на экране ----------------------------------------
-- Общие для всех работ. Рисовать можно только из main, каждый кадр заново

local hud = { cursor = false }

function hud.showCursor(show)
	if show then sampSetCursorMode(3) elseif hud.cursor then sampSetCursorMode(0) end
	hud.cursor = show
end

-- В оконном режиме координаты игры и экрана не совпадают, поэтому переводим
function hud.moveCursor(x, y)
	local point = ffi.new("int[2]", math.floor(x), math.floor(y))
	ffi.C.ClientToScreen(ffi.C.GetForegroundWindow(), point)
	ffi.C.SetCursorPos(point[0], point[1])
end

----------------------------------------------- Меню -----------------------------------------------

local window = imgui.ImBool(false)
local page = "mechanic"
local color, fonts = {}, { ready = false }

local function applyStyle()
	local function rgb(r, g, b, a) return imgui.ImVec4(r / 255, g / 255, b / 255, a or 1) end
	color.accent, color.onAccent, color.title = rgb(106, 177, 255), rgb(18, 18, 18), rgb(38, 56, 87)
	color.text, color.muted, color.white = rgb(235, 240, 247), rgb(150, 156, 168), rgb(255, 255, 255)
	color.panel, color.hover, color.selected = rgb(33, 36, 46), rgb(46, 50, 60), rgb(49, 67, 92)
	color.track, color.border, color.rail = rgb(95, 99, 109), rgb(60, 64, 74), rgb(17, 19, 25)
	color.board = rgb(23, 26, 33, 0.95)
	color.running, color.warning, color.danger, color.none = rgb(107, 204, 94), rgb(252, 204, 77), rgb(196, 43, 28), rgb(0, 0, 0, 0)

	local style = imgui.GetStyle()
	local colors, clr = style.Colors, imgui.Col
	style.WindowRounding, style.ChildWindowRounding, style.FrameRounding, style.GrabRounding, style.ScrollbarRounding = 8, 8, 4, 4, 6
	style.WindowPadding, style.FramePadding, style.ItemSpacing, style.ScrollbarSize = imgui.ImVec2(12, 12), imgui.ImVec2(8, 5), imgui.ImVec2(8, 7), 10
	colors[clr.Text], colors[clr.WindowBg], colors[clr.ChildWindowBg] = color.text, rgb(23, 26, 33), color.none
	colors[clr.PopupBg], colors[clr.Border], colors[clr.Separator] = color.panel, color.border, color.border
	colors[clr.FrameBg], colors[clr.FrameBgHovered], colors[clr.FrameBgActive] = rgb(49, 52, 62), rgb(57, 60, 70), rgb(65, 69, 78)
	colors[clr.Button], colors[clr.ButtonHovered], colors[clr.ButtonActive] = rgb(53, 56, 66), rgb(55, 78, 109), rgb(66, 99, 140)
	colors[clr.SliderGrab], colors[clr.SliderGrabActive], colors[clr.CheckMark] = color.accent, color.accent, color.accent
	colors[clr.ResizeGrip], colors[clr.ResizeGripHovered], colors[clr.ResizeGripActive] = color.border, color.accent, color.accent
	colors[clr.TextSelectedBg] = rgb(106, 177, 255, 0.4)
	colors[clr.ScrollbarBg], colors[clr.ScrollbarGrab], colors[clr.ScrollbarGrabHovered], colors[clr.ScrollbarGrabActive] = color.none, color.track, color.accent, color.accent
end

function imgui.BeforeDrawFrame()
	if fonts.ready then return end
	fonts.ready = true
	local atlas, folder = imgui.GetIO().Fonts, getFolderPath(0x14).."\\"
	fonts.letters = imgui.ImGlyphRanges({ 0x20, 0xFF, 0x400, 0x52F, 0x2010, 0x203A, 0x2116, 0x2116 }) -- кириллица, тире, кавычки и №
	local function font(name, size)
		if not doesFileExist(folder..name) then name = "Arial.ttf" end
		return atlas:AddFontFromFileTTF(folder..name, size, nil, fonts.letters)
	end
	atlas:Clear()
	font("segoeui.ttf", 19)
	fonts.header = font("segoeuib.ttf", 27)
	fonts.board = font("segoeui.ttf", 17)
	local file = getWorkingDirectory().."\\resource\\fonts\\fontawesome-webfont.ttf"
	fonts.icons = doesFileExist(file)
	if fonts.icons then
		local config = imgui.ImFontConfig()
		config.MergeMode = true
		fonts.ranges = imgui.ImGlyphRanges({ 0xF000, 0xF2E0 }) -- imgui читает его позже, поэтому храним
		atlas:AddFontFromFileTTF(file, 16, config, fonts.ranges)
	end
	imgui.RebuildFonts()
	applyStyle()
end

-- Text() понимает знаки % как формат, поэтому произвольный текст выводим через TextUnformatted
local function wrapped(text, tint)
	if tint then imgui.PushStyleColor(imgui.Col.Text, tint) end
	imgui.PushTextWrapPos(0)
	imgui.TextUnformatted(text)
	imgui.PopTextWrapPos()
	if tint then imgui.PopStyleColor() end
end

local function textAt(x, y, tint, text)
	imgui.SetCursorPos(imgui.ImVec2(x, y))
	imgui.PushStyleColor(imgui.Col.Text, tint)
	imgui.TextUnformatted(text)
	imgui.PopStyleColor()
end

local function header(text)
	imgui.PushFont(fonts.header)
	imgui.TextUnformatted(text)
	imgui.PopFont()
end

local function rect(p, x, y, w, h, tint, round)
	imgui.GetWindowDrawList():AddRectFilled(imgui.ImVec2(p.x + x, p.y + y), imgui.ImVec2(p.x + x + w, p.y + y + h), imgui.GetColorU32(tint), round or 0)
end

local function row(id, text, active, dot)
	local pos, p, width = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetContentRegionAvailWidth()
	local clicked = imgui.InvisibleButton("##page_"..id, imgui.ImVec2(width, 34))
	local hovered, after = imgui.IsItemHovered(), imgui.GetCursorPos()
	if active or hovered then rect(p, 0, 0, width, 34, active and color.selected or color.hover, 4) end
	if active then rect(p, 0, 9, 3, 16, color.accent, 1.5) end
	if dot then imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(p.x + 17, p.y + 17), 3.5, imgui.GetColorU32(dot), 12) end
	textAt(pos.x + (dot and 30 or 12), pos.y + 7, color.text, text)
	imgui.SetCursorPos(after)
	return clicked
end

-- Строка с выключателем справа. key - ключ настройки
local toggledAt = {}
local function option(key, text, about)
	local pos, right = imgui.GetCursorPos(), imgui.GetContentRegionAvailWidth()
	textAt(pos.x, pos.y + 1, color.text, text)
	if about then textAt(pos.x, pos.y + 22, color.muted, about) end
	imgui.SetCursorPos(imgui.ImVec2(pos.x + right - 42, pos.y + (about and 10 or 0)))
	local p = imgui.GetCursorScreenPos()
	if imgui.InvisibleButton("##set_"..key, imgui.ImVec2(42, 22)) then
		cfg[key] = not cfg[key]
		toggledAt[key] = os.clock()
		settings.changed()
	end
	local part = math.min((os.clock() - (toggledAt[key] or -1)) / 0.12, 1)
	if not cfg[key] then part = 1 - part end
	rect(p, 0, 0, 42, 22, cfg[key] and color.accent or color.track, 11)
	imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(p.x + 11 + part * 20, p.y + 11), 7, imgui.GetColorU32(cfg[key] and color.onAccent or color.white), 20)
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + (about and 52 or 34)))
end

local TITLE = 36

------------------------------------ Как рисуется меню на мышку -------------------------------------

-- Значки Font Awesome 4.7. Без файла шрифта меню работает, просто без значков
local ICONS = {
	USER = 0xF007, USERS = 0xF0C0, WRENCH = 0xF0AD, FILE = 0xF15C, PHONE = 0xF095, COG = 0xF013, REFRESH = 0xF021,
	TINT = 0xF043, GLASS = 0xF000, BASKET = 0xF291, CUTLERY = 0xF0F5, DOWNLOAD = 0xF019, UPLOAD = 0xF093, MARKER = 0xF041,
	COMMENT = 0xF075, PLUS = 0xF067, TIMES = 0xF00D, PENCIL = 0xF040, LEAF = 0xF06C, INFO = 0xF05A, TABLE = 0xF0CE,
	MONEY = 0xF0D6, BULLHORN = 0xF0A1, TRUCK = 0xF0D1, TAXI = 0xF1BA, HISTORY = 0xF1DA, SEARCH = 0xF002, LEVEL = 0xF201,
	RANDOM = 0xF074, TASKS = 0xF0AE, CIRCLE = 0xF111, BOLT = 0xF0E7, SPEED = 0xF0E4, CLOCK = 0xF017,
}
local PLAIN = { TIMES = "×", PENCIL = "=" } -- кнопки должны быть видны и без значков

local function glyph(name)
	local code = ICONS[name]
	if not fonts.icons or not code then return PLAIN[name] end
	return string.char(0xEF, 0x80 + math.floor(code / 64) % 64, 0x80 + code % 64)
end

local ROW, PAD, ICON, BUTTON = 27, 12, 24, 26
local tints = {}
local function hex(code)
	code = code:lower()
	if not tints[code] then
		local n = tonumber(code, 16)
		tints[code] = imgui.ImVec4(math.floor(n / 65536) / 255, math.floor(n / 256) % 256 / 255, n % 256 / 255, 1)
	end
	return tints[code]
end

local function widthOf(text) return imgui.CalcTextSize((text:gsub("{%x%x%x%x%x%x}", ""))).x end

local function colored(x, y, tint, text)
	text = "{}"..text
	for code, part in text:gmatch("{(%x*)}([^{]*)") do
		if #code == 6 then tint = hex(code) end
		if part ~= "" then
			textAt(x, y, tint, part)
			x = x + imgui.CalcTextSize(part).x
		end
	end
end

-- Выключатель и выбор из двух вариантов: ползунок плавно едет к новому значению
local moved = {}
local function slide(key, on)
	local m = moved[key]
	if not m then m = { on = on, at = -1 } moved[key] = m end
	if m.on ~= on then m.on, m.at = on, os.clock() end
	local part = math.max(0, math.min((os.clock() - m.at) / 0.12, 1))
	return on and part or 1 - part
end

local function switch(p, x, y, part)
	rect(p, x, y, 36, 18, part > 0.5 and color.accent or color.track, 9)
	imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(p.x + x + 9 + part * 18, p.y + y + 9), 6, imgui.GetColorU32(part > 0.5 and color.onAccent or color.white), 20)
end

local function pairWidth(pair) return (math.max(widthOf(pair[1]), widthOf(pair[2])) + 24) * 2 end

-- tx, ty - то же место в координатах окна, по ним выводится текст
local function drawPair(p, x, y, pair, part, tx, ty)
	local half = pairWidth(pair) / 2
	rect(p, x, y, half * 2, 25, color.track, 12)
	rect(p, x + 2 + part * half, y + 2, half - 4, 21, color.accent, 10)
	for i = 1, 2 do
		local active = (i == 2) == (part > 0.5)
		textAt(tx - half * 2 - 12 + (i - 1) * half + (half - widthOf(pair[i])) / 2, ty + 5, active and color.onAccent or color.white, pair[i])
	end
end

-- ON и OFF показываем выключателем, остальное текстом
local function stateOf(value)
	local text = value and value:gsub("{%x%x%x%x%x%x}", "")
	if text == "ON" then return true elseif text == "OFF" then return false end
end

local function rowWidth(row)
	if row.kind == "tabs" then
		local width = 0
		for _, tab in ipairs(row.list) do width = width + widthOf(tab[2]) + 20 end
		return width
	end
	return ICON + widthOf(row.text) + (row.value and 24 + (stateOf(row.value) == nil and widthOf(row.value) or 36) or 0) + #(row.buttons or {}) * BUTTON + 16
end

function Panel:center()
	local w, h = getScreenResolution()
	local at = self.at[1]
	if at then return hud.moveCursor(math.min(at[1] + 120, w - 20), math.min(at[2] + 60, h - 20)) end
	hud.moveCursor(self.side == "right" and w - 140 or w / 2, h / 2)
end

-- Карточку ставим под точкой, посередине. Если место занято другой карточкой, опускаем ниже нее
local function placeCard(box, boxes, w, h)
	local x, y = math.max(4, math.min(box.x - box.w / 2, w - box.w - 4)), math.max(4, box.y)
	for _ = 1, #boxes do
		for _, r in ipairs(boxes) do
			if x < r[1] + r[3] and r[1] < x + box.w and y < r[2] + r[4] and r[2] < y + box.h then y = r[2] + r[4] + 4 end
		end
	end
	return math.floor(x), math.floor(math.min(y, h - box.h - 4))
end

local function drawPanel(panel, w, h)
	-- размеры: длинный список делим на столбцы, чтобы он поместился на экране
	local perColumn = math.max(4, math.floor((h - 100) / ROW))
	local total, tallest = 0, 0
	for _, box in ipairs(panel.shown) do
		box.columns = math.max(1, math.ceil(#box.rows / perColumn))
		box.column = ICON + widthOf(box.title) + 16
		for _, row in ipairs(box.rows) do box.column = math.max(box.column, rowWidth(row)) end
		box.w = box.columns * box.column + PAD * 2
		box.h = 44 + math.min(#box.rows, perColumn) * ROW + PAD
		total, tallest = total + box.w + 8, math.max(tallest, box.h)
	end
	local x = panel.side == "right" and w - total - 12 or math.max(4, (w - total) / 2)
	local middle = math.max(4, (h - tallest) / 2)
	local origin, rects, boxes, nextX = { x = 0, y = 0 }, {}, {}, x

	for i = 1, #panel.shown do
		local n = panel.side == "right" and #panel.shown - i + 1 or i
		local box, at, top = panel.shown[n], panel.at[n], middle
		x = nextX
		nextX = x + box.w + 8
		if at then x, top = math.max(0, math.min(at[1], w - box.w)), math.max(0, math.min(at[2], h - box.h)) end
		if box.x then x, top = placeCard(box, boxes, w, h) end
		rect(origin, x, top, box.w, box.h, color.board, 8)
		rect(origin, x, top, box.w, 34, color.title, 8)
		rect(origin, x, top + 8, box.w, 26, color.title)
		local held = panel:over({ x, top, box.w, 34, n })
		if box.key then rects[box.key] = { x, top, box.w, 34, n }
		else rect(origin, x + box.w / 2 - 16, top + 3, 32, 2, held and color.accent or color.muted, 1) end
		boxes[#boxes + 1] = { x, top, box.w, box.h, n }
		local icon, left = glyph(box.icon), x + PAD + 5
		local tint = box.key and held and color.accent or color.white
		if icon then textAt(left, top + 9, tint, icon) end
		textAt(left + (icon and ICON or 0), top + 8, tint, box.title)

		for k, row in ipairs(box.rows) do
			local rx = x + PAD + math.floor((k - 1) / perColumn) * box.column
			local ry = top + 40 + (k - 1) % perColumn * ROW
			if row.kind == "tabs" then
				local tx = rx
				for _, tab in ipairs(row.list) do
					local width, r = widthOf(tab[2]) + 20, nil
					r = { tx, ry, width, ROW, n }
					rects["tab:"..tab[1]] = r
					local active = tab[1] == row.current
					if active or panel:over(r) then rect(origin, tx + 2, ry + 1, width - 4, ROW - 2, active and color.accent or color.hover, 4) end
					textAt(tx + 10, ry + 4, active and color.onAccent or color.text, tab[2])
					tx = tx + width
				end
			else
				local clickable, tint = row.kind == "row", color.text
				local hovered = clickable and panel:over({ rx, ry, box.column, ROW, n })
				if hovered then rect(origin, rx, ry + 1, box.column, ROW - 2, color.hover, 4) rect(origin, rx, ry + 7, 3, ROW - 14, color.accent, 1.5) end
				local text = row.text
				if row.kind == "section" then
					textAt(rx + 5, ry + 6, color.muted, text)
				else
					local mark = row.icon and glyph(row.icon)
					if mark then textAt(rx + 5, ry + 4, hovered and color.accent or color.muted, mark) end
					colored(rx + ICON + 5, ry + 4, clickable and tint or color.muted, text)
					local edge = rx + box.column - 6
					for k = #(row.buttons or {}), 1, -1 do
						local button = row.buttons[k]
						edge = edge - BUTTON
						local r = { edge, ry, BUTTON, ROW, n }
						rects[row.key..":"..button[1]] = r
						if panel:over(r) then rect(origin, edge, ry + 1, BUTTON, ROW - 2, color.selected, 4) end
						local sign = glyph(button[2])
						textAt(edge + (BUTTON - widthOf(sign)) / 2, ry + 4, hex(button[3]), sign)
					end
					local state = stateOf(row.value)
					if state ~= nil then switch(origin, edge - 36, ry + 4, slide(row.key, state))
					elseif row.value then colored(edge - widthOf(row.value), ry + 4, tint, row.value) end
				end
				if clickable then rects[row.key] = { rx, ry, box.column, ROW, n } end
			end
		end
	end
	panel.rects, panel.boxes = rects, boxes
end

-- Одно прозрачное окно на весь экран. Мышь его не замечает: нажатия проверяет Panel:row
local function drawPanels()
	local w, h = getScreenResolution()
	local style, flags = imgui.GetStyle(), imgui.WindowFlags
	local padding = style.WindowPadding
	style.WindowPadding = imgui.ImVec2(0, 0)
	imgui.SetNextWindowPos(imgui.ImVec2(0, 0), imgui.Cond.Always)
	imgui.SetNextWindowSize(imgui.ImVec2(w, h), imgui.Cond.Always)
	imgui.PushStyleColor(imgui.Col.WindowBg, color.none)
	imgui.PushStyleColor(imgui.Col.Border, color.none)
	imgui.Begin("##mousemenu", nil, flags.NoTitleBar + flags.NoResize + flags.NoMove + flags.NoScrollbar + flags.NoInputs + flags.NoSavedSettings + flags.NoFocusOnAppearing)
		imgui.PushFont(fonts.board)
		for _, cards in ipairs({ true, false }) do -- карточки первыми, чтобы окна были над ними
			for _, panel in pairs(Panel.all) do
				if (panel.side == "world") == cards and panel:visible() then drawPanel(panel, w, h) end
			end
		end
		imgui.PopFont()
	imgui.End()
	imgui.PopStyleColor(2)
	style.WindowPadding = padding
end

------------------------------------ Как рисуются окна скриптов -------------------------------------

local LINE, ITEM = 23, 31

-- Делит строку с цветами на слова, чтобы длинный текст переносился. Возвращает строки не шире width
local function flow(line, width)
	local result, current, used, code = {}, "", 0, ""
	for tag, part in ("{}"..line):gmatch("{(%x*)}([^{]*)") do
		if #tag == 6 then code = "{"..tag.."}" end
		current = current..code
		for word in part:gmatch("%s*[^%s]*") do
			local size = word == "" and 0 or imgui.CalcTextSize(word).x
			if used > 0 and used + size > width then
				result[#result + 1], current, used = current, code, 0
				word = word:gsub("^%s+", "")
				size = word == "" and 0 or imgui.CalcTextSize(word).x
			end
			current, used = current..word, used + size
		end
	end
	result[#result + 1] = current
	return result
end

-- Размер окна считаем один раз, когда оно открылось
local function measure(d, w, h)
	local width, height = 0, 0
	if d.list then
		d.columns = {}
		local switches = 0
		local function fit(cells) for i, cell in ipairs(cells) do d.columns[i] = math.max(d.columns[i] or 0, widthOf(cell) + 28) end end
		if d.head then fit(d.head) end
		for _, row in ipairs(d.rows) do
			fit(row.cells)
			if row.on ~= nil then switches = math.max(switches, row.pair and pairWidth(row.pair) or 50) end
		end
		for _, column in ipairs(d.columns) do width = width + column end
		width, height = width + 30 + switches, #d.rows * ITEM + (d.head and ITEM or 0)
	else
		local widest, lines = 0, {}
		for _, line in ipairs(d.lines) do widest = math.max(widest, widthOf(line)) end
		widest = math.min(widest, 860, w - 90)
		for _, line in ipairs(d.lines) do for _, part in ipairs(flow(line, widest + 1)) do lines[#lines + 1] = part end end
		d.lines, width, height = lines, widest + 12, #lines * LINE + 4
	end
	d.w = math.min(w - 20, math.max(width + 28, widthOf(d.title) + 90, 420))
	d.h = math.min(h - 40, TITLE + 12 + height + 8 + (d.input and 44 or 0) + 48)
end

local function drawRows(d)
	local width, view = imgui.GetContentRegionAvailWidth(), imgui.GetWindowHeight()
	if d.reveal then
		d.reveal = nil
		local y, scroll = d.selected * ITEM, imgui.GetScrollY()
		if y < scroll or y + ITEM > scroll + view then imgui.SetScrollY(math.max(0, y - view / 2)) end
	end
	-- в журнале могут быть тысячи строк, рисуем только те, что видны
	local first = math.floor(imgui.GetScrollY() / ITEM) + 1
	local last, chosen = math.min(#d.rows, first + math.ceil(view / ITEM) + 1), nil
	for i = first, last do
		local row, y = d.rows[i], (i - 1) * ITEM
		imgui.SetCursorPos(imgui.ImVec2(0, y))
		local p, hovered = imgui.GetCursorScreenPos(), false
		if row.clickable then
			if imgui.InvisibleButton("##item"..i, imgui.ImVec2(width, ITEM - 1)) then chosen = i end
			hovered = imgui.IsItemHovered()
			if hovered or d.selected == i - 1 then rect(p, 0, 0, width, ITEM - 1, hovered and color.hover or color.selected, 4) end
			if hovered then rect(p, 0, 7, 3, ITEM - 15, color.accent, 1.5) end
		end
		local x, x0 = row.kind == "section" and 0 or 12, 0
		for n, cell in ipairs(row.cells) do
			if cell ~= "" then colored(x, y + 5, (row.kind == "section" or n > 1 and not d.head) and color.muted or color.text, cell) end
			x = x + d.columns[n]
		end
		if row.on ~= nil then
			local part = slide(d.title..row.cells[1], row.on)
			if row.pair then drawPair(p, width - pairWidth(row.pair) - 12, 3, row.pair, part, x0 + width, y) else switch(p, width - 48, 6, part) end
		end
	end
	imgui.SetCursorPos(imgui.ImVec2(0, math.max(0, #d.rows * ITEM - 1)))
	imgui.Dummy(imgui.ImVec2(1, 1))
	return chosen
end

local function mainButton(text, id, primary)
	if primary then
		imgui.PushStyleColor(imgui.Col.Button, color.accent)
		imgui.PushStyleColor(imgui.Col.ButtonHovered, color.accent)
		imgui.PushStyleColor(imgui.Col.Text, color.onAccent)
	end
	local clicked = imgui.Button(text..id, imgui.ImVec2(150, 32))
	if primary then imgui.PopStyleColor(3) end
	return clicked
end

local function drawDialog()
	local d = dialog.open
	local w, h = getScreenResolution()
	if not d.w then measure(d, w, h) end
	-- то же окно открылось снова (например, переключили настройку): место и прокрутка остаются
	if dialog.place ~= d.title then
		dialog.place = d.title
		imgui.SetNextWindowPos(imgui.ImVec2((w - d.w) / 2, (h - d.h) / 2), imgui.Cond.Always)
	end
	imgui.SetNextWindowSize(imgui.ImVec2(d.w, d.h), imgui.Cond.Always)
	local style, flags, action, chosen = imgui.GetStyle(), imgui.WindowFlags, nil, nil
	style.WindowPadding = imgui.ImVec2(0, 0)
	imgui.Begin("###rubindialog", nil, flags.NoTitleBar + flags.NoResize + flags.NoCollapse + flags.NoScrollbar + flags.NoScrollWithMouse + flags.NoSavedSettings)
		style.WindowPadding = imgui.ImVec2(12, 12)
		local p = imgui.GetWindowPos()
		rect(p, 0, 0, d.w, TITLE, color.title, 8)
		rect(p, 0, 8, d.w, TITLE - 8, color.title)
		textAt(14, 8, color.white, d.title)
		imgui.SetCursorPos(imgui.ImVec2(d.w - 46, 0))
		if imgui.InvisibleButton("##dialogclose", imgui.ImVec2(46, TITLE - 2)) then action = 0 end
		if imgui.IsItemHovered() then rect(p, d.w - 46, 0, 46, TITLE, color.danger, 8) end
		textAt(d.w - 28, 7, color.white, "×")

		local top = TITLE + 10
		if d.head then
			local x = 14 + 12
			for i, cell in ipairs(d.head) do
				colored(x, top + 3, color.muted, cell)
				x = x + d.columns[i]
			end
			top = top + ITEM
		end
		imgui.SetCursorPos(imgui.ImVec2(14, top))
		imgui.BeginChild("##body"..d.title, imgui.ImVec2(d.w - 20, d.h - top - 52 - (d.input and 44 or 0)), false)
			if d.list then
				chosen = drawRows(d)
			else
				for i, line in ipairs(d.lines) do colored(0, (i - 1) * LINE, color.text, line) end
			end
		imgui.EndChild()
		if d.input then
			imgui.SetCursorPos(imgui.ImVec2(14, d.h - 90))
			if not d.focused and os.clock() >= d.focusAt then -- скрипт вписывает старое значение не сразу
				d.focused = true
				imgui.SetKeyboardFocusHere()
			end
			imgui.PushItemWidth(d.w - 28)
			imgui.InputText("##dialoginput"..d.version, dialog.edit)
			imgui.PopItemWidth()
		end
		imgui.SetCursorPos(imgui.ImVec2(14, d.h - 44))
		-- в списке выбирают нажатием на строку, поэтому там хватает кнопки «Закрыть»
		if not d.list or d.no == "" then
			if d.yes ~= "" and mainButton(d.yes, "##dialogyes", true) then action = 1 end
			if d.yes ~= "" and d.no ~= "" then imgui.SameLine() end
		end
		if d.no ~= "" and mainButton(d.no, "##dialogno", false) then action = 0 end
	imgui.End()
	if dialog.open ~= d then return end
	if chosen then dialog.choose(chosen) elseif action then dialog.finish(action) end
end

-- Плашка с сообщением: выезжает снизу, выключатель переезжает в новое положение, от значка расходится круг
local function drawToast()
	local t, now = toast.now, os.clock()
	local w, h = getScreenResolution()
	local function part(from, length) return math.max(0, math.min((now - from) / length, 1)) end
	local come, leave = part(t.at, 0.35), math.max(0, math.min((t.till - now) / 0.3, 1))
	local ease = 1 - (1 - come) ^ 3
	local style, flags = imgui.GetStyle(), imgui.WindowFlags
	local padding, alpha = style.WindowPadding, style.Alpha
	style.WindowPadding, style.Alpha = imgui.ImVec2(0, 0), math.max(0.01, ease * leave)

	local HEIGHT = 56
	local right = t.on ~= nil and 44 or t.value and widthOf(t.value) + 12 or 0
	local width = 64 + widthOf(t.name) + (right > 0 and 28 + right or 0) + 20
	local x, y = (w - width) / 2, h * 0.8 + (1 - ease) * 40 + (1 - leave) * 16
	imgui.SetNextWindowPos(imgui.ImVec2(0, 0), imgui.Cond.Always)
	imgui.SetNextWindowSize(imgui.ImVec2(w, h), imgui.Cond.Always)
	imgui.PushStyleColor(imgui.Col.WindowBg, color.none)
	imgui.PushStyleColor(imgui.Col.Border, color.none)
	imgui.Begin("##toast", nil, flags.NoTitleBar + flags.NoResize + flags.NoMove + flags.NoScrollbar + flags.NoInputs + flags.NoSavedSettings + flags.NoFocusOnAppearing)
		local p, list = { x = 0, y = 0 }, imgui.GetWindowDrawList()
		rect(p, x, y, width, HEIGHT, color.board, 10)
		-- значок в круге
		local lit = t.on ~= false
		local cx, cy, wave = x + 32, y + HEIGHT / 2 - 1, part(t.changedAt + 0.2, 0.6)
		if wave > 0 and wave < 1 then
			local c = lit and color.accent or color.track
			list:AddCircle(imgui.ImVec2(cx, cy), 17 + wave * 16, imgui.GetColorU32(imgui.ImVec4(c.x, c.y, c.z, 1 - wave)), 32, 2)
		end
		list:AddCircleFilled(imgui.ImVec2(cx, cy), 17, imgui.GetColorU32(lit and color.accent or color.track), 32)
		local icon = glyph(t.icon)
		if icon then
			imgui.PushFont(fonts.board)
			textAt(cx - widthOf(icon) / 2, cy - 9, lit and color.onAccent or color.white, icon)
			imgui.PopFont()
		end
		textAt(x + 64, y + 17, color.white, t.name)
		if t.on ~= nil then
			local moved = part(t.changedAt + 0.3, 0.25)
			moved = moved * moved * (3 - 2 * moved)
			if not t.on then moved = 1 - moved end
			switch(p, x + width - 56, y + 18, moved)
		elseif t.value then
			-- новая цифра слегка подпрыгивает
			textAt(x + width - 20 - widthOf(t.value), y + 17 - (1 - part(t.changedAt, 0.2)) * 6, color.accent, t.value)
		end
		-- полоска показывает, сколько еще видно сообщение
		if not t.value then rect(p, x + 14, y + HEIGHT - 5, (width - 28) * math.max(0, (t.till - now) / t.length), 2, color.accent, 1) end
	imgui.End()
	imgui.PopStyleColor(2)
	style.WindowPadding, style.Alpha = padding, alpha
end

---------------------------------------------- Работы ----------------------------------------------
-- Каждая работа - запись в jobs со своими переменными. Поля:
--   id    - ключ настройки «включено» и названия в texts;
--   match - части названия работы в /stats, по которым помощник включается сам;
--   vehicles - модели рабочих машин: посадка в них проверяет работу заново;
--   byVehicle - хватает и рабочей машины;
--   frame - вызывается из main каждый кадр, пока работа включена;
--   draw  - страница в меню.

---- Механик. По скрипту Mechanic, автор Serhiy_Rubin
do
	local TOWTRUCK, RADIUS = 525, 7
	local board, cards = Panel.new("mechanic", "right"), Panel.new("clients", "world")
	local held, list, chosen = false, false, nil -- держат ли кнопку, открыт ли список клиентов, id выбранного клиента

	local function refill(id) outbox.add("/refill "..id) end
	local function fix(id) outbox.add("/repair "..id) end
	local function both(id) refill(id) fix(id) end

	-- Водители не дальше RADIUS метров
	local function drivers()
		local result = {}
		local x, y, z = getCharCoordinates(PLAYER_PED)
		for id = 0, sampGetMaxPlayerId(true) do
			local streamed, ped = false, nil
			if sampIsPlayerConnected(id) then streamed, ped = sampGetCharHandleBySampPlayerId(id) end
			if streamed and ped ~= PLAYER_PED and isCharInAnyCar(ped) and getDriverOfCar(storeCarCharIsInNoSave(ped)) == ped then
				local px, py, pz = getCharCoordinates(ped)
				if getDistanceBetweenCoords3d(x, y, z, px, py, pz) <= RADIUS then
					result[#result + 1] = { id = id, nick = sampGetPlayerNickname(id), x = px, y = py, z = pz }
				end
			end
		end
		return result
	end

	local function release()
		held, list, chosen = false, false, nil
		board:hide()
		cards:hide()
		hud.showCursor(false)
	end

	local function openSettings()
		release()
		page, window.v = "mechanic", true
	end

	local function frame()
		if not isKeyDown(2) or not isCharInModel(PLAYER_PED, TOWTRUCK) then
			if held then release() end
			return
		end
		if not held then
			held = true
			board:center()
		end
		hud.showCursor(true)
		board:open()
		board:box("WRENCH", L"mechanic")
		if board:row("clients", "USERS", L"clients") then list, chosen = not list, nil end
		if board:row("contract", "FILE", L"contract") then outbox.add("/mcontract") end
		if board:row("calls", "PHONE", L"calls") then outbox.add("/service") end
		if board:row("menu", "COG", L"menu") then return openSettings() end
		board:home(false, L"home")
		if not list and not cfg.mechanic_skin then return end

		local clients = drivers()
		if list then
			board:box("USERS", L"clients")
			for _, client in ipairs(clients) do
				if board:row("client"..client.id, "USER", client.nick.."["..client.id.."]") then chosen = chosen ~= client.id and client.id or nil end
				if chosen == client.id then
					for _, action in ipairs({ { "both", both, "TASKS" }, { "refill", refill, "TINT" }, { "repair", fix, "WRENCH" } }) do
						if board:row(action[1], action[3], "    "..L(action[1])) then action[2](client.id) end
					end
				end
			end
			if #clients == 0 then board:note(L"empty", "INFO") end
		end
		if cfg.mechanic_skin then
			cards:open()
			for _, client in ipairs(clients) do
				if isPointOnScreen(client.x, client.y, client.z, 0) then
					local sx, sy = convert3DCoordsToScreen(client.x, client.y, client.z)
					if cards:box("USER", client.nick, "name"..client.id, sx, sy) then both(client.id) end
					if cards:row("refill"..client.id, "TINT", L"refill") then refill(client.id) end
					if cards:row("repair"..client.id, "WRENCH", L"repair") then fix(client.id) end
				end
			end
		end
	end

	local function draw()
		for _, s in ipairs(script.list()) do
			if s.name == "Mechanic" and not s.dead then
				wrapped(L"original", color.warning)
				imgui.Spacing()
			end
		end
		if cfg.mechanic and who.state == "known" and not isRunning(jobs[1]) then
			wrapped(L"waits", color.warning)
			imgui.Spacing()
		end
		wrapped(L"mechabout")
		imgui.Spacing()
		imgui.Separator()
		imgui.Spacing()
		option("mechanic", L"enabled")
		option("mechanic_skin", L"skin", L"skinabout")
		imgui.Separator()
		imgui.Spacing()
		wrapped(L"how", color.muted)
		for i = 1, 3 do wrapped(i..". "..L("how"..i)) end
		wrapped("4. "..L"movable")
	end

	jobs[#jobs + 1] = { id = "mechanic", match = { "еханик" }, vehicles = { TOWTRUCK }, frame = frame, draw = draw, release = release }
end

---- Скрипты Рубина. Код в modules в начале файла. Окна и меню рисуем мы
do
	-- actions: команды на странице, их можно нажать вместо ввода в чат
	local list = {
		{ id = "elc", title = "ELC-Helper", version = "1", match = { "лектрик" }, hints = 3, actions = { { "elcmap", "/elc map" }, { "elcclick", "/elc clicker" } } },
		{ id = "prod", title = "ProdHUD", version = "23.11.2024", match = { "родукт" }, vehicles = { 455, 459, 552, 414, 456 }, hints = 3 },
		{ id = "corn", title = "corn-hud", version = "28.06.2026", match = { "ерн", "ермер" }, vehicles = { 440 }, byVehicle = true, hints = 3, actions = { { "menu", "/corn" } } },
		{ id = "taxi", title = "TaxiHUD", version = "21.01.03.1", match = { "аксист" }, vehicles = { 420, 438 }, hints = 3, actions = { { "menu", "/taxi" } } },
		{ id = "truck", title = "TruckHUD", version = "27.07.2026", match = { "альнобой" }, vehicles = { 403, 514, 515 }, hints = 3, actions = { { "menu", "/truck menu" }, { "c_hud", "/truck hud" }, { "c_auto", "/truck auto" }, { "c_chat", "/truck chat" }, { "c_para", "/truck para" }, { "c_users", "/truck users" }, { "commandlist", "/truck cmd" } } },
	}
	for _, job in ipairs(list) do
		job.draw = function()
			for _, s in ipairs(script.list()) do
				if s.name == job.title and not s.dead then wrapped(L"double":format(job.title), color.warning) imgui.Spacing() end
			end
			if job.failed then
				wrapped(L(job.failed == "unload" and "unloaded" or "stopped"), color.warning)
				if job.failed ~= "unload" then wrapped(u8(job.failed), color.muted) end
				if imgui.Button(L"restart".."##restart_"..job.id, imgui.ImVec2(200, 32)) then job.failed = nil end
				imgui.Spacing()
			elseif cfg[job.id] and who.state == "known" and not isRunning(job) then
				wrapped(L"waits", color.warning)
				imgui.Spacing()
			end
			wrapped(L(job.id.."_about"))
			imgui.Spacing()
			imgui.Separator()
			imgui.Spacing()
			option(job.id, L"enabled")
			imgui.Separator()
			imgui.Spacing()
			wrapped(L"how", color.muted)
			for i = 1, job.hints do wrapped(i..". "..L(job.id..i)) end
			if job.id ~= "elc" then wrapped((job.hints + 1)..". "..L"movable") end
			if job.run and job.actions then
				imgui.Spacing()
				imgui.Separator()
				imgui.Spacing()
				wrapped(L"commands", color.muted)
				for i, action in ipairs(job.actions) do
					local pos, width = imgui.GetCursorPos(), imgui.GetContentRegionAvailWidth()
					if row("do_"..job.id..i, L(action[1])) then window.v, runner.command = false, action[2] end
					local after = imgui.GetCursorPos()
					textAt(pos.x + width - imgui.CalcTextSize(action[2]).x - 12, pos.y + 7, color.accent, action[2])
					imgui.SetCursorPos(after)
				end
			end
		end
		jobs[#jobs + 1] = job
	end
end

------------------------------------------- Остальные страницы -------------------------------------

local function drawLook()
	wrapped(L"language", color.muted)
	local width = (imgui.GetContentRegionAvailWidth() - 16) / 3
	for i, language in ipairs(languages) do
		if i > 1 then imgui.SameLine() end
		local active = cfg.lang == language.id
		if active then
			imgui.PushStyleColor(imgui.Col.Button, color.accent)
			imgui.PushStyleColor(imgui.Col.ButtonHovered, color.accent)
			imgui.PushStyleColor(imgui.Col.Text, color.onAccent)
		end
		local clicked = imgui.Button(language.name.."##lang_"..language.id, imgui.ImVec2(width, 32))
		if active then imgui.PopStyleColor(3) end
		if clicked then
			cfg.lang = language.id
			settings.changed()
		end
	end
	imgui.Spacing()
	wrapped(L"hud", color.muted)
	option("boards", L"boards")
end

local function drawAbout()
	wrapped(L"aboutscript")
	imgui.Spacing()
	imgui.Separator()
	imgui.Spacing()
	for _, line in ipairs({ { "version", thisScript().version }, { "made", "TWIX EMPIRES" }, { "thanks", L"credit" } }) do
		wrapped(L(line[1]), color.muted)
		wrapped(line[2])
	end
	imgui.Spacing()
	imgui.Separator()
	imgui.Spacing()
	wrapped(L"changes", color.muted)
	for _, release in ipairs(changelog) do
		imgui.Spacing()
		wrapped(release[1], color.running)
		for _, line in ipairs(release[cfg.lang]) do wrapped("- "..line) end
	end
end

local function drawAuto()
	option("auto", L"autoon", L"autoabout")
	wrapped(L"autohow", color.muted)
	imgui.Spacing()
	imgui.Separator()
	imgui.Spacing()
	if not cfg.auto then return end
	local checking = who.askAt or who.waiting
	wrapped(L"yourjob", color.muted)
	wrapped(who.name or L(checking and "checking" or "notread"))
	if who.state == "failed" then
		wrapped(L"failed", color.warning)
	elseif who.name then
		local helper = helperOf()
		wrapped(L"helper", color.muted)
		wrapped(helper and L(helper.id)..": "..L(cfg[helper.id] and "on" or "off") or L"nohelper")
	end
	imgui.Spacing()
	if checking then
		if who.name then wrapped(L"checking", color.muted) end
	elseif imgui.Button(L"checknow".."##check", imgui.ImVec2(200, 32)) then
		who.ask()
	end
end

local TITLE, LIST = 36, 210

function imgui.OnDrawFrame()
	if Panel.anyVisible() then drawPanels() end
	if toast.visible() then drawToast() end
	if dialog.open then drawDialog() end
	if not window.v then return end
	local w, h = getScreenResolution()
	imgui.SetNextWindowSize(imgui.ImVec2(math.min(760, w), math.min(560, h)), imgui.Cond.FirstUseEver)
	imgui.SetNextWindowPos(imgui.ImVec2(w / 2, h / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
	local style, flags = imgui.GetStyle(), imgui.WindowFlags
	style.WindowPadding = imgui.ImVec2(0, 0) -- только у главного окна, чтобы фон доходил до краев
	imgui.Begin("Rubin Jobs###rubinjobs", window, flags.NoTitleBar + flags.NoCollapse + flags.NoScrollbar + flags.NoScrollWithMouse)
		style.WindowPadding = imgui.ImVec2(12, 12)
		local p, width, height = imgui.GetWindowPos(), imgui.GetWindowWidth(), imgui.GetWindowHeight()
		rect(p, 0, 0, width, TITLE, color.title, 8)
		rect(p, 0, 8, width, TITLE - 8, color.title)
		rect(p, 0, TITLE, LIST, height - TITLE - 8, color.rail)
		rect(p, 0, height - 16, LIST, 16, color.rail, 8)
		rect(p, 8, height - 8, LIST - 8, 8, color.rail)
		textAt(14, 8, color.white, "Rubin Jobs "..thisScript().version)
		imgui.SetCursorPos(imgui.ImVec2(width - 46, 0))
		local close = imgui.InvisibleButton("##close", imgui.ImVec2(46, TITLE - 2))
		if imgui.IsItemHovered() then rect(p, width - 46, 0, 46, TITLE, color.danger, 8) end
		textAt(width - 28, 7, color.white, "×")

		imgui.SetCursorPos(imgui.ImVec2(10, TITLE + 12))
		imgui.BeginChild("##pages", imgui.ImVec2(LIST - 20, -12), false)
			wrapped(L"jobs", color.muted)
			for _, job in ipairs(jobs) do
				if row(job.id, L(job.id), page == job.id, isRunning(job) and color.running or color.track) then page = job.id end
			end
			imgui.Spacing()
			wrapped(L"other", color.muted)
			for _, id in ipairs({ "auto", "look", "about" }) do if row(id, L(id), page == id) then page = id end end
		imgui.EndChild()

		imgui.SetCursorPos(imgui.ImVec2(LIST + 20, TITLE + 14))
		imgui.BeginChild("##content", imgui.ImVec2(-16, -12), false)
			local current = page
			header(L(current))
			imgui.Spacing()
			if current == "auto" then drawAuto() elseif current == "look" then drawLook() elseif current == "about" then drawAbout() end
			for _, job in ipairs(jobs) do if job.id == current then job.draw() end end
		imgui.EndChild()
	imgui.End()
	if close then window.v = false end
end

-- Esc закрывает меню
function onWindowMessage(message, key)
	if dialog.open and not sampIsChatInputActive() and dialog.key(message, key) then return consumeWindowMessage(true, false) end
	if window.v and key == 0x1B and (message == 0x100 or message == 0x101)
	and not sampIsDialogActive() and not sampIsChatInputActive() then
		consumeWindowMessage(true, false)
		if message == 0x101 then window.v = false end -- на отпускании, чтобы игра не увидела Esc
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
-- в окне «нажмите любую клавишу» поля ввода нет, там клавиши нужны
if addEventHandler then guardKeys(function() return window.v or dialog.open ~= nil and dialog.open.input end) end

-- После перезапуска с открытым меню игра через миг снова показывает курсор, поэтому первые две секунды убираем его и здесь
local freed = { count = 0 }
function freeCursor(open)
	freed.at = freed.at or os.clock()
	if freed.count == 4 or os.clock() - freed.at < 0.5 then return end
	freed.at, freed.count = os.clock(), freed.count + 1
	if open or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive() or sampIsCursorActive() or sampGetCursorMode() ~= 0 then return end
	showCursor(false, false)
end

-- Скрипт остановили, пока игрок держал кнопку: возвращаем управление мышью
function onScriptTerminate(s)
	if s == thisScript() then
		hud.showCursor(false)
		-- курсор окна прячет поток imgui, а он остановится вместе со скриптом
		if imgui.Process and imgui.ShowCursor then
			imgui.Process = false
			showCursor(false, false)
		end
		for _, job in ipairs(jobs) do if job.run then farewell(job.run) end end
		if settings.changedAt then settings.save() end
	end
end

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	sampRegisterChatCommand(COMMAND, function() window.v = not window.v end)
	refresh()
	chat(L"loaded":format(thisScript().version, COMMAND))
	while true do
		wait(0)
		-- пока ползунок двигают, файл не трогаем
		if settings.changedAt and os.clock() - settings.changedAt > 0.5 then
			settings.save()
		end
		freeCursor(window.v or dialog.open ~= nil)
		holdChat(window.v or dialog.open ~= nil)
		who.step()
		outbox.step()
		local busy = window.v or dialog.open ~= nil or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive()
		for _, job in ipairs(jobs) do
			if job.frame then
				if isRunning(job) and not busy then job.frame() elseif hud.cursor then job.release() end
			end
		end
		runner.step()
		imgui.Process, imgui.ShowCursor = window.v or dialog.open ~= nil or toast.visible() or Panel.anyVisible(), window.v or dialog.open ~= nil
	end
end
