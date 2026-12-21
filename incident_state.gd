extends RefCounted

const TICKETS := [
	{"id":"muted", "check":"sound", "title":"На компьютере пропал звук", "category":"Звук и устройства",
	"complaint":"В приложениях ничего не слышно. Помогите вернуть звук.",
	"goal":"Воспроизведите тестовый сигнал в настройках звука.",
	"state":{"sound_on":false},
	"steps":["Откройте настройки звука.", "Включите звук системы.", "Воспроизведите тестовый сигнал."]},
	{"id":"audio_driver", "check":"sound", "title":"Звук включён, но ничего не слышно", "category":"Звук и устройства",
	"complaint":"В приложениях ничего не слышно. Помогите вернуть звук.",
	"goal":"Воспроизведите тестовый сигнал в настройках звука.",
	"state":{"audio_driver":false},
	"steps":["Проверьте аудиоустройство в Диспетчере устройств.", "Обновите учебный драйвер динамиков.", "Воспроизведите тестовый сигнал."]},
	{"id":"word", "title":"Word не отвечает", "category":"Приложения",
	"complaint":"Я открыл Практика.docx, и редактор перестал отвечать. Нужно продолжить работу над документом.",
	"goal":"Снова откройте документ и проверьте, что редактор принимает текст.",
	"state":{"word":"frozen","word_reopened":false},
	"steps":["Выберите зависший Word в Диспетчере задач.", "Нажмите «Снять задачу».", "Снова откройте редактор и проверьте ввод текста."]},
	{"id":"print", "title":"Зависло задание печати", "category":"Звук и устройства",
	"complaint":"Отчёт застрял в очереди печати. Следующий документ тоже не печатается.",
	"goal":"Убедитесь, что зависшее задание исчезло, а следующий документ обработан.",
	"state":{"job_stuck":true,"next_printed":false},
	"steps":["Откройте очередь печати.", "Отмените зависшее задание «Отчёт.pdf».", "Обработайте следующее задание и проверьте очередь."]},
	{"id":"startup", "title":"Лишняя программа запускается вместе с системой", "category":"Приложения",
	"complaint":"При входе в систему сам открывается PhotoCloud. Оставьте остальные программы автозагрузки как есть.",
	"goal":"Проверьте состояние автозапуска PhotoCloud.",
	"state":{"startup_photos":true},
	"steps":["Откройте «Автозагрузка» в Диспетчере задач.", "Выберите PhotoCloud и отключите автозапуск.", "Проверьте состояние автозапуска PhotoCloud."]},
	{"id":"pdf", "title":"PDF открывается не в той программе", "category":"Файлы",
	"complaint":"Памятка.pdf открывается в браузере. Мне нужно, чтобы PDF открывались в программе «Просмотр PDF».",
	"goal":"Повторно откройте Памятка.pdf из папки «Документы».",
	"state":{"pdf_app":"browser"},
	"steps":["Откройте настройки приложений по умолчанию.", "Назначьте «Просмотр PDF» для файлов .pdf.", "Откройте Памятка.pdf в папке «Документы»."]},
	{"id":"notifications", "title":"Браузер присылает лишние уведомления", "category":"Приложения",
	"complaint":"Сайт news.example постоянно присылает уведомления. Оставьте уведомления calendar.example включёнными.",
	"goal":"Проверьте разрешение на уведомления для news.example в браузере.",
	"state":{"news_allowed":true},
	"steps":["Откройте разрешения сайтов в браузере.", "Отключите уведомления для news.example.", "Проверьте разрешение на уведомления."]},
	{"id":"shortcut", "title":"С рабочего стола пропал ярлык", "category":"Файлы",
	"complaint":"Я больше не вижу ярлык «Калькулятор» на рабочем столе. Верните его.",
	"goal":"Запустите «Калькулятор» с рабочего стола.",
	"state":{"calculator_shortcut":false},
	"steps":["Найдите «Калькулятор» в списке установленных приложений.", "Создайте ярлык на рабочем столе.", "Откройте «Калькулятор» с нового ярлыка."]},
	{"id":"keyboard", "title":"Выбрана неправильная раскладка клавиатуры", "category":"Язык и ввод",
	"complaint":"Вместо русских букв в документе получается текст на английском. Верните русскую раскладку.",
	"goal":"В разделе «Язык и ввод» наберите «Привет, мир!» и проверьте ввод.",
	"state":{"language":"ENG"},
	"steps":["Откройте «Язык и ввод» или переключатель раскладки на панели задач.", "Выберите «Русский».", "Наберите контрольный текст и проверьте ввод."]},
	{"id":"airplane", "check":"network", "title":"Не получается выйти в интернет", "category":"Сеть и Интернет", "keywords":"Wi-Fi сайты",
	"complaint":"Браузер не открывает сайты. Проверьте подключение и откройте учебную страницу.",
	"goal":"Откройте lab.example в учебном браузере.",
	"state":{"airplane":true},
	"steps":["Проверьте настройки сети.", "Выключите режим «В самолёте».", "Откройте lab.example в браузере."]},
	{"id":"wifi_off", "check":"network", "title":"Браузер пишет, что нет подключения", "category":"Сеть и Интернет", "keywords":"Wi-Fi сайты",
	"complaint":"Браузер не открывает сайты. Проверьте подключение и откройте учебную страницу.",
	"goal":"Откройте lab.example в учебном браузере.",
	"state":{"wifi":false},
	"steps":["Проверьте настройки сети.", "Включите Wi-Fi.", "Откройте lab.example в браузере."]},
	{"id":"wifi_driver", "check":"network", "title":"Ни один сайт не загружается", "category":"Сеть и Интернет", "keywords":"Wi-Fi сайты",
	"complaint":"Браузер не открывает сайты. Проверьте подключение и откройте учебную страницу.",
	"goal":"Откройте lab.example в учебном браузере.",
	"state":{"wifi_driver":false},
	"steps":["Проверьте сетевой адаптер в Диспетчере устройств.", "Обновите учебный драйвер Wi-Fi.", "Откройте lab.example в браузере."]},
	{"id":"deleted", "title":"Случайно удалил отчёт", "category":"Файлы",
	"complaint":"Я удалил документ Отчёт.docx из папки «Документы». Помогите его вернуть.",
	"goal":"Убедитесь, что Отчёт.docx снова в папке «Документы», открыв документ.",
	"state":{"report_in_trash":true},
	"steps":["Найдите Отчёт.docx в Корзине.", "Выберите «Восстановить».", "Откройте отчёт в папке «Документы»."]}
]

const BASE_STATE := {
	"sound_on":true, "volume":65, "audio_driver":true,
	"word":"running", "word_reopened":true,
	"job_stuck":false, "next_printed":true,
	"startup_photos":false, "startup_calendar":true,
	"pdf_app":"viewer", "news_allowed":false, "calendar_allowed":true,
	"calculator_shortcut":true, "language":"RUS", "wifi":true,
	"airplane":false, "wifi_driver":true, "report_in_trash":false
}

const CHECK_DEPENDENCIES := {
	"sound": ["sound_on", "audio_driver", "volume"],
	"word": ["word", "word_reopened"],
	"print": ["job_stuck", "next_printed"],
	"startup": ["startup_photos", "startup_calendar"],
	"pdf": ["pdf_app"],
	"notifications": ["news_allowed", "calendar_allowed"],
	"shortcut": ["calculator_shortcut"],
	"keyboard": ["language"],
	"network": ["airplane", "wifi", "wifi_driver"],
	"deleted": ["report_in_trash"]
}

var state: Dictionary = BASE_STATE.duplicate()
var ticket: Dictionary = {}
var check_kind := ""
var actions: Array[Dictionary] = []
var status := ""
var checked := false
var completed := false


func start(index: int) -> void:
	ticket = TICKETS[index]
	check_kind = ticket.get("check", ticket.id)
	state = BASE_STATE.duplicate()
	state.merge(ticket.state, true)
	actions.clear()
	status = ""
	checked = false
	completed = false


func is_active() -> bool:
	return not ticket.is_empty() and not completed


func change(key: String, value: Variant, caption: String) -> void:
	if state[key] == value:
		return
	state[key] = value
	if is_active():
		if key in CHECK_DEPENDENCIES[check_kind]:
			checked = false
			status = ""
		log_action(caption)


func check(id: String, input := "") -> bool:
	var passed := false
	match id:
		"sound":
			passed = state.sound_on and state.audio_driver and state.volume > 0
		"word":
			passed = state.word == "running" and state.word_reopened and not input.strip_edges().is_empty()
		"print":
			passed = not state.job_stuck and state.next_printed
		"startup":
			passed = not state.startup_photos and state.startup_calendar
		"pdf":
			passed = state.pdf_app == "viewer"
		"notifications":
			passed = not state.news_allowed and state.calendar_allowed
		"shortcut":
			passed = state.calculator_shortcut
		"keyboard":
			passed = state.language == "RUS" and input.strip_edges() == "Привет, мир!"
		"network":
			passed = state.wifi and state.wifi_driver and not state.airplane
		"deleted":
			passed = not state.report_in_trash
	if is_active() and check_kind == id:
		checked = passed
		status = "Проверка пройдена" if passed else "Сбой сохраняется"
		log_action(status)
	return passed


func log_action(caption: String) -> void:
	if is_active():
		actions.append({"at": Time.get_datetime_string_from_system(), "text": caption})


func finish() -> Dictionary:
	if not is_active():
		return {}
	var success := checked
	var remaining := "" if success else _remaining_condition()
	log_action("Итог: пройдено" if success else "Итог: не пройдено")
	completed = true
	return {
		"ticket_id":ticket.id, "title":ticket.title,
		"at":Time.get_datetime_string_from_system(), "success":success, "remaining":remaining,
	"steps":ticket.steps.duplicate(), "actions":actions.duplicate(true)
	}


func _remaining_condition() -> String:
	match check_kind:
		"sound":
			if not state.sound_on:
				return "Звук системы выключен. Включите его и воспроизведите тестовый сигнал."
			if not state.audio_driver:
				return "Ошибка учебного аудиодрайвера мешает воспроизведению тестового сигнала."
			if state.volume == 0:
				return "Громкость учебных динамиков равна нулю."
		"word":
			if state.word != "running" or not state.word_reopened:
				return "Редактор должен снова открыться и принимать ввод текста."
		"print":
			if state.job_stuck:
				return "Зависшее задание осталось в очереди печати."
			if not state.next_printed:
				return "Следующее задание ещё не обработано."
		"startup":
			if state.startup_photos:
				return "Автозапуск PhotoCloud остаётся включённым."
			if not state.startup_calendar:
				return "Автозапуск календаря должен остаться включённым."
		"pdf":
			if state.pdf_app != "viewer":
				return "Для файлов PDF нужно назначить приложение «Просмотр PDF»."
		"notifications":
			if state.news_allowed:
				return "Уведомления news.example всё ещё разрешены."
			if not state.calendar_allowed:
				return "Уведомления calendar.example должны остаться разрешёнными."
		"shortcut":
			if not state.calculator_shortcut:
				return "На рабочем столе всё ещё нет ярлыка «Калькулятор»."
		"keyboard":
			if state.language != "RUS":
				return "Русская раскладка не выбрана."
		"network":
			if state.airplane:
				return "Режим «В самолёте» включён, поэтому учебная страница недоступна."
			if not state.wifi:
				return "Wi-Fi выключен, поэтому учебная страница недоступна."
			if not state.wifi_driver:
				return "Ошибка учебного драйвера Wi-Fi мешает подключению."
		"deleted":
			if state.report_in_trash:
				return "Отчёт.docx всё ещё находится в Корзине."
	return "Контрольная проверка не пройдена. " + str(ticket.goal)

