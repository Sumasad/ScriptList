script_name("Script List")
script_version("2.0")
script_description("Список скриптов: для чего нужен каждый и какие у него команды. Меню: /open")

local COMMAND = "open" -- команда, которая открывает меню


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
		{ name = "windows/message.lua", sha = "73b74ef5b7381f56aa2363ffa95848e09fe80d97" },
		{ name = "imgui.lua", sha = "578d5d383c85206641f6c12b6c04131fed57d3df" },
		{ name = "MoonImGui.dll", sha = "340f8c208b70b8a4e42bed002359e3f68849ea12" },
	}
	for _, lib in ipairs(libs) do lib.path = "lib\\"..lib.name:gsub("/", "\\") end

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
				sampAddChatMessage(ansi("[Script List] {FFFFFF}"..text), 0x6AB1FF)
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
			for _, name in ipairs({ "lib", "lib\\windows" }) do
				if not doesDirectoryExist(dir.."\\"..name) then createDirectory(dir.."\\"..name) end
			end
			local failed = {}
			for _, lib in ipairs(missing) do
				local problem
				for try = 1, 4 do
					-- нечетные попытки - наш репозиторий, четные - запасной источник
					problem = install(lib, (try % 2 == 1 and mirror or essentials)..lib.name)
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

require "lib.moonloader"
local imgui, inicfg = require "imgui", require "inicfg"

-- Файл в кодировке UTF-8. Чату и логу нужна CP1251, поэтому текст для них проходит через u8:decode
local encoding = require "encoding"
encoding.default = "CP1251"
local u8 = encoding.UTF8

local function log(text) print(u8:decode(text)) end
local function chat(text) sampAddChatMessage(u8:decode("[Script List] {FFFFFF}"..text), 0x6AB1FF) end

--------------------------------------------- Переводы ---------------------------------------------

local languages = {
	{ id = "uk", name = "UKR" },
	{ id = "ru", name = "RU" },
	{ id = "en", name = "ENG" },
}

local texts = {
	ru = {
		settings = "Настройки", chat = "Чат", show = "Показывать", paint = "Свой цвет", hidden = "скрыто",
		show_about = "Выключите, чтобы скрыть эти строки из чата", paint_about = "Красить эти строки в выбранный цвет",
		chatnew = "Настройки действуют на новые строки.",
		news = "Новости", news_about = "Государственные новости",
		ads = "Объявления", ads_about = "Обычные и VIP, строки редакции News",
		punish = "Наказания", punish_about = "От администраторов. Ваши видны всегда",
		squad = "Чат сквада", squad_about = "[Ранг] Ник: сообщение",
		sms = "SMS", sms_about = "Входящие и исходящие",
		community = "Сообщество", community_about = "Кто подключился и отключился",
		events = "Мероприятия", events_about = "Центр развлечений",
		search = "Поиск по названию или автору", notfound = "Ничего не найдено.", update = "Обновить", restart = "Перезагрузить скрипт", check = "Проверить обновление", current = "У вас последняя версия", available = "Доступна версия %s", installing = "Обновление...",
		nocheck = "Не удалось проверить версию", newversion = "Вышла версия %s. Обновить: {6AB1FF}/%s{FFFFFF}, страница «О скрипте»",
		ideapage = "Написать автору", ideahint = "Есть идея, пожелание или нашли ошибку? Напишите, сообщение придет автору в Discord.", ideanick = "Вместе с текстом отправится ваш ник. Не пишите здесь пароли.",
		ideasent = "Сообщение отправлено. Спасибо!", ideaempty = "Напишите хотя бы пару слов.", ideapause = "Следующее сообщение можно отправить через минуту.", idealimit = "На сегодня лимит сообщений исчерпан.", ideaclosed = "Отправка сейчас недоступна. Проверьте интернет.",
		aboutpage = "О скрипте", changes = "Что изменилось", creator = "Создатель сборника", credits = "Авторы отдельных скриптов указаны в их описании.",
		look = "Оформление", newstyle = "Создать свой стиль", mystyle = "Мой стиль", stylename = "Название",
		ready = "Это готовый стиль. Нажмите «Создать свой стиль»: появится копия, в которой можно изменить каждый цвет.",
		badname = "Название пустое или уже занято.",
		c_accent = "Выделение и кнопки", c_title = "Заголовок окна", c_bg = "Фон окна", c_panel = "Плитки и списки", c_text = "Текст",
		round = "Скругление углов", alpha = "Непрозрачность", delstyle = "Удалить стиль", sure = "Точно удалить?",
		title = "Список скриптов", categories = "Категории", scripts = "Скрипты",
		job = "Работы", org = "Организация", other = "Другое",
		purpose = "Для чего нужен", commands = "Команды и клавиши", version = "Версия", author = "Автор", file = "Файл",
		running = "Работает", stopped = "Не запущен", missing = "Не установлен",
		choose = "Выберите скрипт из списка.", empty = "Здесь пока нет скриптов.",
		unknown = "Автор не добавил описание этого скрипта.",
		loaded = "Версия %s загружена. Меню: {6AB1FF}/%s",
		download = "Скачать", downloading = "Скачивается...", retry = "Повторить", installed = "%s установлен.",
		remove = "Удалить", confirm = "Удалить этот скрипт?", yes = "Да, удалить", cancel = "Отмена",
		removed = "%s удален. Копия лежит в moonloader\\removed.", locked = "Не удалось удалить файл.",
		checking = "Проверяю, можно ли скачать...", unavailable = "Этот скрипт пока нельзя скачать отсюда.",
		offline = "Не удалось получить список с GitHub.",
		suggest = "Предложить скрипт", myfiles = "Ваши скрипты",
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
		settings = "Налаштування", chat = "Чат", show = "Показувати", paint = "Свій колір", hidden = "сховано",
		show_about = "Вимкніть, щоб сховати ці рядки з чату", paint_about = "Фарбувати ці рядки у вибраний колір",
		chatnew = "Налаштування діють на нові рядки.",
		news = "Новини", news_about = "Державні новини",
		ads = "Оголошення", ads_about = "Звичайні та VIP, рядки редакції News",
		punish = "Покарання", punish_about = "Від адміністраторів. Ваші видно завжди",
		squad = "Чат скваду", squad_about = "[Ранг] Нік: повідомлення",
		sms = "SMS", sms_about = "Вхідні та вихідні",
		community = "Спільнота", community_about = "Хто підключився й відключився",
		events = "Заходи", events_about = "Центр розваг",
		search = "Пошук за назвою або автором", notfound = "Нічого не знайдено.", update = "Оновити", restart = "Перезавантажити скрипт", check = "Перевірити оновлення", current = "У вас остання версія", available = "Доступна версія %s", installing = "Оновлення...",
		nocheck = "Не вдалося перевірити версію", newversion = "Вийшла версія %s. Оновити: {6AB1FF}/%s{FFFFFF}, сторінка «Про скрипт»",
		ideapage = "Написати автору", ideahint = "Маєте ідею, побажання або знайшли помилку? Напишіть, повідомлення прийде автору в Discord.", ideanick = "Разом із текстом надішлеться ваш нік. Не пишіть тут паролі.",
		ideasent = "Повідомлення надіслано. Дякуємо!", ideaempty = "Напишіть хоча б кілька слів.", ideapause = "Наступне повідомлення можна надіслати за хвилину.", idealimit = "На сьогодні ліміт повідомлень вичерпано.", ideaclosed = "Надсилання зараз недоступне. Перевірте інтернет.",
		aboutpage = "Про скрипт", changes = "Що змінилося", creator = "Автор збірника", credits = "Автори окремих скриптів вказані в їхньому описі.",
		look = "Оформлення", newstyle = "Створити свій стиль", mystyle = "Мій стиль", stylename = "Назва",
		ready = "Це готовий стиль. Натисніть «Створити свій стиль»: з'явиться копія, в якій можна змінити кожен колір.",
		badname = "Назва порожня або вже зайнята.",
		c_accent = "Виділення та кнопки", c_title = "Заголовок вікна", c_bg = "Фон вікна", c_panel = "Плитки та списки", c_text = "Текст",
		round = "Заокруглення кутів", alpha = "Непрозорість", delstyle = "Видалити стиль", sure = "Точно видалити?",
		title = "Список скриптів", categories = "Категорії", scripts = "Скрипти",
		job = "Роботи", org = "Організація", other = "Інше",
		purpose = "Для чого потрібен", commands = "Команди та клавіші", version = "Версія", author = "Автор", file = "Файл",
		running = "Працює", stopped = "Не запущено", missing = "Не встановлено",
		choose = "Виберіть скрипт зі списку.", empty = "Тут поки немає скриптів.",
		unknown = "Автор не додав опису цього скрипта.",
		loaded = "Версію %s завантажено. Меню: {6AB1FF}/%s",
		download = "Завантажити", downloading = "Завантажується...", retry = "Повторити", installed = "%s встановлено.",
		remove = "Видалити", confirm = "Видалити цей скрипт?", yes = "Так, видалити", cancel = "Скасувати",
		removed = "%s видалено. Копія лежить у moonloader\\removed.", locked = "Не вдалося видалити файл.",
		checking = "Перевіряю, чи можна завантажити...", unavailable = "Цей скрипт поки не можна завантажити звідси.",
		offline = "Не вдалося отримати список із GitHub.",
		suggest = "Запропонувати скрипт", myfiles = "Ваші скрипти",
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
		settings = "Settings", chat = "Chat", show = "Show", paint = "Custom color", hidden = "hidden",
		show_about = "Turn off to hide these lines from the chat", paint_about = "Paint these lines in the chosen color",
		chatnew = "The settings apply to new lines.",
		news = "News", news_about = "Government news",
		ads = "Ads", ads_about = "Regular and VIP, News editor lines",
		punish = "Punishments", punish_about = "From admins. Yours are always shown",
		squad = "Squad chat", squad_about = "[Rank] Name: message",
		sms = "SMS", sms_about = "Incoming and outgoing",
		community = "Community", community_about = "Who went online and offline",
		events = "Events", events_about = "Entertainment center",
		search = "Search by name or author", notfound = "Nothing found.", update = "Update", restart = "Reload the script", check = "Check for updates", current = "You have the latest version", available = "Version %s is available", installing = "Updating...",
		nocheck = "Could not check the version", newversion = "Version %s is out. To update: {6AB1FF}/%s{FFFFFF}, the About page",
		ideapage = "Write to the author", ideahint = "Have an idea, a wish or found a bug? Write it down, the author will get it in Discord.", ideanick = "Your nickname is sent with the text. Do not write passwords here.",
		ideasent = "The message is sent. Thank you!", ideaempty = "Write at least a few words.", ideapause = "You can send the next message in a minute.", idealimit = "The limit of messages for today is reached.", ideaclosed = "Sending is not available now. Check your internet connection.",
		aboutpage = "About", changes = "What changed", creator = "Collection created by", credits = "Authors of individual scripts are named in their descriptions.",
		look = "Appearance", newstyle = "Create your own style", mystyle = "My style", stylename = "Name",
		ready = "This is a built-in style. Press \"Create your own style\" to get a copy where you can change every color.",
		badname = "The name is empty or already taken.",
		c_accent = "Highlight and buttons", c_title = "Title bar", c_bg = "Window background", c_panel = "Tiles and lists", c_text = "Text",
		round = "Corner rounding", alpha = "Opacity", delstyle = "Delete style", sure = "Really delete?",
		title = "Script list", categories = "Categories", scripts = "Scripts",
		job = "Jobs", org = "Organization", other = "Other",
		purpose = "What it is for", commands = "Commands and keys", version = "Version", author = "Author", file = "File",
		running = "Running", stopped = "Not running", missing = "Not installed",
		choose = "Choose a script from the list.", empty = "No scripts here yet.",
		unknown = "The author did not add a description for this script.",
		loaded = "Version %s loaded. Menu: {6AB1FF}/%s",
		download = "Download", downloading = "Downloading...", retry = "Try again", installed = "%s is installed.",
		remove = "Delete", confirm = "Delete this script?", yes = "Yes, delete", cancel = "Cancel",
		removed = "%s is deleted. A copy is in moonloader\\removed.", locked = "Could not delete the file.",
		checking = "Checking if it can be downloaded...", unavailable = "This script cannot be downloaded here yet.",
		offline = "Could not get the list from GitHub.",
		suggest = "Suggest a script", myfiles = "Your scripts",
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
		name = "MedicalHelper", file = "MedicalHelper.lua", author = "TWIX EMPIRES", category = "org",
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
		name = "AutoEat", file = "AutoEat.lua", author = "TWIX EMPIRES", category = "other",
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
		name = "CorrectionWords", file = "correct.lua", author = "TWIX EMPIRES", category = "other",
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

-- Автор из script_author или script_authors самого скрипта, nil если не указан
local function authorOf(s)
	local names = {}
	for _, name in ipairs(s and type(s.authors) == "table" and s.authors or {}) do names[#names + 1] = toUtf8(tostring(name)) end
	return #names > 0 and table.concat(names, ", ") or nil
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
		-- удаленный из списка скрипт видит только тот, у кого он уже установлен
		if status ~= "missing" or not entry.gone then
			items[#items + 1] = {
				entry = entry, note = entry.note, author = entry.author or authorOf(s), name = entry.name, category = entry.category, about = entry.about, commands = entry.commands,
				script = s, path = s and s.path or getWorkingDirectory().."\\"..entry.file,
				file = s and toUtf8(s.filename) or entry.file, version = s and toUtf8(tostring(s.version or "")) or "", status = status,
			}
		end
	end
	local found = {}
	for name, s in pairs(running) do
		local about = toUtf8(s.description or "")
		found[#found + 1] = {
			name = toUtf8(name), author = authorOf(s), category = "other", commands = {}, status = "running", script = s, path = s.path,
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
local page = "list" -- открытая страница, см. pages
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

-- Скрипты из папки moonloader, которых еще нет в нашем списке
local function openSubmit()
	page = "submit"
	if form.state ~= "sending" then form.state = nil end
	local skip = { ["scriptlist.lua"] = true, ["autoreboot.lua"] = true, ["reload_all.lua"] = true, ["sf integration.lua"] = true }
	for _, entry in ipairs(catalog) do skip[entry.file:lower()] = true end
	-- скрипт из списка мог быть сохранен под другим именем файла
	for _, item in ipairs(items) do
		if item.entry then skip[item.file:lower()] = true end
	end
	form.files = {}
	local handle, name = findFirstFile(getWorkingDirectory().."\\*.lua")
	while name do
		if not skip[name:lower()] and name:find("^[%w_%- ]+%.lua$") and #name <= 64 then form.files[#form.files + 1] = name end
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
		entry = { name = r.name, file = r.file, category = "other", commands = {} }
		catalog[#catalog + 1] = entry
	end
	for _, id in ipairs(categories) do if r.category == id then entry.category = id end end
	entry.path = path
	if type(r.author) == "string" and r.author ~= "" then entry.author = entry.author or r.author end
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

local loadedAt = nil -- когда список был получен в последний раз

-- Список обновляется при открытии меню, но не чаще раза в минуту
local function loadList()
	if listState == "loading" or loadedAt and os.clock() - loadedAt < 60 then return end
	listState = "loading"
	lua_thread.create(function()
		local text = fetch(SOURCE.."scriptlist.json", 20)
		-- вместо списка может прийти пустой ответ или страница ошибки
		local ok, data = false, nil
		if text and text:find("^%s*{") then ok, data = pcall(decodeJson, text) end
		if not ok or type(data) ~= "table" or type(data.scripts) ~= "table" then
			listState = loadedAt and "ready" or "offline" -- прошлый список остается в силе
			return
		end
		for _, entry in ipairs(catalog) do entry.path = nil end
		for _, r in ipairs(data.scripts) do addRemote(r) end
		for _, entry in ipairs(catalog) do entry.gone = not entry.url and not entry.path end
		setSubmitUrl(data.submit)
		listState, loadedAt = "ready", os.clock()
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

---------------------------------------------- Настройки ----------------------------------------------
-- Лежат в config\ScriptList.cfg, по одной на строку: имя=значение. Язык по-прежнему в ScriptList.ini.

-- Что умеет фильтр чата. patterns - начало строки сервера, raw - искать вместе с кодами цвета {RRGGBB}
local rules = {
	{ id = "news", color = 0xFFB74D, patterns = { "^%s*%-+=== Государственные Новости ===%-+", "^%s*Новости: " } },
	{ id = "ads", color = 0x81C784, patterns = { "^%s*Объявление: ", "^%s*VIP Объявление: ", "^%s*Редакция News " } },
	{ id = "punish", color = 0xE57373, keepMine = true, patterns = { "^%s*Администратор: .+Причина: " } },
	{ id = "squad", color = 0x4DD0E1, raw = true, patterns = { "^%s*%[[^%]]+%] {%x%x%x%x%x%x}[%w_]+%[%d+%]: " } },
	{ id = "sms", color = 0xFFF176, patterns = { "^%s*SMS: ", "^%s*Сообщение доставлено%s*$" } },
	{ id = "community", color = 0xB39DDB, patterns = { "^%s*%[Сообщество%] " } },
	{ id = "events", color = 0xF48FB1, patterns = { "^%s*%[Центр развлечений%] " } },
}
for _, rule in ipairs(rules) do
	rule.show, rule.paint = true, false
	for i, pattern in ipairs(rule.patterns) do rule.patterns[i] = u8:decode(pattern) end
end

-- Цвета стиля: accent - выделение, title - заголовок окна, bg - фон, panel - плитки и поля, text - надписи
local styleColors = { "accent", "title", "bg", "panel", "text" }
local builtinStyles = {
	{ name = "Windows 11 Dark", accent = 0x4CC2FF, title = 0x1A1A1A, bg = 0x202020, panel = 0x2D2D2D, text = 0xFFFFFF, round = 8, alpha = 0.98 },
	{ name = "Windows 11 Light", accent = 0x0067C0, title = 0xE9EEF5, bg = 0xF3F3F3, panel = 0xFFFFFF, text = 0x1B1B1B, round = 8, alpha = 0.98 },
	{ name = "Windows 7", accent = 0x2F7DC1, title = 0xB9D1EA, bg = 0xE8F0F9, panel = 0xFFFFFF, text = 0x1E2F45, round = 6, alpha = 0.95 },
	{ name = "Windows XP", accent = 0x316AC5, title = 0x0054E3, bg = 0xECE9D8, panel = 0xFFFFFF, text = 0x101010, round = 3, alpha = 1 },
	{ name = "Script List", accent = 0x6AB1FF, title = 0x263857, bg = 0x171A21, panel = 0x21242E, text = 0xEBF0F7, round = 6, alpha = 0.97 },
}
local customStyles = {}
local look = {
	style = builtinStyles[1], changed = true, -- changed: применить в начале следующего кадра
	name = imgui.ImBuffer(60), round = imgui.ImFloat(8), alpha = imgui.ImFloat(98), confirm = false, badName = false,
}

local function toFloat3(rgb)
	return imgui.ImFloat3(math.floor(rgb / 65536) % 256 / 255, math.floor(rgb / 256) % 256 / 255, rgb % 256 / 255)
end

local function fromFloat3(value)
	local function byte(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
	return byte(value.v[1]) * 65536 + byte(value.v[2]) * 256 + byte(value.v[3])
end

local function selectStyle(style)
	look.style, look.changed, look.confirm, look.badName = style, true, false, false
	look.name.v, look.round.v, look.alpha.v = style.name, style.round, style.alpha * 100
	for _, key in ipairs(styleColors) do look[key] = toFloat3(style[key]) end
end

local function findStyle(name, except)
	for _, list in ipairs({ builtinStyles, customStyles }) do
		for _, style in ipairs(list) do if style.name == name and style ~= except then return style end end
	end
end

local settings = { path = getWorkingDirectory().."\\config\\ScriptList.cfg", changedAt = nil }

function settings.changed() settings.changedAt = os.clock() end

function settings.save()
	settings.changedAt = nil
	local lines = { "style="..look.style.name }
	for _, rule in ipairs(rules) do
		lines[#lines + 1] = ("chat.%s=%d,%d,%06X"):format(rule.id, rule.show and 1 or 0, rule.paint and 1 or 0, rule.color)
	end
	for _, s in ipairs(customStyles) do
		lines[#lines + 1] = ("custom=%06X,%06X,%06X,%06X,%06X,%d,%d,%s"):format(s.accent, s.title, s.bg, s.panel, s.text, s.round, s.alpha * 100 + 0.5, s.name)
	end
	configFolder()
	local f = io.open(settings.path, "wb")
	if not f then return log("Не удалось сохранить настройки") end
	f:write(table.concat(lines, "\r\n"))
	f:close()
end

function settings.load()
	local f = io.open(settings.path, "rb")
	local text = f and f:read("*a") or ""
	if f then f:close() end
	local active
	for line in text:gmatch("[^\r\n]+") do
		local key, value = line:match("^([%w%.]+)=(.+)$")
		if key == "style" then active = value end
		if key == "custom" then
			local hex, result = "(%x%x%x%x%x%x),", {}
			local a, t, b, p, x, round, alpha, name = value:match("^"..hex:rep(5).."(%d+),(%d+),(.+)$")
			if name then
				result = { name = name, accent = tonumber(a, 16), title = tonumber(t, 16), bg = tonumber(b, 16), panel = tonumber(p, 16), text = tonumber(x, 16),
					round = math.min(tonumber(round), 14), alpha = math.max(50, math.min(tonumber(alpha), 100)) / 100 }
				customStyles[#customStyles + 1] = result
			end
		end
		for _, rule in ipairs(rules) do
			if key == "chat."..rule.id then
				local show, paint, rgb = value:match("^([01]),([01]),(%x%x%x%x%x%x)$")
				if rgb then rule.show, rule.paint, rule.color = show == "1", paint == "1", tonumber(rgb, 16) end
			end
		end
	end
	for _, rule in ipairs(rules) do rule.edit = toFloat3(rule.color) end
	selectStyle(active and findStyle(active) or builtinStyles[1])
end

---------------------------------------- Обновление Script List ----------------------------------------
-- Последняя версия - та, что указана в script_version файла на GitHub. Ставится только по кнопке.

local update = { state = nil, version = nil, data = nil } -- state: "checking", "current", "available", "installing" или ключ ошибки

local function isNewer(version, current)
	local a, b = version:gmatch("%d+"), current:gmatch("%d+")
	while true do
		local x, y = tonumber((a())), tonumber((b())) -- скобки: в конце строки gmatch не возвращает ничего
		if not x and not y then return false end
		if (x or 0) ~= (y or 0) then return (x or 0) > (y or 0) end
	end
end

-- announce: написать в чат, если есть новая версия
local function checkUpdate(announce)
	if update.state == "checking" or update.state == "installing" then return end
	update.state = "checking"
	lua_thread.create(function()
		local data = fetch(SOURCE.."ScriptList.lua", 30)
		local version = data and data:find('script_name("Script List")', 1, true) and data:match('script_version%("([%d%.]+)"%)')
		if not version or not loadstring(data) then
			update.state = "nocheck"
		elseif isNewer(version, thisScript().version) then
			update.state, update.version, update.data = "available", version, data
			if announce then chat(L"newversion":format(version, COMMAND)) end
		else
			update.state = "current"
		end
	end)
end

local function writeFile(path, data)
	local f = io.open(path, "wb")
	if not f then return false end
	local written = f:write(data)
	f:close()
	return written and true or false
end

-- Вызывать только внутри lua_thread: пауза нужна, чтобы кадр меню успел закончиться до перезапуска
local function restart()
	if settings.changedAt then settings.save() end
	wait(100)
	thisScript():reload()
end

local function installUpdate()
	update.state = "installing"
	lua_thread.create(function()
		local path, folder = thisScript().path, getWorkingDirectory().."\\removed"
		local f = io.open(path, "rb")
		local old = f and f:read("*a")
		if f then f:close() end
		if not doesDirectoryExist(folder) then createDirectory(folder) end
		-- без копии прежней версии файл не трогаем
		if not old or not writeFile(folder.."\\ScriptList.lua", old) then
			update.state = "denied"
			return
		end
		if not writeFile(path, update.data) then
			writeFile(path, old)
			update.state = "denied"
			return
		end
		restart()
	end)
end

------------------------------------------------ Чат ------------------------------------------------
local function findRule(text)
	local clean = text:gsub("{%x%x%x%x%x%x}", "")
	for _, rule in ipairs(rules) do
		for _, pattern in ipairs(rule.patterns) do
			if (rule.raw and text or clean):find(pattern) then return rule, clean end
		end
	end
end

-- Строки чата приходят от сервера в RPC 93: цвет RGBA, длина, текст. false - строку не показывать
function onReceiveRpc(id, stream)
	if id ~= 93 then return end
	local active = false
	for _, rule in ipairs(rules) do active = active or not rule.show or rule.paint end
	if not active then return end

	raknetBitStreamReadInt32(stream)
	local length = raknetBitStreamReadInt32(stream)
	if length < 1 or length > 1024 then return end
	local rule, clean = findRule(raknetBitStreamReadString(stream, length))
	if not rule then return end
	if not rule.show then
		if not rule.keepMine then return false end
		-- наказание самого игрока показываем всегда
		local _, me = sampGetPlayerIdByCharHandle(PLAYER_PED)
		if not clean:find(sampGetPlayerNickname(me) or "", 1, true) then return false end
	end
	if rule.paint then
		raknetBitStreamSetWriteOffset(stream, 0)
		raknetBitStreamWriteInt32(stream, require("bit").tobit(rule.color * 256 + 255))
		raknetBitStreamWriteInt32(stream, #clean)
		raknetBitStreamWriteString(stream, clean)
	end
end

----------------------------------------------- Меню -----------------------------------------------

local color = {}             -- цвета текущего стиля, заполняет applyStyle
local fonts = { ready = false }
local frame = { max = false } -- размер и место окна до разворачивания

local function applyStyle()
	local s = look.style
	local function split(rgb) return { math.floor(rgb / 65536) % 256 / 255, math.floor(rgb / 256) % 256 / 255, rgb % 256 / 255 } end
	local function mix(a, b, part) return { a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part } end
	local function vec(c, alpha) return imgui.ImVec4(c[1], c[2], c[3], alpha or 1) end
	local function light(c) return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 > 0.55 end
	local function over(c) return light(c) and imgui.ImVec4(0.07, 0.07, 0.07, 1) or imgui.ImVec4(1, 1, 1, 1) end
	local accent, title, bg, panel, text = split(s.accent), split(s.title), split(s.bg), split(s.panel), split(s.text)
	local bright = light(panel)

	color.accent, color.onAccent = vec(accent), over(accent)
	color.title, color.onTitle = vec(title), over(title)
	color.titleHover = vec(mix(title, light(title) and { 0, 0, 0 } or { 1, 1, 1 }, 0.15))
	color.text, color.muted, color.missing = vec(text), vec(mix(text, panel, 0.38)), vec(mix(text, panel, 0.38))
	color.panel, color.hover, color.selected = vec(panel, s.alpha), vec(mix(panel, text, 0.07)), vec(mix(panel, accent, 0.22))
	color.track, color.border = vec(mix(panel, text, 0.35)), vec(mix(panel, text, 0.16))
	color.running = bright and imgui.ImVec4(0.06, 0.48, 0.10, 1) or imgui.ImVec4(0.42, 0.80, 0.37, 1)
	color.stopped = bright and imgui.ImVec4(0.62, 0.36, 0.00, 1) or imgui.ImVec4(0.99, 0.80, 0.30, 1)
	color.danger, color.white, color.none = imgui.ImVec4(0.77, 0.17, 0.11, 1), imgui.ImVec4(1, 1, 1, 1), imgui.ImVec4(0, 0, 0, 0)

	local style = imgui.GetStyle()
	local colors, clr = style.Colors, imgui.Col
	style.WindowRounding, style.ChildWindowRounding = s.round, s.round
	style.FrameRounding, style.GrabRounding, style.ScrollbarRounding = s.round / 2, s.round / 2, 6
	style.WindowPadding, style.FramePadding, style.ItemSpacing = imgui.ImVec2(12, 12), imgui.ImVec2(8, 5), imgui.ImVec2(8, 7)
	style.ScrollbarSize = 10
	colors[clr.Text], colors[clr.TextDisabled] = vec(text), color.muted
	colors[clr.WindowBg], colors[clr.ChildWindowBg] = vec(bg, s.alpha), color.panel
	colors[clr.PopupBg], colors[clr.ComboBg], colors[clr.Border] = vec(panel), vec(panel), color.border
	colors[clr.FrameBg], colors[clr.FrameBgHovered], colors[clr.FrameBgActive] = vec(mix(panel, text, 0.08)), vec(mix(panel, text, 0.12)), vec(mix(panel, text, 0.16))
	colors[clr.Button], colors[clr.ButtonHovered], colors[clr.ButtonActive] = vec(mix(panel, text, 0.10)), vec(mix(panel, accent, 0.30)), vec(mix(panel, accent, 0.45))
	colors[clr.Header], colors[clr.HeaderHovered], colors[clr.HeaderActive] = color.selected, color.hover, color.selected
	colors[clr.Separator], colors[clr.CheckMark] = color.border, color.accent
	colors[clr.SliderGrab], colors[clr.SliderGrabActive], colors[clr.TextSelectedBg] = color.accent, color.accent, vec(accent, 0.40)
	colors[clr.ScrollbarBg], colors[clr.ScrollbarGrab] = color.none, color.track
	colors[clr.ScrollbarGrabHovered], colors[clr.ScrollbarGrabActive] = color.accent, color.accent
	colors[clr.ResizeGrip], colors[clr.ResizeGripHovered], colors[clr.ResizeGripActive] = color.border, color.accent, color.accent
end

function imgui.BeforeDrawFrame()
	if fonts.ready then return end
	fonts.ready = true
	local atlas, folder = imgui.GetIO().Fonts, getFolderPath(0x14).."\\"
	local function font(name, size)
		if not doesFileExist(folder..name) then name = "Arial.ttf" end
		return atlas:AddFontFromFileTTF(folder..name, size, nil, atlas:GetGlyphRangesCyrillic())
	end
	atlas:Clear()
	font("segoeui.ttf", 19)
	fonts.header = font("segoeuib.ttf", 27)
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

local function textAt(x, y, tint, text)
	imgui.SetCursorPos(imgui.ImVec2(x, y))
	colored(tint, text)
end

local function header(text)
	imgui.PushFont(fonts.header)
	imgui.TextUnformatted(text)
	imgui.PopFont()
	imgui.Spacing()
end

local function rect(p, x, y, w, h, tint, round)
	imgui.GetWindowDrawList():AddRectFilled(imgui.ImVec2(p.x + x, p.y + y), imgui.ImVec2(p.x + x + w, p.y + y + h), imgui.GetColorU32(tint), round or 0)
end

-- Кнопка главного действия (accent) или удаления (danger)
local function solidButton(text, size, tint, textTint)
	imgui.PushStyleColor(imgui.Col.Button, tint)
	imgui.PushStyleColor(imgui.Col.ButtonHovered, tint)
	imgui.PushStyleColor(imgui.Col.ButtonActive, tint)
	imgui.PushStyleColor(imgui.Col.Text, textTint)
	local clicked = imgui.Button(text, size)
	imgui.PopStyleColor(4)
	return clicked
end

-- Кнопка-вкладка над списками, выбранная закрашена
local function tab(text, active, width)
	local size = imgui.ImVec2(width, 32)
	if active then return solidButton(text, size, color.accent, color.onAccent) end
	return imgui.Button(text, size)
end

-- Строка, как в меню параметров Windows: выбранная подсвечена и отмечена полоской слева.
-- note - серая пометка справа, показываем, только если она помещается
local function row(id, text, active, width, tint, note)
	local pos, p, height = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), 34
	local clicked = imgui.InvisibleButton(id, imgui.ImVec2(width, height))
	local hovered, after = imgui.IsItemHovered(), imgui.GetCursorPos()
	if active or hovered then rect(p, 0, 0, width, height, active and color.selected or color.hover, look.style.round / 2) end
	if active then rect(p, 0, 9, 3, height - 18, color.accent, 1.5) end
	textAt(pos.x + 12, pos.y + 7, tint or color.text, text)
	if note and note ~= "" then
		local size = imgui.CalcTextSize(note).x
		if imgui.CalcTextSize(text).x + size + 30 <= width then textAt(pos.x + width - size - 8, pos.y + 7, color.muted, note) end
	end
	imgui.SetCursorPos(after)
	return clicked
end

local toggledAt = {}
local function toggle(id, value)
	local p, width, height = imgui.GetCursorScreenPos(), 42, 22
	local clicked = imgui.InvisibleButton(id, imgui.ImVec2(width, height))
	if clicked then
		value = not value
		toggledAt[id] = os.clock()
	end
	local part = math.min((os.clock() - (toggledAt[id] or -1)) / 0.12, 1)
	if not value then part = 1 - part end
	rect(p, 0, 0, width, height, value and color.accent or color.track, height / 2)
	imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(p.x + 11 + part * (width - 22), p.y + 11), 7, imgui.GetColorU32(value and color.onAccent or color.white), 20)
	return clicked
end

-- Ползунок языка: можно нажать на нужное деление или перетащить бегунок
local slider = { x = nil, at = 0 }
local function languageSlider(width)
	local p, height, step = imgui.GetCursorScreenPos(), 32, width / #languages
	imgui.InvisibleButton("##language", imgui.ImVec2(width, height))
	if imgui.IsItemActive() then
		local language = languages[math.max(1, math.min(#languages, math.floor((imgui.GetMousePos().x - p.x) / step) + 1))]
		if language.id ~= cfg.main.lang then setLanguage(language.id) end
	end
	local target = 0
	for i, language in ipairs(languages) do if language.id == cfg.main.lang then target = (i - 1) * step end end
	local now = os.clock()
	slider.x = slider.x and slider.x + (target - slider.x) * math.min(1, (now - slider.at) * 16) or target
	slider.at = now
	rect(p, 0, 0, width, height, color.track, height / 2)
	rect(p, slider.x + 3, 3, step - 6, height - 6, color.accent, height / 2 - 3)
	for i, language in ipairs(languages) do
		local size = imgui.CalcTextSize(language.name)
		imgui.SetCursorScreenPos(imgui.ImVec2(p.x + (i - 0.5) * step - size.x / 2, p.y + (height - size.y) / 2))
		colored(language.id == cfg.main.lang and color.onAccent or color.white, language.name)
	end
end

---- Страница «Скрипты»

local confirming = nil -- имя скрипта, для которого показан вопрос об удалении
local search = imgui.ImBuffer(100)

-- string.lower не знает кириллицу
local function lower(text)
	return (text:lower():gsub("[\208\210][\128-\191]", function(c)
		local code = (c:byte(1) - 192) * 64 + c:byte(2) - 128
		if code >= 0x410 and code <= 0x42F then code = code + 32
		elseif code >= 0x400 and code <= 0x40F then code = code + 80
		elseif code == 0x490 then code = 0x491 end
		return string.char(192 + math.floor(code / 64), 128 + code % 64)
	end))
end

-- Каждое слово запроса должно быть в названии или в авторе. Пустой запрос возвращает nil
local function findScripts()
	local words = {}
	for word in lower(search.v):gmatch("%S+") do words[#words + 1] = word end
	if #words == 0 then return nil end
	local found = {}
	for _, item in ipairs(items) do
		local text, matches = lower(item.name.." "..(item.author or "")), true
		for _, word in ipairs(words) do matches = matches and text:find(word, 1, true) end
		if matches then found[item] = true end
	end
	return found
end

local function drawSearch()
	local pos, width = imgui.GetCursorPos(), imgui.GetContentRegionAvailWidth()
	imgui.PushItemWidth(width - 40)
	imgui.InputText("##search", search)
	imgui.PopItemWidth()
	imgui.SameLine()
	if imgui.Button("×##clear", imgui.ImVec2(32, 29)) then search.v = "" end
	if search.v == "" then
		local after = imgui.GetCursorPos()
		textAt(pos.x + 10, pos.y + 5, color.muted, L"search")
		imgui.SetCursorPos(after)
	end
end
local function drawCategories(searching)
	local width = (imgui.GetContentRegionAvailWidth() - 16) / 3
	for i, id in ipairs(categories) do
		local count = 0
		for _, item in ipairs(items) do if item.category == id then count = count + 1 end end
		if i > 1 then imgui.SameLine() end
		if tab(("%s (%d)##%s"):format(L(id), count, id), category == id and not searching, width) then category, selected, search.v = id, nil, "" end
	end
end

-- found: что показывать при поиске, иначе показываем выбранную категорию
local function drawScripts(found)
	local empty = true
	for i, item in ipairs(items) do
		local visible = item.category == category
		if found then visible = found[item] end
		if visible then
			empty = false
			if row(item.name.."##script"..i, item.name, selected == item.name, imgui.GetContentRegionAvailWidth(), item.status == "missing" and color.missing, item.version) then
				selected, confirming = item.name, nil
			end
		end
	end
	if empty then wrapped(L(found and "notfound" or "empty")) end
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
		if solidButton(L(job and "retry" or "download").."##download", imgui.ImVec2(170, 32), color.accent, color.onAccent) then startDownload(entry) end
	elseif listState == "offline" then
		colored(color.stopped, L"offline")
		if imgui.Button(L"retry".."##list", imgui.ImVec2(170, 32)) then loadList() end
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
		local yes = solidButton(L"yes".."##remove", imgui.ImVec2(130, 32), color.danger, color.white)
		imgui.SameLine()
		local cancel = imgui.Button(L"cancel".."##remove", imgui.ImVec2(130, 32))
		if yes or cancel then confirming = nil end
		if yes then startRemoval(item) end
	elseif solidButton(L"remove".."##ask", imgui.ImVec2(170, 32), color.danger, color.white) then
		confirming = item.name
	end
end

local function drawDetails()
	local item
	for _, v in ipairs(items) do if v.name == selected then item = v end end
	if not item then return wrapped(L"choose") end

	header(item.name)
	colored(color[item.status], L(item.status))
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
			imgui.SameLine(110)
			wrapped(translated(command) or "")
		end
	end

	imgui.Spacing()
	imgui.Separator()
	for _, line in ipairs({ { "version", item.version }, { "author", item.author or "" }, { "file", item.file } }) do
		if line[2] ~= "" then
			colored(color.muted, L(line[1])..":")
			imgui.SameLine()
			imgui.TextUnformatted(line[2])
		end
	end
end

local function drawList()
	drawSearch()
	local found = findScripts()
	drawCategories(found)
	imgui.BeginChild("##scripts", imgui.ImVec2(250, 0), true)
		drawScripts(found)
	imgui.EndChild()
	imgui.SameLine()
	imgui.BeginChild("##details", imgui.ImVec2(0, 0), true)
		drawDetails()
	imgui.EndChild()
end

---- Страница «Предложить скрипт»

local function drawFiles()
	colored(color.muted, L"myfiles")
	for i, name in ipairs(form.files) do
		if row(name.."##file"..i, name, form.file == name, imgui.GetContentRegionAvailWidth()) and form.state ~= "sending" then form.file, form.state = name, nil end
	end
	if #form.files == 0 then wrapped(L"nofiles") end
end

local function drawForm()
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
		if solidButton(L"send".."##yes", imgui.ImVec2(130, 32), color.accent, color.onAccent) then startSubmit() end
		imgui.SameLine()
		if imgui.Button(L"cancel".."##send", imgui.ImVec2(130, 32)) then form.state = nil end
		return
	end

	colored(color.muted, form.file)
	for i, id in ipairs(categories) do
		if i > 1 then imgui.SameLine() end
		if imgui.RadioButton(L(id).."##pick", form.category == id) then form.category = id end
	end
	colored(color.muted, L"describe")
	imgui.InputTextMultiline("##about", form.about, imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 130))
	if form.state then colored(color.stopped, L(form.state)) end
	if form.sentAt and os.clock() - form.sentAt < 60 then
		colored(color.muted, L"pause")
	elseif not form.about.v:find("%S") then
		colored(color.muted, L"needabout")
	elseif solidButton(L"next".."##submit", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
		form.state = "confirm"
	end
end

local function drawSubmit()
	imgui.BeginChild("##files", imgui.ImVec2(240, 0), true)
		drawFiles()
	imgui.EndChild()
	imgui.SameLine()
	imgui.BeginChild("##form", imgui.ImVec2(0, 0), true)
		drawForm()
	imgui.EndChild()
end

---- Страница «Написать автору»: пожелание или ошибка уходит автору в Discord

local idea = { text = imgui.ImBuffer(2000), state = nil, sentAt = nil } -- state: nil, "sending" или ключ текста

local function sendIdea()
	idea.state = "sending"
	lua_thread.create(function()
		local ok, code = pcall(function()
			local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
			return post(submitUrl, ('{"idea":"%s","nick":"%s"}'):format(base64(idea.text.v), base64(sampGetPlayerNickname(id) or "")))
		end)
		if not ok then log("Ошибка отправки: "..tostring(code)) end
		idea.state = ok and (code == 200 and "ideasent" or code == 429 and "idealimit") or "unsent"
		if idea.state == "ideasent" then
			idea.sentAt, idea.text.v = os.clock(), ""
			chat(L"ideasent")
		end
	end)
end

local function drawIdea()
	imgui.BeginChild("##ideabox", imgui.ImVec2(0, 0), true)
		wrapped(L"ideahint")
		imgui.Spacing()
		if not submitUrl then
			wrapped(L(listState == "loading" and "checking" or "ideaclosed"))
		elseif idea.state == "sending" then
			colored(color.accent, L"sending")
		else
			imgui.InputTextMultiline("##ideatext", idea.text, imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 200))
			imgui.PushStyleColor(imgui.Col.Text, color.muted)
			wrapped(L"ideanick")
			imgui.PopStyleColor()
			if idea.state then colored(idea.state == "ideasent" and color.running or color.stopped, L(idea.state)) end
			if idea.sentAt and os.clock() - idea.sentAt < 60 then
				colored(color.muted, L"ideapause")
			elseif #idea.text.v:gsub("%s", "") < 5 then
				colored(color.muted, L"ideaempty")
			elseif solidButton(L"send".."##idea", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
				sendIdea()
			end
		end
	imgui.EndChild()
end

---- «Настройки», вкладка «Чат»: слева вид строк, справа его параметры

local opened = rules[1]

local function drawRules()
	for _, rule in ipairs(rules) do
		local tint = rule.paint and imgui.ImVec4(rule.edit.v[1], rule.edit.v[2], rule.edit.v[3], 1)
		if row("##rule_"..rule.id, L(rule.id), opened == rule, imgui.GetContentRegionAvailWidth(), tint, not rule.show and L"hidden") then opened = rule end
	end
end

-- Строка параметра: подпись слева, draw рисует переключатель у правого края
local function option(text, about, draw)
	local pos, width = imgui.GetCursorPos(), imgui.GetContentRegionAvailWidth()
	textAt(pos.x, pos.y + 4, color.text, text)
	textAt(pos.x, pos.y + 26, color.muted, about)
	draw(pos.x + width, pos.y + 12)
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 52))
	imgui.Separator()
end

local function drawRule()
	local rule = opened
	header(L(rule.id))
	colored(color.muted, L(rule.id.."_about"))
	imgui.Separator()
	option(L"show", L"show_about", function(right, y)
		imgui.SetCursorPos(imgui.ImVec2(right - 42, y))
		if toggle("##show_"..rule.id, rule.show) then rule.show = not rule.show settings.changed() end
	end)
	option(L"paint", L"paint_about", function(right, y)
		imgui.SetCursorPos(imgui.ImVec2(right - 84, y - 3))
		if imgui.ColorEdit3("##color_"..rule.id, rule.edit, imgui.ColorEditFlags.NoInputs) then
			rule.color, rule.paint = fromFloat3(rule.edit), true
			settings.changed()
		end
		imgui.SetCursorPos(imgui.ImVec2(right - 42, y))
		if toggle("##paint_"..rule.id, rule.paint) then rule.paint = not rule.paint settings.changed() end
	end)
	colored(color.muted, L"chatnew")
end

local function drawChat()
	imgui.BeginChild("##rules", imgui.ImVec2(250, 0), true)
		drawRules()
	imgui.EndChild()
	imgui.SameLine()
	imgui.BeginChild("##rule", imgui.ImVec2(0, 0), true)
		drawRule()
	imgui.EndChild()
end

---- «Настройки», вкладка «Оформление»

local function drawStyleList()
	for li, list in ipairs({ builtinStyles, customStyles }) do
		for i, style in ipairs(list) do
			local p, id = imgui.GetCursorScreenPos(), "##style"..li.."_"..i
			local width = imgui.GetContentRegionAvailWidth()
			if row(id, style.name, look.style == style, width) and look.style ~= style then
				selectStyle(style)
				settings.changed()
			end
			for n, key in ipairs({ "bg", "panel", "accent" }) do
				local value = toFloat3(style[key]) -- держим сам объект: .v указывает внутрь него
				local c = value.v
				local center, draw = imgui.ImVec2(p.x + width - 58 + n * 15, p.y + 17), imgui.GetWindowDrawList()
				draw:AddCircleFilled(center, 6.5, imgui.GetColorU32(color.track), 20)
				draw:AddCircleFilled(center, 5.5, imgui.GetColorU32(imgui.ImVec4(c[1], c[2], c[3], 1)), 20)
			end
		end
	end
	imgui.Spacing()
	if solidButton(L"newstyle".."##add", imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32), color.accent, color.onAccent) then
		local n, copy = 1, {}
		while findStyle(L"mystyle".." "..n) do n = n + 1 end
		for key, value in pairs(look.style) do copy[key] = value end
		copy.name = L"mystyle".." "..n
		customStyles[#customStyles + 1] = copy
		selectStyle(copy)
		settings.changed()
	end
end

local function drawStyleEditor()
	local index, style = nil, look.style
	for i, s in ipairs(customStyles) do if s == style then index = i end end
	header(style.name)
	if not index then return wrapped(L"ready") end

	local function edited() look.changed = true settings.changed() end
	colored(color.muted, L"stylename")
	imgui.PushItemWidth(260)
	if imgui.InputText("##style_name", look.name) then
		local name = look.name.v:gsub("[\r\n]", ""):match("^%s*(.-)%s*$")
		look.badName = name == "" or findStyle(name, style) ~= nil
		if not look.badName then style.name = name settings.changed() end
	end
	imgui.PopItemWidth()
	if look.badName then colored(color.stopped, L"badname") end

	imgui.Spacing()
	for _, key in ipairs(styleColors) do
		if imgui.ColorEdit3("##style_"..key, look[key], imgui.ColorEditFlags.NoInputs) then
			style[key] = fromFloat3(look[key])
			edited()
		end
		imgui.SameLine(50)
		imgui.TextUnformatted(L("c_"..key))
	end

	imgui.Spacing()
	imgui.PushItemWidth(260)
	colored(color.muted, L"round")
	if imgui.SliderFloat("##style_round", look.round, 0, 14, "%.0f") then
		style.round = math.max(0, math.min(14, math.floor(look.round.v + 0.5)))
		edited()
	end
	colored(color.muted, L"alpha")
	if imgui.SliderFloat("##style_alpha", look.alpha, 50, 100, "%.0f%%") then
		style.alpha = math.max(50, math.min(100, look.alpha.v)) / 100
		edited()
	end
	imgui.PopItemWidth()

	imgui.Spacing()
	if solidButton(L(look.confirm and "sure" or "delstyle").."##style_delete", imgui.ImVec2(170, 32), color.danger, color.white) then
		if look.confirm then
			table.remove(customStyles, index)
			selectStyle(builtinStyles[1])
			settings.changed()
		else
			look.confirm = true
		end
	end
end

local function drawLook()
	imgui.BeginChild("##styles", imgui.ImVec2(270, 0), true)
		drawStyleList()
	imgui.EndChild()
	imgui.SameLine()
	imgui.BeginChild("##style", imgui.ImVec2(0, 0), true)
		drawStyleEditor()
	imgui.EndChild()
end

---- Страница «Настройки»

local sections = { { id = "chat", draw = drawChat }, { id = "look", draw = drawLook } }
local section = sections[1]

local function drawSettings()
	local width = (imgui.GetContentRegionAvailWidth() - 8 * (#sections - 1)) / #sections
	for i, v in ipairs(sections) do
		if i > 1 then imgui.SameLine() end
		if tab(L(v.id).."##section_"..v.id, section == v, width) then section = v end
	end
	section.draw()
end

---- Страница «О скрипте»

local AUTHOR = "TWIX EMPIRES" -- кто собрал список скриптов

-- Логотип: корона и строки списка на темной плитке. Размеры заданы для плитки 180 на 180
local gold, cream, plate = imgui.ImVec4(1, 0.79, 0.29, 1), imgui.ImVec4(1, 0.95, 0.82, 1), imgui.ImVec4(0.1, 0.1, 0.12, 1)
local function logo(p, x, y, size)
	local draw, k = imgui.GetWindowDrawList(), size / 180
	local function point(px, py) return imgui.ImVec2(p.x + x + px * k, p.y + y + py * k) end
	rect(p, x, y, size, size, plate, size / 5)
	-- три зубца перекрываются, вместе получается корона
	local tint = imgui.GetColorU32(gold)
	draw:AddTriangleFilled(point(26, 36), point(104, 93), point(35, 93), tint)
	draw:AddTriangleFilled(point(90, 20), point(143, 93), point(37, 93), tint)
	draw:AddTriangleFilled(point(154, 36), point(145, 93), point(76, 93), tint)
	draw:AddCircleFilled(point(90, 73), 8 * k, imgui.GetColorU32(plate), 16)
	for i, width in ipairs({ 104, 76, 48 }) do
		rect(p, x + (90 - width / 2) * k, y + (86 + i * 21) * k, width * k, 12 * k, cream, 6 * k)
	end
end

-- Новую версию дописывать сверху
local changelog = {
	{ "2.0",
		ru = { "Поиск скриптов по названию и автору", "Автор виден у всех скриптов, где он указан", "Логотип в заголовке окна", "Страница «Написать автору» для пожеланий и ошибок" },
		uk = { "Пошук скриптів за назвою та автором", "Автора видно в усіх скриптів, де він вказаний", "Логотип у заголовку вікна", "Сторінка «Написати автору» для побажань і помилок" },
		en = { "Search scripts by name and author", "The author is shown for every script that names one", "Logo in the title bar", "The \"Write to the author\" page for ideas and bugs" } },
	{ "1.9",
		ru = { "Версия видна при входе, в заголовке окна и в списке скриптов", "Чат и оформление собраны на странице «Настройки»", "Появилась эта страница с историей изменений", "Проверка новой версии и кнопка обновления", "Недостающие библиотеки скачиваются сами", "Кнопка перезагрузки скрипта" },
		uk = { "Версію видно при вході, в заголовку вікна й у списку скриптів", "Чат і оформлення зібрані на сторінці «Налаштування»", "З'явилася ця сторінка з історією змін", "Перевірка нової версії та кнопка оновлення", "Відсутні бібліотеки завантажуються самі", "Кнопка перезавантаження скрипта" },
		en = { "The version is shown on login, in the title bar and in the script list", "Chat and appearance are now on the \"Settings\" page", "Added this page with the list of changes", "Update check and an update button", "Missing libraries are downloaded automatically", "Button to reload the script" } },
	{ "1.8",
		ru = { "Новое окно в стиле Windows", "Готовые стили и создание своих", "Скрытие и цвет новостей, объявлений, наказаний, сквада, SMS", "Язык переключается ползунком" },
		uk = { "Нове вікно в стилі Windows", "Готові стилі та створення своїх", "Приховування й колір новин, оголошень, покарань, скваду, SMS", "Мова перемикається повзунком" },
		en = { "New Windows-like window", "Built-in styles and your own ones", "Hide or color news, ads, punishments, squad chat, SMS", "Language slider" } },
	{ "1.7",
		ru = { "Список обновляется при открытии меню", "Категории и удаленные скрипты берутся из общего списка" },
		uk = { "Список оновлюється під час відкриття меню", "Категорії та видалені скрипти беруться зі спільного списку" },
		en = { "The list refreshes when the menu is opened", "Categories and removed scripts come from the shared list" } },
	{ "1.6",
		ru = { "Можно предложить свой скрипт прямо из меню" },
		uk = { "Можна запропонувати свій скрипт просто з меню" },
		en = { "You can suggest your own script from the menu" } },
	{ "1.0 - 1.5",
		ru = { "Меню /open с категориями и тремя языками", "Скачивание и удаление скриптов", "Скрипты для работ от Rubin Mods" },
		uk = { "Меню /open з категоріями і трьома мовами", "Завантаження та видалення скриптів", "Скрипти для робіт від Rubin Mods" },
		en = { "The /open menu with categories and three languages", "Downloading and deleting scripts", "Job scripts by Rubin Mods" } },
}

local function drawUpdate()
	local function note(tint, text)
		imgui.PushStyleColor(imgui.Col.Text, tint)
		wrapped(text)
		imgui.PopStyleColor()
	end
	local state, size = update.state, imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32)
	if state == "checking" or state == "installing" then return colored(color.muted, L(state)) end
	if update.data then
		if state == "available" then note(color.running, L"available":format(update.version)) else note(color.stopped, L(state)) end
		if solidButton(L"update".."##update", size, color.accent, color.onAccent) then installUpdate() end
		return
	end
	if state then note(state == "current" and color.running or color.stopped, L(state)) end
	if imgui.Button(L"check".."##check", size) then checkUpdate() end
end

local function drawAbout()
	imgui.BeginChild("##about", imgui.ImVec2(250, 0), true)
		local corner = imgui.GetCursorPos()
		logo(imgui.GetCursorScreenPos(), (imgui.GetContentRegionAvailWidth() - 96) / 2, 0, 96)
		imgui.SetCursorPos(imgui.ImVec2(corner.x, corner.y + 106))
		header("Script List")
		for _, line in ipairs({ { "version", thisScript().version }, { "creator", AUTHOR } }) do
			colored(color.muted, L(line[1]))
			colored(color.accent, line[2])
		end
		imgui.Spacing()
		drawUpdate()
		if imgui.Button(L"restart".."##restart", imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32)) then lua_thread.create(restart) end
		imgui.Spacing()
		wrapped(L"credits")
	imgui.EndChild()
	imgui.SameLine()
	imgui.BeginChild("##changes", imgui.ImVec2(0, 0), true)
		header(L"changes")
		for _, release in ipairs(changelog) do
			colored(color.accent, release[1])
			for _, line in ipairs(translated(release)) do wrapped("- "..line) end
			imgui.Spacing()
		end
	imgui.EndChild()
end

---- Окно
local pages = {
	{ id = "list", text = "scripts", draw = drawList },
	{ id = "submit", text = "suggest", draw = drawSubmit },
	{ id = "idea", text = "ideapage", draw = drawIdea },
	{ id = "settings", text = "settings", draw = drawSettings },
	{ id = "about", text = "aboutpage", draw = drawAbout },
}

local TITLE = 36

-- Заголовок рисуем сами: стандартный из ImGui не похож на Windows. Окно двигается за любое пустое место
local function drawTitle()
	imgui.SetCursorPos(imgui.ImVec2(0, 0))
	local p, width, round = imgui.GetCursorScreenPos(), imgui.GetWindowWidth(), look.style.round
	rect(p, 0, 0, width, TITLE, color.title, round)
	rect(p, 0, TITLE / 2, width, TITLE / 2, color.title) -- снизу углы прямые
	logo(p, 7, 5, 26)
	textAt(38, 8, color.onTitle, L"title".." "..thisScript().version)

	local function button(id, x, tint)
		imgui.SetCursorPos(imgui.ImVec2(x, 0))
		local clicked = imgui.InvisibleButton(id, imgui.ImVec2(46, TITLE - 2))
		local hovered = imgui.IsItemHovered()
		if hovered then rect(p, x, 0, 46, TITLE, tint, x + 46 >= width and round or 0) end
		return clicked, hovered
	end
	local clicked, hovered = button("##maximize", width - 92, color.titleHover)
	rect(p, width - 74, 13, 10, 10, color.onTitle)
	rect(p, width - 73, 14, 8, 8, hovered and color.titleHover or color.title)
	if clicked then
		frame.max = not frame.max
		if frame.max then
			frame.x, frame.y, frame.w, frame.h = p.x, p.y, width, imgui.GetWindowHeight()
			local w, h = getScreenResolution()
			frame.next = { 0, 0, w, h }
		else
			frame.next = { frame.x, frame.y, frame.w, frame.h }
		end
	end
	local close, over = button("##close", width - 46, color.danger)
	textAt(width - 28, 7, over and color.white or color.onTitle, "×")
	if close then window.v = false end
end

function imgui.OnDrawFrame()
	if not window.v then return end
	if not scannedAt or os.clock() - scannedAt > 1 then scan() end
	if look.changed then
		look.changed = false
		applyStyle()
	end

	local w, h = getScreenResolution()
	if frame.next then
		imgui.SetNextWindowPos(imgui.ImVec2(frame.next[1], frame.next[2]), imgui.Cond.Always, imgui.ImVec2(0, 0))
		imgui.SetNextWindowSize(imgui.ImVec2(frame.next[3], frame.next[4]), imgui.Cond.Always)
		frame.next = nil
	else
		imgui.SetNextWindowSize(imgui.ImVec2(math.min(940, w), math.min(600, h)), imgui.Cond.FirstUseEver)
		imgui.SetNextWindowPos(imgui.ImVec2(w / 2, h / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
	end

	local style, flags = imgui.GetStyle(), imgui.WindowFlags
	style.WindowPadding = imgui.ImVec2(0, 0) -- только у главного окна, чтобы заголовок доходил до краев
	-- после ### стоит постоянное имя: при смене языка окно остается на месте
	imgui.Begin(L"title".."###scriptlist18", window, flags.NoTitleBar + flags.NoCollapse + flags.NoScrollbar + flags.NoScrollWithMouse)
		style.WindowPadding = imgui.ImVec2(12, 12)
		drawTitle()
		local bottom = -12

		imgui.PushStyleColor(imgui.Col.ChildWindowBg, color.none)
		imgui.SetCursorPos(imgui.ImVec2(10, TITLE + 12))
		imgui.BeginChild("##nav", imgui.ImVec2(196, bottom - 40), false)
			for _, v in ipairs(pages) do
				if row("##nav_"..v.id, L(v.text), page == v.id, 190, nil, v.id == "about" and update.version) then
					if v.id == "submit" then openSubmit() else page = v.id end
				end
			end
		imgui.EndChild()
		imgui.SetCursorPos(imgui.ImVec2(10, imgui.GetWindowHeight() - 44))
		languageSlider(190)

		imgui.SetCursorPos(imgui.ImVec2(218, TITLE + 12))
		imgui.BeginChild("##content", imgui.ImVec2(-12, bottom), false)
			-- стек цветов внутри окна обязан вернуться к исходному до EndChild, иначе ImGui закрывает игру
			imgui.PushStyleColor(imgui.Col.ChildWindowBg, color.panel)
			for _, v in ipairs(pages) do
				if page == v.id then
					header(L(v.text))
					v.draw()
					break
				end
			end
			imgui.PopStyleColor()
		imgui.EndChild()
		imgui.PopStyleColor()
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

settings.load()

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	sampRegisterChatCommand(COMMAND, function()
		window.v = not window.v
		if window.v then loadList() end
	end)
	chat(L"loaded":format(thisScript().version, COMMAND))
	checkUpdate(true)
	while true do
		wait(0)
		imgui.Process = window.v
		-- пока ползунок двигают, файл не трогаем
		if settings.changedAt and os.clock() - settings.changedAt > 0.5 then settings.save() end
	end
end
