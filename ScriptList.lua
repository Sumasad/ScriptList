script_name("Script List")
script_version("2.4.1")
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
	{ id = "uk", name = "Українська" },
	{ id = "ru", name = "Русский" },
	{ id = "en", name = "English" },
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
		ideapage = "Написать автору", kind_idea = "Предложение", kind_bug = "Ошибка", ideahint = "Есть идея, пожелание или нашли ошибку? Напишите, сообщение придет автору в Discord.", ideanick = "Вместе с текстом отправится ваш ник. Не пишите здесь пароли.",
		ideasent = "Сообщение отправлено. Спасибо!", ideaempty = "Напишите хотя бы пару слов.", ideapause = "Следующее сообщение можно отправить через минуту.", idealimit = "На сегодня лимит сообщений исчерпан.", ideaclosed = "Отправка сейчас недоступна. Проверьте интернет.",
		aboutpage = "О скрипте", changes = "Что изменилось", creator = "Создатель сборника", credits = "Авторы отдельных скриптов указаны в их описании.",
		look = "Оформление", newstyle = "Создать свой стиль", mystyle = "Мой стиль", stylename = "Название",
		ready = "Это готовый стиль. Нажмите «Создать свой стиль»: появится копия, в которой можно изменить каждый цвет.",
		badname = "Название пустое или уже занято.",
		c_accent = "Выделение и кнопки", c_title = "Заголовок окна", c_bg = "Фон окна", c_panel = "Плитки и списки", c_text = "Текст",
		round = "Скругление углов", clear = "Прозрачность", clear_about = "Действует на все стили. Надписи и кнопки остаются четкими.", delstyle = "Удалить стиль", newyear = "Новый год", winter = "Сезонные анимации", winter_about = "Снег, лепестки, светлячки или листопад в любом стиле",
		s_winter = "Зима", s_spring = "Весна", s_summer = "Лето", s_autumn = "Осень",
		byseason = "Общая тема", season_now = "Эту тему для всех выбирают администраторы. Сейчас: %s.", season_off = "Эту тему для всех выбирают администраторы. Сейчас она обычная.",
			ny_left = "До Нового года", ny_time = "%d д. %02d:%02d:%02d", ny_happy = "С Новым годом!", sure = "Точно удалить?",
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
		facescript = "Скрипт", face = "Аватар автора", pictures = "Картинки в папке moonloader", nopictures = "Положите свою картинку (PNG или JPG) в папку moonloader и откройте эту страницу снова.",
		facehint = "Аватар виден в карточке ваших скриптов у всех игроков.", facename = "Имя автора, как оно указано у ваших скриптов:", pickpicture = "Выберите картинку слева.",
		facesends = "Администратору уйдут картинка, имя автора и ваш ник.", facesent = "Аватар отправлен. После проверки он появится у всех.", badpicture = "Не подходит: нужна PNG или JPG от 16 до 1024 точек по стороне и до 512 КБ.",
		disabled = "Выключен", deleted = "Удален, есть копия", hasupdate = "обновить", isnew = "новое", haserror = "ошибка",
		updateall = "Обновить все скрипты (%d)", updateto = "Есть новая версия: %s", updated = "%s обновлен до версии %s.",
		start = "Запустить", again = "Перезапустить", restore = "Восстановить", restored = "%s восстановлен.", copyversion = "Удаленная копия, версия",
		purge = "Удалить копию", purgeask = "Удалить копию навсегда?", unmoved = "Не удалось перенести файл.",
		crashed = "Скрипт остановился из-за ошибки", errlib = "Не хватает библиотеки «%s». Ее нужно положить в папку moonloader\\lib.",
		errfile = "Файл скрипта поврежден или в нем опечатка. Скачайте его заново.", errcode = "Ошибка в самом скрипте. Перезапустите его, а если повторится, напишите его автору.",
		network = "Файл не скачался. Проверьте интернет.", broken = "Скачанный файл поврежден.", denied = "Не удалось записать файл в папку moonloader.",
		setspage = "Наборы", setshint = "Набор одним нажатием включает нужные скрипты и выключает остальные. Файлы не удаляются.", newset = "Создать набор", setname = "Название набора", inset = "Скрипты набора", applyset = "Включить набор", enableall = "Включить все скрипты",
		setactive = "включен", turnon = "Включатся:", turnoff = "Выключатся:", setsame = "Все уже так, как в наборе.", setdone = "Набор «%s» включен.", alldone = "Все скрипты включены.", delset = "Удалить набор", setmissing = "Не установлены, скачайте их в списке:", pickset = "Выберите набор слева или создайте новый.",
		set_doctor = "Врач", set_trucker = "Дальнобойщик", set_fisher = "Рыбак",
		general = "Основное", hotkey = "Клавиша меню", hotkey_about = "Открывает и закрывает это меню, команда /open тоже работает", nokey = "Назначить", presskey = "Нажмите клавишу...", badkey = "Эта клавиша не подойдет. Можно: %s.", clearkey = "Убрать",
		notify = "Сообщать об обновлениях", notify_about = "Строка в чате при входе в игру, если вышли новые версии скриптов",
		news_ready = "Есть обновления: %s. Обновить все: {6AB1FF}/%s update", noupdates = "Обновлений нет.", stillchecking = "Версии еще проверяются, повторите через несколько секунд.",
		clash = "Команда /%s есть и у скрипта «%s». Сработает только у одного из них.", clashother = "Команду /%s уже занял другой мод, например скрипт CLEO.", hasclash = "конфликт", fallback = "Команда /%s занята другим скриптом, поэтому меню открывает /%s.",
		shots = "Скриншоты", novotes = "Оценок пока нет", gotcount = "Скачали: %d", yourvote = "Ваша оценка:", votethanks = "Спасибо за оценку!", votelimit = "Сегодня оценку больше изменить нельзя.", votefail = "Не удалось отправить оценку.",
		report = "Сообщить об ошибке", reporton = "Ошибка в скрипте:", reportadds = "Вместе с текстом уйдут версия скрипта и последняя ошибка из лога:", reportclean = "Вместе с текстом уйдет версия скрипта. Ошибок в логе нет.", reportnot = "Писать не о скрипте",
		h_halloween = "Хэллоуин", h_valentine = "День влюбленных", h_birthday = "День рождения сервера",
		by_category = "По категориям", by_rating = "По оценке", by_got = "По скачиваниям", by_new = "Сначала новые",
		rollback = "Вернуть версию %s", rolledback = "%s: возвращена версия %s. Новую можно поставить в карточке скрипта.",
		crashchat = "%s останавливается из-за ошибки, раз подряд: %d. Выключить его или написать автору: {6AB1FF}/%s", crashmany = "Скрипт остановился из-за ошибки несколько раз подряд (%d). Его можно выключить, пока автор не исправит ошибку.",
		turnitoff = "Выключить", tellauthor = "Отправить ошибку автору", crashtext = "Скрипт останавливается из-за ошибки, раз подряд: %d.",
		reviews = "Отзывы", allreviews = "Все отзывы (%d)", reviewvote = "Поставьте оценку, чтобы написать отзыв.", reviewsent = "Отзыв отправлен. Он появится здесь после проверки.", reviewhint = "Отзыв, оценку и ваш ник увидят все игроки.",
		setcode = "Код набора:", copy = "Скопировать", codecopied = "Код %s скопирован. Друг вводит его в меню: «Наборы», «Код от друга».", shareset = "Поделиться набором", shareempty = "В наборе нет скриптов из общего списка, поделиться нельзя.",
		friendcode = "Код от друга", find = "Найти", codeshort = "В коде 6 букв и цифр.", codebad = "Набор не найден. Проверьте код и интернет.", gothint = "Скрипты, которых у вас нет, скачаются. Остальные ваши скрипты не изменятся.", acceptset = "Добавить и скачать", setadded = "Набор «%s» добавлен.",
		groups = "Наши группы", linkcopied = "Открываю %s в браузере, ссылка скопирована.",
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
		ideapage = "Написати автору", kind_idea = "Пропозиція", kind_bug = "Помилка", ideahint = "Маєте ідею, побажання або знайшли помилку? Напишіть, повідомлення прийде автору в Discord.", ideanick = "Разом із текстом надішлеться ваш нік. Не пишіть тут паролі.",
		ideasent = "Повідомлення надіслано. Дякуємо!", ideaempty = "Напишіть хоча б кілька слів.", ideapause = "Наступне повідомлення можна надіслати за хвилину.", idealimit = "На сьогодні ліміт повідомлень вичерпано.", ideaclosed = "Надсилання зараз недоступне. Перевірте інтернет.",
		aboutpage = "Про скрипт", changes = "Що змінилося", creator = "Автор збірника", credits = "Автори окремих скриптів вказані в їхньому описі.",
		look = "Оформлення", newstyle = "Створити свій стиль", mystyle = "Мій стиль", stylename = "Назва",
		ready = "Це готовий стиль. Натисніть «Створити свій стиль»: з'явиться копія, в якій можна змінити кожен колір.",
		badname = "Назва порожня або вже зайнята.",
		c_accent = "Виділення та кнопки", c_title = "Заголовок вікна", c_bg = "Фон вікна", c_panel = "Плитки та списки", c_text = "Текст",
		round = "Заокруглення кутів", clear = "Прозорість", clear_about = "Діє на всі стилі. Написи й кнопки лишаються чіткими.", delstyle = "Видалити стиль", newyear = "Новий рік", winter = "Сезонні анімації", winter_about = "Сніг, пелюстки, світлячки або листопад у будь-якому стилі",
		s_winter = "Зима", s_spring = "Весна", s_summer = "Літо", s_autumn = "Осінь",
		byseason = "Спільна тема", season_now = "Цю тему для всіх вибирають адміністратори. Зараз: %s.", season_off = "Цю тему для всіх вибирають адміністратори. Зараз вона звичайна.",
			ny_left = "До Нового року", ny_time = "%d д. %02d:%02d:%02d", ny_happy = "З Новим роком!", sure = "Точно видалити?",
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
		facescript = "Скрипт", face = "Аватар автора", pictures = "Картинки в папці moonloader", nopictures = "Покладіть свою картинку (PNG або JPG) у папку moonloader і відкрийте цю сторінку знову.",
		facehint = "Аватар видно в картці ваших скриптів у всіх гравців.", facename = "Ім'я автора, як воно вказане у ваших скриптів:", pickpicture = "Виберіть картинку ліворуч.",
		facesends = "Адміністратору надішлеться картинка, ім'я автора та ваш нік.", facesent = "Аватар надіслано. Після перевірки він з'явиться у всіх.", badpicture = "Не підходить: потрібна PNG або JPG від 16 до 1024 точок по стороні й до 512 КБ.",
		disabled = "Вимкнено", deleted = "Видалено, є копія", hasupdate = "оновити", isnew = "нове", haserror = "помилка",
		updateall = "Оновити всі скрипти (%d)", updateto = "Є нова версія: %s", updated = "%s оновлено до версії %s.",
		start = "Запустити", again = "Перезапустити", restore = "Відновити", restored = "%s відновлено.", copyversion = "Видалена копія, версія",
		purge = "Видалити копію", purgeask = "Видалити копію назавжди?", unmoved = "Не вдалося перенести файл.",
		crashed = "Скрипт зупинився через помилку", errlib = "Не вистачає бібліотеки «%s». Її треба покласти в папку moonloader\\lib.",
		errfile = "Файл скрипта пошкоджений або в ньому описка. Завантажте його знову.", errcode = "Помилка в самому скрипті. Перезапустіть його, а якщо повториться, напишіть його автору.",
		network = "Файл не завантажився. Перевірте інтернет.", broken = "Завантажений файл пошкоджено.", denied = "Не вдалося записати файл у папку moonloader.",
		setspage = "Набори", setshint = "Набір одним натисканням вмикає потрібні скрипти й вимикає решту. Файли не видаляються.", newset = "Створити набір", setname = "Назва набору", inset = "Скрипти набору", applyset = "Увімкнути набір", enableall = "Увімкнути всі скрипти",
		setactive = "увімкнено", turnon = "Увімкнуться:", turnoff = "Вимкнуться:", setsame = "Усе вже так, як у наборі.", setdone = "Набір «%s» увімкнено.", alldone = "Усі скрипти увімкнено.", delset = "Видалити набір", setmissing = "Не встановлені, завантажте їх у списку:", pickset = "Виберіть набір ліворуч або створіть новий.",
		set_doctor = "Лікар", set_trucker = "Далекобійник", set_fisher = "Рибалка",
		general = "Основне", hotkey = "Клавіша меню", hotkey_about = "Відкриває і закриває це меню, команда /open теж працює", nokey = "Призначити", presskey = "Натисніть клавішу...", badkey = "Ця клавіша не підійде. Можна: %s.", clearkey = "Прибрати",
		notify = "Повідомляти про оновлення", notify_about = "Рядок у чаті при вході в гру, якщо вийшли нові версії скриптів",
		news_ready = "Є оновлення: %s. Оновити всі: {6AB1FF}/%s update", noupdates = "Оновлень немає.", stillchecking = "Версії ще перевіряються, повторіть за кілька секунд.",
		clash = "Команда /%s є і в скрипта «%s». Спрацює лише в одного з них.", clashother = "Команду /%s уже зайняв інший мод, наприклад скрипт CLEO.", hasclash = "конфлікт", fallback = "Команду /%s зайняв інший скрипт, тому меню відкриває /%s.",
		shots = "Скриншоти", novotes = "Оцінок поки немає", gotcount = "Завантажили: %d", yourvote = "Ваша оцінка:", votethanks = "Дякуємо за оцінку!", votelimit = "Сьогодні оцінку більше змінити не можна.", votefail = "Не вдалося надіслати оцінку.",
		report = "Повідомити про помилку", reporton = "Помилка у скрипті:", reportadds = "Разом із текстом надійде версія скрипта й остання помилка з логу:", reportclean = "Разом із текстом надійде версія скрипта. Помилок у логу немає.", reportnot = "Писати не про скрипт",
		h_halloween = "Гелловін", h_valentine = "День закоханих", h_birthday = "День народження сервера",
		by_category = "За категоріями", by_rating = "За оцінкою", by_got = "За завантаженнями", by_new = "Спочатку нові",
		rollback = "Повернути версію %s", rolledback = "%s: повернуто версію %s. Нову можна поставити в картці скрипта.",
		crashchat = "%s зупиняється через помилку, разів поспіль: %d. Вимкнути його або написати автору: {6AB1FF}/%s", crashmany = "Скрипт зупинився через помилку кілька разів поспіль (%d). Його можна вимкнути, поки автор не виправить помилку.",
		turnitoff = "Вимкнути", tellauthor = "Надіслати помилку автору", crashtext = "Скрипт зупиняється через помилку, разів поспіль: %d.",
		reviews = "Відгуки", allreviews = "Усі відгуки (%d)", reviewvote = "Поставте оцінку, щоб написати відгук.", reviewsent = "Відгук надіслано. Він з'явиться тут після перевірки.", reviewhint = "Відгук, оцінку і ваш нік побачать усі гравці.",
		setcode = "Код набору:", copy = "Скопіювати", codecopied = "Код %s скопійовано. Друг вводить його в меню: «Набори», «Код від друга».", shareset = "Поділитися набором", shareempty = "У наборі немає скриптів зі спільного списку, поділитися не можна.",
		friendcode = "Код від друга", find = "Знайти", codeshort = "У коді 6 літер і цифр.", codebad = "Набір не знайдено. Перевірте код та інтернет.", gothint = "Скрипти, яких у вас немає, завантажаться. Решта ваших скриптів не зміниться.", acceptset = "Додати й завантажити", setadded = "Набір «%s» додано.",
		groups = "Наші групи", linkcopied = "Відкриваю %s у браузері, посилання скопійовано.",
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
		ideapage = "Write to the author", kind_idea = "Suggestion", kind_bug = "Bug", ideahint = "Have an idea, a wish or found a bug? Write it down, the author will get it in Discord.", ideanick = "Your nickname is sent with the text. Do not write passwords here.",
		ideasent = "The message is sent. Thank you!", ideaempty = "Write at least a few words.", ideapause = "You can send the next message in a minute.", idealimit = "The limit of messages for today is reached.", ideaclosed = "Sending is not available now. Check your internet connection.",
		aboutpage = "About", changes = "What changed", creator = "Collection created by", credits = "Authors of individual scripts are named in their descriptions.",
		look = "Appearance", newstyle = "Create your own style", mystyle = "My style", stylename = "Name",
		ready = "This is a built-in style. Press \"Create your own style\" to get a copy where you can change every color.",
		badname = "The name is empty or already taken.",
		c_accent = "Highlight and buttons", c_title = "Title bar", c_bg = "Window background", c_panel = "Tiles and lists", c_text = "Text",
		round = "Corner rounding", clear = "Transparency", clear_about = "Works for every style. Text and buttons stay solid.", delstyle = "Delete style", newyear = "New Year", winter = "Seasonal animations", winter_about = "Snow, petals, fireflies or falling leaves in any style",
		s_winter = "Winter", s_spring = "Spring", s_summer = "Summer", s_autumn = "Autumn",
		byseason = "Shared theme", season_now = "The administrators choose this theme for everyone. Now: %s.", season_off = "The administrators choose this theme for everyone. Now it is the usual one.",
			ny_left = "Until New Year", ny_time = "%d d. %02d:%02d:%02d", ny_happy = "Happy New Year!", sure = "Really delete?",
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
		facescript = "Script", face = "Author avatar", pictures = "Pictures in the moonloader folder", nopictures = "Put your picture (PNG or JPG) into the moonloader folder and open this page again.",
		facehint = "All players see the avatar on the cards of your scripts.", facename = "Author name, exactly as your scripts show it:", pickpicture = "Choose a picture on the left.",
		facesends = "The picture, the author name and your nickname will be sent to the admin.", facesent = "The avatar is sent. Everyone will see it after a check.", badpicture = "Does not fit: use a PNG or JPG, 16 to 1024 pixels per side, up to 512 KB.",
		disabled = "Turned off", deleted = "Deleted, there is a copy", hasupdate = "update", isnew = "new", haserror = "error",
		updateall = "Update all scripts (%d)", updateto = "New version: %s", updated = "%s is updated to version %s.",
		start = "Start", again = "Restart", restore = "Restore", restored = "%s is restored.", copyversion = "Deleted copy, version",
		purge = "Delete the copy", purgeask = "Delete the copy forever?", unmoved = "Could not move the file.",
		crashed = "The script stopped because of an error", errlib = "The library \"%s\" is missing. Put it into the moonloader\\lib folder.",
		errfile = "The script file is damaged or has a typo. Download it again.", errcode = "An error in the script itself. Restart it, and if it happens again, write to its author.",
		network = "The file was not downloaded. Check your internet connection.", broken = "The downloaded file is damaged.", denied = "Could not write the file to the moonloader folder.",
		setspage = "Sets", setshint = "A set turns on the scripts you need and turns off the rest in one click. No files are deleted.", newset = "Create a set", setname = "Set name", inset = "Scripts in the set", applyset = "Turn the set on", enableall = "Turn on all scripts",
		setactive = "on", turnon = "Will be turned on:", turnoff = "Will be turned off:", setsame = "Everything already matches the set.", setdone = "The set \"%s\" is on.", alldone = "All scripts are on.", delset = "Delete the set", setmissing = "Not installed, download them in the list:", pickset = "Choose a set on the left or create a new one.",
		set_doctor = "Doctor", set_trucker = "Trucker", set_fisher = "Fisherman",
		general = "General", hotkey = "Menu key", hotkey_about = "Opens and closes this menu, the /open command works too", nokey = "Set", presskey = "Press a key...", badkey = "This key will not work. You can use: %s.", clearkey = "Clear",
		notify = "Tell me about updates", notify_about = "A chat line on login when new versions of your scripts are out",
		news_ready = "Updates are available: %s. Update all: {6AB1FF}/%s update", noupdates = "No updates.", stillchecking = "Versions are still being checked, try again in a few seconds.",
		clash = "The command /%s is also used by \"%s\". Only one of them will get it.", clashother = "The command /%s is already taken by another mod, for example a CLEO script.", hasclash = "conflict", fallback = "The command /%s is taken by another script, so the menu opens with /%s.",
		shots = "Screenshots", novotes = "No ratings yet", gotcount = "Downloads: %d", yourvote = "Your rating:", votethanks = "Thank you for the rating!", votelimit = "You cannot change the rating again today.", votefail = "Could not send the rating.",
		report = "Report a bug", reporton = "Bug in the script:", reportadds = "The script version and its last error from the log are sent with the text:", reportclean = "The script version is sent with the text. There are no errors in the log.", reportnot = "Not about a script",
		h_halloween = "Halloween", h_valentine = "Valentine's Day", h_birthday = "Server birthday",
		by_category = "By category", by_rating = "By rating", by_got = "By downloads", by_new = "Newest first",
		rollback = "Return to version %s", rolledback = "%s: version %s is back. You can install the new one from the script card.",
		crashchat = "%s keeps stopping because of an error, times in a row: %d. Turn it off or tell the author: {6AB1FF}/%s", crashmany = "The script stopped because of an error several times in a row (%d). You can turn it off until the author fixes it.",
		turnitoff = "Turn off", tellauthor = "Send the error to the author", crashtext = "The script keeps stopping because of an error, times in a row: %d.",
		reviews = "Reviews", allreviews = "All reviews (%d)", reviewvote = "Rate the script to write a review.", reviewsent = "The review is sent. It will appear here after a check.", reviewhint = "All players will see the review, the rating and your nickname.",
		setcode = "Set code:", copy = "Copy", codecopied = "The code %s is copied. Your friend enters it in the menu: \"Sets\", \"Code from a friend\".", shareset = "Share the set", shareempty = "The set has no scripts from the shared list, it cannot be shared.",
		friendcode = "Code from a friend", find = "Find", codeshort = "A code has 6 letters and digits.", codebad = "The set is not found. Check the code and the internet.", gothint = "Scripts you do not have will be downloaded. Your other scripts stay as they are.", acceptset = "Add and download", setadded = "The set \"%s\" is added.",
		groups = "Our groups", linkcopied = "Opening %s in the browser, the link is copied.",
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
local selected = nil
local items, scannedAt = {}, nil -- то, что показано в меню

local favorites = {}                     -- по имени скрипта
local seen = { names = {}, ready = false } -- что игрок уже видел в списке. ready = false: первый запуск, «новое» не показываем
local settings = { path = getWorkingDirectory().."\\config\\ScriptList.cfg", changedAt = nil }

function settings.changed() settings.changedAt = os.clock() end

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

---- Объявление, ссылки на группы, порядок списка и защита от падений. Одна таблица: в файле почти исчерпан лимит в 200 local

local extra = {
	notice = nil, closed = nil, told = nil, links = {}, -- объявление для всех, какое закрыли крестиком и какое уже писали в чат
	orders = { "category", "rating", "got", "new" }, order = "category",
	deaths = {}, counted = {}, since = {}, warnings = {}, alarm = nil, session = "", startedAt = os.clock(), -- deaths: сколько раз подряд упал скрипт, counted: сколько падений из лога этой игры уже учтено
	hold = {}, -- версия, от которой игрок отказался, вернув прошлую: имя скрипта - версия
}
local DEATHS = 3 -- после стольких падений подряд предлагаем выключить скрипт

-- Падение скрипта. Считаем и между входами в игру: скрипт, который падает при запуске, иначе не заметить
function extra.died(name)
	if hidden[name] or name == "Script List" then return end
	extra.deaths[name], extra.counted[name], extra.since[name] = (extra.deaths[name] or 0) + 1, (extra.counted[name] or 0) + 1, os.clock()
	if extra.deaths[name] >= DEATHS then extra.warnings[name], extra.alarm = true, name end
	settings.changed()
end

-- После обновления, возврата версии или выключения считаем заново
function extra.forget(name)
	extra.warnings[name] = nil
	if extra.alarm == name then extra.alarm = nil end
	if extra.deaths[name] then
		extra.deaths[name] = nil
		settings.changed()
	end
end

-- Падения, записанные в лог до запуска Script List. Лог новый при каждом запуске игры, session - время его первой строки
function extra.readDeaths(session, text)
	if session ~= extra.session then extra.session, extra.counted = session, {} end
	local found = {}
	for name in text:gmatch("%(error%)%s+([^\r\n]-): Script died") do
		name = toUtf8(name)
		found[name] = (found[name] or 0) + 1
	end
	for name, count in pairs(found) do
		for _ = (extra.counted[name] or 0) + 1, count do extra.died(name) end
	end
end

-- Раз в полминуты: скрипт, который проработал 10 минут, больше не считается падающим
function extra.tick()
	for name in pairs(extra.warnings) do
		extra.warnings[name] = nil
		chat(L"crashchat":format(name, extra.deaths[name] or DEATHS, COMMAND))
	end
	if extra.checkedAt and os.clock() - extra.checkedAt < 30 then return end
	extra.checkedAt = os.clock()
	if not next(extra.deaths) then return end
	for _, s in ipairs(script.list()) do
		local name = toUtf8(tostring(s.name))
		if extra.deaths[name] and not s.dead and os.clock() - math.max(extra.startedAt, extra.since[name] or 0) > 600 then extra.forget(name) end
	end
end

-- Обрезает текст по словам. Чат SAMP не принимает строки длиннее 144 символов
function extra.short(text, limit)
	local count = 0
	for at in text:gmatch("()[%z\1-\127\192-\255][\128-\191]*") do
		count = count + 1
		if count > limit then return (text:sub(1, at - 1):gsub("%s+%S*$", "")).."..." end
	end
	return text
end

-- Ссылки задают администраторы командой /links. Открываем только группы VK и приглашения Discord
extra.patterns = {
	vk = { "^https://vk%.com/[%w_%.]+$", "^https://vk%.ru/[%w_%.]+$" },
	discord = { "^https://discord%.gg/[%w_%-]+$", "^https://discord%.com/invite/[%w_%-]+$" },
}
-- Наши группы, пока в общем списке нет своих ссылок. Те же адреса записаны в GROUPS бота
extra.groups = { vk = "https://vk.ru/club244722750", discord = "https://discord.gg/6DXjGqZkwp" }
extra.links = extra.groups

local function readFile(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local data = f:read("*a")
	f:close()
	return data
end

-- Версия, записанная в коде скрипта: script_version("1.0"). script_version_number сюда не попадает
local function versionOf(code)
	return code and code:match("script_version%s*[%(\"']%s*[\"']?([^\"'%)\r\n]+)")
end

---- Конфликты команд: одну команду чата может занять только один скрипт, у остальных она молча не работает

local conflicts = { taken = {}, since = {}, size = 0 } -- taken - место отказа в логе по команде, since - длина лога, когда скрипт перезапустили отсюда

-- Команды, которые регистрирует код. Собранные из переменных не видны, поэтому добавляем еще и команды из описания
function conflicts.commandsIn(code)
	local found = {}
	if not code then return found end
	code = code:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\r\n]*", "")
	for name in code:gmatch("sampRegisterChatCommand%s*%(%s*[\"']([%w_]+)[\"']%s*,") do found[name:lower()] = true end
	for constant in code:gmatch("sampRegisterChatCommand%s*%(%s*([%u_]+)%s*,") do
		local name = code:match("%f[%w_]"..constant.."%s*=%s*[\"']([%w_]+)[\"']")
		if name then found[name:lower()] = true end
	end
	return found
end

-- SAMPFUNCS пишет в свой лог каждую команду, которую не удалось зарегистрировать. Лог новый при каждом запуске игры
function conflicts.readLog()
	local f = io.open((getWorkingDirectory():gsub("\\[^\\]+$", "")).."\\SAMPFUNCS\\SAMPFUNCS.log", "rb")
	if not f then return end
	local size = f:seek("end") or 0
	if size ~= conflicts.size then
		f:seek("set")
		conflicts.size, conflicts.taken = size, {}
		for at, name in (f:read("*a") or ""):gmatch("()RegisterCommand Error: Command \"/?([%w_]+)\" already exists") do conflicts.taken[name:lower()] = at end
	end
	f:close()
end

-- Записывает в item.clash список { команда, скрипт }. Скрипта нет, если команду занял CLEO или другой мод
function conflicts.find(list, infoOf)
	conflicts.readLog()
	local owners = { [COMMAND] = { "Script List" } }
	for _, item in ipairs(list) do
		item.claims, item.clash = {}, {}
		local info = infoOf(item)
		for name in pairs(info and info.commands or {}) do item.claims[name] = true end
		for _, command in ipairs(item.commands) do
			local name = command[1]:match("^/([%w_]+)")
			if name then item.claims[name:lower()] = true end
		end
		if item.status == "running" then
			for name in pairs(item.claims) do
				owners[name] = owners[name] or {}
				table.insert(owners[name], item.name)
			end
		end
	end
	for _, item in ipairs(list) do
		local running, idle = item.status == "running", item.status == "missing" or item.status == "disabled"
		for name in pairs(running and item.claims or idle and item.claims or {}) do
			local other
			for _, owner in ipairs(owners[name] or {}) do if owner ~= item.name then other = other or owner end end
			local refused = running and conflicts.taken[name] and conflicts.taken[name] > (conflicts.since[item.name] or 0)
			local busy = idle and sampIsChatCommandDefined and sampIsChatCommandDefined(name)
			if other or refused or busy then table.insert(item.clash, { name, other }) end
		end
		table.sort(item.clash, function(a, b) return a[1] < b[1] end)
	end
end

local fileInfo = {} -- по пути: что написано в файле. Очищается, когда файлы меняются

-- Скрипты в папке: по имени из script_name и по имени файла. Файл читается один раз
local function filesIn(folder)
	local result = { list = {}, names = {}, files = {} }
	local handle, file = findFirstFile(folder.."\\*.lua*") -- папки может не быть, тогда оба значения nil
	if not file then return result end
	while file do
		if file:lower():find("%.luac?$") then
			local path = folder.."\\"..file
			local info = fileInfo[path]
			if not info then
				local code = readFile(path)
				local name = code and code:match("script_name%s*[%(\"']%s*[\"']?([^\"'%)\r\n]+)") or file
				local about = code and code:match("script_description%s*%(?%s*[\"']([^\"'\r\n]+)")
				info = { path = path, name = toUtf8(name), file = toUtf8(file), version = toUtf8(versionOf(code) or ""), about = about and toUtf8(about), commands = conflicts.commandsIn(code) }
				fileInfo[path] = info
			end
			result.list[#result.list + 1] = info
			result.names[info.name], result.files[info.file:lower()] = info, info
		end
		file = findNextFile(handle)
	end
	findClose(handle)
	return result
end

---- Ошибки скриптов: о падении сообщает MoonLoader, а то, что было до нашего запуска, читаем из его лога

local errors = {} -- по имени скрипта или файла: текст ошибки
local pastErrors = {} -- последняя ошибка каждого скрипта, остается и после удачного перезапуска

local function noteMessage(kind, name, text)
	if kind == "system" then
		if name and text:find("^Loaded successfully") then errors[name] = nil end
		return
	end
	if kind ~= "error" and kind ~= "exception" and kind ~= "fatal" then return end
	-- у скрипта, который не удалось прочитать, имени еще нет, берем имя файла из текста
	if not name or name:find("\\", 1, true) then name = ((name or "")..": "..text):match("([^\\/:]+%.luac?):%d+") end
	if not name then return end
	text = text:match("^[^\r\n]*")
	if text:find("^Script died") then text = errors[name] or "" end
	errors[name] = text
	if text ~= "" then pastErrors[name] = text end
end

function onSystemMessage(text, kind, sender)
	local kinds = { [3] = "error", [5] = "system", [6] = "fatal", [7] = "exception" }
	if not kinds[kind] or sender and sender.id == thisScript().id then return end
	if kinds[kind] == "error" and sender and tostring(text):find("^Script died") then extra.died(toUtf8(tostring(sender.name))) end
	noteMessage(kinds[kind], sender and toUtf8(tostring(sender.name)), toUtf8(tostring(text)))
end

local function readLog()
	local f = io.open(getWorkingDirectory().."\\moonloader.log", "rb")
	if not f then return end
	local session = tostring(f:read(64)):match("^%[[%d:%.]+%]") or ""
	if f:seek("end") > 300000 then f:seek("end", -300000) else f:seek("set") end
	local text = f:read("*a") or ""
	f:close()
	extra.readDeaths(session, text)
	for line in text:gmatch("[^\r\n]+") do
		local kind, rest = line:match("^%[[%d:%.]+%] %((%w+)%)%s+(.*)$")
		if kind == "system" or kind == "error" or kind == "exception" or kind == "fatal" then
			rest = toUtf8(rest)
			local name, message = rest:match("^(.-): (.*)$")
			noteMessage(kind, name, message or rest)
		end
	end
	errors[thisScript().name or ""] = nil
end

-- Собирает список: каталог, а за ним остальные скрипты: запущенные, остановленные, выключенные и удаленные
local function scan()
	scannedAt = os.clock()
	local dir, running, used, taken = getWorkingDirectory(), {}, {}, {}
	for _, s in ipairs(script.list()) do
		if not s.dead then
			used[toUtf8(s.filename):lower()] = true
			if s.id ~= thisScript().id and not hidden[s.name] then running[toUtf8(s.name)] = s end
		end
	end
	local present, disabled, removed, old = filesIn(dir), filesIn(dir.."\\disabled"), filesIn(dir.."\\removed"), filesIn(dir.."\\removed\\old")
	items = {}
	for _, entry in ipairs(catalog) do
		local function find(group) return group.names[entry.name] or group.files[entry.file:lower()] end
		local s, status, info, copy = running[entry.name], nil, nil, nil
		if s then
			status = "running"
		else
			info = find(present)
			if info or doesFileExist(dir.."\\"..entry.file) then
				status = "stopped"
			else
				info = find(disabled)
				status = info and "disabled" or "missing"
				copy = not info and find(removed) or nil
			end
		end
		taken[entry.name] = true
		for _, v in ipairs({ info or false, copy or false }) do if v then used[v.path] = true end end
		-- удаленный из списка скрипт видит только тот, у кого он уже установлен
		if status ~= "missing" or copy or not entry.gone then
			items[#items + 1] = {
				entry = entry, note = entry.note, author = entry.author or authorOf(s), name = entry.name, category = entry.category, about = entry.about, commands = entry.commands,
				script = s, path = s and s.path or info and info.path or dir.."\\"..entry.file, copy = copy,
				file = s and toUtf8(s.filename) or info and info.file or entry.file, version = s and toUtf8(tostring(s.version or "")) or info and info.version or "", status = status,
				isNew = status == "missing" and seen.ready and not seen.names[entry.name],
			}
		end
	end

	local found = {}
	for name, s in pairs(running) do
		if not taken[name] then
			taken[name] = true
			local about = toUtf8(s.description or "")
			found[#found + 1] = {
				name = name, author = authorOf(s), category = "other", commands = {}, status = "running", script = s, path = s.path,
				about = about ~= "" and { ru = about, uk = about, en = about } or nil,
				file = toUtf8(s.filename), version = toUtf8(tostring(s.version or "")),
			}
		end
	end
	for _, group in ipairs({ { present, "stopped" }, { disabled, "disabled" }, { removed, "deleted" } }) do
		for _, info in ipairs(group[1].list) do
			local ours = info.name == "Script List" or hidden[info.name] or group[2] ~= "disabled" and used[info.file:lower()]
			if not ours and not taken[info.name] and not used[info.path] then
				taken[info.name] = true
				found[#found + 1] = {
					name = info.name, category = "other", commands = {}, status = group[2], path = info.path, copy = group[2] == "deleted" and info or nil,
					about = info.about and { ru = info.about, uk = info.about, en = info.about } or nil, file = info.file, version = info.version,
				}
			end
		end
	end
	table.sort(found, function(a, b) return a.name < b.name end)
	for _, item in ipairs(found) do items[#items + 1] = item end

	conflicts.find(items, function(item)
		local file = item.file:lower()
		return item.status == "disabled" and disabled.files[file] or item.status ~= "missing" and present.files[file]
	end)

	-- избранные вверху, удаленные внизу, внутри групп порядок прежний
	local order = { {}, {}, {} }
	for _, item in ipairs(items) do
		local previous = old.files[item.file:lower()]
		if previous and previous.name == item.name and item.status ~= "missing" and item.status ~= "deleted" then item.previous = previous end
		if item.status == "stopped" then item.problem = errors[item.name] or errors[item.file] end
		table.insert(order[item.status == "deleted" and 3 or favorites[item.name] and 1 or 2], item)
	end
	items = order[1]
	for i = 2, 3 do for _, item in ipairs(order[i]) do items[#items + 1] = item end end
end
--------------------------------------------- Загрузка ---------------------------------------------
-- Что можно скачать, написано в scriptlist.json в репозитории. Новый скрипт добавляется туда,
-- и он появляется в меню у всех без обновления Script List.

local SOURCE = "https://raw.githubusercontent.com/Sumasad/ScriptList/main/"
local listState = nil -- nil, "loading", "ready", "offline"
-- Аватары авторов: имя автора маленькими буквами - путь в репозитории. Дополняется из scriptlist.json
local avatars = { ["serhiy_rubin (rubin mods)"] = "avatars/rubin-mods.png", ["twix empires"] = "avatars/twix-empires.png" }
local jobs = {}       -- по имени скрипта: "downloading", "working" или ключ текста ошибки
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
		void* StatusText;
		long (__stdcall *ResponseText)(SL_Http*, void** text);
		void* ResponseBody; void* ResponseStream; void* GetOption; void* PutOption;
		long (__stdcall *WaitForResponse)(SL_Http*, SL_Variant timeout, short* done);
		long (__stdcall *Abort)(SL_Http*);
	} SL_HttpTable;
	struct SL_Http { SL_HttpTable* call; };
	long __stdcall CoInitializeEx(void* reserved, unsigned long mode);
	long __stdcall CoCreateInstance(const void* class, void* outer, unsigned long context, const void* interface, void** result);
	void* __stdcall SysAllocStringLen(const wchar_t* text, unsigned int length);
	void __stdcall SysFreeString(void* text);
	unsigned int __stdcall SysStringLen(void* text);
	void* __stdcall ShellExecuteA(void* window, const char* action, const char* file, const char* params, const char* folder, int show);
]]
local ole32, oleaut32 = ffi.load "ole32", ffi.load "oleaut32"

-- Отправляет ASCII-текст POST-запросом. Возвращает код ответа и его текст (только ASCII) или nil. Игру не останавливает,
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

	local code, answer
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
			local body = ffi.new("void*[1]")
			if http.call.ResponseText(http, body) >= 0 and body[0] ~= nil then
				local wide, letters = ffi.cast("const wchar_t*", body[0]), {}
				for i = 0, math.min(tonumber(oleaut32.SysStringLen(body[0])), 1000) - 1 do letters[i + 1] = wide[i] < 128 and string.char(wide[i]) or "?" end
				answer = table.concat(letters)
				oleaut32.SysFreeString(body[0])
			end
		else
			http.call.Abort(http)
		end
	end
	http.call.Release(http)
	for _, s in ipairs(texts) do oleaut32.SysFreeString(s) end
	return code, answer
end

-- Оценки и число скачиваний хранит сервер. Пока он их не отдает, stats.ready = false и в меню их нет
local stats = { ready = false, data = {}, mine = {}, queue = {}, note = {} } -- mine - оценки игрока, note - ключ текста под звездами
local news, shots = {}, {} -- по имени скрипта: история версий { version, ru, uk, en } и пути картинок в репозитории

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

function stats.load(url)
	local text = fetch(url:gsub("/$", "").."/stats", 15)
	local ok, data = false, nil
	if text and text:find("^%s*{") then ok, data = pcall(decodeJson, text) end
	if not ok or type(data) ~= "table" or type(data.stats) ~= "table" then return end
	stats.data, stats.ready = {}, true
	for name, v in pairs(data.stats) do
		if type(v) == "table" then stats.data[name] = { got = tonumber(v.got) or 0, votes = tonumber(v.votes) or 0, sum = tonumber(v.sum) or 0 } end
	end
end

-- Отправляет накопившееся по одному. Живет все время работы скрипта: короткие потоки внутри других потоков создавать нельзя
function stats.work()
	while true do
		wait(250)
		local job = submitUrl and table.remove(stats.queue, 1)
		if job then
			local review = job.kind == "review"
			local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
			local ok, code = pcall(post, submitUrl, review and ('{"review":"%s","script":"%s","stars":%d,"nick":"%s"}'):format(base64(job.text), base64(job.name), job.stars, base64(sampGetPlayerNickname(id) or "")) or ('{"stat":"%s","stars":%d,"script":"%s"}'):format(job.kind, job.stars or 0, base64(job.name)))
			if review then
				stats.draft.note[job.name] = ok and (code == 200 and "reviewsent" or code == 429 and "limit") or "unsent"
				if stats.draft.name == job.name and ok and code == 200 then stats.draft.text.v = "" end
			elseif ok and code == 200 then
				local data = stats.data[job.name] or { got = 0, votes = 0, sum = 0 }
				stats.data[job.name] = data
				if job.kind == "got" then
					data.got = data.got + 1
				else
					local old = stats.mine[job.name]
					data.votes, data.sum = math.max(1, data.votes + (old and 0 or 1)), data.sum + job.stars - (old or 0)
					stats.mine[job.name], stats.note[job.name] = job.stars, "votethanks"
					settings.changed()
				end
			elseif job.kind == "vote" then
				stats.note[job.name] = code == 429 and "votelimit" or "votefail"
			end
		end
	end
end

local face = { open = false, files = {}, file = nil, author = imgui.ImBuffer(60), state = nil, sentAt = nil } -- отправка аватара, state как у form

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

	if face.state ~= "sending" then face.state = nil end
	face.files, found = {}, false
	for _, mask in ipairs({ "*.png", "*.jpg", "*.jpeg" }) do
		local handle, name = findFirstFile(getWorkingDirectory().."\\"..mask)
		while name do
			face.files[#face.files + 1] = name
			found = found or name == face.file
			name = findNextFile(handle)
		end
		if handle then findClose(handle) end
	end
	if not found then face.file = nil end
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

-- Сезон: server - что выбрали в Discord (auto, off или название), id - какие анимации рисуем. Остальное у стилей, см. «Сезонные темы»
local season = { server = "auto", on = false, styles = {}, defaults = {} }

-- История версий и скриншоты из общего списка. В нем может быть что угодно, берем только правильные записи
local function addExtras(data)
	news, shots = {}, {}
	for name, list in pairs(type(data.news) == "table" and data.news or {}) do
		news[name] = {}
		for _, v in ipairs(type(list) == "table" and list or {}) do
			if type(v) == "table" and type(v.version) == "string" then table.insert(news[name], strings(v, { version = v.version })) end
		end
	end
	for name, list in pairs(type(data.shots) == "table" and data.shots or {}) do
		shots[name] = {}
		for _, path in ipairs(type(list) == "table" and list or {}) do
			if type(path) == "string" and (path:find("^shots/[%w_%-]+%.png$") or path:find("^shots/[%w_%-]+%.jpg$")) and #shots[name] < 6 then table.insert(shots[name], path) end
		end
	end
end

-- Объявление, ссылки и отзывы из общего списка. Ошибочные записи пропускаем
function extra.receive(data)
	local n = data.notice
	local good = type(n) == "table" and type(n.id) == "string" and type(n.ru) == "string" and type(n.till) == "string" and n.till >= os.date("%Y-%m-%d")
	extra.notice = good and strings(n, { id = (n.id:gsub("%W", "")) }) or nil
	extra.links = {}
	for id, list in pairs(extra.patterns) do
		local link = (type(data.links) == "table" and data.links or extra.groups)[id]
		for _, pattern in ipairs(list) do if type(link) == "string" and link:find(pattern) then extra.links[id] = link end end
	end
	stats.reviews = {}
	for name, list in pairs(type(data.reviews) == "table" and data.reviews or {}) do
		stats.reviews[name] = {}
		for _, v in ipairs(type(list) == "table" and list or {}) do
			local stars = type(v) == "table" and tonumber(v.stars)
			if stars and type(v.nick) == "string" and type(v.text) == "string" then
				table.insert(stats.reviews[name], { nick = v.nick, text = v.text, stars = math.max(1, math.min(5, math.floor(stars))) })
			end
		end
	end
	-- в чат объявление пишем один раз
	if extra.notice and extra.told ~= extra.notice.id then
		extra.told = extra.notice.id
		settings.changed()
		local text = extra.notice[cfg.main.lang] or extra.notice.ru
		chat((extra.short(text:gsub("[\r\n]+", " "):gsub("{%x%x%x%x%x%x}", ""), 100)))
	end
end

-- Открывает группу в браузере. Ссылка остается и в буфере обмена, если браузер не откроется
function extra.openLink(id)
	local link = extra.links[id]
	if not link then return end
	lua_thread.create(function()
		wait(0)
		setClipboardText(link)
		pcall(function() ffi.load("shell32").ShellExecuteA(nil, "open", link, nil, nil, 1) end)
		chat(L"linkcopied":format((link:gsub("^https://", ""))))
	end)
end

local loadedAt = nil -- когда список был получен в последний раз
local checkScripts   -- ищет новые версии установленных скриптов, см. ниже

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
		-- удаленный через Discord аватар пропадает и здесь. Вшитый в код действует, пока в списке нет поля avatars
		if type(data.avatars) == "table" then avatars = {} end
		for author, path in pairs(type(data.avatars) == "table" and data.avatars or {}) do
			if type(author) == "string" and type(path) == "string" and (path:find("^avatars/[%w_%-]+%.png$") or path:find("^avatars/[%w_%-]+%.jpg$")) then
				avatars[author:lower()] = path
			end
		end
		addExtras(data)
		if season.receive(data) then settings.changed() end
		extra.receive(data)
		setSubmitUrl(data.submit)
		listState, loadedAt = "ready", os.clock()
		if not seen.ready then
			for _, entry in ipairs(catalog) do seen.names[entry.name] = true end
			seen.ready = true
			settings.changed()
		end
		scan()
		if submitUrl then stats.load(submitUrl) end
		checkScripts()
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
	if stats.ready then table.insert(stats.queue, { kind = "got", name = entry.name }) end
	chat(L"installed":format(entry.name))
end

local function isBusy(name) return jobs[name] == "downloading" or jobs[name] == "working" end

-- Выполняет work в отдельном потоке, когда кадр меню уже закончен. work возвращает ключ ошибки или nil
local function startJob(name, work, state)
	if isBusy(name) then return end
	jobs[name] = state or "working"
	lua_thread.create(function()
		wait(0)
		jobs[name] = work()
		fileInfo = {}
		scan()
	end)
end

local function stopScript(item)
	if item.script and not item.script.dead then
		item.script:unload()
		wait(300)
	end
end

local function runFile(item, path)
	errors[item.name], errors[item.file] = nil, nil
	extra.since[item.name] = os.clock()
	conflicts.readLog()
	conflicts.since[item.name] = conflicts.size
	script.load(path)
end

-- Переносит файл скрипта в папку внутри moonloader, "" - в саму moonloader. Возвращает новый путь или nil
local function moveFile(path, folder)
	local target = getWorkingDirectory()..(folder ~= "" and "\\"..folder or "")
	if not doesDirectoryExist(target) then createDirectory(target) end
	target = target.."\\"..path:match("[^\\/]+$")
	if folder ~= "" then os.remove(target) end -- прошлая копия этого же скрипта
	return os.rename(path, target) and target or nil
end

-- Файл уходит в moonloader\removed, чтобы его можно было вернуть
local function startRemoval(item)
	startJob(item.name, function()
		stopScript(item)
		if not moveFile(item.path, "removed") then
			if item.script then runFile(item, item.path) end
			return "locked"
		end
		chat(L"removed":format(item.name))
	end)
end

local function startRestore(item)
	startJob(item.name, function()
		local path = moveFile(item.copy.path, "")
		if not path then return "unmoved" end
		runFile(item, path)
		chat(L"restored":format(item.name))
	end)
end

local function startPurge(item)
	startJob(item.name, function() os.remove(item.copy.path) end)
end

-- Выключенный скрипт лежит в moonloader\disabled, поэтому не запускается и при следующем входе в игру
local function setPower(item, on)
	if on then
		local path = item.status == "disabled" and moveFile(item.path, "") or item.status ~= "disabled" and item.path
		if not path then return "unmoved" end
		runFile(item, path)
		return
	end
	stopScript(item)
	if not moveFile(item.path, "disabled") then
		if item.script then runFile(item, item.path) end
		return "unmoved"
	end
	extra.forget(item.name)
end

local function startSwitch(item)
	startJob(item.name, function() return setPower(item, item.status == "disabled") end)
end

---- Наборы: какие скрипты включить вместе. Остальные установленные при этом выключаются

local sets = { list = {}, made = false, open = nil, name = imgui.ImBuffer(60), confirm = false, busy = false } -- list: { name, names = { [скрипт] = true } }

-- Что изменится, если включить набор: два списка, включить и выключить. Без набора - включить все
function sets.plan(set)
	local on, off = {}, {}
	for _, item in ipairs(items) do
		if not isBusy(item.name) then
			if (not set or set.names[item.name]) and (item.status == "disabled" or set and item.status == "stopped") then on[#on + 1] = item
			elseif set and not set.names[item.name] and (item.status == "running" or item.status == "stopped") then off[#off + 1] = item end
		end
	end
	return on, off
end

function sets.apply(set)
	local on, off = sets.plan(set)
	for _, list in ipairs({ on, off }) do for _, item in ipairs(list) do jobs[item.name] = "working" end end
	sets.busy = true
	lua_thread.create(function()
		wait(0)
		-- сначала выключаем: освободятся команды, которые могут быть нужны набору
		for _, item in ipairs(off) do jobs[item.name] = setPower(item, false) end
		for _, item in ipairs(on) do jobs[item.name] = setPower(item, true) end
		fileInfo, sets.busy = {}, false
		scan()
		chat(set and L"setdone":format(set.name) or L"alldone")
	end)
end

-- Первые наборы: скрипт профессии и все из «Другого», что сейчас не выключено
function sets.make()
	if sets.made then return end
	sets.made = true
	for _, v in ipairs({ { "set_doctor", "MedicalHelper" }, { "set_trucker", "Rubin Jobs" }, { "set_fisher", "Fish helper" } }) do
		local set = { name = L(v[1]), names = { [v[2]] = true } }
		for _, item in ipairs(items) do
			if item.category == "other" and (item.status == "running" or item.status == "stopped") then set.names[item.name] = true end
		end
		sets.list[#sets.list + 1] = set
	end
	settings.changed()
end

function sets.select(set)
	sets.open, sets.confirm = set, false
	if set then sets.name.v = set.name end
end

---- Код набора: друг вводит его и получает те же скрипты. Сами наборы по кодам хранит сервер

sets.input, sets.codes, sets.share, sets.got = imgui.ImBuffer(16), {}, {}, nil -- codes - код по содержимому набора, got - набор, найденный по коду

-- Делиться можно только тем, что есть в общем списке: остального у друга не скачать
function sets.shared(set)
	local names = {}
	for _, entry in ipairs(catalog) do if set.names[entry.name] and not entry.gone then names[#names + 1] = entry.name end end
	table.sort(names)
	return names, set.name.."\n"..table.concat(names, "\n")
end

function sets.makeCode(set)
	local names, key = sets.shared(set)
	sets.share = { key = key, state = "sending" }
	local share = sets.share
	lua_thread.create(function()
		wait(0)
		local ok, code, body = pcall(post, submitUrl, ('{"set":"%s","title":"%s"}'):format(base64(table.concat(names, "\n")), base64(set.name)))
		local found = ok and code == 200 and body and body:match('"code"%s*:%s*"(%w+)"')
		if not ok then log("Ошибка отправки: "..tostring(code)) end
		if found then sets.codes[key] = found end
		share.state = not found and (code == 429 and "limit" or "unsent") or nil
	end)
end

function sets.cleanCode() return (sets.input.v:upper():gsub("[^%w]", "")) end

function sets.find()
	local code = sets.cleanCode()
	sets.got, sets.looking = nil, "loading"
	lua_thread.create(function()
		wait(0)
		local text = fetch(submitUrl:gsub("/$", "").."/set/"..code, 20)
		local ok, data = false, nil
		if text and text:find("^%s*{") then ok, data = pcall(decodeJson, text) end
		if not ok or type(data) ~= "table" or type(data.name) ~= "string" or type(data.scripts) ~= "table" then
			sets.looking = "codebad"
			return
		end
		local got = { name = data.name:gsub("[|\r\n]", " "), names = {} }
		for _, name in ipairs(data.scripts) do
			for _, entry in ipairs(catalog) do if entry.name == name and not entry.gone then got.names[#got.names + 1] = name end end
		end
		sets.looking = #got.names == 0 and "codebad" or nil
		sets.got = #got.names > 0 and got or nil
		sets.open = not sets.got and sets.open or nil
	end)
end

-- Добавляет найденный набор и скачивает то, чего у игрока нет. Ничего не выключает
function sets.accept()
	local set, need = { name = sets.got.name, names = {} }, {}
	for _, name in ipairs(sets.got.names) do
		set.names[name] = true
		for _, item in ipairs(items) do
			if item.name == name and item.status == "missing" and not isBusy(name) and (item.entry.url or item.entry.path) then need[#need + 1] = item end
		end
	end
	for _, item in ipairs(need) do jobs[item.name] = "downloading" end
	sets.made, sets.got, sets.input.v = true, nil, ""
	sets.list[#sets.list + 1] = set
	sets.select(set)
	settings.changed()
	lua_thread.create(function()
		wait(0)
		for _, item in ipairs(need) do jobs[item.name] = install(item.entry) end
		fileInfo = {}
		scan()
		chat(L"setadded":format(set.name))
	end)
end

---- Клавиша меню

-- Буквы и цифры нельзя: лаунчер открывает чат сам, скрипты об этом не знают, и меню выскакивало бы во время набора текста.
-- Остальные F-клавиши заняты самим SA-MP
local hotkey = { key = nil, waiting = false, bad = false, notify = true }
hotkey.names = { [0x71] = "F2", [0x72] = "F3", [0x78] = "F9", [0x7A] = "F11", [0x7B] = "F12", [0x2D] = "Insert", [0x21] = "Page Up", [0x22] = "Page Down", [0x13] = "Pause", [0x91] = "Scroll Lock" }

-- true: нажатие наше, больше никому его не показывать
function hotkey.press(message, key, info)
	if message == 0x101 and key == 0x1B and hotkey.escape then -- Esc отменил выбор клавиши, меню он закрыть не должен
		hotkey.escape = false
		return true
	end
	if message ~= 0x100 then return false end
	if not window.v then hotkey.waiting = false end
	if hotkey.waiting then
		hotkey.escape = key == 0x1B
		hotkey.bad = not hotkey.escape and not hotkey.names[key]
		if hotkey.names[key] then
			hotkey.key = key
			settings.changed()
		end
		hotkey.waiting = hotkey.bad
		return true
	end
	if not hotkey.key or key ~= hotkey.key or info and math.floor(info / 2^30) % 2 == 1 then return false end -- бит 30: клавишу держат
	if not isSampAvailable() or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive() then return false end
	hotkey.toggle()
	return true
end


local function startAgain(item)
	startJob(item.name, function()
		stopScript(item)
		runFile(item, item.path)
		wait(500) -- за это время станет видно, что скрипт снова упал
	end)
end

local function startDownload(entry)
	startJob(entry.name, function() return install(entry) end, "downloading")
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
	{ name = "Windows 11 Dark", accent = 0x4CC2FF, title = 0x1A1A1A, bg = 0x202020, panel = 0x2D2D2D, text = 0xFFFFFF, round = 8 },
	{ name = "Windows 11 Light", accent = 0x0067C0, title = 0xE9EEF5, bg = 0xF3F3F3, panel = 0xFFFFFF, text = 0x1B1B1B, round = 8 },
	{ name = "Windows 7", accent = 0x2F7DC1, title = 0xB9D1EA, bg = 0xE8F0F9, panel = 0xFFFFFF, text = 0x1E2F45, round = 6 },
	{ name = "Windows XP", accent = 0x316AC5, title = 0x0054E3, bg = 0xECE9D8, panel = 0xFFFFFF, text = 0x101010, round = 3 },
	{ name = "Script List", accent = 0x6AB1FF, title = 0x263857, bg = 0x171A21, panel = 0x21242E, text = 0xEBF0F7, round = 6 },
	{ name = "New Year", label = "newyear", season = "newyear", accent = 0xF2C14E, title = 0x8E1B26, bg = 0x0E1F1A, panel = 0x17302A, text = 0xF4F8F6, round = 10 }, -- label: название на языке меню
	{ name = "Season Winter", label = "s_winter", season = "winter", accent = 0x7CC7F2, title = 0x1F4E79, bg = 0x101A26, panel = 0x1A2838, text = 0xEEF5FB, round = 10 },
	{ name = "Season Spring", label = "s_spring", season = "spring", accent = 0xF28DB2, title = 0x3E7550, bg = 0x18211B, panel = 0x233027, text = 0xF3F8F2, round = 10 },
	{ name = "Season Summer", label = "s_summer", season = "summer", accent = 0xFFC845, title = 0x0E6F7A, bg = 0x0F2226, panel = 0x18333A, text = 0xF3FAF8, round = 10 },
	{ name = "Season Autumn", label = "s_autumn", season = "autumn", accent = 0xF08A3C, title = 0x7A3215, bg = 0x1F1611, panel = 0x2F221A, text = 0xFAF1E8, round = 10 },
	{ name = "Holiday Halloween", label = "h_halloween", season = "halloween", accent = 0xFF8A1E, title = 0x4A2A6B, bg = 0x15111C, panel = 0x231B2E, text = 0xF5EFFA, round = 10 },
	{ name = "Holiday Valentine", label = "h_valentine", season = "valentine", accent = 0xFF6B8F, title = 0x8E2347, bg = 0x22141B, panel = 0x332029, text = 0xFDF0F4, round = 10 },
	{ name = "Holiday Birthday", label = "h_birthday", season = "birthday", accent = 0xFFC93C, title = 0x5A3FC0, bg = 0x171630, panel = 0x242246, text = 0xF4F3FF, round = 10 },
}
local customStyles = {}
-- look.snow: сезонные анимации. true или false - выбор игрока, nil - включены, пока включены сезоны
local look = {
	style = builtinStyles[1], changed = true, -- changed: применить в начале следующего кадра; clear - прозрачность окна в процентах
	name = imgui.ImBuffer(60), round = imgui.ImFloat(8), clear = imgui.ImFloat(2), confirm = false, badName = false,
}

local function toFloat3(rgb)
	return imgui.ImFloat3(math.floor(rgb / 65536) % 256 / 255, math.floor(rgb / 256) % 256 / 255, rgb % 256 / 255)
end

local function fromFloat3(value)
	local function byte(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
	return byte(value.v[1]) * 65536 + byte(value.v[2]) * 256 + byte(value.v[3])
end

local function selectStyle(style)
	look.style, look.changed, look.confirm, look.badName, look.auto = style, true, false, false, nil
	look.name.v, look.round.v = style.name, style.round
	for _, key in ipairs(styleColors) do look[key] = toFloat3(style[key]) end
end

local function styleName(style) return style.label and L(style.label) or style.name end

local function findStyle(name, except)
	for _, list in ipairs({ builtinStyles, customStyles }) do
		for _, style in ipairs(list) do if style.name == name and style ~= except then return style end end
	end
end

---- Сезонные темы. Сезон и цвета задают в Discord командой /season, они приходят в scriptlist.json (поля season и themes)

for _, style in ipairs(builtinStyles) do
	if style.season then
		season.styles[style.season], season.defaults[style.season] = style, {}
		for _, key in ipairs(styleColors) do season.defaults[style.season][key] = style[key] end
	end
end

function season.calendar()
	local now = os.date("*t")
	if now.month == 12 and now.day >= 15 or now.month == 1 and now.day <= 14 then return "newyear" end
	return ({ "winter", "spring", "summer", "autumn" })[math.floor(now.month % 12 / 3) + 1]
end

-- Праздник в свои дни важнее сезона, потом сезон возвращается сам. Дни задают в Discord, они действуют каждый год
season.days, season.holidays = {}, { "birthday", "valentine", "halloween" } -- days: праздник - { "10-25", "11-01" }
function season.holiday()
	local now = os.date("*t")
	local today = ("%02d-%02d"):format(now.month, now.day)
	for _, id in ipairs(season.holidays) do
		local from, to = unpack(season.days[id] or {})
		if from and (from <= to and today >= from and today <= to or from > to and (today >= from or today <= to)) then return id end
	end
end

-- Какой сезон или праздник сейчас для всех, nil - сезоны выключены
function season.current()
	local holiday = season.holiday()
	if holiday then return holiday end
	if season.server == "auto" then return season.calendar() end
	return season.server ~= "off" and season.server or nil
end

-- «Общая тема»: стоит у всех, кто не выбирал свой. look.auto - стиль, который запишем в настройки вместо сезонного
function season.follow()
	season.followed = season.current()
	selectStyle(season.styles[season.followed] or builtinStyles[1])
	look.auto = builtinStyles[1]
end

-- Берет сезон и цвета из общего списка или из своих настроек. Возвращает true, если что-то изменилось
function season.receive(data)
	local server = (data.season == "off" or season.styles[data.season]) and data.season or "auto"
	local themes, changed = type(data.themes) == "table" and data.themes or {}, server ~= season.server
	season.server = server
	for _, id in ipairs(season.holidays) do
		local days, old = type(data.holidays) == "table" and data.holidays[id], season.days[id] or {}
		local from, to = type(days) == "table" and days[1], type(days) == "table" and days[2]
		local good = type(from) == "string" and type(to) == "string" and from:find("^%d%d%-%d%d$") and to:find("^%d%d%-%d%d$")
		if (good and from or nil) ~= old[1] or (good and to or nil) ~= old[2] then changed = true end
		season.days[id] = good and { from, to } or nil
	end
	for id, style in pairs(season.styles) do
		local theme = type(themes[id]) == "table" and themes[id] or {}
		for _, key in ipairs(styleColors) do
			local hex = type(theme[key]) == "string" and theme[key]:match("^#(%x%x%x%x%x%x)$")
			local rgb = hex and tonumber(hex, 16) or season.defaults[id][key]
			if style[key] ~= rgb then style[key], changed = rgb, true end
		end
	end
	if not changed then return false end
	if look.auto then season.follow() end
	return true
end

-- Строки для настроек: последний сезон нужен при входе в игру, пока общий список еще не загружен
function season.lines(lines)
	if season.server ~= "auto" then lines[#lines + 1] = "season="..season.server end
	for id, days in pairs(season.days) do lines[#lines + 1] = "holiday."..id.."="..days[1]..","..days[2] end
	for id, style in pairs(season.styles) do
		local own, hex = false, {}
		for i, key in ipairs(styleColors) do
			own = own or style[key] ~= season.defaults[id][key]
			hex[i] = ("#%06X"):format(style[key])
		end
		if own then lines[#lines + 1] = "theme."..id.."="..table.concat(hex, ",") end
	end
end

-- Раз в кадр: какие анимации рисовать. Игрок может их включить, даже если сезоны выключены
function season.update()
	local now = season.current()
	if look.auto and season.followed ~= now then season.follow() end
	season.id = now or season.calendar()
	season.on = look.snow or look.snow == nil and now ~= nil
end

function settings.save()
	settings.changedAt = nil
	local lines = { "style="..(look.auto or look.style).name, ("clear=%d"):format(look.clear.v + 0.5) }
	if look.picked then lines[#lines + 1] = "picked=1" end
	if look.snow ~= nil then lines[#lines + 1] = "snow="..(look.snow and 1 or 0) end
	season.lines(lines)
	if extra.order ~= "category" then lines[#lines + 1] = "order="..extra.order end
	if extra.told then lines[#lines + 1] = "notice="..extra.told end
	if extra.closed then lines[#lines + 1] = "nonotice="..extra.closed end
	if extra.session ~= "" and next(extra.counted) then lines[#lines + 1] = "log="..extra.session end
	local fallen = {}
	for _, list in ipairs({ extra.deaths, extra.counted }) do for name in pairs(list) do fallen[name] = true end end
	for name in pairs(fallen) do lines[#lines + 1] = ("crash=%d,%d|%s"):format(extra.deaths[name] or 0, extra.counted[name] or 0, (name:gsub("[\r\n]", ""))) end
	for name, version in pairs(extra.hold) do lines[#lines + 1] = "hold="..version:gsub("|", "").."|"..name end
	for _, rule in ipairs(rules) do
		lines[#lines + 1] = ("chat.%s=%d,%d,%06X"):format(rule.id, rule.show and 1 or 0, rule.paint and 1 or 0, rule.color)
	end
	for _, s in ipairs(customStyles) do
		lines[#lines + 1] = ("custom=%06X,%06X,%06X,%06X,%06X,%d,%d,%s"):format(s.accent, s.title, s.bg, s.panel, s.text, s.round, 100, s.name) -- 100: место непрозрачности из версий до 2.1
	end
	if hotkey.key then lines[#lines + 1] = "key="..hotkey.key end
	if not hotkey.notify then lines[#lines + 1] = "notify=0" end
	for name, stars in pairs(stats.mine) do lines[#lines + 1] = ("vote=%d|%s"):format(stars, name) end
	if sets.made then lines[#lines + 1] = "sets=1" end
	for _, set in ipairs(sets.list) do
		local names = {}
		for name in pairs(set.names) do names[#names + 1] = (name:gsub("[|\r\n]", "")) end
		table.sort(names)
		lines[#lines + 1] = "set="..set.name.."|"..table.concat(names, "|")
	end
	for key, names in pairs({ fav = favorites, seen = seen.names }) do
		for name in pairs(names) do lines[#lines + 1] = key.."="..name:gsub("[\r\n]", "") end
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
	local active, clear, saved = nil, nil, { themes = {}, holidays = {} }
	for line in text:gmatch("[^\r\n]+") do
		local key, value = line:match("^([%w%.]+)=(.+)$")
		if key == "style" then active = value end
		if key == "clear" then clear = tonumber(value) end
		if key == "picked" then look.picked = true end
		if key == "season" then saved.season = value end
		local holiday = key and key:match("^holiday%.(%a+)$")
		if holiday then saved.holidays[holiday] = { value:match("^([^,]+),([^,]+)$") } end
		if key == "order" then for _, id in ipairs(extra.orders) do if id == value then extra.order = id end end end
		if key == "notice" then extra.told = value end
		if key == "nonotice" then extra.closed = value end
		if key == "log" then extra.session = value end
		if key == "crash" then
			local count, known, name = value:match("^(%d+),(%d+)|(.+)$")
			if name then extra.deaths[name], extra.counted[name] = tonumber(count) > 0 and tonumber(count) or nil, tonumber(known) end
		end
		if key == "hold" then
			local version, name = value:match("^([^|]+)|(.+)$")
			if name then extra.hold[name] = version end
		end
		local themed = key and key:match("^theme%.(%a+)$")
		if themed then
			local theme, n = {}, 0
			for hex in value:gmatch("#%x+") do
				n = n + 1
				if styleColors[n] then theme[styleColors[n]] = hex end
			end
			saved.themes[themed] = theme
		end
		if key == "snow" then look.snow = value == "1" end
		if key == "key" and hotkey.names[tonumber(value)] then hotkey.key = tonumber(value) end
		if key == "notify" then hotkey.notify = value ~= "0" end
		if key == "vote" then
			local stars, name = value:match("^([1-5])|(.+)$")
			if name then stats.mine[name] = tonumber(stars) end
		end
		if key == "sets" then sets.made = true end
		if key == "set" then
			local name, rest = value:match("^([^|]+)|(.*)$")
			if name then
				local set = { name = name, names = {} }
				for script in rest:gmatch("[^|]+") do set.names[script] = true end
				sets.list[#sets.list + 1] = set
			end
		end
		if key == "fav" then favorites[value] = true end
		if key == "seen" then seen.names[value], seen.ready = true, true end
		if key == "custom" then
			local hex, result = "(%x%x%x%x%x%x),", {}
			local a, t, b, p, x, round, alpha, name = value:match("^"..hex:rep(5).."(%d+),(%d+),(.+)$")
			if name then
				result = { name = name, accent = tonumber(a, 16), title = tonumber(t, 16), bg = tonumber(b, 16), panel = tonumber(p, 16), text = tonumber(x, 16),
					round = math.min(tonumber(round), 14), oldAlpha = tonumber(alpha) }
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
	season.receive(saved)
	selectStyle(active and findStyle(active) or builtinStyles[1])
	-- общую тему видит тот, кто не выбирал свой стиль, и тот, у кого стоял «Новый год»: сезонных стилей в списке больше нет
	if look.style.season then look.picked = nil end
	if look.style.season or look.style == builtinStyles[1] and not look.picked then season.follow() end
	-- до версии 2.1 непрозрачность хранилась у каждого своего стиля
	clear = clear or look.style.oldAlpha and 100 - look.style.oldAlpha or look.clear.v
	look.clear.v = math.max(0, math.min(80, clear))
end

---------------------------------------- Обновление Script List ----------------------------------------
-- Последняя версия - та, что указана в script_version файла на GitHub. Ставится только по кнопке.

local update = { state = nil, version = nil, data = nil } -- state: "checking", "current", "available", "installing" или ключ ошибки

local function isNewer(version, current)
	-- версия бывает датой 27.07.2026, сравнивать ее нужно с года
	local function key(v) return (v:gsub("^%s*(%d%d?)%.(%d%d?)%.(%d%d%d%d)%s*$", "%3.%2.%1")) end
	local a, b = key(version):gmatch("%d+"), key(current):gmatch("%d+")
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

---- Обновление остальных скриптов. Версия - та, что указана в script_version файла у автора

local fresh = { found = {}, checking = false, checkedAt = nil } -- found - по имени скрипта: { version, data }

-- Работает в потоке, который ее вызвал. Новый поток внутри короткого потока создавать нельзя: когда внешний закончится,
-- сборщик мусора закроет игру (ошибка MoonLoader в luaL_unref)
function checkScripts()
	if fresh.checking or fresh.checkedAt and os.clock() - fresh.checkedAt < 1800 then return end
	fresh.checking = true
	for _, item in ipairs(items) do
		local entry = item.entry
		local url = entry and (entry.url or entry.path and SOURCE..entry.path)
		local installed = item.status == "running" or item.status == "stopped" or item.status == "disabled"
		local current = url and installed and versionOf(readFile(item.path))
		local data = current and fetch(url, 60)
		local version = versionOf(data)
		-- вместо скрипта могла прийти страница ошибки или обрывок
		if version and isNewer(version, current) and data:find(entry.name, 1, true) and loadstring(data) then
			fresh.found[item.name] = { version = toUtf8(version), data = data }
		end
	end
	fresh.checking, fresh.checkedAt = false, os.clock()
	fresh.announce()
end

-- Ставит другой файл скрипта, нынешний остается в moonloader\removed\old. Возвращает ключ ошибки или nil
function fresh.put(item, data)
	local now = readFile(item.path)
	local folder = getWorkingDirectory().."\\removed"
	for _, path in ipairs({ folder, folder.."\\old" }) do if not doesDirectoryExist(path) then createDirectory(path) end end
	-- без копии нынешней версии файл не трогаем
	if not now or not writeFile(folder.."\\old\\"..item.path:match("[^\\/]+$"), now) then return "denied" end
	stopScript(item)
	local written = writeFile(item.path, data)
	if not written then writeFile(item.path, now) end
	if item.status ~= "disabled" then runFile(item, item.path) end
	if not written then return "denied" end
	extra.forget(item.name)
end

-- Прежняя версия остается в moonloader\removed\old. Возвращает ключ ошибки или nil
local function updateScript(item)
	local new = fresh.found[item.name]
	local problem = fresh.put(item, new.data)
	if problem then return problem end
	fresh.found[item.name], extra.hold[item.name] = nil, nil
	settings.changed()
	chat(L"updated":format(item.name, new.version))
end

-- Возвращает версию, которая была до обновления. Новую больше не предлагаем, пока не выйдет следующая
function fresh.rollback(item)
	local old, now = readFile(item.previous.path), readFile(item.path)
	if not old or not loadstring(old) then return "broken" end
	local problem = fresh.put(item, old)
	if problem then return problem end
	local version = toUtf8(versionOf(now) or "")
	if version ~= "" then
		fresh.found[item.name], extra.hold[item.name] = { version = version, data = now }, version
		settings.changed()
	end
	chat(L"rolledback":format(item.name, item.previous.version))
end

-- Есть обновление, от которого игрок не отказывался
function fresh.wanted(item)
	local new = fresh.found[item.name]
	return new ~= nil and extra.hold[item.name] ~= new.version
end

-- Скрипты, для которых есть обновление и которые сейчас ничем не заняты
local function outdated()
	local list = {}
	for _, item in ipairs(items) do
		if fresh.wanted(item) and not isBusy(item.name) and item.status ~= "missing" and item.status ~= "deleted" then list[#list + 1] = item end
	end
	return list
end

-- Один раз за игру пишет в чат, для каких скриптов есть обновления
function fresh.announce()
	if fresh.told then return end
	fresh.told = true
	local names = {}
	for _, item in ipairs(outdated()) do names[#names + 1] = item.name end
	if #names > 0 and hotkey.notify then chat(L"news_ready":format(table.concat(names, ", "), COMMAND)) end
end

local function updateAll()
	local list = outdated()
	for _, item in ipairs(list) do jobs[item.name] = "working" end
	lua_thread.create(function()
		wait(0)
		for _, item in ipairs(list) do
			jobs[item.name] = updateScript(item)
			fileInfo = {}
			scan()
		end
	end)
end

---------------------------------------------- Аватары ----------------------------------------------

-- Ширина и высота PNG или JPEG, nil если картинка не подходит
local function imageSize(data, big) -- big: скриншот, ему можно больше, чем аватару
	if not data or #data < 30 or #data > (big and MAX_FILE * 2 or MAX_FILE) then return nil end
	local function number(at, count)
		local n = 0
		for i = at, at + count - 1 do n = n * 256 + data:byte(i) end
		return n
	end
	local w, h
	if data:sub(1, 8) == "\137PNG\r\n\26\n" and data:sub(13, 16) == "IHDR" then
		w, h = number(17, 4), number(21, 4)
	elseif data:sub(1, 2) == "\255\216" then
		local at = 3
		while at + 8 <= #data and data:byte(at) == 255 do
			local marker = data:byte(at + 1)
			if marker == 255 then
				at = at + 1
			elseif marker >= 0xC0 and marker <= 0xCF and marker ~= 0xC4 and marker ~= 0xC8 and marker ~= 0xCC then
				h, w = number(at + 5, 2), number(at + 7, 2)
				break
			else
				at = at + 2 + number(at + 2, 2)
			end
		end
	end
	if w and math.min(w, h) >= 16 and math.max(w, h) <= (big and 1920 or 1024) then return w, h end
end

local pictures = {} -- по источнику: { texture, u, v } или { failed = время }. u и v - поля, которые обрезаем до квадрата

-- Загружает картинку в фоне, пока она не готова, возвращает пустую таблицу. remote: из репозитория, иначе из папки moonloader
local function getPicture(source, remote, big)
	local picture = pictures[source]
	if picture and not (remote and picture.failed and os.clock() - picture.failed > 60) then return picture end
	picture = {}
	pictures[source] = picture
	lua_thread.create(function()
		wait(0)
		local file = getWorkingDirectory().."\\"..source
		if remote then
			-- у нового аватара новое имя файла, поэтому скачанный уже не устареет
			local folder = configFolder().."\\ScriptList"
			if not doesDirectoryExist(folder) then createDirectory(folder) end
			file = folder.."\\"..source:match("[^/]+$")
			if not imageSize(readFile(file), big) then
				local data = fetch(SOURCE..source, 30)
				if imageSize(data, big) then writeFile(file, data) end
			end
		end
		local w, h = imageSize(readFile(file), big)
		local texture = w and imgui.CreateTextureFromFile(file)
		if not texture or ffi.cast("void*", texture) == nil then -- при ошибке библиотека возвращает пустой указатель, а не nil
			picture.failed = os.clock()
			return
		end
		local side = math.min(w, h)
		picture.w, picture.h, picture.u, picture.v, picture.texture = w, h, (1 - side / w) / 2, (1 - side / h) / 2, texture
	end)
	return picture
end

local function sendFace()
	face.state = "sending"
	lua_thread.create(function()
		local ok, code = pcall(function()
			local data = readFile(getWorkingDirectory().."\\"..face.file)
			if not imageSize(data) then return 415 end
			local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
			return post(submitUrl, ('{"avatar":"%s","author":"%s","nick":"%s"}'):format(base64(data), base64(face.author.v), base64(sampGetPlayerNickname(id) or "")))
		end)
		if not ok then log("Ошибка отправки: "..tostring(code)) end
		face.state = ok and ({ [200] = "facesent", [413] = "badpicture", [415] = "badpicture", [429] = "limit" })[code] or "unsent"
		if face.state == "facesent" then
			face.sentAt = os.clock()
			chat(L"facesent")
		end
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
local TITLE, RAIL, LIST = 36, 62, 254 -- высота заголовка, ширина полосы разделов и колонки со списком

local function applyStyle()
	local s = look.style
	local function split(rgb) return { math.floor(rgb / 65536) % 256 / 255, math.floor(rgb / 256) % 256 / 255, rgb % 256 / 255 } end
	local function mix(a, b, part) return { a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part } end
	local function vec(c, alpha) return imgui.ImVec4(c[1], c[2], c[3], alpha or 1) end
	local function light(c) return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 > 0.55 end
	local function over(c) return light(c) and imgui.ImVec4(0.07, 0.07, 0.07, 1) or imgui.ImVec4(1, 1, 1, 1) end
	local accent, title, bg, panel, text = split(s.accent), split(s.title), split(s.bg), split(s.panel), split(s.text)
	local bright, solid = light(panel), 1 - look.clear.v / 100

	color.accent, color.onAccent = vec(accent), over(accent)
	color.title, color.onTitle = vec(title, solid), over(title)
	color.titleHover = vec(mix(title, light(title) and { 0, 0, 0 } or { 1, 1, 1 }, 0.15))
	color.text, color.muted, color.missing = vec(text), vec(mix(text, panel, 0.38)), vec(mix(text, panel, 0.38))
	color.panel, color.hover, color.selected = vec(panel, solid), vec(mix(panel, text, 0.07)), vec(mix(panel, accent, 0.22))
	color.track, color.border = vec(mix(panel, text, 0.35)), vec(mix(panel, text, 0.16))
	color.disabled, color.deleted = color.muted, color.muted
	color.running = bright and imgui.ImVec4(0.06, 0.48, 0.10, 1) or imgui.ImVec4(0.42, 0.80, 0.37, 1)
	color.stopped = bright and imgui.ImVec4(0.62, 0.36, 0.00, 1) or imgui.ImVec4(0.99, 0.80, 0.30, 1)
	color.danger, color.white, color.none = imgui.ImVec4(0.77, 0.17, 0.11, 1), imgui.ImVec4(1, 1, 1, 1), imgui.ImVec4(0, 0, 0, 0)

	color.snow = light(bg) and { 0.40, 0.60, 0.86 } or { 1, 1, 1 }
	color.drift = light(bg) and imgui.ImVec4(0.72, 0.84, 0.97, 0.95) or imgui.ImVec4(0.93, 0.96, 1, 0.92)
	color.wire = vec(mix(bg, text, 0.45))
	color.grass = light(bg) and { 0.36, 0.66, 0.34 } or { 0.26, 0.55, 0.28 }
	color.firefly = light(bg) and { 0.93, 0.60, 0.05 } or { 1, 0.86, 0.42 }
	color.fallen = imgui.ImVec4(0.45, 0.22, 0.09, 0.95)
	color.rail = vec(mix(bg, light(bg) and { 0.35, 0.45, 0.6 } or { 0, 0, 0 }, light(bg) and 0.14 or 0.35), solid)

	local style = imgui.GetStyle()
	local colors, clr = style.Colors, imgui.Col
	style.WindowRounding, style.ChildWindowRounding = s.round, s.round
	style.FrameRounding, style.GrabRounding, style.ScrollbarRounding = s.round / 2, s.round / 2, 6
	style.WindowPadding, style.FramePadding, style.ItemSpacing = imgui.ImVec2(12, 12), imgui.ImVec2(8, 5), imgui.ImVec2(8, 7)
	style.ScrollbarSize = 10
	colors[clr.Text], colors[clr.TextDisabled] = vec(text), color.muted
	colors[clr.WindowBg], colors[clr.ChildWindowBg] = vec(bg, solid), color.panel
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

-- Картинка со скругленными углами: углы складываем из полосок высотой в одну точку
local function drawPicture(p, size, picture)
	local draw, tint, round = imgui.GetWindowDrawList(), imgui.GetColorU32(color.white), look.style.round
	local function part(inset, top, bottom)
		local function uv(x, y) return imgui.ImVec2(picture.u + x / size * (1 - picture.u * 2), picture.v + y / size * (1 - picture.v * 2)) end
		draw:AddImage(picture.texture, imgui.ImVec2(p.x + inset, p.y + top), imgui.ImVec2(p.x + size - inset, p.y + bottom), uv(inset, top), uv(size - inset, bottom), tint)
	end
	for y = 0, round - 1 do
		local inset = round - math.sqrt(round ^ 2 - (round - y - 0.5) ^ 2)
		part(inset, y, y + 1)
		part(inset, size - y - 1, size - y)
	end
	part(0, round, size - round)
end

-- Аватар автора, а если его нет - плитка с первой буквой имени
local function drawAvatar(author, size)
	local pos, p, path = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), avatars[author:lower()]
	local picture = path and getPicture(path, true)
	if picture and picture.texture then return drawPicture(p, size, picture) end
	rect(p, 0, 0, size, size, color.accent, look.style.round)
	imgui.PushFont(fonts.header)
	local letter = author:match("^[%z\1-\127\194-\244][\128-\191]*") or "?"
	local area = imgui.CalcTextSize(letter)
	textAt(pos.x + (size - area.x) / 2, pos.y + (size - area.y) / 2, color.onAccent, letter)
	imgui.PopFont()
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

-- Звезды в шрифте нет. Каждый треугольник закрывает два луча, вместе получается вся звезда
local function drawStar(center, radius, tint)
	local draw, fill = imgui.GetWindowDrawList(), imgui.GetColorU32(tint)
	local function point(degrees, r)
		local a = math.rad(degrees)
		return imgui.ImVec2(center.x + math.cos(a) * r, center.y + math.sin(a) * r)
	end
	for i = 0, 4 do
		local a = i * 72 - 90
		draw:AddTriangleFilled(point(a - 72, radius), point(a + 72, radius), point(a + 180, radius * 0.382), fill)
	end
end

-- Строка, как в меню параметров Windows: выбранная подсвечена и отмечена полоской слева.
-- note - пометка справа, показываем, только если она помещается. star - звездочка избранного перед текстом, dot - цвет точки состояния, если звездочки нет
local function row(id, text, active, width, tint, note, noteTint, star, dot)
	local pos, p, height = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), 34
	local clicked = imgui.InvisibleButton(id, imgui.ImVec2(width, height))
	local hovered, after = imgui.IsItemHovered(), imgui.GetCursorPos()
	if active or hovered then rect(p, 0, 0, width, height, active and color.selected or color.hover, look.style.round / 2) end
	if active then rect(p, 0, 9, 3, height - 18, color.accent, 1.5) end
	local left = (star or dot) and 30 or 12
	if dot and not star then imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(p.x + 17, p.y + height / 2), 3.5, imgui.GetColorU32(dot), 12) end
	if star then drawStar(imgui.ImVec2(p.x + 18, p.y + height / 2), 7, color.accent) end
	textAt(pos.x + left, pos.y + 7, tint or color.text, text)
	if note and note ~= "" then
		local size = imgui.CalcTextSize(note).x
		if imgui.CalcTextSize(text).x + size + left + 16 <= width then textAt(pos.x + width - size - 8, pos.y + 7, noteTint or color.muted, note) end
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

-- Флаги рисуем сами: полосы сверху вниз, у английского языка флаг Великобритании
local flagStripes = { uk = { { 0, 0.34, 0.72 }, { 1, 0.84, 0 } }, ru = { { 1, 1, 1 }, { 0, 0.22, 0.65 }, { 0.84, 0.17, 0.12 } } }
local function drawFlag(id, x, y, w, h)
	local draw, stripes = imgui.GetWindowDrawList(), flagStripes[id]
	local function tint(r, g, b) return imgui.ImVec4(r, g, b, 1) end
	local p = { x = x, y = y }
	rect(p, -1, -1, w + 2, h + 2, imgui.ImVec4(0, 0, 0, 0.35), 2) -- рамка, чтобы белая полоса не терялась
	if stripes then
		for i, c in ipairs(stripes) do rect(p, 0, (i - 1) * h / #stripes, w, h / #stripes, tint(c[1], c[2], c[3])) end
		return
	end
	local blue, white, red = tint(0, 0.13, 0.41), tint(1, 1, 1), tint(0.78, 0.06, 0.18)
	rect(p, 0, 0, w, h, blue)
	imgui.PushClipRect(imgui.ImVec2(x, y), imgui.ImVec2(x + w, y + h), true)
	for _, line in ipairs({ { white, 4 }, { red, 1.5 } }) do
		local c = imgui.GetColorU32(line[1])
		draw:AddLine(imgui.ImVec2(x - 3, y - 3 * h / w), imgui.ImVec2(x + w + 3, y + h + 3 * h / w), c, line[2])
		draw:AddLine(imgui.ImVec2(x - 3, y + h + 3 * h / w), imgui.ImVec2(x + w + 3, y - 3 * h / w), c, line[2])
	end
	imgui.PopClipRect()
	for _, cross in ipairs({ { white, 6 }, { red, 4 } }) do
		rect(p, 0, (h - cross[2]) / 2, w, cross[2], cross[1])
		rect(p, (w - cross[2]) / 2, 0, cross[2], h, cross[1])
	end
end

-- Ползунок языка: можно нажать на нужный флаг или перетащить бегунок
local slider = { y = nil, at = 0 }
local function languageSlider(width)
	local p, step = imgui.GetCursorScreenPos(), 28
	imgui.InvisibleButton("##language", imgui.ImVec2(width, step * #languages))
	local under = languages[math.max(1, math.min(#languages, math.floor((imgui.GetMousePos().y - p.y) / step) + 1))]
	if imgui.IsItemActive() and under.id ~= cfg.main.lang then setLanguage(under.id) end
	if imgui.IsItemHovered() then imgui.SetTooltip(under.name) end
	local target = 0
	for i, language in ipairs(languages) do if language.id == cfg.main.lang then target = (i - 1) * step end end
	local now = os.clock()
	slider.y = slider.y and slider.y + (target - slider.y) * math.min(1, (now - slider.at) * 16) or target
	slider.at = now
	rect(p, 0, 0, width, step * #languages, color.track, 9)
	rect(p, 2, slider.y + 2, width - 4, step - 4, color.accent, 7)
	for i, language in ipairs(languages) do drawFlag(language.id, math.floor(p.x + width / 2) - 12, math.floor(p.y + (i - 0.5) * step) - 7, 24, 15) end
end

---- Сезонное оформление: снег, лепестки, светлячки или листопад, украшения и дерево. Все рисуем под надписями, нажатиям оно не мешает

season.lights = { { 1, 0.27, 0.27 }, { 1, 0.80, 0.25 }, { 0.30, 0.85, 0.45 }, { 0.35, 0.68, 1 } }
season.petals = { { 0.98, 0.66, 0.78 }, { 1, 0.80, 0.88 }, { 0.94, 0.52, 0.68 } }
season.leaves = { { 0.92, 0.47, 0.14 }, { 0.80, 0.24, 0.13 }, { 0.95, 0.70, 0.20 }, { 0.65, 0.38, 0.15 } }
season.flakes = {}
for i = 1, 80 do
	local size = math.random()
	season.flakes[i] = { x = math.random(), y = math.random(), size = 1 + size * size * 4, speed = 14 + size * 22, phase = math.random() * 6.28 }
end

function season.tint(c, alpha) return imgui.GetColorU32(imgui.ImVec4(c[1], c[2], c[3], alpha)) end

function season.snowy() return season.id == "newyear" or season.id == "winter" end

function season.dot(x, y, radius, c, alpha)
	imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(x, y), radius, season.tint(c, alpha or 1), radius > 12 and 36 or 14)
end

-- Лист или лепесток: ромб вокруг точки, angle - поворот, wide - ширина относительно длины
function season.leaf(x, y, size, angle, wide, c, alpha)
	local draw, tint = imgui.GetWindowDrawList(), season.tint(c, alpha)
	local dx, dy = math.cos(angle) * size, math.sin(angle) * size
	local nx, ny = -dy * wide, dx * wide
	local tip, tail = imgui.ImVec2(x + dx, y + dy), imgui.ImVec2(x - dx, y - dy)
	draw:AddTriangleFilled(tip, imgui.ImVec2(x + nx, y + ny), tail, tint)
	draw:AddTriangleFilled(tip, tail, imgui.ImVec2(x - nx, y - ny), tint)
end

function season.snowflake(x, y, f, alpha, now)
	local draw, tint = imgui.GetWindowDrawList(), season.tint(color.snow, alpha)
	if f.size < 2.6 then return draw:AddCircleFilled(imgui.ImVec2(x, y), f.size, tint, 8) end
	for i = 0, 2 do
		local a = now * 0.5 + f.phase + i * math.pi / 3
		local dx, dy = math.cos(a) * f.size, math.sin(a) * f.size
		draw:AddLine(imgui.ImVec2(x - dx, y - dy), imgui.ImVec2(x + dx, y + dy), tint, 1.2)
	end
end

---- Праздники: сердечки, летучие мыши с тыквами и конфетти с тортом

season.hearts = { { 0.96, 0.36, 0.50 }, { 1, 0.58, 0.70 }, { 0.86, 0.20, 0.36 } }
season.night = { { 1, 0.54, 0.12 }, { 0.62, 0.42, 0.86 }, { 0.80, 0.36, 0.08 } }

function season.heart(x, y, size, c, alpha)
	season.dot(x - size * 0.5, y, size * 0.58, c, alpha)
	season.dot(x + size * 0.5, y, size * 0.58, c, alpha)
	imgui.GetWindowDrawList():AddTriangleFilled(imgui.ImVec2(x - size * 1.02, y + size * 0.26), imgui.ImVec2(x + size * 1.02, y + size * 0.26), imgui.ImVec2(x, y + size * 1.3), season.tint(c, alpha or 1))
end

function season.bat(x, y, size, phase, c, alpha)
	local draw, tint, flap = imgui.GetWindowDrawList(), season.tint(c, alpha), math.sin(os.clock() * 8 + phase) * size * 0.8
	draw:AddTriangleFilled(imgui.ImVec2(x - size * 1.7, y - flap), imgui.ImVec2(x, y - size * 0.35), imgui.ImVec2(x, y + size * 0.45), tint)
	draw:AddTriangleFilled(imgui.ImVec2(x, y - size * 0.35), imgui.ImVec2(x + size * 1.7, y - flap), imgui.ImVec2(x, y + size * 0.45), tint)
	season.dot(x, y, size * 0.4, c, alpha)
end

function season.pumpkin(x, y, radius)
	local dark, glow = { 0.16, 0.07, 0.02 }, 0.75 + 0.25 * math.sin(os.clock() * 3 + x)
	season.dot(x, y - radius * 0.95, radius * 0.22, { 0.35, 0.55, 0.20 })
	season.dot(x - radius * 0.45, y, radius * 0.75, { 0.88, 0.42, 0.08 })
	season.dot(x + radius * 0.45, y, radius * 0.75, { 0.88, 0.42, 0.08 })
	season.dot(x, y, radius * 0.8, { 1, 0.54, 0.12 })
	if radius < 7 then return end
	for _, side in ipairs({ -1, 1 }) do season.dot(x + side * radius * 0.38, y - radius * 0.15, radius * 0.17, { 1, 0.86 * glow, 0.30 }) end
	rect({ x = x, y = y }, -radius * 0.45, radius * 0.28, radius * 0.9, math.max(1.5, radius * 0.16), imgui.ImVec4(dark[1], dark[2], dark[3], 1), 1)
end

-- Полоса сердечек или конфетти внизу окна
function season.scatter()
	local bottom = season.y + season.h
	if season.id == "valentine" then
		for n = 1, math.floor((season.w - 24) / 26) do season.heart(season.x + n * 26, bottom - 10 - 2 * math.sin(n * 1.9), 3.6, season.hearts[n % #season.hearts + 1], 0.95) end
		return
	end
	for n = 1, math.floor((season.w - 24) / 9) do
		season.leaf(season.x + 6 + n * 9, bottom - 5 - 3 * math.abs(math.sin(n * 2.3)), 3.6, n * 1.7, 0.6, season.lights[n % #season.lights + 1], 0.95)
	end
end

-- Торт со свечами. box рисует прямоугольник от середины
function season.cake(cx, top, box)
	local now, cream = os.clock(), { 1, 0.96, 0.90 }
	box(-64, 158, 128, 6, { 0.80, 0.83, 0.90 })
	for _, layer in ipairs({ { -52, 114, 104, 44, { 0.93, 0.48, 0.62 } }, { -35, 76, 70, 38, { 0.55, 0.42, 0.86 } } }) do
		local x, y, w, h, c = unpack(layer)
		box(x, y, w, h, c)
		box(x, y, w, 9, cream)
		for drop = x + 6, x + w - 6, 12 do season.dot(cx + drop, top + y + 9, 4.5, cream) end
		for n = 1, math.floor(w / 17) do season.dot(cx + x + n * 17 - 4, top + y + h - 12, 2.8, season.lights[n % #season.lights + 1]) end
	end
	for n, x in ipairs({ -22, 0, 22 }) do
		box(x - 2, 54, 4, 22, season.lights[n])
		local wind = math.sin(now * 5 + n * 2) * 1.2
		season.dot(cx + x + wind, top + 48, 7, { 1, 0.75, 0.25 }, 0.25)
		season.dot(cx + x + wind, top + 48, 3.4, { 1, 0.80, 0.30 })
	end
end

-- Частицы живут в координатах всего окна, поэтому летят через плитки не прерываясь. Каждая плитка рисует только свои
function season.fall(alpha)
	if not season.on then return end
	local now, pos, id = os.clock(), imgui.GetWindowPos(), season.id
	local right, bottom = pos.x + imgui.GetWindowWidth(), pos.y + imgui.GetWindowHeight()
	local rises = id == "summer" or id == "valentine" -- светлячки и сердечки поднимаются
	local snowy, sway = season.snowy(), id == "autumn" and 30 or id == "spring" and 22 or 14
	for i, f in ipairs(season.flakes) do
		if not snowy and i > 40 then break end -- лепестки и листья крупнее снежинок, их вдвое меньше
		local x = season.x + f.x * season.w + math.sin(now * 0.6 + f.phase) * sway
		local way = (f.y * season.h + now * f.speed * (id == "summer" and 0.45 or 1)) % season.h
		local y = season.y + (rises and season.h - way or way)
		if x > pos.x and x < right and y > pos.y and y < bottom then
			local part = alpha * math.min(1, (season.y + season.h - y) / 60, rises and (y - season.y) / 60 or 1) -- у земли тает
			if snowy then
				season.snowflake(x, y, f, part, now)
			elseif id == "summer" then
				local glow, c = 0.35 + 0.65 * math.abs(math.sin(now * 0.9 + f.phase)), color.firefly
				season.dot(x, y, 2 + f.size * 1.5, c, part * 0.35 * glow)
				season.dot(x, y, 0.8 + f.size * 0.4, c, math.min(1, part * 1.8) * glow)
			elseif id == "valentine" then
				-- сердечко из трех частей: у прозрачного были бы видны стыки, поэтому подмешиваем цвет фона
				local c, back, k = season.hearts[i % #season.hearts + 1], color.panel, math.min(1, part * 1.3)
				season.heart(x, y, 2 + f.size * 0.9, { back.x + (c[1] - back.x) * k, back.y + (c[2] - back.y) * k, back.z + (c[3] - back.z) * k })
			elseif id == "halloween" and i % 3 == 0 then
				season.bat(x, y, 3.5 + f.size, f.phase, season.night[2], math.min(1, part * 1.8))
			elseif id == "birthday" then
				season.leaf(x, y, 2.5 + f.size * 0.6, now * 1.6 + f.phase, 0.65 * (0.3 + 0.7 * math.abs(math.cos(now * 2 + f.phase))), season.lights[i % #season.lights + 1], math.min(1, part * 1.6))
			else
				local spring = id == "spring"
				local list, turn = spring and season.petals or season.leaves, 0.4 + 0.6 * math.abs(math.cos(now * 1.1 + f.phase))
				season.leaf(x, y, 3.5 + f.size * 0.9, now * 0.5 + f.phase, (spring and 0.75 or 0.5) * turn, list[i % #list + 1], math.min(1, part * 1.6))
			end
		end
	end
end

function season.bulb(x, y, radius, n)
	local c = season.lights[n % #season.lights + 1]
	local power = 0.5 + 0.5 * math.sin(os.clock() * 2.6 + n * 1.9)
	season.dot(x, y, radius * 2.2, c, 0.28 * power)
	season.dot(x, y, radius, c, 0.45 + 0.55 * power)
end

function season.flower(x, y, radius, n)
	local c = season.petals[n % #season.petals + 1]
	for i = 0, 4 do
		local a = i * 1.257 - 1.57
		season.dot(x + math.cos(a) * radius, y + math.sin(a) * radius, radius * 0.75, c)
	end
	season.dot(x, y, radius * 0.6, { 1, 0.80, 0.25 })
end

-- Что висит на нити под заголовком
function season.hang(x, y, n)
	local id = season.id
	if id == "newyear" then return season.bulb(x, y + 1, 2.6, n) end
	if id == "spring" then return season.flower(x, y + 1, 2.8, n) end
	if id == "halloween" then return season.pumpkin(x, y + 4, 4.2) end
	if id == "valentine" then return season.heart(x, y + 2, 3.6, season.hearts[n % #season.hearts + 1]) end
	local wind = math.sin(os.clock() * 1.5 + n) * 0.25
	if id == "autumn" then return season.leaf(x + wind * 4, y + 5, 6, 1.57 + wind, 0.5, season.leaves[n % #season.leaves + 1], 1) end
	imgui.GetWindowDrawList():AddTriangleFilled(imgui.ImVec2(x - 6, y), imgui.ImVec2(x + 6, y), imgui.ImVec2(x + wind * 6, y + 10), season.tint(season.lights[n % #season.lights + 1], 0.9))
end

-- Украшение под заголовком: нить с лампочками, цветами, флажками или листьями, а зимой сосульки
function season.top()
	local draw = imgui.GetWindowDrawList()
	if season.id == "winter" then
		for x = RAIL + 4, season.w - 10, 9 do
			local height = 6 + 4 * math.sin(x * 0.9) + 3 * math.sin(x * 0.13)
			if height > 1 then draw:AddTriangleFilled(imgui.ImVec2(season.x + x, season.y), imgui.ImVec2(season.x + x + 7, season.y), imgui.ImVec2(season.x + x + 3.5, season.y + height), imgui.GetColorU32(color.drift)) end
		end
		return
	end
	local spans = math.max(1, math.floor((season.w - RAIL) / 84))
	local step, n = (season.w - RAIL - 12) / spans, 0
	local wire = season.id == "spring" and season.tint(color.grass, 1) or imgui.GetColorU32(color.wire)
	for i = 0, spans - 1 do
		local function point(t) return season.x + RAIL + 6 + (i + t) * step, season.y + 1 + 24 * t * (1 - t) end
		for part = 0, 7 do
			local ax, ay = point(part / 8)
			local bx, by = point((part + 1) / 8)
			draw:AddLine(imgui.ImVec2(ax, ay), imgui.ImVec2(bx, by), wire, 1)
		end
		for _, t in ipairs({ 1 / 6, 1 / 2, 5 / 6 }) do
			local x, y = point(t)
			n = n + 1
			season.hang(x, y, n)
		end
	end
end

-- Низ окна: сугроб, трава или опавшие листья. По углам окна повторяет скругление
function season.ground()
	local p, round, id = imgui.ImVec2(season.x, season.y), look.style.round, season.id
	if id == "valentine" or id == "birthday" then return season.scatter() end
	local fallen = id == "autumn" or id == "halloween"
	local function cutAt(x, width)
		local edge = math.min(x, season.w - x - width)
		return edge < round and round - math.sqrt(round ^ 2 - (round - edge) ^ 2) or 0
	end
	if id == "spring" or id == "summer" then
		local draw, now, bottom = imgui.GetWindowDrawList(), os.clock(), season.y + season.h
		for x = 3, season.w - 4, 5 do
			local base, height = bottom - cutAt(x - 2, 4), 7 + 2.5 * math.sin(x * 1.7) + 2 * math.sin(x * 0.061)
			local bend = math.sin(now * 1.2 + x * 0.05) * 1.8
			draw:AddTriangleFilled(imgui.ImVec2(season.x + x - 2, base), imgui.ImVec2(season.x + x + bend, base - height), imgui.ImVec2(season.x + x + 2, base), season.tint(color.grass, 0.95))
		end
		if id == "spring" then
			for n = 1, math.floor((season.w - 30) / 70) do season.flower(season.x + n * 70 + 14 * math.sin(n * 2.3), bottom - 9, 2.4, n) end
		end
		return
	end
	for x = 0, season.w - 1, 4 do
		local width = math.min(4, season.w - x)
		local height, cut = 5.5 + 2.5 * math.sin(x * 0.021 + 1) + 2 * math.sin(x * 0.057), cutAt(x, width)
		if height > cut then rect(p, x, season.h - height, width, height - cut, fallen and color.fallen or color.drift) end
	end
	if fallen then
		for n = 1, math.floor((season.w - 30) / 17) do
			season.leaf(season.x + n * 17, season.y + season.h - 7 - 2 * math.sin(n * 1.9), 6, math.sin(n * 2.7) * 0.9, 0.5, season.leaves[n % #season.leaves + 1], 1)
		end
	end
end

function season.decorate()
	if not season.on then return end
	season.top()
	season.ground()
end

-- Сколько осталось до Нового года, а после него поздравление. В другие сезоны - ничего
function season.countdown()
	if not season.on or season.id ~= "newyear" then return end
	local now = os.date("*t")
	if now.month == 1 and now.day <= 14 then return L"ny_happy", tostring(now.year) end
	if now.month ~= 12 then return end
	local left = os.time({ year = now.year + 1, month = 1, day = 1, hour = 0 }) - os.time()
	return L"ny_left", L"ny_time":format(math.floor(left / 86400), math.floor(left / 3600) % 24, math.floor(left / 60) % 60, left % 60)
end

season.balls = { { 0, 40 }, { -14, 53 }, { 15, 52 }, { -6, 76 }, { 21, 90 }, { -27, 93 }, { 2, 94 }, { -16, 118 }, { 19, 121 }, { -42, 138 }, { 42, 137 }, { 0, 134 } }

-- Ель: зимой просто в снегу, на Новый год с шарами, звездой и подарками. box рисует прямоугольник от середины дерева
function season.fir(cx, top, box)
	local draw = imgui.GetWindowDrawList()
	box(-8, 146, 16, 18, { 0.42, 0.27, 0.16 })
	for i, layer in ipairs({ { 80, 148, 66 }, { 44, 104, 50 }, { 14, 62, 34 } }) do
		local y1, y2, half = unpack(layer)
		draw:AddTriangleFilled(imgui.ImVec2(cx, top + y1), imgui.ImVec2(cx + half, top + y2), imgui.ImVec2(cx - half, top + y2), season.tint({ 0.07 + i * 0.02, 0.34 + i * 0.06, 0.20 + i * 0.03 }, 1))
		for x = -half + 4, half - 4, 9 do draw:AddCircleFilled(imgui.ImVec2(cx + x, top + y2), 3.4, imgui.GetColorU32(color.drift), 10) end
	end
	if season.id ~= "newyear" then return end
	for _, gift in ipairs({ { -66, 24, 1, 2 }, { 40, 20, 4, 1 } }) do
		local x, size, paper, ribbon = unpack(gift)
		box(x, 164 - size, size, size, season.lights[paper])
		box(x + size / 2 - 2, 164 - size, 4, size, season.lights[ribbon])
		box(x, 162 - size / 2, size, 4, season.lights[ribbon])
	end
	for n, ball in ipairs(season.balls) do season.bulb(cx + ball[1], top + ball[2], 3.2, n) end
	drawStar(imgui.ImVec2(cx, top + 13), 11 + math.sin(os.clock() * 2), imgui.ImVec4(1, 0.82, 0.30, 1))
end

season.crowns = { -- крона: темный и светлый цвет
	spring = { { 0.86, 0.47, 0.62 }, { 0.96, 0.66, 0.78 } },
	summer = { { 0.16, 0.46, 0.22 }, { 0.27, 0.62, 0.30 } },
	autumn = { { 0.74, 0.32, 0.10 }, { 0.90, 0.50, 0.16 } },
	halloween = { { 0.30, 0.18, 0.42 }, { 0.40, 0.25, 0.54 } },
	valentine = { { 0.80, 0.26, 0.42 }, { 0.93, 0.45, 0.58 } },
}

-- Дерево с круглой кроной: весной цветет, летом с яблоками и солнцем, осенью под ним лежат листья
function season.leafy(cx, top, box)
	local id, now = season.id, os.clock()
	local dark, light = unpack(season.crowns[id])
	if id == "summer" then
		local x, y = cx + 48, top + 28
		for i = 0, 7 do
			local a = now * 0.25 + i * math.pi / 4
			imgui.GetWindowDrawList():AddLine(imgui.ImVec2(x + math.cos(a) * 17, y + math.sin(a) * 17), imgui.ImVec2(x + math.cos(a) * 23, y + math.sin(a) * 23), season.tint({ 1, 0.80, 0.25 }, 1), 2)
		end
		season.dot(x, y, 13, { 1, 0.82, 0.28 })
	end
	box(-7, 96, 14, 68, { 0.42, 0.27, 0.16 })
	for _, part in ipairs({ { -31, 82, 27 }, { 31, 82, 27 }, { 0, 92, 30 }, { 0, 52, 37 } }) do season.dot(cx + part[1], top + part[2], part[3], dark) end
	for _, part in ipairs({ { -34, 76, 17 }, { 26, 75, 17 }, { -6, 45, 24 }, { -2, 84, 15 } }) do season.dot(cx + part[1], top + part[2], part[3], light) end
	for n, spot in ipairs({ { -10, 30 }, { 14, 38 }, { -22, 52 }, { 4, 60 }, { 26, 62 }, { -42, 80 }, { -18, 84 }, { 12, 88 }, { 40, 84 }, { -4, 108 } }) do
		local x, y = cx + spot[1], top + spot[2]
		if id == "spring" then
			season.flower(x, y, 3.2, n + 1)
		elseif id == "valentine" then
			season.heart(x, y, 4, { 1, 0.86, 0.90 })
		elseif id == "halloween" then
			if n % 3 == 1 then season.bat(x, y, 6, n, { 0.95, 0.55, 0.20 }, 1) end
		elseif id == "autumn" then
			season.leaf(x, y, 6, n * 1.3, 0.5, season.leaves[n % #season.leaves + 1], 1)
		elseif n % 2 == 0 then
			season.dot(x, y, 4.2, { 0.86, 0.20, 0.16 })
		end
	end
	for n = 1, 9 do
		local x, y = cx - 62 + n * 12.5, top + 161 + math.sin(n * 2.1) * 2
		if id == "spring" then season.leaf(x, y, 3.5, n, 0.7, season.petals[n % #season.petals + 1], 1) end
		if id == "autumn" then season.leaf(x, y, 6.5, math.sin(n * 2.7) * 0.9, 0.5, season.leaves[n % #season.leaves + 1], 1) end
	end
	if id == "halloween" then
		season.pumpkin(cx - 36, top + 151, 16)
		season.pumpkin(cx + 32, top + 154, 12)
	end
end

-- Дерево внизу справа, если там хватает места. center - посередине, когда скрипт не выбран
function season.tree(center)
	if not season.on then return end
	local TREE = 172
	local pos, p, bottom = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetWindowHeight()
	if bottom - pos.y < TREE then return end
	local width = imgui.GetContentRegionAvailWidth()
	local cx, top = p.x + (center and width / 2 or width - 74), p.y + bottom - TREE - pos.y
	local function box(x, y, w, h, c) rect({ x = cx, y = top }, x, y, w, h, imgui.ImVec4(c[1], c[2], c[3], 1), 2) end
	if season.id == "birthday" then return season.cake(cx, top, box) end
	if season.snowy() then season.fir(cx, top, box) else season.leafy(cx, top, box) end
end

-- Плитка с рамкой: снег ложится на ее фон, а надписи остаются сверху
local function beginPanel(id, size)
	imgui.BeginChild(id, size, true)
	season.fall(0.32)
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
	local pos, width, filled = imgui.GetCursorPos(), imgui.GetContentRegionAvailWidth(), search.v ~= ""
	imgui.PushItemWidth(filled and width - 40 or width)
	imgui.InputText("##search", search)
	imgui.PopItemWidth()
	if filled then
		imgui.SameLine()
		if imgui.Button("×##clear", imgui.ImVec2(32, 29)) then search.v = "" end
	else
		local after = imgui.GetCursorPos()
		textAt(pos.x + 10, pos.y + 5, color.muted, L"search")
		imgui.SetCursorPos(after)
	end
end

-- Порядок списка. Возвращает номера в items; nil - обычный порядок по категориям
function extra.sorted()
	if extra.order == "category" then return nil end
	local age, value, order = {}, {}, {}
	for i, entry in ipairs(catalog) do age[entry.name] = i end -- новые скрипты добавляются в конец общего списка
	for i, item in ipairs(items) do
		local data = stats.data[item.name]
		order[i] = i
		if item.status == "deleted" or not item.entry then value[i] = -2
		elseif extra.order == "new" then value[i] = (item.isNew and 1000 or 0) + age[item.name]
		elseif extra.order == "got" then value[i] = data and data.got or -1
		-- одна пятерка не должна обгонять десятки хороших оценок, поэтому добавляем всем три средние
		else value[i] = data and data.votes > 0 and (data.sum + 10.5) / (data.votes + 3) or -1 end
	end
	table.sort(order, function(a, b) if value[a] ~= value[b] then return value[a] > value[b] end return a < b end)
	return order
end

-- Выпадающее меню порядка: строка с нынешним вариантом, под ней все четыре
function extra.drawOrder()
	local pos, p, width, height = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetContentRegionAvailWidth(), 30
	local clicked = imgui.InvisibleButton("##order", imgui.ImVec2(width, height))
	local hovered, after = imgui.IsItemHovered(), imgui.GetCursorPos()
	rect(p, 0, 0, width, height, hovered and color.selected or color.hover, look.style.round / 2)
	textAt(pos.x + 10, pos.y + 5, color.text, L("by_"..extra.order))
	local x, y = p.x + width - 18, p.y + height / 2
	imgui.GetWindowDrawList():AddTriangleFilled(imgui.ImVec2(x - 5, y - 3), imgui.ImVec2(x + 5, y - 3), imgui.ImVec2(x, y + 3), imgui.GetColorU32(color.muted))
	imgui.SetCursorPos(after)
	if clicked then
		imgui.OpenPopup("##orders")
		extra.choosing = true
	end
	if not extra.choosing then return end -- место задаем только открытому меню, иначе оно досталось бы следующему окну
	imgui.SetNextWindowPos(imgui.ImVec2(p.x, p.y + height + 4), imgui.Cond.Always, imgui.ImVec2(0, 0))
	if not imgui.BeginPopup("##orders") then
		extra.choosing = false
		return
	end
	for _, id in ipairs(extra.orders) do
		if row("##by_"..id, L("by_"..id), extra.order == id, width - 24) then
			extra.order = id
			settings.changed()
			imgui.CloseCurrentPopup()
		end
	end
	imgui.EndPopup()
end
-- Строка списка. i - место в items, оно же входит в имя кнопки
function extra.drawItem(i)
	local item = items[i]
	local idle = item.status == "missing" or item.status == "disabled" or item.status == "deleted"
	local note, noteTint, data = item.version, nil, item.entry and stats.data[item.name]
	if extra.order == "rating" then note = data and data.votes > 0 and ("%.1f"):format(data.sum / data.votes) or "" end
	if extra.order == "got" then note = data and tostring(data.got) or "" end
	if item.problem then note, noteTint = L"haserror", color.stopped
	elseif fresh.wanted(item) and item.status ~= "missing" then note, noteTint = L"hasupdate", color.accent
	elseif item.isNew then note, noteTint = L"isnew", color.accent
	elseif item.status == "running" and #item.clash > 0 then note, noteTint = L"hasclash", color.stopped end
	local dot = item.status == "running" and color.running or item.status == "stopped" and color.stopped or color.track
	if row(item.name.."##script"..i, item.name, selected == item.name, imgui.GetContentRegionAvailWidth(), idle and color.muted, note, noteTint, favorites[item.name], dot) then
		selected, confirming = item.name, nil
		if item.isNew then
			item.isNew, seen.names[item.name] = false, true
			settings.changed()
		end
	end
end

-- Скрипты по категориям или одним списком по оценке, скачиваниям и новизне. found: что показывать при поиске, иначе показываем все
local function drawScripts(found)
	local empty, order = true, extra.sorted()
	for _, i in ipairs(order or {}) do
		if not found or found[items[i]] then
			extra.drawItem(i)
			empty = false
		end
	end
	for _, id in ipairs(order and {} or categories) do
		local titled = false
		for i, item in ipairs(items) do
			if item.category == id and (not found or found[item]) then
				if not titled then
					if not empty then imgui.Spacing() end
					colored(color.muted, L(id))
					empty, titled = false, true
				end
				extra.drawItem(i)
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
		if solidButton(L(job and job ~= "unmoved" and "retry" or "download").."##download", imgui.ImVec2(170, 32), color.accent, color.onAccent) then startDownload(entry) end
	elseif listState == "offline" then
		colored(color.stopped, L"offline")
		if imgui.Button(L"retry".."##list", imgui.ImVec2(170, 32)) then loadList() end
	else
		colored(color.muted, L(listState == "ready" and "unavailable" or "checking"))
	end
end

-- Кнопка, которая сначала переспрашивает. Возвращает true после подтверждения
local function askButton(item, id, text, question)
	if confirming == item.name then
		colored(color.stopped, L(question))
		local yes = solidButton(L"yes".."##"..id, imgui.ImVec2(130, 32), color.danger, color.white)
		imgui.SameLine()
		local cancel = imgui.Button(L"cancel".."##"..id, imgui.ImVec2(130, 32))
		if yes or cancel then confirming = nil end
		return yes
	end
	if imgui.Button(L(text).."##ask", imgui.ImVec2(170, 32)) then confirming = item.name end
end

-- Удаленная копия: вернуть или стереть
local function drawCopy(item)
	imgui.Spacing()
	if item.copy.version ~= "" then colored(color.muted, L"copyversion".." "..item.copy.version) end
	if confirming ~= item.name then
		if solidButton(L"restore".."##restore", imgui.ImVec2(170, 32), color.accent, color.onAccent) then startRestore(item) end
		imgui.SameLine()
	end
	if askButton(item, "purge", "purge", "purgeask") then startPurge(item) end
end

-- Причина остановки простыми словами, под ней строка из лога для автора скрипта
local function drawProblem(item)
	local text = item.problem
	if text then
		local lib = text:match("module '(.-)' not found")
		local broken = text:find("near '", 1, true) or text:find("near <", 1, true) or text:find("unfinished", 1, true) or text:find("cannot load incompatible bytecode", 1, true)
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(L"crashed")
		imgui.PopStyleColor()
		wrapped(lib and L"errlib":format(lib) or L(broken and "errfile" or "errcode"))
		if text ~= "" then
			imgui.PushStyleColor(imgui.Col.Text, color.muted)
			wrapped(text:match("([^\\/]+%.luac?:%d+:.*)$") or text)
			imgui.PopStyleColor()
		end
	end
	if solidButton(L(text and "again" or "start").."##again", imgui.ImVec2(170, 32), color.accent, color.onAccent) then startAgain(item) end
	imgui.Separator()
end

local card = { news = nil, shot = nil } -- для какого скрипта раскрыта история версий и какая картинка увеличена

-- История версий. since: только те, что новее этой версии. Возвращает false, если показывать нечего
local function drawNews(item, since)
	local shown = false
	for _, entry in ipairs(news[item.name] or {}) do
		if not since or isNewer(entry.version, since) then
			shown = true
			colored(color.accent, entry.version)
			for line in (translated(entry) or ""):gmatch("[^\r\n]+") do
				line = line:match("^[%s%-]*(.-)%s*$")
				if line ~= "" then wrapped("- "..line) end
			end
		end
	end
	return shown
end

local function drawClash(item)
	if #item.clash == 0 then return end
	imgui.PushStyleColor(imgui.Col.Text, color.stopped)
	for _, v in ipairs(item.clash) do wrapped(v[2] and L"clash":format(v[1], v[2]) or L"clashother":format(v[1])) end
	imgui.PopStyleColor()
end

-- Средняя оценка, число скачиваний и пять звезд, по которым голосуют те, у кого скрипт установлен
local function drawStats(item)
	if not stats.ready or not item.entry then return end
	local data = stats.data[item.name] or { got = 0, votes = 0, sum = 0 }
	local pos, p = imgui.GetCursorPos(), imgui.GetCursorScreenPos()
	drawStar(imgui.ImVec2(p.x + 9, p.y + 11), 8, data.votes > 0 and color.accent or color.track)
	local text = data.votes > 0 and ("%.1f (%d)"):format(data.sum / data.votes, data.votes) or L"novotes"
	textAt(pos.x + 24, pos.y, color.text, text)
	textAt(pos.x + 44 + imgui.CalcTextSize(text).x, pos.y, color.muted, L"gotcount":format(data.got))
	pos.y = pos.y + 28
	if item.status == "running" or item.status == "stopped" or item.status == "disabled" then
		textAt(pos.x, pos.y, color.muted, L"yourvote")
		local left, over = pos.x + imgui.CalcTextSize(L"yourvote").x + 10, nil
		for i = 1, 5 do
			imgui.SetCursorPos(imgui.ImVec2(left + (i - 1) * 26, pos.y - 2))
			if i == 1 then p = imgui.GetCursorScreenPos() end
			if imgui.InvisibleButton("##vote"..i, imgui.ImVec2(26, 26)) and stats.mine[item.name] ~= i then
				stats.note[item.name] = nil
				table.insert(stats.queue, { kind = "vote", name = item.name, stars = i })
			end
			if imgui.IsItemHovered() then over = i end
		end
		for i = 1, 5 do drawStar(imgui.ImVec2(p.x + (i - 1) * 26 + 13, p.y + 13), 9, i <= (over or stats.mine[item.name] or 0) and color.accent or color.track) end
		if stats.note[item.name] then textAt(left + 140, pos.y, color.muted, L(stats.note[item.name])) end
		pos.y = pos.y + 30
	end
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y))
end

-- Картинки в ряд, нажатая раскрывается на всю ширину
local function drawShots(item)
	local ready = false
	for _, path in ipairs(shots[item.name] or {}) do ready = getPicture(path, true, true).texture or ready end
	if not ready then return end
	imgui.Spacing()
	colored(color.muted, L"shots")
	local width, used = imgui.GetContentRegionAvailWidth(), 0
	for i, path in ipairs(shots[item.name]) do
		local picture = getPicture(path, true, true)
		if picture.texture then
			local big = card.shot == path
			local scale = big and math.min(1, width / picture.w) or math.min(110 / picture.h, width / picture.w)
			local w, h = math.max(1, math.floor(picture.w * scale)), math.max(1, math.floor(picture.h * scale))
			if used > 0 and used + 8 + w <= width then
				imgui.SameLine()
				used = used + 8 + w
			else
				used = w
			end
			if big then used = width end
			local p = imgui.GetCursorScreenPos()
			if imgui.InvisibleButton("##shot"..i, imgui.ImVec2(w, h)) then card.shot = not big and path or nil end
			imgui.GetWindowDrawList():AddImage(picture.texture, imgui.ImVec2(p.x, p.y), imgui.ImVec2(p.x + w, p.y + h), imgui.ImVec2(0, 0), imgui.ImVec2(1, 1), imgui.GetColorU32(color.white))
		end
	end
end

local idea = { text = imgui.ImBuffer(1500), kind = "idea", state = nil, sentAt = nil, target = nil } -- state: nil, "sending" или ключ текста, target - скрипт, о котором пишут

-- Последняя ошибка скрипта без папок: в пути видно имя пользователя Windows
function idea.errorOf(item)
	local text = pastErrors[item.name] or pastErrors[item.file]
	if not text then return nil end
	text = text:gsub("%a:[\\/][^:\"'\r\n]*[\\/]", ""):gsub("%.%.%.[^:\"'\r\n]*[\\/]", "")
	if #text > 300 then text = text:sub(1, 300):gsub("[\192-\255][\128-\191]*$", "") end
	return text
end

function idea.about(item)
	page, idea.kind, idea.state = "idea", "bug", nil
	idea.target = { name = item.name, version = item.version, error = idea.errorOf(item) }
end

-- Текст игрока и сведения о скрипте одним сообщением, так его поймет и прежняя версия сервера
function idea.compose()
	local target = idea.kind == "bug" and idea.target
	if not target then return idea.text.v end
	return idea.text.v.."\n\nСкрипт: "..target.name.." "..target.version.."\nScript List: "..thisScript().version.."\nПоследняя ошибка: "..(target.error or "нет в логе")
end

local function drawUpdateScript(item)
	colored(color.accent, L"updateto":format(fresh.found[item.name].version))
	if solidButton(L"update".."##updatescript", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
		startJob(item.name, function() return updateScript(item) end)
	end
	drawNews(item, item.version)
	imgui.Separator()
end

-- Все, что можно сделать со скриптом
local function drawActions(item)
	if item.status == "missing" then
		drawDownload(item.entry)
		if item.copy and not isBusy(item.name) then drawCopy(item) end
	elseif item.status == "deleted" then
		if jobs[item.name] then colored(color.stopped, L(jobs[item.name])) end
		drawCopy(item)
	else
		imgui.Spacing()
		if jobs[item.name] then colored(color.stopped, L(jobs[item.name])) end
		-- у остановленного скрипта кнопка запуска уже есть выше, вместе с причиной
		if item.status == "running" and confirming ~= item.name then
			if solidButton(L"again".."##reload", imgui.ImVec2(170, 32), color.accent, color.onAccent) then startAgain(item) end
			imgui.SameLine()
		end
		if askButton(item, "remove", "remove", "confirm") then startRemoval(item) end
		if item.previous and item.previous.version ~= "" and isNewer(item.version, item.previous.version) and confirming ~= item.name then
			if imgui.Button(L"rollback":format(item.previous.version).."##rollback", imgui.ImVec2(348, 32)) then startJob(item.name, function() return fresh.rollback(item) end) end
		end
	end
end

local boxes = {} -- высота плитки с командами по имени скрипта: фон рисуем раньше текста, поэтому берем ее из прошлого кадра
local function drawCommands(item)
	imgui.Spacing()
	colored(color.muted, L"commands")
	local pos, p, width = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetContentRegionAvailWidth()
	if boxes[item.name] then rect(p, 0, 0, width, boxes[item.name], color.panel, look.style.round) end
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 10))
	for _, command in ipairs(item.commands) do
		imgui.SetCursorPos(imgui.ImVec2(pos.x + 14, imgui.GetCursorPos().y))
		colored(color.accent, command[1])
		imgui.SameLine(140)
		wrapped(translated(command) or "")
	end
	local bottom = imgui.GetCursorPos().y + 3
	boxes[item.name] = math.max(1, bottom - pos.y)
	imgui.SetCursorPos(imgui.ImVec2(pos.x, bottom + 8))
end

---- Отзывы в карточке скрипта и предложение выключить падающий скрипт

stats.draft = { text = imgui.ImBuffer(400), name = nil, note = {}, all = false } -- note - ключ текста под полем, all - показать все отзывы

function stats.drawReviews(item)
	if not item.entry then return end
	local draft, list = stats.draft, stats.reviews and stats.reviews[item.name] or {}
	if draft.name ~= item.name then draft.name, draft.text.v, draft.all = item.name, "", false end
	local owned = submitUrl and stats.ready and (item.status == "running" or item.status == "stopped" or item.status == "disabled")
	if #list == 0 and not owned then return end
	imgui.Spacing()
	colored(color.muted, L"reviews")
	for i, v in ipairs(list) do
		if i > 3 and not draft.all then break end
		local pos, p = imgui.GetCursorPos(), imgui.GetCursorScreenPos()
		colored(color.accent, v.nick)
		local left = imgui.CalcTextSize(v.nick).x + 18
		for star = 1, 5 do drawStar(imgui.ImVec2(p.x + left + (star - 1) * 15, p.y + 11), 6, star <= v.stars and color.accent or color.track) end
		imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 24))
		wrapped(v.text)
	end
	if #list > 3 and not draft.all and imgui.Button(L"allreviews":format(#list).."##allreviews", imgui.ImVec2(210, 30)) then draft.all = true end
	if not owned then return end
	local note = draft.note[item.name]
	if note == "sending" then return colored(color.accent, L"sending") end
	if note == "reviewsent" then return colored(color.running, L"reviewsent") end
	if not stats.mine[item.name] then return colored(color.muted, L"reviewvote") end
	imgui.PushItemWidth(imgui.GetContentRegionAvailWidth() - 138)
	imgui.InputText("##review", draft.text)
	imgui.PopItemWidth()
	imgui.SameLine()
	if imgui.Button(L"send".."##sendreview", imgui.ImVec2(130, 29)) then
		if #draft.text.v:gsub("%s", "") < 5 then
			draft.note[item.name] = "ideaempty"
		else
			draft.note[item.name] = "sending"
			table.insert(stats.queue, { kind = "review", name = item.name, stars = stats.mine[item.name], text = draft.text.v })
		end
	end
	if note then colored(color.stopped, L(note)) end
	imgui.PushStyleColor(imgui.Col.Text, color.muted)
	wrapped(L"reviewhint")
	imgui.PopStyleColor()
end

-- Скрипт упал несколько раз подряд: выключить его или написать автору
function extra.drawAlarm(item)
	local count = extra.deaths[item.name]
	if not count or count < DEATHS then return end
	imgui.PushStyleColor(imgui.Col.Text, color.stopped)
	wrapped(L"crashmany":format(count))
	imgui.PopStyleColor()
	if item.status ~= "disabled" and item.status ~= "missing" and item.status ~= "deleted" then
		if solidButton(L"turnitoff".."##turnitoff", imgui.ImVec2(170, 32), color.danger, color.white) then startSwitch(item) end
		imgui.SameLine()
	end
	if imgui.Button(L"tellauthor".."##tellauthor", imgui.ImVec2(250, 32)) then
		idea.about(item)
		if idea.text.v == "" then idea.text.v = L"crashtext":format(count) end
	end
	imgui.Separator()
end

-- Полоска с объявлением вверху страницы. Крестик прячет ее до следующего объявления
function extra.drawNotice()
	local n = extra.notice
	if not n or extra.closed == n.id then return end
	local pos, p, width = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetContentRegionAvailWidth()
	if extra.height then
		rect(p, 0, 0, width, extra.height, color.selected, look.style.round)
		rect(p, 0, 8, 3, extra.height - 16, color.accent, 1.5)
	end
	imgui.SetCursorPos(imgui.ImVec2(pos.x + 14, pos.y + 9))
	imgui.PushTextWrapPos(pos.x + width - 44)
	imgui.TextUnformatted(translated(n))
	imgui.PopTextWrapPos()
	local bottom = math.max(imgui.GetCursorPos().y + 3, pos.y + 38)
	extra.height = bottom - pos.y
	imgui.SetCursorPos(imgui.ImVec2(pos.x + width - 34, pos.y + 5))
	if imgui.Button("×##closenotice", imgui.ImVec2(28, 28)) then
		extra.closed = n.id
		settings.changed()
	end
	imgui.SetCursorPos(imgui.ImVec2(pos.x, bottom + 10))
end

local function drawDetails()
	extra.drawNotice()
	local item
	for _, v in ipairs(items) do if v.name == selected then item = v end end
	if not item then
		wrapped(L"choose")
		return season.tree(true)
	end

	local pos, busy = imgui.GetCursorPos(), isBusy(item.name)
	local right = pos.x + imgui.GetContentRegionAvailWidth()
	drawAvatar(item.author or item.name, 64)
	imgui.PushFont(fonts.header)
	textAt(pos.x + 78, pos.y, color.text, item.name)
	imgui.PopFont()
	-- состояние, за ним автор
	textAt(pos.x + 78, pos.y + 36, color[item.status], L(item.status))
	if item.author then textAt(pos.x + 78 + imgui.CalcTextSize(L(item.status)).x + 12, pos.y + 36, color.muted, item.author) end
	-- звездочка избранного и выключатель в углу
	imgui.SetCursorPos(imgui.ImVec2(right - 32, pos.y))
	local star = imgui.GetCursorScreenPos()
	if imgui.InvisibleButton("##favorite", imgui.ImVec2(32, 32)) then
		favorites[item.name] = not favorites[item.name] or nil
		settings.changed()
		scannedAt = nil -- порядок в списке обновится в следующем кадре
	end
	drawStar(imgui.ImVec2(star.x + 16, star.y + 16), imgui.IsItemHovered() and 12 or 10, favorites[item.name] and color.accent or color.track)
	if item.status ~= "missing" and item.status ~= "deleted" and not busy then
		imgui.SetCursorPos(imgui.ImVec2(right - 84, pos.y + 5))
		if toggle("##power_"..item.name, item.status ~= "disabled") then startSwitch(item) end
	end
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 80))
	if not busy then
		extra.drawAlarm(item)
		if item.status == "stopped" then drawProblem(item) end
		if fresh.found[item.name] and item.status ~= "missing" and item.status ~= "deleted" then drawUpdateScript(item) end
	end

	wrapped(translated(item.about) or L"unknown")
	if item.note then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(translated(item.note))
		imgui.PopStyleColor()
	end
	drawClash(item)
	drawStats(item)
	if jobs[item.name] == "working" then
		imgui.Spacing()
		colored(color.muted, "...")
	else
		drawActions(item)
	end
	drawShots(item)
	stats.drawReviews(item)
	if #item.commands > 0 then drawCommands(item) end

	imgui.Spacing()
	for _, line in ipairs({ { "version", item.version }, { "file", item.file } }) do
		if line[2] ~= "" then
			colored(color.muted, L(line[1])..":")
			imgui.SameLine()
			imgui.TextUnformatted(line[2])
		end
	end
	imgui.Spacing()
	local history = news[item.name] and #news[item.name] > 0
	if history and imgui.Button(L"changes".."##news", imgui.ImVec2(210, 32)) then card.news = card.news ~= item.name and item.name or nil end
	if item.status ~= "missing" and item.status ~= "deleted" then
		if history then imgui.SameLine() end
		if imgui.Button(L"report".."##report", imgui.ImVec2(230, 32)) then idea.about(item) end
	end
	if history and card.news == item.name then drawNews(item) end
	season.tree()
end

-- Слева список на своей колонке, справа выбранный скрипт прямо на фоне окна
local function drawList()
	imgui.SetCursorPos(imgui.ImVec2(RAIL + 10, TITLE + 16))
	imgui.BeginChild("##scripts", imgui.ImVec2(LIST - 20, -14), false)
		drawSearch()
		extra.drawOrder()
		local count = #outdated()
		if count > 0 and solidButton(L"updateall":format(count).."##updateall", imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32), color.accent, color.onAccent) then updateAll() end
		imgui.Spacing()
		drawScripts(findScripts())
	imgui.EndChild()
	imgui.SetCursorPos(imgui.ImVec2(RAIL + LIST + 22, TITLE + 22))
	imgui.BeginChild("##details", imgui.ImVec2(-20, -14), false)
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

-- Вкладка «Аватар автора»: слева картинки из папки moonloader, справа просмотр и отправка
local function drawFaceFiles()
	colored(color.muted, L"pictures")
	for i, name in ipairs(face.files) do
		if row("##picture"..i, toUtf8(name), face.file == name, imgui.GetContentRegionAvailWidth()) and face.state ~= "sending" then face.file, face.state = name, nil end
	end
	if #face.files == 0 then wrapped(L"nopictures") end
end

local function drawFaceForm()
	if not submitUrl then return wrapped(L(listState == "loading" and "checking" or "closed")) end
	if face.state == "sending" then return colored(color.accent, L"sending") end
	if face.state == "facesent" then return wrapped(L"facesent") end
	wrapped(L"facehint")
	if not face.file then return wrapped(L"pickpicture") end

	local picture = getPicture(face.file)
	if picture.failed then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(L"badpicture")
		imgui.PopStyleColor()
		return
	end
	if not picture.texture then return colored(color.muted, "...") end
	local pos = imgui.GetCursorPos()
	drawPicture(imgui.GetCursorScreenPos(), 96, picture)
	imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 106))
	colored(color.muted, L"facename")
	imgui.PushItemWidth(260)
	imgui.InputText("##author", face.author)
	imgui.PopItemWidth()
	wrapped(L"facesends")
	if face.state then colored(color.stopped, L(face.state)) end
	if face.sentAt and os.clock() - face.sentAt < 60 then
		colored(color.muted, L"ideapause")
	elseif #face.author.v:gsub("%s", "") >= 2 and solidButton(L"send".."##face", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
		sendFace()
	end
end

local function drawSubmit()
	local width = (imgui.GetContentRegionAvailWidth() - 8) / 2
	if tab(L"facescript".."##tab_script", not face.open, width) then face.open = false end
	imgui.SameLine()
	if tab(L"face".."##tab_face", face.open, width) then face.open = true end
	beginPanel("##files", imgui.ImVec2(240, 0))
		if face.open then drawFaceFiles() else drawFiles() end
	imgui.EndChild()
	imgui.SameLine()
	beginPanel("##form", imgui.ImVec2(0, 0))
		if face.open then drawFaceForm() else drawForm() end
	imgui.EndChild()
end

---- Страница «Написать автору»: пожелание или ошибка уходит автору в Discord

local function sendIdea()
	idea.state = "sending"
	lua_thread.create(function()
		local ok, code = pcall(function()
			local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
			return post(submitUrl, ('{"kind":"%s","idea":"%s","nick":"%s"}'):format(idea.kind, base64(idea.compose()), base64(sampGetPlayerNickname(id) or "")))
		end)
		if not ok then log("Ошибка отправки: "..tostring(code)) end
		idea.state = ok and (code == 200 and "ideasent" or code == 429 and "idealimit") or "unsent"
		if idea.state == "ideasent" then
			idea.sentAt, idea.text.v, idea.target = os.clock(), "", nil
			chat(L"ideasent")
		end
	end)
end

local function drawIdea()
	beginPanel("##ideabox", imgui.ImVec2(0, 0))
		wrapped(L"ideahint")
		imgui.Spacing()
		if not submitUrl then
			wrapped(L(listState == "loading" and "checking" or "ideaclosed"))
		elseif idea.state == "sending" then
			colored(color.accent, L"sending")
		else
			for i, id in ipairs{ "idea", "bug" } do
				if i > 1 then imgui.SameLine() end
				if imgui.RadioButton(L("kind_"..id).."##kind", idea.kind == id) then idea.kind = id end
			end
			local target = idea.kind == "bug" and idea.target
			if target then
				colored(color.muted, L"reporton")
				imgui.SameLine()
				colored(color.accent, target.name.." "..target.version)
				imgui.SameLine()
				if imgui.Button(L"reportnot".."##target", imgui.ImVec2(210, 30)) then idea.target = nil end
			end
			imgui.InputTextMultiline("##ideatext", idea.text, imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 200))
			imgui.PushStyleColor(imgui.Col.Text, color.muted)
			if target then wrapped(L(target.error and "reportadds" or "reportclean")) end
			if target and target.error then wrapped(target.error) end
			wrapped(L"ideanick")			imgui.PopStyleColor()
			if idea.state then colored(idea.state == "ideasent" and color.running or color.stopped, L(idea.state)) end
			if idea.sentAt and os.clock() - idea.sentAt < 60 then
				colored(color.muted, L"ideapause")
			elseif #idea.text.v:gsub("%s", "") < 5 then
				colored(color.muted, L"ideaempty")
			elseif solidButton(L"send".."##idea", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
				sendIdea()
			end
		end
		season.tree()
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
	beginPanel("##rules", imgui.ImVec2(250, 0))
		drawRules()
	imgui.EndChild()
	imgui.SameLine()
	beginPanel("##rule", imgui.ImVec2(0, 0))
		drawRule()
	imgui.EndChild()
end

---- «Настройки», вкладка «Оформление»

-- Строка со стилем и его цветами. Возвращает true, если на нее нажали
local function styleRow(id, text, style, active)
	local p, width = imgui.GetCursorScreenPos(), imgui.GetContentRegionAvailWidth()
	local clicked = row(id, text, active, width)
	for n, key in ipairs({ "bg", "panel", "accent" }) do
		local value = toFloat3(style[key]) -- держим сам объект: .v указывает внутрь него
		local c = value.v
		local center, draw = imgui.ImVec2(p.x + width - 58 + n * 15, p.y + 17), imgui.GetWindowDrawList()
		draw:AddCircleFilled(center, 6.5, imgui.GetColorU32(color.track), 20)
		draw:AddCircleFilled(center, 5.5, imgui.GetColorU32(imgui.ImVec4(c[1], c[2], c[3], 1)), 20)
	end
	return clicked and not active
end

local function drawStyleList()
	if styleRow("##byseason", L"byseason", season.styles[season.current()] or builtinStyles[1], look.auto ~= nil) then
		look.picked = nil
		season.follow()
		settings.changed()
	end
	for li, list in ipairs({ builtinStyles, customStyles }) do
		for i, style in ipairs(list) do
			if not style.season and styleRow("##style"..li.."_"..i, styleName(style), style, look.style == style and not look.auto) then
				selectStyle(style)
				look.picked = true
				settings.changed()
			end
		end
	end
	imgui.Spacing()
	if solidButton(L"newstyle".."##add", imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32), color.accent, color.onAccent) then
		local n, copy = 1, {}
		while findStyle(L"mystyle".." "..n) do n = n + 1 end
		for key, value in pairs(look.auto or look.style) do copy[key] = value end -- у общей темы берем обычные цвета
		copy.name, copy.label, look.picked = L"mystyle".." "..n, nil, true
		customStyles[#customStyles + 1] = copy
		selectStyle(copy)
		settings.changed()
	end
end

local function drawStyleEditor()
	local index, style = nil, look.style
	for i, s in ipairs(customStyles) do if s == style then index = i end end
	header(look.auto and L"byseason" or styleName(style))
	if look.auto then
		local now = season.current()
		wrapped(now and L"season_now":format(styleName(season.styles[now])) or L"season_off")
	end
	option(L"winter", L"winter_about", function(right, y)
		imgui.SetCursorPos(imgui.ImVec2(right - 42, y))
		if toggle("##winter", season.on) then look.snow = not season.on settings.changed() end
	end)
	colored(color.muted, L"clear")
	imgui.PushItemWidth(260)
	if imgui.SliderFloat("##clear", look.clear, 0, 80, "%.0f%%") then
		look.clear.v = math.max(0, math.min(80, look.clear.v)) -- Ctrl+щелчок позволяет ввести любое число
		look.changed = true
		settings.changed()
	end
	imgui.PopItemWidth()
	wrapped(L"clear_about")
	imgui.Separator()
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
	imgui.PopItemWidth()

	imgui.Spacing()
	if solidButton(L(look.confirm and "sure" or "delstyle").."##style_delete", imgui.ImVec2(170, 32), color.danger, color.white) then
		if look.confirm then
			table.remove(customStyles, index)
			selectStyle(builtinStyles[1])
			look.picked = true
			settings.changed()
		else
			look.confirm = true
		end
	end
end

local function drawLook()
	beginPanel("##styles", imgui.ImVec2(270, 0))
		drawStyleList()
	imgui.EndChild()
	imgui.SameLine()
	beginPanel("##style", imgui.ImVec2(0, 0))
		drawStyleEditor()
	imgui.EndChild()
end

---- Страница «Настройки»

local function drawGeneral()
	beginPanel("##generalbox", imgui.ImVec2(0, 0))
		option(L"hotkey", L"hotkey_about", function(right, y)
			local text = hotkey.waiting and L"presskey" or hotkey.names[hotkey.key or 0] or L"nokey"
			imgui.SetCursorPos(imgui.ImVec2(right - 180, y - 5))
			if imgui.Button(text.."##hotkey", imgui.ImVec2(180, 32)) then hotkey.waiting, hotkey.bad = not hotkey.waiting, false end
			if hotkey.key and not hotkey.waiting then
				imgui.SetCursorPos(imgui.ImVec2(right - 288, y - 5))
				if imgui.Button(L"clearkey".."##nohotkey", imgui.ImVec2(100, 32)) then hotkey.key = nil settings.changed() end
			end
		end)
		if hotkey.bad then
			local names = {}
			for _, name in pairs(hotkey.names) do names[#names + 1] = name end
			table.sort(names)
			imgui.PushStyleColor(imgui.Col.Text, color.stopped)
			wrapped(L"badkey":format(table.concat(names, ", ")))
			imgui.PopStyleColor()
		end
		option(L"notify", L"notify_about", function(right, y)
			imgui.SetCursorPos(imgui.ImVec2(right - 42, y))
			if toggle("##notify", hotkey.notify) then hotkey.notify = not hotkey.notify settings.changed() end
		end)
		season.tree()
	imgui.EndChild()
end

local sections = { { id = "general", draw = drawGeneral }, { id = "chat", draw = drawChat }, { id = "look", draw = drawLook } }
local section = sections[1]

local function drawSettings()
	local width = (imgui.GetContentRegionAvailWidth() - 8 * (#sections - 1)) / #sections
	for i, v in ipairs(sections) do
		if i > 1 then imgui.SameLine() end
		if tab(L(v.id).."##section_"..v.id, section == v, width) then section = v end
	end
	section.draw()
end

---- Страница «Наборы»: слева наборы, справа скрипты выбранного

local function namesOf(list)
	local names = {}
	for _, item in ipairs(list) do names[#names + 1] = item.name end
	return table.concat(names, ", ")
end

-- Код, по которому друг получит такой же набор
function sets.drawShare(set)
	local names, key = sets.shared(set)
	local code, state = sets.codes[key], sets.share.key == key and sets.share.state
	if not submitUrl then return end
	if code then
		colored(color.muted, L"setcode")
		imgui.SameLine()
		colored(color.accent, code)
		imgui.SameLine()
		if imgui.Button(L"copy".."##copycode", imgui.ImVec2(130, 30)) then
			setClipboardText(code)
			chat(L"codecopied":format(code))
		end
	elseif state == "sending" then
		colored(color.accent, L"sending")
	elseif #names == 0 then
		colored(color.muted, L"shareempty")
	else
		if state then colored(color.stopped, L(state)) end
		if imgui.Button(L"shareset".."##shareset", imgui.ImVec2(200, 32)) then sets.makeCode(set) end
	end
end

-- Поле для кода от друга, под списком наборов
function sets.drawInput()
	if not submitUrl then return end
	imgui.Separator()
	colored(color.muted, L"friendcode")
	local width = imgui.GetContentRegionAvailWidth()
	imgui.PushItemWidth(width - 108)
	imgui.InputText("##setcode", sets.input)
	imgui.PopItemWidth()
	imgui.SameLine()
	if imgui.Button(L"find".."##findset", imgui.ImVec2(100, 29)) and sets.looking ~= "loading" then
		if #sets.cleanCode() == 6 then sets.find() else sets.looking = "codeshort" end
	end
	if sets.looking == "loading" then colored(color.muted, "...")
	elseif sets.looking then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(L(sets.looking))
		imgui.PopStyleColor()
	end
end

-- Набор, найденный по коду: что в нем и что придется скачать
function sets.drawGot()
	header(sets.got.name)
	wrapped(L"gothint")
	imgui.Spacing()
	for _, name in ipairs(sets.got.names) do
		local pos = imgui.GetCursorPos()
		textAt(pos.x, pos.y, color.text, name)
		for _, item in ipairs(items) do if item.name == name then textAt(pos.x + 18 + imgui.CalcTextSize(name).x, pos.y, color[item.status], L(item.status)) end end
		imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 26))
	end
	imgui.Spacing()
	if solidButton(L"acceptset".."##acceptset", imgui.ImVec2(230, 32), color.accent, color.onAccent) then return sets.accept() end
	imgui.SameLine()
	if imgui.Button(L"cancel".."##cancelset", imgui.ImVec2(130, 32)) then sets.got = nil end
end

local function drawSet(set)
	colored(color.muted, L"setname")
	imgui.PushItemWidth(260)
	if imgui.InputText("##setname", sets.name) then
		local name = sets.name.v:gsub("[|\r\n]", ""):match("^%s*(.-)%s*$")
		if name ~= "" then set.name = name settings.changed() end
	end
	imgui.PopItemWidth()

	local on, off = sets.plan(set)
	if sets.busy then
		colored(color.muted, "...")
	elseif #on + #off == 0 then
		colored(color.running, L"setsame")
	else
		if #on > 0 then wrapped(L"turnon".." "..namesOf(on)) end
		if #off > 0 then wrapped(L"turnoff".." "..namesOf(off)) end
		if solidButton(L"applyset".."##applyset", imgui.ImVec2(200, 32), color.accent, color.onAccent) then sets.apply(set) end
	end
	local missing = {}
	for _, item in ipairs(items) do if set.names[item.name] and (item.status == "missing" or item.status == "deleted") then missing[#missing + 1] = item end end
	if #missing > 0 then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(L"setmissing".." "..namesOf(missing))
		imgui.PopStyleColor()
	end
	sets.drawShare(set)
	imgui.Separator()

	colored(color.muted, L"inset")
	for i, item in ipairs(items) do
		if item.status ~= "deleted" and (item.status ~= "missing" or set.names[item.name]) then
			local pos = imgui.GetCursorPos()
			if toggle("##inset"..i, set.names[item.name] or false) then
				set.names[item.name] = not set.names[item.name] or nil
				settings.changed()
			end
			textAt(pos.x + 54, pos.y + 1, color.text, item.name)
			textAt(pos.x + 70 + imgui.CalcTextSize(item.name).x, pos.y + 1, jobs[item.name] and color.stopped or color.muted, isBusy(item.name) and "..." or L(jobs[item.name] or item.status))
			imgui.SetCursorPos(imgui.ImVec2(pos.x, pos.y + 30))
		end
	end

	imgui.Spacing()
	if solidButton(L(sets.confirm and "sure" or "delset").."##delset", imgui.ImVec2(170, 32), color.danger, color.white) then
		if not sets.confirm then
			sets.confirm = true
			return
		end
		for i, v in ipairs(sets.list) do if v == set then table.remove(sets.list, i) break end end
		sets.select(nil)
		settings.changed()
	end
end

local function drawSets()
	sets.make()
	beginPanel("##sets", imgui.ImVec2(250, 0))
		wrapped(L"setshint")
		imgui.Spacing()
		for i, set in ipairs(sets.list) do
			local on, off = sets.plan(set)
			if row("##set"..i, set.name, sets.open == set, imgui.GetContentRegionAvailWidth(), nil, #on + #off == 0 and L"setactive", color.running) then sets.select(set) end
		end
		imgui.Spacing()
		local size = imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32)
		if imgui.Button(L"newset".."##newset", size) then
			local set = { name = L"newset":match("%S+$").." "..(#sets.list + 1), names = {} }
			for _, item in ipairs(items) do if item.status == "running" then set.names[item.name] = true end end
			sets.list[#sets.list + 1] = set
			sets.select(set)
			settings.changed()
		end
		if not sets.busy and #sets.plan() > 0 and imgui.Button(L"enableall".."##enableall", size) then sets.apply() end
		sets.drawInput()
	imgui.EndChild()
	imgui.SameLine()
	beginPanel("##set", imgui.ImVec2(0, 0))
		if sets.got and not sets.open then sets.drawGot() elseif sets.open then drawSet(sets.open) else wrapped(L"pickset") season.tree(true) end
	imgui.EndChild()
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
	{ "2.4.1",
		ru = { "В карточке скрипта можно вернуть версию, которая была до обновления", "Если скрипт несколько раз подряд остановился из-за ошибки, меню предложит выключить его или написать автору", "Отзывы о скриптах: поставьте оценку и напишите пару слов", "Порядок списка: по категориям, оценке, скачиваниям или сначала новые", "Набором можно поделиться: друг вводит код и получает те же скрипты", "Объявления администраторов вверху меню", "Группы VK и Discord на этой странице", "Сезоны и праздники: весна, лето, осень, зима, Новый год, Хэллоуин, День влюбленных и день рождения сервера", "Тему сезона выбирают администраторы, она одна для всех. Свой стиль остается, вернуться к общей теме: «Настройки», вкладка «Оформление»" },
		uk = { "У картці скрипта можна повернути версію, яка була до оновлення", "Якщо скрипт кілька разів поспіль зупинився через помилку, меню запропонує вимкнути його або написати автору", "Відгуки про скрипти: поставте оцінку й напишіть кілька слів", "Порядок списку: за категоріями, оцінкою, завантаженнями або спочатку нові", "Набором можна поділитися: друг вводить код і отримує ті самі скрипти", "Оголошення адміністраторів угорі меню", "Групи VK і Discord на цій сторінці", "Сезони та свята: весна, літо, осінь, зима, Новий рік, Гелловін, День закоханих і день народження сервера", "Тему сезону вибирають адміністратори, вона одна для всіх. Свій стиль лишається, повернутися до спільної теми: «Налаштування», вкладка «Оформлення»" },
		en = { "On the script card you can return to the version you had before the update", "If a script stops because of an error several times in a row, the menu offers to turn it off or tell the author", "Script reviews: rate a script and write a few words", "List order: by category, rating, downloads or newest first", "Share a set: a friend enters the code and gets the same scripts", "Announcements from the administrators on top of the menu", "VK and Discord groups on this page", "Seasons and holidays: spring, summer, autumn, winter, New Year, Halloween, Valentine's Day and the server birthday", "The administrators choose the season theme, it is the same for everyone. Your own style stays, to go back to the shared theme: \"Settings\", \"Appearance\" tab" } },
	{ "2.4.0",
		ru = { "Наборы скриптов: нужные включаются, а остальные выключаются одним нажатием", "Предупреждение, если команду скрипта уже занял другой скрипт", "Сообщение в чате при входе, если есть обновления, и команда /open update", "Клавиша для открытия меню: «Настройки», вкладка «Основное»", "В карточке скрипта: оценка, число скачиваний, скриншоты и история версий", "Кнопка «Сообщить об ошибке» сама добавляет версию скрипта и последнюю ошибку" },
		uk = { "Набори скриптів: потрібні вмикаються, а решта вимикається одним натисканням", "Попередження, якщо команду скрипта вже зайняв інший скрипт", "Повідомлення в чаті при вході, якщо є оновлення, і команда /open update", "Клавіша для відкриття меню: «Налаштування», вкладка «Основне»", "У картці скрипта: оцінка, кількість завантажень, скриншоти та історія версій", "Кнопка «Повідомити про помилку» сама додає версію скрипта й останню помилку" },
		en = { "Script sets: turn on the scripts you need and turn off the rest in one click", "A warning when another script already took the command", "A chat message on login when there are updates, and the /open update command", "A key to open the menu: \"Settings\", \"General\" tab", "On the script card: rating, downloads, screenshots and version history", "The \"Report a bug\" button adds the script version and the last error for you" } },
	{ "2.3.0",
		ru = { "Пока открыто меню, клавиши больше не срабатывают в игре и других скриптах, а чат не открывается" },
		uk = { "Поки відкрите меню, клавіші більше не спрацьовують у грі та інших скриптах, а чат не відкривається" },
		en = { "While the menu is open, keys no longer act in the game and other scripts, and the chat does not open" } },
	{ "2.2.2",
		ru = { "Курсор больше не остается на экране, если скрипт обновился или перезапустился при открытом меню", "На странице «Написать автору» можно выбрать, предложение это или ошибка" },
		uk = { "Курсор більше не залишається на екрані, якщо скрипт оновився або перезапустився при відкритому меню", "На сторінці «Написати автору» можна вибрати, пропозиція це чи помилка" },
		en = { "The cursor no longer stays on the screen when the script is updated or restarted with the menu open", "On the \"Write to the author\" page you can choose a suggestion or a bug" } },
	{ "2.2.1",
		ru = { "Окно меню больше нельзя вытащить за край экрана" },
		uk = { "Вікно меню більше не можна витягнути за край екрана" },
		en = { "The menu window can no longer be dragged off the screen" } },
	{ "2.2",
		ru = { "Новый вид меню: полоса со значками, список по категориям, карточка скрипта", "Кнопка перезапуска у работающих скриптов", "Новогоднее оформление: снег, гирлянда, елка и отсчет до Нового года", "Стиль «Новый год», анимации можно выключить: «Настройки», вкладка «Оформление»", "Флаги в переключателе языка" },
		uk = { "Новий вигляд меню: смуга зі значками, список за категоріями, картка скрипта", "Кнопка перезапуску для скриптів, що працюють", "Новорічне оформлення: сніг, гірлянда, ялинка та відлік до Нового року", "Стиль «Новий рік», анімації можна вимкнути: «Налаштування», вкладка «Оформлення»", "Прапори в перемикачі мови" },
		en = { "New menu design: a bar with icons, a list by category, a script card", "Restart button for running scripts", "New Year look: snow, lights, a tree and a countdown to New Year", "The \"New Year\" style, animations can be turned off: \"Settings\", \"Appearance\" tab", "Flags in the language switch" } },
	{ "2.1",
		ru = { "Аватар автора в карточке скрипта, свой можно отправить из меню", "Обновление установленных скриптов: по одному или все сразу", "Скрипт можно выключить без удаления", "Удаленный скрипт можно восстановить", "Избранные скрипты вверху списка, новые отмечены", "Видно, почему скрипт остановился, и его можно перезапустить", "Прозрачность окна: «Настройки», вкладка «Оформление»" },
		uk = { "Аватар автора в картці скрипта, свій можна надіслати з меню", "Оновлення встановлених скриптів: по одному або всі разом", "Скрипт можна вимкнути без видалення", "Видалений скрипт можна відновити", "Обрані скрипти вгорі списку, нові позначені", "Видно, чому скрипт зупинився, і його можна перезапустити", "Прозорість вікна: «Налаштування», вкладка «Оформлення»" },
		en = { "Author avatars on script cards, send your own from the menu", "Update installed scripts one by one or all at once", "Turn a script off without deleting it", "Restore a deleted script", "Favorite scripts on top of the list, new ones are marked", "See why a script stopped and restart it", "Window transparency: \"Settings\", \"Appearance\" tab" } },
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
	beginPanel("##about", imgui.ImVec2(250, 0))
		local corner = imgui.GetCursorPos()
		logo(imgui.GetCursorScreenPos(), (imgui.GetContentRegionAvailWidth() - 96) / 2, 0, 96)
		imgui.SetCursorPos(imgui.ImVec2(corner.x, corner.y + 106))
		header("Script List")
		for _, line in ipairs({ { "version", thisScript().version }, { "creator", AUTHOR } }) do
			colored(color.muted, L(line[1]))
			colored(color.accent, line[2])
		end
		if extra.links.vk or extra.links.discord then
			imgui.Spacing()
			colored(color.muted, L"groups")
			local both = extra.links.vk and extra.links.discord
			local size = imgui.ImVec2((imgui.GetContentRegionAvailWidth() - (both and 8 or 0)) / (both and 2 or 1), 32)
			if extra.links.vk and solidButton("VK##vk", size, imgui.ImVec4(0, 0.47, 1, 1), color.white) then extra.openLink("vk") end
			if both then imgui.SameLine() end
			if extra.links.discord and solidButton("Discord##discord", size, imgui.ImVec4(0.35, 0.40, 0.95, 1), color.white) then extra.openLink("discord") end
		end
		imgui.Spacing()
		drawUpdate()
		if imgui.Button(L"restart".."##restart", imgui.ImVec2(imgui.GetContentRegionAvailWidth(), 32)) then lua_thread.create(restart) end
		imgui.Spacing()
		wrapped(L"credits")
	imgui.EndChild()
	imgui.SameLine()
	beginPanel("##changes", imgui.ImVec2(0, 0))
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
	{ id = "sets", text = "setspage", draw = drawSets },
	{ id = "submit", text = "suggest", draw = drawSubmit },
	{ id = "idea", text = "ideapage", draw = drawIdea },
	{ id = "settings", text = "settings", draw = drawSettings },
	{ id = "about", text = "aboutpage", draw = drawAbout },
}

-- Полоса у верхнего края окна, скругленная вместе с ним: left и right - какие углы круглые.
-- Полоски не перекрываются: иначе у прозрачного фона видны стыки
local function topBar(p, x, width, height, tint, left, right)
	local round = look.style.round
	for y = 0, round - 1 do
		local inset = round - math.sqrt(round ^ 2 - (round - y - 0.5) ^ 2)
		rect(p, x + (left and inset or 0), y, width - (left and inset or 0) - (right and inset or 0), 1, tint)
	end
	rect(p, x, round, width, height - round, tint)
end

-- Заголовок рисуем сами: стандартный из ImGui не похож на Windows. Окно двигается за любое пустое место
local function drawTitle()
	imgui.SetCursorPos(imgui.ImVec2(0, 0))
	local p, width, round = imgui.GetCursorScreenPos(), imgui.GetWindowWidth(), look.style.round
	topBar(p, RAIL, width - RAIL, TITLE, color.title, false, true)
	local name = L"title".." "..thisScript().version
	textAt(RAIL + 14, 8, color.onTitle, name)
	local left, value = season.countdown()
	if left then
		local text = left.." "..value
		local x = width - 108 - imgui.CalcTextSize(text).x
		if x > RAIL + 40 + imgui.CalcTextSize(name).x then textAt(x, 8, color.onTitle, text) end
	end

	local function button(id, x, tint)
		imgui.SetCursorPos(imgui.ImVec2(x, 0))
		local clicked = imgui.InvisibleButton(id, imgui.ImVec2(46, TITLE - 2))
		local hovered = imgui.IsItemHovered()
		if hovered then rect(p, x, 0, 46, TITLE, tint, x + 46 >= width and round or 0) end
		return clicked, hovered
	end
	local clicked = button("##maximize", width - 92, color.titleHover)
	for _, side in ipairs({ { 0, 0, 10, 1 }, { 0, 9, 10, 1 }, { 0, 1, 1, 8 }, { 9, 1, 1, 8 } }) do
		rect(p, width - 74 + side[1], 13 + side[2], side[3], side[4], color.onTitle)
	end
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

-- Значки разделов. x и y - центр, back - цвет того, на чем нарисован значок
local icons = {}
function icons.list(p, tint)
	for _, c in ipairs({ { -10, -10 }, { 2, -10 }, { -10, 2 }, { 2, 2 } }) do rect(p, c[1], c[2], 8, 8, tint, 2) end
end
function icons.sets(p, tint, back)
	for i = 0, 2 do
		rect(p, -10 + i * 3, -10 + i * 6, 14, 9, back, 3)
		rect(p, -9 + i * 3, -9 + i * 6, 12, 7, tint, 2)
	end
end
function icons.submit(p, tint)
	local draw = imgui.GetWindowDrawList()
	draw:AddTriangleFilled(imgui.ImVec2(p.x, p.y - 11), imgui.ImVec2(p.x + 7, p.y - 3), imgui.ImVec2(p.x - 7, p.y - 3), imgui.GetColorU32(tint))
	rect(p, -1.5, -4, 3, 9, tint)
	for _, side in ipairs({ { -10, 3, 2, 7 }, { 8, 3, 2, 7 }, { -10, 8, 20, 2 } }) do rect(p, side[1], side[2], side[3], side[4], tint) end
end
function icons.idea(p, tint, back)
	local draw = imgui.GetWindowDrawList()
	rect(p, -11, -9, 22, 15, tint, 4)
	draw:AddTriangleFilled(imgui.ImVec2(p.x - 6, p.y + 5), imgui.ImVec2(p.x + 2, p.y + 5), imgui.ImVec2(p.x - 6, p.y + 11), imgui.GetColorU32(tint))
	for x = -5, 5, 5 do draw:AddCircleFilled(imgui.ImVec2(p.x + x, p.y - 1.5), 1.6, imgui.GetColorU32(back), 8) end
end
function icons.settings(p, tint, back)
	local draw = imgui.GetWindowDrawList()
	for i, knob in ipairs({ 4, -5, 2 }) do
		local y = (i - 2) * 7.5
		rect(p, -10, y - 1, 20, 2, tint)
		draw:AddCircleFilled(imgui.ImVec2(p.x + knob, p.y + y), 4.2, imgui.GetColorU32(back), 14)
		draw:AddCircleFilled(imgui.ImVec2(p.x + knob, p.y + y), 3, imgui.GetColorU32(tint), 12)
	end
end
function icons.about(p, tint, back)
	local draw = imgui.GetWindowDrawList()
	draw:AddCircleFilled(imgui.ImVec2(p.x, p.y), 10.5, imgui.GetColorU32(tint), 24)
	draw:AddCircleFilled(imgui.ImVec2(p.x, p.y - 4.5), 1.6, imgui.GetColorU32(back), 8)
	rect(p, -1.2, -1.5, 2.4, 7, back)
end

-- Узкая полоса слева: разделы и язык. Подложка переезжает к выбранному разделу
local rail = { y = nil, at = 0 }
local function drawRail()
	local corner, size, now = imgui.GetWindowPos(), 42, os.clock()
	local x = (RAIL - size) / 2
	logo(corner, (RAIL - 34) / 2, 9, 34)
	local target = 0
	for i, v in ipairs(pages) do if page == v.id then target = 58 + (i - 1) * 50 end end
	rail.y = rail.y and rail.y + (target - rail.y) * math.min(1, (now - rail.at) * 16) or target
	rail.at = now
	rect(corner, x, rail.y, size, size, color.accent, math.min(12, look.style.round * 1.2))
	local marks = { list = #outdated() > 0, about = update.version ~= nil and update.state == "available" }
	for i, v in ipairs(pages) do
		local y = 58 + (i - 1) * 50
		imgui.SetCursorPos(imgui.ImVec2(x, y))
		local clicked = imgui.InvisibleButton("##nav_"..v.id, imgui.ImVec2(size, size))
		local hovered, active = imgui.IsItemHovered(), page == v.id
		if hovered and not active then rect(corner, x, y, size, size, color.hover, math.min(12, look.style.round * 1.2)) end
		if hovered then imgui.SetTooltip(L(v.text)..(marks.about and v.id == "about" and " "..update.version or "")) end
		icons[v.id]({ x = corner.x + RAIL / 2, y = corner.y + y + size / 2 }, active and color.onAccent or hovered and color.text or color.muted, active and color.accent or hovered and color.hover or color.rail)
		-- точка: у раздела есть обновления
		if marks[v.id] then imgui.GetWindowDrawList():AddCircleFilled(imgui.ImVec2(corner.x + x + size - 5, corner.y + y + 5), 5, imgui.GetColorU32(color.danger), 16) end
		if clicked then
			if v.id == "submit" then openSubmit() else page = v.id end
		end
	end
	imgui.SetCursorPos(imgui.ImVec2((RAIL - 38) / 2, math.max(58 + #pages * 50 + 6, imgui.GetWindowHeight() - 104)))
	languageSlider(38)
end

-- Окно двигаем сами: ImGui дал бы вытащить его за край экрана. frame.last - где окно было в прошлом кадре,
-- frame.grab - за какую точку окна его держат мышкой
local function keepOnScreen(w, h)
	local last = frame.last
	if not last then return end
	local x, y, width, height = last.x, last.y, math.min(last.w, w), math.min(last.h, h)
	if frame.grab and imgui.IsMouseDown(0) then
		local mouse = imgui.GetMousePos()
		if mouse.x > -10000 then x, y = mouse.x - frame.grab.x, mouse.y - frame.grab.y end
	else
		frame.grab = nil
	end
	x = math.floor(math.max(0, math.min(x, w - width)))
	y = math.floor(math.max(0, math.min(y, h - height)))
	if x ~= last.x or y ~= last.y then imgui.SetNextWindowPos(imgui.ImVec2(x, y), imgui.Cond.Always, imgui.ImVec2(0, 0)) end
	if width ~= last.w or height ~= last.h then imgui.SetNextWindowSize(imgui.ImVec2(width, height), imgui.Cond.Always) end
end

function imgui.OnDrawFrame()
	if not window.v then
		frame.grab = nil
		return
	end
	if not scannedAt or os.clock() - scannedAt > 1 then scan() end
	season.update()
	if look.changed then
		look.changed = false
		applyStyle()
	end

	local w, h = getScreenResolution()
	if frame.next then
		imgui.SetNextWindowPos(imgui.ImVec2(frame.next[1], frame.next[2]), imgui.Cond.Always, imgui.ImVec2(0, 0))
		imgui.SetNextWindowSize(imgui.ImVec2(frame.next[3], frame.next[4]), imgui.Cond.Always)
		frame.next, frame.grab = nil, nil
	else
		imgui.SetNextWindowSize(imgui.ImVec2(math.min(940, w), math.min(600, h)), imgui.Cond.FirstUseEver)
		imgui.SetNextWindowPos(imgui.ImVec2(w / 2, h / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
		keepOnScreen(w, h)
	end

	local style, flags = imgui.GetStyle(), imgui.WindowFlags
	style.WindowPadding = imgui.ImVec2(0, 0) -- только у главного окна, чтобы заголовок доходил до краев
	-- после ### стоит постоянное имя: при смене языка окно остается на месте
	imgui.Begin(L"title".."###scriptlist18", window, flags.NoTitleBar + flags.NoMove + flags.NoCollapse + flags.NoScrollbar + flags.NoScrollWithMouse)
		style.WindowPadding = imgui.ImVec2(12, 12)
		local corner, width, height, round = imgui.GetWindowPos(), imgui.GetWindowWidth(), imgui.GetWindowHeight(), look.style.round
		frame.last = { x = corner.x, y = corner.y, w = width, h = height }
		-- фон: полоса разделов и колонка списка, внизу слева угол круглый
		topBar(corner, 0, RAIL, height - round, color.rail, true, false)
		for y = 0, round - 1 do
			local inset = round - math.sqrt(round ^ 2 - (y + 0.5) ^ 2)
			rect(corner, inset, height - round + y, RAIL - inset, 1, color.rail)
		end
		rect(corner, RAIL - 1, TITLE, 1, height - TITLE, color.border)
		if page == "list" then
			rect(corner, RAIL, TITLE, LIST, height - TITLE, color.panel)
			rect(corner, RAIL + LIST, TITLE, 1, height - TITLE, color.border)
		end

		season.x, season.y, season.w, season.h = corner.x, corner.y + TITLE, width, height - TITLE
		season.fall(0.45)
		drawTitle()
		season.decorate()
		drawRail()

		-- стек цветов внутри окна обязан вернуться к исходному до EndChild, иначе ImGui закрывает игру
		imgui.PushStyleColor(imgui.Col.ChildWindowBg, color.none)
		for _, v in ipairs(pages) do
			if page == v.id and v.id == "list" then
				v.draw()
				break
			elseif page == v.id then
				imgui.SetCursorPos(imgui.ImVec2(RAIL + 18, TITLE + 16))
				imgui.BeginChild("##content", imgui.ImVec2(-18, -16), false)
					imgui.PushStyleColor(imgui.Col.ChildWindowBg, color.panel)
					extra.drawNotice()
					header(L(v.text))
					v.draw()
					imgui.PopStyleColor()
				imgui.EndChild()
				break
			end
		end
		imgui.PopStyleColor()
		-- окно берут за любое пустое место, но не за кнопку, ползунок или край
		if imgui.IsMouseClicked(0) and imgui.IsRootWindowOrAnyChildHovered() and not imgui.IsAnyItemHovered() and not imgui.IsAnyItemActive() then
			local mouse = imgui.GetMousePos()
			frame.grab = { x = mouse.x - corner.x, y = mouse.y - corner.y }
		end
	imgui.End()
end

-- Esc закрывает меню
function onWindowMessage(message, key, info)
	if hotkey.press(message, key, info) then return consumeWindowMessage(true, true) end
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
if addEventHandler then
	guardKeys(function() return window.v end, function(key) return hotkey.waiting or key == hotkey.key end)
	-- Текст набирают в окне SAMP с полем ввода: игра его уже не слушает, а горячие клавиши других скриптов сработали бы
	addEventHandler("onWindowMessage", function(message, key)
		if message ~= 0x100 or key == 0x1B or key == 0x0D or not isSampAvailable() or not sampIsDialogActive() then return end
		local kind = sampGetCurrentDialogType()
		if kind == 1 or kind == 3 then consumeWindowMessage(false, true) end
	end)
end

-- Курсор окна прячет поток imgui, а он остановится вместе со скриптом
function onScriptTerminate(s)
	if s == thisScript() and imgui.Process then
		imgui.Process = false
		showCursor(false, false)
	end
end

settings.load()
readLog() -- до main, пока лог не дополнился новыми падениями: они придут и сами, через onSystemMessage

-- После перезапуска с открытым меню игра через миг снова показывает курсор, поэтому первые две секунды убираем его и здесь
local freed = { count = 0 }
function freeCursor(open)
	freed.at = freed.at or os.clock()
	if freed.count == 4 or os.clock() - freed.at < 0.5 then return end
	freed.at, freed.count = os.clock(), freed.count + 1
	if open or isPauseMenuActive() or sampIsDialogActive() or sampIsChatInputActive() or sampIsCursorActive() or sampGetCursorMode() ~= 0 then return end
	showCursor(false, false)
end

function hotkey.toggle()
	window.v = not window.v
	hotkey.waiting = false
	if window.v then
		if extra.alarm then page, selected, extra.alarm = "list", extra.alarm, nil end
		fileInfo = {}
		loadList()
	end
end

local function onCommand(param)
	if (param or ""):lower():match("^%s*update%s*$") then
		if #outdated() > 0 then return updateAll() end
		return chat(L(fresh.checkedAt and "noupdates" or "stillchecking"))
	end
	hotkey.toggle()
end

function main()
	if not isSampLoaded() or not isSampfuncsLoaded() then return end
	while not isSampAvailable() do wait(100) end
	if sampRegisterChatCommand(COMMAND, onCommand) == false then
		local busy = COMMAND
		COMMAND = "slist"
		sampRegisterChatCommand(COMMAND, onCommand)
		chat(L"fallback":format(busy, COMMAND))
	end
	chat(L"loaded":format(thisScript().version, COMMAND))
	readLog()
	lua_thread.create(stats.work)
	checkUpdate(true)
	loadList() -- и сразу проверяем версии установленных скриптов
	while true do
		wait(0)
		imgui.Process = window.v
		freeCursor(window.v)
		holdChat(window.v)
		extra.tick()
		-- пока ползунок двигают, файл не трогаем
		if settings.changedAt and os.clock() - settings.changedAt > 0.5 then settings.save() end
	end
end
