require "lib.moonloader"

script_name("Script List")
script_version("1.6")
script_description("Список скриптов: для чего нужен каждый и какие у него команды. Меню: /open")

local COMMAND = "open" -- команда, которая открывает меню

-- Файл в кодировке UTF-8. Чату и логу нужна CP1251, поэтому текст для них проходит через u8:decode
local encoding = require "encoding"
encoding.default = "CP1251"
local u8 = encoding.UTF8

local function log(text) print(u8:decode(text)) end
local function chat(text) sampAddChatMessage(u8:decode("[Script List] {FFFFFF}"..text), 0x6AB1FF) end

------------------------------------------- Установка библиотек --------------------------------------------
-- Недостающие библиотеки скачиваются сами, затем скрипт перезапускается. Имеющиеся файлы не трогаем.
-- Ссылки ведут на конкретный коммит, sha - git-хеш файла: измененный или битый файл не установится.
do
	local dir = getWorkingDirectory()
	local essentials = "https://raw.githubusercontent.com/ins1x/samp-essentials/3e30e3b3397846a84a534c8b7d692352243167f1/moonloader/lib/"
	-- Копии всех библиотек лежат в папке libs нашего репозитория, url - запасной источник
	local mirror = "https://raw.githubusercontent.com/Sumasad/ScriptList/main/libs/"
	local libs = {
		{ path = "lib\\imgui.lua", url = essentials.."imgui.lua", sha = "578d5d383c85206641f6c12b6c04131fed57d3df" },
		{ path = "lib\\MoonImGui.dll", url = essentials.."MoonImGui.dll", sha = "340f8c208b70b8a4e42bed002359e3f68849ea12" },
	}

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

		local function say(text)
			log(text)
			if isSampLoaded() and isSampfuncsLoaded() and isSampAvailable() then
				chat(text)
			end
		end

		-- Возвращает текст ошибки или nil, если файл установлен
		local function install(lib, url)
			local path = dir.."\\"..lib.path
			local temp = path..".sl.tmp"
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
			for _, name in ipairs({ "lib", "resource", "resource\\fonts" }) do
				if not doesDirectoryExist(dir.."\\"..name) then createDirectory(dir.."\\"..name) end
			end
			local failed = {}
			for _, lib in ipairs(missing) do
				local problem
				for try = 1, 4 do
					-- нечетные попытки - наш репозиторий, четные - запасной источник
					problem = install(lib, try % 2 == 1 and mirror..lib.path:match("[^\\]+$") or lib.url)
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

local imgui, inicfg = require "imgui", require "inicfg"

--------------------------------------------- Переводы ---------------------------------------------

local languages = {
	{ id = "ru", name = "Русский" },
	{ id = "uk", name = "Українська" },
	{ id = "en", name = "English" },
}

local texts = {
	ru = {
		title = "Список скриптов", language = "Язык:", categories = "Категории", scripts = "Скрипты",
		job = "Работы", org = "Организация", other = "Другое",
		purpose = "Для чего нужен", commands = "Команды и клавиши", version = "Версия", author = "Автор", file = "Файл",
		running = "Работает", stopped = "Не запущен", missing = "Не установлен",
		choose = "Выберите скрипт из списка.", empty = "Здесь пока нет скриптов.",
		unknown = "Автор не добавил описание этого скрипта.",
		loaded = "Загружен. Меню: {6AB1FF}/%s",
		download = "Скачать", downloading = "Скачивается...", retry = "Повторить", installed = "%s установлен.",
		remove = "Удалить", confirm = "Удалить этот скрипт?", yes = "Да, удалить", cancel = "Отмена",
		removed = "%s удален. Копия лежит в moonloader\\removed.", locked = "Не удалось удалить файл.",
		checking = "Проверяю, можно ли скачать...", unavailable = "Этот скрипт пока нельзя скачать отсюда.",
		offline = "Не удалось получить список с GitHub.",
		suggest = "Предложить скрипт", back = "Назад к списку", myfiles = "Ваши скрипты",
		nofiles = "Нет скриптов, которых еще нет в списке.", pickfile = "Выберите слева скрипт, который хотите предложить.",
		describe = "Для чего он нужен и какие у него команды:", needabout = "Напишите описание, чтобы продолжить.",
		next = "Продолжить", send = "Отправить", sending = "Отправляется...", sent = "Скрипт отправлен. Спасибо!",
		review = "Мы посмотрим его и, если все хорошо, добавим в список.",
		willsend = "Администратору Script List будут отправлены:", willabout = "ваше описание", willnick = "ваш ник",
		nosecrets = "Проверьте, что в файле нет ваших паролей и что вы можете им делиться.",
		closed = "Прием скриптов пока не работает.", pause = "Следующий скрипт можно отправить через минуту.",
		unreadable = "Не удалось прочитать файл.", big = "Файл слишком большой, можно до 512 КБ.",
		compiled = "Скомпилированные скрипты не принимаются.", limit = "На сегодня лимит заявок исчерпан.",
		unsent = "Не удалось отправить. Попробуйте позже.",
		network = "Файл не скачался. Проверьте интернет.", broken = "Скачанный файл поврежден.", denied = "Не удалось записать файл в папку moonloader.",
	},
	uk = {
		title = "Список скриптів", language = "Мова:", categories = "Категорії", scripts = "Скрипти",
		job = "Роботи", org = "Організація", other = "Інше",
		purpose = "Для чого потрібен", commands = "Команди та клавіші", version = "Версія", author = "Автор", file = "Файл",
		running = "Працює", stopped = "Не запущено", missing = "Не встановлено",
		choose = "Виберіть скрипт зі списку.", empty = "Тут поки немає скриптів.",
		unknown = "Автор не додав опису цього скрипта.",
		loaded = "Завантажено. Меню: {6AB1FF}/%s",
		download = "Завантажити", downloading = "Завантажується...", retry = "Повторити", installed = "%s встановлено.",
		remove = "Видалити", confirm = "Видалити цей скрипт?", yes = "Так, видалити", cancel = "Скасувати",
		removed = "%s видалено. Копія лежить у moonloader\\removed.", locked = "Не вдалося видалити файл.",
		checking = "Перевіряю, чи можна завантажити...", unavailable = "Цей скрипт поки не можна завантажити звідси.",
		offline = "Не вдалося отримати список із GitHub.",
		suggest = "Запропонувати скрипт", back = "Назад до списку", myfiles = "Ваші скрипти",
		nofiles = "Немає скриптів, яких ще немає у списку.", pickfile = "Виберіть ліворуч скрипт, який хочете запропонувати.",
		describe = "Для чого він потрібен і які має команди:", needabout = "Напишіть опис, щоб продовжити.",
		next = "Продовжити", send = "Надіслати", sending = "Надсилається...", sent = "Скрипт надіслано. Дякуємо!",
		review = "Ми переглянемо його і, якщо все добре, додамо до списку.",
		willsend = "Адміністратору Script List буде надіслано:", willabout = "ваш опис", willnick = "ваш нік",
		nosecrets = "Перевірте, що у файлі немає ваших паролів і що ви можете ним ділитися.",
		closed = "Приймання скриптів поки не працює.", pause = "Наступний скрипт можна надіслати через хвилину.",
		unreadable = "Не вдалося прочитати файл.", big = "Файл завеликий, можна до 512 КБ.",
		compiled = "Скомпільовані скрипти не приймаються.", limit = "На сьогодні ліміт заявок вичерпано.",
		unsent = "Не вдалося надіслати. Спробуйте пізніше.",
		network = "Файл не завантажився. Перевірте інтернет.", broken = "Завантажений файл пошкоджено.", denied = "Не вдалося записати файл у папку moonloader.",
	},
	en = {
		title = "Script list", language = "Language:", categories = "Categories", scripts = "Scripts",
		job = "Jobs", org = "Organization", other = "Other",
		purpose = "What it is for", commands = "Commands and keys", version = "Version", author = "Author", file = "File",
		running = "Running", stopped = "Not running", missing = "Not installed",
		choose = "Choose a script from the list.", empty = "No scripts here yet.",
		unknown = "The author did not add a description for this script.",
		loaded = "Loaded. Menu: {6AB1FF}/%s",
		download = "Download", downloading = "Downloading...", retry = "Try again", installed = "%s is installed.",
		remove = "Delete", confirm = "Delete this script?", yes = "Yes, delete", cancel = "Cancel",
		removed = "%s is deleted. A copy is in moonloader\\removed.", locked = "Could not delete the file.",
		checking = "Checking if it can be downloaded...", unavailable = "This script cannot be downloaded here yet.",
		offline = "Could not get the list from GitHub.",
		suggest = "Suggest a script", back = "Back to the list", myfiles = "Your scripts",
		nofiles = "You have no scripts that are not in the list yet.", pickfile = "Choose the script you want to suggest on the left.",
		describe = "What it is for and what commands it has:", needabout = "Write a description to continue.",
		next = "Continue", send = "Send", sending = "Sending...", sent = "The script is sent. Thank you!",
		review = "We will look at it and add it to the list if everything is fine.",
		willsend = "This will be sent to the Script List admin:", willabout = "your description", willnick = "your nickname",
		nosecrets = "Check that the file has none of your passwords and that you may share it.",
		closed = "Scripts are not accepted yet.", pause = "You can send the next script in a minute.",
		unreadable = "Could not read the file.", big = "The file is too big, the limit is 512 KB.",
		compiled = "Compiled scripts are not accepted.", limit = "The limit of submissions for today is reached.",
		unsent = "Could not send. Try again later.",
		network = "The file was not downloaded. Check your internet connection.", broken = "The downloaded file is damaged.", denied = "Could not write the file to the moonloader folder.",
	},
}

---------------------------------------------- Скрипты ---------------------------------------------
-- Чтобы добавить скрипт, скопируйте блок и заполните его.
--   name - имя из script_name(...) этого скрипта, file - имя файла, category - "job", "org" или "other".
--   url - откуда скачать, если скрипт лежит у автора, а не в нашем репозитории; author - автор;
--   note - предупреждение, которое видно в меню.
-- Запущенные скрипты, которых здесь нет, сами появятся в категории «Другое».

local catalog = {
	{
		name = "KitchenHelper", file = "kitchen-helper.lua", category = "job",
		about = {
			ru = "Помогает готовить на кухне: сам повторяет выбранное блюдо и пропускает лишние окна. Может сам нажимать Alt и Enter с заданной паузой и считает, сколько блюд приготовлено.",
			uk = "Допомагає готувати на кухні: сам повторює вибрану страву й пропускає зайві вікна. Може сам натискати Alt та Enter із заданою паузою і рахує, скільки страв приготовано.",
			en = "Helps with cooking in the kitchen: repeats the chosen dish and skips extra windows. Can press Alt and Enter for you with a set delay, and counts the dishes you have cooked.",
		},
		commands = {
			{ "/cook", ru = "настройки и статистика", uk = "налаштування та статистика", en = "settings and statistics" },
		},
	},
	{
		name = "TruckHUD", file = "TruckHUD.lua", category = "job", author = "Serhiy_Rubin (Rubin Mods)",
		url = "https://raw.githubusercontent.com/Serhiy-Rubin/truckhud-client/master/TruckHUD.lua",
		about = {
			ru = "Для дальнобойщиков: показывает на экране цены на складах и в портах, считает прибыль, скилл и ранг. Есть автозагрузка и разгрузка, доклады в рацию и режим напарников.",
			uk = "Для далекобійників: показує на екрані ціни на складах і в портах, рахує прибуток, скіл і ранг. Є автозавантаження та розвантаження, доповіді в рацію і режим напарників.",
			en = "For truckers: shows warehouse and port prices on screen, counts profit, skill and rank. Has auto load and unload, radio reports and a partner mode.",
		},
		note = {
			ru = "Транспондер отправляет ваш ник и координаты на сервер автора. Скрипт сам обновляется, управление: /rubin-mods.",
			uk = "Транспондер надсилає ваш нік і координати на сервер автора. Скрипт сам оновлюється, керування: /rubin-mods.",
			en = "The transponder sends your nickname and coordinates to the author's server. The script updates itself, to manage that use /rubin-mods.",
		},
		commands = {
			{ "/truck menu", ru = "меню настроек", uk = "меню налаштувань", en = "settings menu" },
			{ "/truck hud", ru = "включить или выключить", uk = "увімкнути або вимкнути", en = "turn on or off" },
			{ "/truck auto", ru = "автозагрузка и разгрузка", uk = "автозавантаження та розвантаження", en = "auto load and unload" },
			{ "/truck chat", ru = "доклады в рацию", uk = "доповіді в рацію", en = "radio reports" },
			{ "/truck para", ru = "режим напарников", uk = "режим напарників", en = "partner mode" },
		},
	},
	{
		name = "TaxiHUD", file = "TaxiHUD.lua", category = "job", author = "Serhiy_Rubin (Rubin Mods)",
		url = "https://raw.githubusercontent.com/Serhiy-Rubin/TaxiHUD/master/TaxiHUD.lua",
		about = {
			ru = "Для таксистов: показывает на экране скилл, ранг, зарплату и чаевые, есть быстрые фразы для пассажиров. Меню на экране: правая кнопка мыши, вне такси вместе с X.",
			uk = "Для таксистів: показує на екрані скіл, ранг, зарплату й чайові, є швидкі фрази для пасажирів. Меню на екрані: права кнопка миші, поза таксі разом з X.",
			en = "For taxi drivers: shows skill, rank, salary and tips on screen and has quick phrases for passengers. On-screen menu: right mouse button, together with X when not in a taxi.",
		},
		note = {
			ru = "Последнее обновление было в 2021 году, часть функций может не работать.",
			uk = "Останнє оновлення було у 2021 році, частина функцій може не працювати.",
			en = "Last updated in 2021, some features may not work.",
		},
		commands = {
			{ "/taxi", ru = "включить или выключить", uk = "увімкнути або вимкнути", en = "turn on or off" },
			{ "/taxi up", ru = "список изменений", uk = "список змін", en = "list of changes" },
		},
	},
	{
		name = "MedicalHelper", file = "MedicalHelper.lua", category = "org",
		url = "https://raw.githubusercontent.com/Sumasad/medicalhelper/main/MedicalHelper.lua",
		about = {
			ru = "Помощник для сотрудников Министерства здравоохранения: лечение и мед. карты с отыгровками, биндер с горячими клавишами, статистика, блокнот и стили оформления.",
			uk = "Помічник для працівників Міністерства охорони здоров'я: лікування та мед. картки з відіграшами, біндер із гарячими клавішами, статистика, блокнот і стилі оформлення.",
			en = "Assistant for Ministry of Health staff: healing and medical cards with roleplay lines, a binder with hotkeys, statistics, a notebook and colour themes.",
		},
		commands = {
			{ "/mh", ru = "главное меню", uk = "головне меню", en = "main menu" },
			{ "/clmenu", ru = "меню быстрых действий", uk = "меню швидких дій", en = "quick actions menu" },
			{ "/vehs", ru = "поиск транспорта по названию или ID", uk = "пошук транспорту за назвою або ID", en = "find a vehicle by name or ID" },
		},
	},
	{
		name = "AutoEat", file = "AutoEat.lua", category = "other",
		about = {
			ru = "Следит за сытостью и сам ест выбранную еду, когда сытость падает до заданного уровня.",
			uk = "Стежить за ситістю і сам їсть вибрану їжу, коли ситість падає до заданого рівня.",
			en = "Watches your satiety and eats the chosen food when it drops to the level you set.",
		},
		commands = {
			{ "/aeat", ru = "меню", uk = "меню", en = "menu" },
			{ "/ago", ru = "поесть сейчас", uk = "поїсти зараз", en = "eat now" },
			{ "/areset", ru = "выбрать еду заново", uk = "вибрати їжу заново", en = "choose the food again" },
		},
	},
	{
		name = "CorrectionWords", file = "correct.lua", category = "other",
		about = {
			ru = "Исправляет ошибки в словах, которые вы пишете в чат. Может сам ставить точку и заглавную букву.",
			uk = "Виправляє помилки в словах, які ви пишете в чат. Може сам ставити крапку та велику літеру.",
			en = "Fixes spelling mistakes in what you type in chat. Can add the full stop and the capital letter for you.",
		},
		commands = {
			{ "/setl", ru = "меню настроек", uk = "меню налаштувань", en = "settings menu" },
			{ "/sh", ru = "проверить слово или предложение", uk = "перевірити слово або речення", en = "check a word or sentence" },
			{ "/ct", ru = "подсказки при входе вкл/выкл", uk = "підказки при вході увімк/вимк", en = "login hints on/off" },
			{ "/cmd", ru = "все команды скрипта", uk = "усі команди скрипта", en = "all commands of the script" },
		},
	},
}

-- Технические скрипты: в меню их не показываем
local hidden = { ["ML-AutoReboot"] = true, ["ML-ReloadAll"] = true, ["SF Integration"] = true }

local categories = { "job", "org", "other" }

---------------------------------------------- Данные ----------------------------------------------

local INI = "ScriptList.ini"
local cfg = inicfg.load({ main = { lang = "ru" } }, INI)
if not texts[cfg.main.lang] then cfg.main.lang = "ru" end

local window = imgui.ImBool(false)
local category, selected = "job", nil
local items, scannedAt = {}, nil -- то, что показано в меню

local function L(key) return texts[cfg.main.lang][key] end

local function configFolder()
	local folder = getWorkingDirectory().."\\config"
	if not doesDirectoryExist(folder) then createDirectory(folder) end
	return folder
end

local function setLanguage(id)
	cfg.main.lang = id
	configFolder()
	inicfg.save(cfg, INI)
end

-- Чужие описания бывают и в CP1251, и в UTF-8
local function toUtf8(text)
	local rest = text:gsub("[\194-\244][\128-\191]+", "")
	return rest:find("[\128-\255]") and u8(text) or text
end

-- Собирает список: каталог плюс запущенные скрипты, которых в нем нет
local function scan()
	scannedAt = os.clock()
	local running = {}
	for _, s in ipairs(script.list()) do
		if not s.dead and s.id ~= thisScript().id and not hidden[s.name] then running[s.name] = s end
	end
	items = {}
	for _, entry in ipairs(catalog) do
		local s = running[entry.name]
		running[entry.name] = nil
		local status = s and "running" or doesFileExist(getWorkingDirectory().."\\"..entry.file) and "stopped" or "missing"
		items[#items + 1] = {
			entry = entry, note = entry.note, author = entry.author, name = entry.name, category = entry.category, about = entry.about, commands = entry.commands,
			script = s, path = s and s.path or getWorkingDirectory().."\\"..entry.file,
			file = s and toUtf8(s.filename) or entry.file, version = s and toUtf8(tostring(s.version or "")) or "", status = status,
		}
	end
	local found = {}
	for name, s in pairs(running) do
		local about = toUtf8(s.description or "")
		found[#found + 1] = {
			name = toUtf8(name), category = "other", commands = {}, status = "running", script = s, path = s.path,
			about = about ~= "" and { ru = about, uk = about, en = about } or nil,
			file = toUtf8(s.filename), version = toUtf8(tostring(s.version or "")),
		}
	end
	table.sort(found, function(a, b) return a.name < b.name end)
	for _, item in ipairs(found) do items[#items + 1] = item end
end

--------------------------------------------- Загрузка ---------------------------------------------
-- Что можно скачать, написано в scriptlist.json в репозитории. Новый скрипт добавляется туда,
-- и он появляется в меню у всех без обновления Script List.

local SOURCE = "https://raw.githubusercontent.com/Sumasad/ScriptList/main/"
local listState = nil -- nil, "loading", "ready", "offline"
local jobs = {}       -- по имени скрипта: "downloading", "removing" или ключ текста ошибки
local tempCount = 0

-- Возвращает содержимое файла или nil. Вызывать только внутри lua_thread
local function fetch(url, timeout)
	tempCount = tempCount + 1
	local temp = configFolder().."\\scriptlist"..tempCount..".tmp"
	os.remove(temp)
	local finished = false
	-- параметр в конце, чтобы не получить старую копию из кэша
	downloadUrlToFile(url.."?t="..os.time(), temp, function(id, status)
		if status == 58 then finished = true end -- STATUSEX_ENDDOWNLOAD
	end)
	local deadline = os.clock() + timeout
	while not finished and os.clock() < deadline do wait(50) end
	local f = finished and io.open(temp, "rb")
	if not f then return nil end
	local data = f:read("*a")
	f:close()
	os.remove(temp)
	return data
end

---------------------------------------- Предложить скрипт ----------------------------------------
-- Файл уходит на наш сервер, а он публикует заявку в закрытом канале Discord. Адрес сервера берется
-- из поля "submit" в scriptlist.json. Адреса вебхука здесь нет и быть не должно: этот код видят все.

local ffi = require "ffi"
ffi.cdef [[
	typedef struct { unsigned short type, r1, r2, r3; union { void* text; long number; short flag; double pad; }; } SL_Variant;
	typedef struct SL_Http SL_Http;
	typedef struct {
		void* QueryInterface; void* AddRef;
		unsigned long (__stdcall *Release)(SL_Http*);
		void* dispatch[4];
		void* SetProxy; void* SetCredentials;
		long (__stdcall *Open)(SL_Http*, void* method, void* url, SL_Variant async);
		long (__stdcall *SetRequestHeader)(SL_Http*, void* name, void* value);
		void* GetResponseHeader; void* GetAllResponseHeaders;
		long (__stdcall *Send)(SL_Http*, SL_Variant body);
		long (__stdcall *GetStatus)(SL_Http*, long* status);
		void* StatusText; void* ResponseText; void* ResponseBody; void* ResponseStream; void* GetOption; void* PutOption;
		long (__stdcall *WaitForResponse)(SL_Http*, SL_Variant timeout, short* done);
		long (__stdcall *Abort)(SL_Http*);
	} SL_HttpTable;
	struct SL_Http { SL_HttpTable* call; };
	long __stdcall CoInitializeEx(void* reserved, unsigned long mode);
	long __stdcall CoCreateInstance(const void* class, void* outer, unsigned long context, const void* interface, void** result);
	void* __stdcall SysAllocStringLen(const wchar_t* text, unsigned int length);
	void __stdcall SysFreeString(void* text);
]]
local ole32, oleaut32 = ffi.load "ole32", ffi.load "oleaut32"

-- Отправляет ASCII-текст POST-запросом. Возвращает код ответа или nil. Игру не останавливает,
-- но вызывать можно только внутри lua_thread
local function post(url, body)
	ole32.CoInitializeEx(nil, 2)
	local class = ffi.new("unsigned char[16]", 0xF4, 0xC2, 0x87, 0x20, 0xEF, 0x2C, 0x53, 0x49, 0xA8, 0xAB, 0x66, 0x77, 0x9B, 0x67, 0x04, 0x95)
	local interface = ffi.new("unsigned char[16]", 0xEC, 0xE2, 0x6F, 0x01, 0xC8, 0xB2, 0xF8, 0x45, 0xB2, 0x3B, 0x39, 0xE5, 0x3A, 0x75, 0x39, 0x6B)
	local result = ffi.new("void*[1]")
	if ole32.CoCreateInstance(class, nil, 1, interface, result) ~= 0 then return nil end -- WinHttpRequest 5.1
	local http = ffi.cast("SL_Http*", result[0])

	local texts = {}
	local function text(s)
		local wide = ffi.new("wchar_t[?]", #s + 1)
		for i = 1, #s do wide[i - 1] = s:byte(i) end
		texts[#texts + 1] = oleaut32.SysAllocStringLen(wide, #s)
		return texts[#texts]
	end
	local function variant(kind, field, value)
		local v = ffi.new("SL_Variant")
		v.type = kind
		v[field] = value
		return v
	end

	local code
	if http.call.Open(http, text"POST", text(url), variant(11, "flag", -1)) >= 0
	and http.call.SetRequestHeader(http, text"Content-Type", text"application/json") >= 0
	and http.call.Send(http, variant(8, "text", text(body))) >= 0 then
		local done, status = ffi.new("short[1]"), ffi.new("long[1]")
		local deadline = os.clock() + 60
		while done[0] == 0 and os.clock() < deadline do
			wait(50)
			if http.call.WaitForResponse(http, variant(3, "number", 0), done) < 0 then break end
		end
		if done[0] ~= 0 and http.call.GetStatus(http, status) >= 0 then
			code = tonumber(status[0])
		else
			http.call.Abort(http)
		end
	end
	http.call.Release(http)
	for _, s in ipairs(texts) do oleaut32.SysFreeString(s) end
	return code
end

local MAX_FILE = 512 * 1024
local submitUrl = nil
local page = "list" -- "list" или "submit"
local form = {
	files = {}, file = nil, category = "other", about = imgui.ImBuffer(1000),
	state = nil, -- nil, "confirm", "sending", "sent" или ключ текста ошибки
	sentAt = nil,
}

local function setSubmitUrl(url)
	submitUrl = type(url) == "string" and url:find("^https://[%w%-%.]+%.workers%.dev/?$") and url or nil
end

local function base64(data)
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local out = {}
	for i = 1, #data, 3 do
		local a, b, c = data:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		local function digit(power) local d = math.floor(n / power) % 64 return alphabet:sub(d + 1, d + 1) end
		out[#out + 1] = digit(262144)..digit(4096)..(b and digit(64) or "=")..(c and digit(1) or "=")
	end
	return table.concat(out)
end

-- Скрипты из папки moonloader, которых еще нет в списке для скачивания
local function openSubmit()
	page = "submit"
	if form.state ~= "sending" then form.state = nil end
	local skip = { ["ScriptList.lua"] = true, ["AutoReboot.lua"] = true, ["reload_all.lua"] = true, ["SF Integration.lua"] = true }
	for _, entry in ipairs(catalog) do
		if entry.url or entry.path then skip[entry.file] = true end
	end
	form.files = {}
	local handle, name = findFirstFile(getWorkingDirectory().."\\*.lua")
	while name do
		if not skip[name] and name:find("^[%w_%- ]+%.lua$") and #name <= 64 then form.files[#form.files + 1] = name end
		name = findNextFile(handle)
	end
	if handle then findClose(handle) end
	table.sort(form.files)
	local found = false
	for _, v in ipairs(form.files) do found = found or v == form.file end
	if not found then form.file = nil end
end

-- Возвращает ключ текста: "sent" или ошибку
local function submit()
	local f = io.open(getWorkingDirectory().."\\"..form.file, "rb")
	if not f then return "unreadable" end
	local data = f:read("*a")
	f:close()
	if #data > MAX_FILE then return "big" end
	if #data < 20 or data:find("%z") or data:byte(1) == 27 then return "compiled" end
	local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
	-- все поля в base64, поэтому в запросе только ASCII и экранировать нечего
	local body = ('{"file":"%s","category":"%s","about":"%s","nick":"%s","data":"%s"}'):format(
		form.file, form.category, base64(form.about.v), base64(sampGetPlayerNickname(id) or ""), base64(data))
	local code = post(submitUrl, body)
	if code == 200 then return "sent" end
	return ({ [413] = "big", [415] = "compiled", [429] = "limit" })[code] or "unsent"
end

local function startSubmit()
	form.state = "sending"
	lua_thread.create(function()
		local ok, result = pcall(submit)
		if not ok then log("Ошибка отправки: "..tostring(result)) end
		form.state = ok and result or "unsent"
		if form.state == "sent" then
			form.sentAt, form.about.v = os.clock(), ""
			chat(L"sent")
		end
	end)
end

-- Оставляет только строки: в списке может быть ошибка
local function strings(source, result)
	for _, language in ipairs(languages) do
		if type(source[language.id]) == "string" then result[language.id] = source[language.id] end
	end
	return result
end

local function addRemote(r)
	if type(r) ~= "table" or type(r.name) ~= "string" or type(r.file) ~= "string" then return end
	local path = type(r.path) == "string" and r.path or "scripts/"..r.file
	-- только .lua прямо в папку moonloader, никаких чужих путей
	if not r.file:find("^[%w_%-]+%.lua$") or not path:find("^[%w_%-%./]+$") or path:find("..", 1, true) then return end
	local entry
	for _, v in ipairs(catalog) do if v.name == r.name then entry = v end end
	if not entry then
		entry = { name = r.name, file = r.file, category = texts.ru[r.category] and r.category or "other", commands = {} }
		if entry.category ~= "job" and entry.category ~= "org" then entry.category = "other" end
		catalog[#catalog + 1] = entry
	end
	entry.path = path
	if type(r.about) == "table" then entry.about = strings(r.about, {}) end
	if type(r.commands) == "table" then
		entry.commands = {}
		for _, command in ipairs(r.commands) do
			if type(command) == "table" and type(command.key) == "string" then
				entry.commands[#entry.commands + 1] = strings(command, { command.key })
			end
		end
	end
end

local function loadList()
	if listState == "loading" or listState == "ready" then return end
	listState = "loading"
	lua_thread.create(function()
		local text = fetch(SOURCE.."scriptlist.json", 20)
		-- вместо списка может прийти пустой ответ или страница ошибки
		local ok, data = false, nil
		if text and text:find("^%s*{") then ok, data = pcall(decodeJson, text) end
		if not ok or type(data) ~= "table" or type(data.scripts) ~= "table" then
			listState = "offline"
			return
		end
		for _, r in ipairs(data.scripts) do addRemote(r) end
		setSubmitUrl(data.submit)
		listState = "ready"
		scan()
	end)
end

-- Возвращает ключ текста ошибки или nil, если все получилось
local function install(entry)
	local path = getWorkingDirectory().."\\"..entry.file
	if doesFileExist(path) then return end -- имеющийся файл не перезаписываем
	local data = fetch(entry.url or SOURCE..entry.path, 60)
	if not data or #data == 0 then return "network" end
	-- вместо скрипта могла прийти страница ошибки или обрывок
	if not loadstring(data) or not data:find(entry.name, 1, true) then return "broken" end
	local f = io.open(path, "wb")
	if not f then return "denied" end
	local written = f:write(data)
	f:close()
	if not written then
		os.remove(path)
		return "denied"
	end
	script.load(path)
	chat(L"installed":format(entry.name))
end

-- Останавливает скрипт и переносит файл в moonloader\removed, чтобы его можно было вернуть
local function startRemoval(item)
	if jobs[item.name] == "removing" then return end
	jobs[item.name] = "removing"
	lua_thread.create(function()
		if item.script and not item.script.dead then
			item.script:unload()
			wait(300)
		end
		local folder = getWorkingDirectory().."\\removed"
		if not doesDirectoryExist(folder) then createDirectory(folder) end
		local target = folder.."\\"..item.path:match("[^\\/]+$")
		os.remove(target) -- прошлая копия этого же скрипта
		if os.rename(item.path, target) then
			jobs[item.name] = nil
			chat(L"removed":format(item.name))
		else
			jobs[item.name] = "locked"
			if doesFileExist(item.path) then script.load(item.path) end
		end
		scan()
	end)
end

local function startDownload(entry)
	if jobs[entry.name] == "downloading" then return end
	jobs[entry.name] = "downloading"
	lua_thread.create(function()
		jobs[entry.name] = install(entry)
		scan()
	end)
end

----------------------------------------------- Меню -----------------------------------------------

local color = {
	accent = imgui.ImVec4(0.42, 0.69, 1.00, 1.00),
	muted = imgui.ImVec4(0.58, 0.62, 0.70, 1.00),
	running = imgui.ImVec4(0.40, 0.85, 0.50, 1.00),
	stopped = imgui.ImVec4(0.95, 0.75, 0.30, 1.00),
	missing = imgui.ImVec4(0.58, 0.62, 0.70, 1.00),
	danger = imgui.ImVec4(0.62, 0.22, 0.24, 1.00),
}

local function applyStyle()
	local style = imgui.GetStyle()
	local colors, clr, vec = style.Colors, imgui.Col, imgui.ImVec4
	style.WindowRounding = 8
	style.ChildWindowRounding = 6
	style.FrameRounding = 5
	style.WindowPadding = imgui.ImVec2(12, 12)
	style.ItemSpacing = imgui.ImVec2(8, 7)
	style.WindowTitleAlign = imgui.ImVec2(0.5, 0.5)
	colors[clr.Text] = vec(0.92, 0.94, 0.97, 1.00)
	colors[clr.WindowBg] = vec(0.09, 0.10, 0.13, 0.97)
	colors[clr.ChildWindowBg] = vec(0.13, 0.14, 0.18, 1.00)
	colors[clr.Border] = vec(0.22, 0.25, 0.32, 1.00)
	colors[clr.TitleBg] = vec(0.13, 0.14, 0.18, 1.00)
	colors[clr.TitleBgActive] = vec(0.15, 0.22, 0.34, 1.00)
	colors[clr.Button] = vec(0.18, 0.20, 0.26, 1.00)
	colors[clr.ButtonHovered] = vec(0.24, 0.36, 0.55, 1.00)
	colors[clr.ButtonActive] = vec(0.20, 0.42, 0.72, 1.00)
	colors[clr.Header] = vec(0.20, 0.36, 0.60, 1.00)
	colors[clr.HeaderHovered] = vec(0.22, 0.30, 0.44, 1.00)
	colors[clr.HeaderActive] = vec(0.20, 0.42, 0.72, 1.00)
	colors[clr.Separator] = vec(0.22, 0.25, 0.32, 1.00)
end

local fontReady = false
function imgui.BeforeDrawFrame()
	if fontReady then return end
	fontReady = true
	local fonts = imgui.GetIO().Fonts
	fonts:Clear()
	fonts:AddFontFromFileTTF(getFolderPath(0x14).."\\Arial.ttf", 15, nil, fonts:GetGlyphRangesCyrillic())
	imgui.RebuildFonts()
end

-- Text() понимает знаки % как формат, поэтому произвольный текст выводим через TextUnformatted
local function wrapped(text)
	imgui.PushTextWrapPos(0)
	imgui.TextUnformatted(text)
	imgui.PopTextWrapPos()
end

local function colored(tint, text)
	imgui.PushStyleColor(imgui.Col.Text, tint)
	imgui.TextUnformatted(text)
	imgui.PopStyleColor()
end

local function drawLanguages()
	imgui.AlignTextToFramePadding()
	colored(color.muted, L"language")
	for _, language in ipairs(languages) do
		imgui.SameLine()
		local active = cfg.main.lang == language.id
		if active then imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.20, 0.42, 0.72, 1.00)) end
		if imgui.Button(language.name.."##lang", imgui.ImVec2(100, 24)) then setLanguage(language.id) end
		if active then imgui.PopStyleColor() end
	end
end

local function drawCategories()
	colored(color.muted, L"categories")
	imgui.Separator()
	for _, id in ipairs(categories) do
		local count = 0
		for _, item in ipairs(items) do if item.category == id then count = count + 1 end end
		if imgui.Selectable(("%s (%d)##%s"):format(L(id), count, id), category == id) then
			category, selected = id, nil
		end
	end
end

local confirming = nil -- имя скрипта, для которого показан вопрос об удалении

local function drawScripts()
	colored(color.muted, L"scripts")
	imgui.Separator()
	local empty = true
	for i, item in ipairs(items) do
		if item.category == category then
			empty = false
			imgui.PushStyleColor(imgui.Col.Text, item.status == "missing" and color.missing or imgui.GetStyle().Colors[imgui.Col.Text])
			if imgui.Selectable(item.name.."##script"..i, selected == item.name) then selected, confirming = item.name, nil end
			imgui.PopStyleColor()
		end
	end
	if empty then wrapped(L"empty") end
end

-- Перевода на нужный язык может не быть, тогда показываем любой имеющийся
local function translated(source)
	return source and (source[cfg.main.lang] or source.ru or source.uk or source.en)
end

local function drawDownload(entry)
	local job = jobs[entry.name]
	imgui.Spacing()
	if job == "downloading" then
		colored(color.accent, L"downloading")
	elseif entry.url or entry.path then
		if job then colored(color.stopped, L(job)) end
		if imgui.Button(L(job and "retry" or "download").."##download", imgui.ImVec2(160, 28)) then startDownload(entry) end
	elseif listState == "offline" then
		colored(color.stopped, L"offline")
		if imgui.Button(L"retry".."##list", imgui.ImVec2(160, 28)) then loadList() end
	else
		colored(color.muted, L(listState == "ready" and "unavailable" or "checking"))
	end
end

local function drawRemove(item)
	local job = jobs[item.name]
	imgui.Spacing()
	if job == "removing" then return colored(color.muted, "...") end
	if job then colored(color.stopped, L(job)) end
	if confirming == item.name then
		colored(color.stopped, L"confirm")
		imgui.PushStyleColor(imgui.Col.Button, color.danger)
		local yes = imgui.Button(L"yes".."##remove", imgui.ImVec2(130, 28))
		imgui.PopStyleColor()
		imgui.SameLine()
		local cancel = imgui.Button(L"cancel".."##remove", imgui.ImVec2(130, 28))
		if yes or cancel then confirming = nil end
		if yes then startRemoval(item) end
	else
		imgui.PushStyleColor(imgui.Col.Button, color.danger)
		if imgui.Button(L"remove".."##ask", imgui.ImVec2(160, 28)) then confirming = item.name end
		imgui.PopStyleColor()
	end
end

local function drawDetails()
	local item
	for _, v in ipairs(items) do if v.name == selected then item = v end end
	if not item then return wrapped(L"choose") end

	colored(color.accent, item.name)
	imgui.SameLine()
	colored(color[item.status], "- "..L(item.status))
	imgui.Separator()

	colored(color.muted, L"purpose")
	wrapped(translated(item.about) or L"unknown")
	if item.note then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(translated(item.note))
		imgui.PopStyleColor()
	end
	if item.status == "missing" then
		drawDownload(item.entry)
	else
		drawRemove(item)
	end

	if #item.commands > 0 then
		imgui.Spacing()
		colored(color.muted, L"commands")
		for _, command in ipairs(item.commands) do
			colored(color.accent, command[1])
			imgui.SameLine(100)
			wrapped(translated(command) or "")
		end
	end

	imgui.Spacing()
	imgui.Separator()
	if item.version ~= "" then
		colored(color.muted, L"version"..":")
		imgui.SameLine()
		imgui.TextUnformatted(item.version)
	end
	if item.author then
		colored(color.muted, L"author"..":")
		imgui.SameLine()
		imgui.TextUnformatted(item.author)
	end
	colored(color.muted, L"file"..":")
	imgui.SameLine()
	imgui.TextUnformatted(item.file)
end

local function drawFiles()
	colored(color.muted, L"myfiles")
	imgui.Separator()
	for i, name in ipairs(form.files) do
		if imgui.Selectable(name.."##file"..i, form.file == name) and form.state ~= "sending" then form.file, form.state = name, nil end
	end
	if #form.files == 0 then wrapped(L"nofiles") end
end

local function drawForm()
	colored(color.accent, L"suggest")
	imgui.Separator()
	if not submitUrl then return wrapped(L(listState == "loading" and "checking" or "closed")) end
	if form.state == "sending" then return colored(color.accent, L"sending") end
	if form.state == "sent" then
		colored(color.running, L"sent")
		wrapped(L"review")
		return
	end
	if not form.file then return wrapped(L"pickfile") end

	if form.state == "confirm" then
		wrapped(L"willsend")
		wrapped("- "..form.file.." ("..L(form.category)..")")
		wrapped("- "..L"willabout")
		wrapped("- "..L"willnick")
		wrapped(L"nosecrets")
		imgui.Spacing()
		if imgui.Button(L"send".."##yes", imgui.ImVec2(130, 28)) then startSubmit() end
		imgui.SameLine()
		if imgui.Button(L"cancel".."##send", imgui.ImVec2(130, 28)) then form.state = nil end
		return
	end

	colored(color.muted, form.file)
	for i, id in ipairs(categories) do
		if i > 1 then imgui.SameLine() end
		if imgui.RadioButton(L(id).."##pick", form.category == id) then form.category = id end
	end
	colored(color.muted, L"describe")
	imgui.InputTextMultiline("##about", form.about, imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 110))
	if form.state then colored(color.stopped, L(form.state)) end
	if form.sentAt and os.clock() - form.sentAt < 60 then
		colored(color.muted, L"pause")
	elseif not form.about.v:find("%S") then
		colored(color.muted, L"needabout")
	elseif imgui.Button(L"next".."##submit", imgui.ImVec2(160, 28)) then
		form.state = "confirm"
	end
end

local function drawPageButton()
	imgui.SameLine(math.max(imgui.GetWindowWidth() - 212, 420))
	if page == "list" then
		if imgui.Button(L"suggest".."##page", imgui.ImVec2(200, 24)) then openSubmit() end
	elseif imgui.Button(L"back".."##page", imgui.ImVec2(200, 24)) then
		page = "list"
	end
end

function imgui.OnDrawFrame()
	if not window.v then return end
	if not scannedAt or os.clock() - scannedAt > 1 then scan() end
	local w, h = getScreenResolution()
	imgui.SetNextWindowSize(imgui.ImVec2(780, 440), imgui.Cond.FirstUseEver)
	imgui.SetNextWindowPos(imgui.ImVec2(w / 2, h / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
	-- после ### стоит постоянное имя: при смене языка окно остается на месте
	imgui.Begin(L"title".."###scriptlist", window, imgui.WindowFlags.NoCollapse)
		drawLanguages()
		drawPageButton()
		imgui.Spacing()
		if page == "list" then
			imgui.BeginChild("##categories", imgui.ImVec2(160, 0), true)
				drawCategories()
			imgui.EndChild()
			imgui.SameLine()
			imgui.BeginChild("##scripts", imgui.ImVec2(180, 0), true)
				drawScripts()
			imgui.EndChild()
			imgui.SameLine()
			imgui.BeginChild("##details", imgui.ImVec2(0, 0), true)
				drawDetails()
			imgui.EndChild()
		else
			imgui.BeginChild("##files", imgui.ImVec2(240, 0), true)
				drawFiles()
			imgui.EndChild()
			imgui.SameLine()
			imgui.BeginChild("##form", imgui.ImVec2(0, 0), true)
				drawForm()
			imgui.EndChild()
		end
	imgui.End()
end

-- Esc закрывает меню
function onWindowMessage(message, key)
	if window.v and key == 0x1B and (message == 0x100 or message == 0x101)
	and not sampIsDialogActive() and not sampIsChatInputActive() then
		consumeWindowMessage(true, false)
		if message == 0x101 then window.v = false end -- на отпускании, чтобы игра не увидела Esc
	end
end

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	applyStyle()
	sampRegisterChatCommand(COMMAND, function()
		window.v = not window.v
		if window.v then loadList() end
	end)
	chat(L"loaded":format(COMMAND))
	while true do
		wait(0)
		imgui.Process = window.v
	end
end
