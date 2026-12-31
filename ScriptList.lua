script_name("Script List")
script_version("2.3.0")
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
		round = "Скругление углов", clear = "Прозрачность", clear_about = "Действует на все стили. Надписи и кнопки остаются четкими.", delstyle = "Удалить стиль", newyear = "Новый год", winter = "Новогодние анимации", winter_about = "Снег, гирлянда и елка в любом стиле",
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
		round = "Заокруглення кутів", clear = "Прозорість", clear_about = "Діє на всі стилі. Написи й кнопки лишаються чіткими.", delstyle = "Видалити стиль", newyear = "Новий рік", winter = "Новорічні анімації", winter_about = "Сніг, гірлянда та ялинка в будь-якому стилі",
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
		round = "Corner rounding", clear = "Transparency", clear_about = "Works for every style. Text and buttons stay solid.", delstyle = "Delete style", newyear = "New Year", winter = "New Year animations", winter_about = "Snow, lights and a tree in any style",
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
				info = { path = path, name = toUtf8(name), file = toUtf8(file), version = toUtf8(versionOf(code) or ""), about = about and toUtf8(about) }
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
end

function onSystemMessage(text, kind, sender)
	local kinds = { [3] = "error", [5] = "system", [6] = "fatal", [7] = "exception" }
	if not kinds[kind] or sender and sender.id == thisScript().id then return end
	noteMessage(kinds[kind], sender and toUtf8(tostring(sender.name)), toUtf8(tostring(text)))
end

local function readLog()
	local f = io.open(getWorkingDirectory().."\\moonloader.log", "rb")
	if not f then return end
	if f:seek("end") > 300000 then f:seek("end", -300000) else f:seek("set") end
	local text = f:read("*a") or ""
	f:close()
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
	local present, disabled, removed = filesIn(dir), filesIn(dir.."\\disabled"), filesIn(dir.."\\removed")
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

	-- избранные вверху, удаленные внизу, внутри групп порядок прежний
	local order = { {}, {}, {} }
	for _, item in ipairs(items) do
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
		setSubmitUrl(data.submit)
		listState, loadedAt = "ready", os.clock()
		if not seen.ready then
			for _, entry in ipairs(catalog) do seen.names[entry.name] = true end
			seen.ready = true
			settings.changed()
		end
		scan()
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
local function startSwitch(item)
	startJob(item.name, function()
		if item.status == "disabled" then
			local path = moveFile(item.path, "")
			if not path then return "unmoved" end
			runFile(item, path)
			return
		end
		stopScript(item)
		if not moveFile(item.path, "disabled") then
			if item.script then runFile(item, item.path) end
			return "unmoved"
		end
	end)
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
	{ name = "New Year", label = "newyear", accent = 0xF2C14E, title = 0x8E1B26, bg = 0x0E1F1A, panel = 0x17302A, text = 0xF4F8F6, round = 10 }, -- label: название на языке меню
}
local customStyles = {}
-- Новогоднее оформление. look.snow: true или false - выбор игрока, nil - включается само с 15 декабря по 14 января
local winter = { on = false }
function winter.season()
	local now = os.date("*t")
	return now.month == 12 and now.day >= 15 or now.month == 1 and now.day <= 14
end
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

function settings.save()
	settings.changedAt = nil
	local lines = { "style="..(look.auto or look.style).name, ("clear=%d"):format(look.clear.v + 0.5) }
	if look.picked then lines[#lines + 1] = "picked=1" end
	if look.snow ~= nil then lines[#lines + 1] = "snow="..(look.snow and 1 or 0) end
	for _, rule in ipairs(rules) do
		lines[#lines + 1] = ("chat.%s=%d,%d,%06X"):format(rule.id, rule.show and 1 or 0, rule.paint and 1 or 0, rule.color)
	end
	for _, s in ipairs(customStyles) do
		lines[#lines + 1] = ("custom=%06X,%06X,%06X,%06X,%06X,%d,%d,%s"):format(s.accent, s.title, s.bg, s.panel, s.text, s.round, 100, s.name) -- 100: место непрозрачности из версий до 2.1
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
	local active, clear
	for line in text:gmatch("[^\r\n]+") do
		local key, value = line:match("^([%w%.]+)=(.+)$")
		if key == "style" then active = value end
		if key == "clear" then clear = tonumber(value) end
		if key == "picked" then look.picked = true end
		if key == "snow" then look.snow = value == "1" end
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
	selectStyle(active and findStyle(active) or builtinStyles[1])
	-- кто стиль не выбирал, на праздники видит новогодний, а потом снова обычный. look.auto - стиль, к которому вернемся
	if look.style == builtinStyles[1] and not look.picked and winter.season() then
		selectStyle(findStyle("New Year"))
		look.auto = builtinStyles[1]
	end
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
end

-- Прежняя версия остается в moonloader\removed\old. Возвращает ключ ошибки или nil
local function updateScript(item)
	local new, old = fresh.found[item.name], readFile(item.path)
	local folder = getWorkingDirectory().."\\removed"
	for _, path in ipairs({ folder, folder.."\\old" }) do if not doesDirectoryExist(path) then createDirectory(path) end end
	-- без копии прежней версии файл не трогаем
	if not old or not writeFile(folder.."\\old\\"..item.path:match("[^\\/]+$"), old) then return "denied" end
	stopScript(item)
	local written = writeFile(item.path, new.data)
	if not written then writeFile(item.path, old) end
	if item.status ~= "disabled" then runFile(item, item.path) end
	if not written then return "denied" end
	fresh.found[item.name] = nil
	chat(L"updated":format(item.name, new.version))
end

-- Скрипты, для которых есть обновление и которые сейчас ничем не заняты
local function outdated()
	local list = {}
	for _, item in ipairs(items) do
		if fresh.found[item.name] and not isBusy(item.name) and item.status ~= "missing" and item.status ~= "deleted" then list[#list + 1] = item end
	end
	return list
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
local function imageSize(data)
	if not data or #data < 30 or #data > MAX_FILE then return nil end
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
	if w and math.min(w, h) >= 16 and math.max(w, h) <= 1024 then return w, h end
end

local pictures = {} -- по источнику: { texture, u, v } или { failed = время }. u и v - поля, которые обрезаем до квадрата

-- Загружает картинку в фоне, пока она не готова, возвращает пустую таблицу. remote: из репозитория, иначе из папки moonloader
local function getPicture(source, remote)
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
			if not imageSize(readFile(file)) then
				local data = fetch(SOURCE..source, 30)
				if imageSize(data) then writeFile(file, data) end
			end
		end
		local w, h = imageSize(readFile(file))
		local texture = w and imgui.CreateTextureFromFile(file)
		if not texture or ffi.cast("void*", texture) == nil then -- при ошибке библиотека возвращает пустой указатель, а не nil
			picture.failed = os.clock()
			return
		end
		local side = math.min(w, h)
		picture.u, picture.v, picture.texture = (1 - side / w) / 2, (1 - side / h) / 2, texture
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

---- Новогоднее оформление: снег, гирлянда, сугроб и елка. Все рисуем под надписями, нажатиям оно не мешает

winter.lights = { { 1, 0.27, 0.27 }, { 1, 0.80, 0.25 }, { 0.30, 0.85, 0.45 }, { 0.35, 0.68, 1 } }
winter.flakes = {}
for i = 1, 80 do
	local size = math.random()
	winter.flakes[i] = { x = math.random(), y = math.random(), size = 1 + size * size * 4, speed = 14 + size * 22, phase = math.random() * 6.28 }
end

function winter.tint(c, alpha) return imgui.GetColorU32(imgui.ImVec4(c[1], c[2], c[3], alpha)) end

-- Снежинки живут в координатах всего окна, поэтому летят через плитки не прерываясь. Каждая плитка рисует только свои
function winter.snow(alpha)
	if not winter.on then return end
	local draw, now, pos = imgui.GetWindowDrawList(), os.clock(), imgui.GetWindowPos()
	local right, bottom = pos.x + imgui.GetWindowWidth(), pos.y + imgui.GetWindowHeight()
	for _, f in ipairs(winter.flakes) do
		local x = winter.x + f.x * winter.w + math.sin(now * 0.6 + f.phase) * 14
		local y = winter.y + (f.y * winter.h + now * f.speed) % winter.h
		if x > pos.x and x < right and y > pos.y and y < bottom then
			local tint = winter.tint(color.snow, alpha * math.min(1, (winter.y + winter.h - y) / 60)) -- у сугроба тает
			if f.size < 2.6 then
				draw:AddCircleFilled(imgui.ImVec2(x, y), f.size, tint, 8)
			else
				for i = 0, 2 do
					local a = now * 0.5 + f.phase + i * math.pi / 3
					local dx, dy = math.cos(a) * f.size, math.sin(a) * f.size
					draw:AddLine(imgui.ImVec2(x - dx, y - dy), imgui.ImVec2(x + dx, y + dy), tint, 1.2)
				end
			end
		end
	end
end

function winter.bulb(x, y, radius, n)
	local draw, c = imgui.GetWindowDrawList(), winter.lights[n % #winter.lights + 1]
	local power = 0.5 + 0.5 * math.sin(os.clock() * 2.6 + n * 1.9)
	draw:AddCircleFilled(imgui.ImVec2(x, y), radius * 2.2, winter.tint(c, 0.28 * power), 16)
	draw:AddCircleFilled(imgui.ImVec2(x, y), radius, winter.tint(c, 0.45 + 0.55 * power), 12)
end

-- Гирлянда под заголовком и сугроб внизу окна
function winter.decorate()
	if not winter.on then return end
	local draw, spans = imgui.GetWindowDrawList(), math.max(1, math.floor((winter.w - RAIL) / 84))
	local step, wire, n = (winter.w - RAIL - 12) / spans, imgui.GetColorU32(color.wire), 0
	for i = 0, spans - 1 do
		local function point(t) return winter.x + RAIL + 6 + (i + t) * step, winter.y + 1 + 24 * t * (1 - t) end
		for part = 0, 7 do
			local ax, ay = point(part / 8)
			local bx, by = point((part + 1) / 8)
			draw:AddLine(imgui.ImVec2(ax, ay), imgui.ImVec2(bx, by), wire, 1)
		end
		for _, t in ipairs({ 1 / 6, 1 / 2, 5 / 6 }) do
			local x, y = point(t)
			n = n + 1
			winter.bulb(x, y + 1, 2.6, n)
		end
	end

	local p, round = imgui.ImVec2(winter.x, winter.y), look.style.round
	for x = 0, winter.w - 1, 4 do
		local width = math.min(4, winter.w - x)
		local height = 5.5 + 2.5 * math.sin(x * 0.021 + 1) + 2 * math.sin(x * 0.057)
		local edge = math.min(x, winter.w - x - width) -- по углам окна сугроб повторяет скругление
		local cut = edge < round and round - math.sqrt(round ^ 2 - (round - edge) ^ 2) or 0
		if height > cut then rect(p, x, winter.h - height, width, height - cut, color.drift) end
	end
end

-- Сколько осталось до Нового года, а после него поздравление. В другие месяцы - ничего
function winter.countdown()
	local now = os.date("*t")
	if now.month == 1 and now.day <= 14 then return L"ny_happy", tostring(now.year) end
	if now.month ~= 12 then return end
	local left = os.time({ year = now.year + 1, month = 1, day = 1, hour = 0 }) - os.time()
	return L"ny_left", L"ny_time":format(math.floor(left / 86400), math.floor(left / 3600) % 24, math.floor(left / 60) % 60, left % 60)
end

local TREE = 172
-- Елка внизу справа, если там хватает места. center - посередине, когда скрипт не выбран
function winter.tree(center)
	if not winter.on then return end
	local pos, p, bottom = imgui.GetCursorPos(), imgui.GetCursorScreenPos(), imgui.GetWindowHeight()
	if bottom - pos.y < TREE then return end
	local width = imgui.GetContentRegionAvailWidth()
	local draw, cx, top = imgui.GetWindowDrawList(), p.x + (center and width / 2 or width - 74), p.y + bottom - TREE - pos.y
	local function box(x, y, w, h, c) rect({ x = cx, y = top }, x, y, w, h, imgui.ImVec4(c[1], c[2], c[3], 1), 2) end

	box(-8, 146, 16, 18, { 0.42, 0.27, 0.16 })
	for i, layer in ipairs({ { 80, 148, 66 }, { 44, 104, 50 }, { 14, 62, 34 } }) do
		local y1, y2, half = unpack(layer)
		draw:AddTriangleFilled(imgui.ImVec2(cx, top + y1), imgui.ImVec2(cx + half, top + y2), imgui.ImVec2(cx - half, top + y2), winter.tint({ 0.07 + i * 0.02, 0.34 + i * 0.06, 0.20 + i * 0.03 }, 1))
		for x = -half + 4, half - 4, 9 do draw:AddCircleFilled(imgui.ImVec2(cx + x, top + y2), 3.4, imgui.GetColorU32(color.drift), 10) end
	end
	for _, gift in ipairs({ { -66, 24, 1, 2 }, { 40, 20, 4, 1 } }) do
		local x, size, paper, ribbon = unpack(gift)
		box(x, 164 - size, size, size, winter.lights[paper])
		box(x + size / 2 - 2, 164 - size, 4, size, winter.lights[ribbon])
		box(x, 162 - size / 2, size, 4, winter.lights[ribbon])
	end
	for n, ball in ipairs({ { 0, 40 }, { -14, 53 }, { 15, 52 }, { -6, 76 }, { 21, 90 }, { -27, 93 }, { 2, 94 }, { -16, 118 }, { 19, 121 }, { -42, 138 }, { 42, 137 }, { 0, 134 } }) do
		winter.bulb(cx + ball[1], top + ball[2], 3.2, n)
	end
	drawStar(imgui.ImVec2(cx, top + 13), 11 + math.sin(os.clock() * 2), imgui.ImVec4(1, 0.82, 0.30, 1))
end

-- Плитка с рамкой: снег ложится на ее фон, а надписи остаются сверху
local function beginPanel(id, size)
	imgui.BeginChild(id, size, true)
	winter.snow(0.32)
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

-- Скрипты по категориям. found: что показывать при поиске, иначе показываем все
local function drawScripts(found)
	local empty = true
	for _, id in ipairs(categories) do
		local titled = false
		for i, item in ipairs(items) do
			if item.category == id and (not found or found[item]) then
				if not titled then
					if not empty then imgui.Spacing() end
					colored(color.muted, L(id))
					empty, titled = false, true
				end
				local idle = item.status == "missing" or item.status == "disabled" or item.status == "deleted"
				local note, noteTint = item.version, nil
				if item.problem then note, noteTint = L"haserror", color.stopped
				elseif fresh.found[item.name] and item.status ~= "missing" then note, noteTint = L"hasupdate", color.accent
				elseif item.isNew then note, noteTint = L"isnew", color.accent end
				local dot = item.status == "running" and color.running or item.status == "stopped" and color.stopped or color.track
				if row(item.name.."##script"..i, item.name, selected == item.name, imgui.GetContentRegionAvailWidth(), idle and color.muted, note, noteTint, favorites[item.name], dot) then
					selected, confirming = item.name, nil
					if item.isNew then
						item.isNew, seen.names[item.name] = false, true
						settings.changed()
					end
				end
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

local function drawUpdateScript(item)
	colored(color.accent, L"updateto":format(fresh.found[item.name].version))
	if solidButton(L"update".."##updatescript", imgui.ImVec2(170, 32), color.accent, color.onAccent) then
		startJob(item.name, function() return updateScript(item) end)
	end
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

local function drawDetails()
	local item
	for _, v in ipairs(items) do if v.name == selected then item = v end end
	if not item then
		wrapped(L"choose")
		return winter.tree(true)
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
		if item.status == "stopped" then drawProblem(item) end
		if fresh.found[item.name] and item.status ~= "missing" and item.status ~= "deleted" then drawUpdateScript(item) end
	end

	wrapped(translated(item.about) or L"unknown")
	if item.note then
		imgui.PushStyleColor(imgui.Col.Text, color.stopped)
		wrapped(translated(item.note))
		imgui.PopStyleColor()
	end
	if jobs[item.name] == "working" then
		imgui.Spacing()
		colored(color.muted, "...")
	else
		drawActions(item)
	end
	if #item.commands > 0 then drawCommands(item) end

	imgui.Spacing()
	for _, line in ipairs({ { "version", item.version }, { "file", item.file } }) do
		if line[2] ~= "" then
			colored(color.muted, L(line[1])..":")
			imgui.SameLine()
			imgui.TextUnformatted(line[2])
		end
	end
	winter.tree()
end

-- Слева список на своей колонке, справа выбранный скрипт прямо на фоне окна
local function drawList()
	imgui.SetCursorPos(imgui.ImVec2(RAIL + 10, TITLE + 16))
	imgui.BeginChild("##scripts", imgui.ImVec2(LIST - 20, -14), false)
		drawSearch()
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

local idea = { text = imgui.ImBuffer(2000), kind = "idea", state = nil, sentAt = nil } -- state: nil, "sending" или ключ текста

local function sendIdea()
	idea.state = "sending"
	lua_thread.create(function()
		local ok, code = pcall(function()
			local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
			return post(submitUrl, ('{"kind":"%s","idea":"%s","nick":"%s"}'):format(idea.kind, base64(idea.text.v), base64(sampGetPlayerNickname(id) or "")))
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
		winter.tree()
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

local function drawStyleList()
	for li, list in ipairs({ builtinStyles, customStyles }) do
		for i, style in ipairs(list) do
			local p, id = imgui.GetCursorScreenPos(), "##style"..li.."_"..i
			local width = imgui.GetContentRegionAvailWidth()
			if row(id, styleName(style), look.style == style, width) and look.style ~= style then
				selectStyle(style)
				look.picked = true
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
		copy.name, copy.label, look.picked = L"mystyle".." "..n, nil, true
		customStyles[#customStyles + 1] = copy
		selectStyle(copy)
		settings.changed()
	end
end

local function drawStyleEditor()
	local index, style = nil, look.style
	for i, s in ipairs(customStyles) do if s == style then index = i end end
	header(styleName(style))
	option(L"winter", L"winter_about", function(right, y)
		imgui.SetCursorPos(imgui.ImVec2(right - 42, y))
		if toggle("##winter", winter.on) then look.snow = not winter.on settings.changed() end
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
	local left, value = winter.countdown()
	if winter.on and left then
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

		winter.on = look.snow
		if winter.on == nil then winter.on = winter.season() end
		winter.x, winter.y, winter.w, winter.h = corner.x, corner.y + TITLE, width, height - TITLE
		winter.snow(0.45)
		drawTitle()
		winter.decorate()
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
function onWindowMessage(message, key)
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
	guardKeys(function() return window.v end)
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
	sampRegisterChatCommand(COMMAND, function()
		window.v = not window.v
		if window.v then
			fileInfo = {}
			loadList()
		end
	end)
	chat(L"loaded":format(thisScript().version, COMMAND))
	readLog()
	checkUpdate(true)
	while true do
		wait(0)
		imgui.Process = window.v
		freeCursor(window.v)
		holdChat(window.v)
		-- пока ползунок двигают, файл не трогаем
		if settings.changedAt and os.clock() - settings.changedAt > 0.5 then settings.save() end
	end
end
