extends RefCounted

const SimulatedKeyboard = preload("res://simulated_keyboard.gd")

var ui
var messages: Dictionary = {}
var task_tab := "processes"
var browser_tab := "page"
var files_tab := "documents"
var task_selection := -1
var startup_selection := -1
var driver_selection := -1
var print_selection := -1
var file_selection := -1
var permission_selection := -1
var word_text := ""
var keyboard_text := ""
var browser_address := "lab.example"
var browser_page := ""



func _init(desktop: Control) -> void:
	ui = desktop


func reset() -> void:
	messages.clear()
	task_tab = "processes"
	browser_tab = "page"
	files_tab = "documents"
	task_selection = -1
	startup_selection = -1
	driver_selection = -1
	print_selection = -1
	file_selection = -1
	permission_selection = -1
	word_text = ""
	keyboard_text = ""
	browser_address = "lab.example"
	browser_page = ""



func draw(key: String, parent: Control) -> void:
	match key:
		"sound": _sound(parent)
		"network": _network(parent)
		"keyboard": _keyboard(parent)
		"defaults": _defaults(parent)
		"drivers": _drivers(parent)
		"tasks": _tasks(parent)
		"word": _word(parent)
		"print": _printer(parent)
		"browser": _browser(parent)
		"files": _files(parent)
		"calculator": _calculator(parent)
		"viewer": _viewer(parent)
		"report": _report(parent)
	if messages.has(key):
		var message: Array = messages[key]
		ui.notice(parent, message[0], message[1])


func network_available() -> bool:
	var state: Dictionary = ui.lab.state
	return state.wifi and state.wifi_driver and not state.airplane


func _change(key: String, value: Variant, caption: String, window: String) -> void:
	ui.lab.change(key, value, caption)
	messages.erase(window)
	ui.refresh()


func _message(window: String, caption: String, good: bool) -> void:
	messages[window] = [caption, good]
	ui.refresh()


func _setting_layout(root: Control, selected: String) -> VBoxContainer:
	var layout: HBoxContainer = ui.row(root, 22)
	var nav: VBoxContainer = ui.column(layout, 7)
	nav.custom_minimum_size.x = 200
	ui.label(nav, "Параметры системы", 18)
	for item in [
		["sound","Звук"], ["network","Сеть и Интернет"],
		["defaults","Приложения по умолчанию"], ["keyboard","Язык и ввод"],
		["print","Очередь печати"], ["drivers","Диспетчер устройств"]
	]:
		var button: Button = ui.button(nav, item[1], ui.open_window.bind(item[0]), &"Selected" if item[0] == selected else &"Quiet")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var main: VBoxContainer = ui.column(layout, 13)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return main


func _toggle(parent: Control, title: String, status: String, checked: bool, action: Callable, control_name: String) -> void:
	var surface: VBoxContainer = ui.card(parent)
	var row: HBoxContainer = ui.row(surface, 12)
	var detail: VBoxContainer = ui.column(row, 2)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.label(detail, title, 17)
	ui.label(detail, status, 14, ui.SUB, true)
	var control: CheckButton = ui.check_button(row, checked, action, title)
	control.name = control_name
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _sound(parent: Control) -> void:
	var state: Dictionary = ui.lab.state
	var main := _setting_layout(parent, "sound")
	ui.label(main, "Система  /  Звук", 14, ui.SUB)
	ui.heading(main, "Звук")
	var output: VBoxContainer = ui.card(main)
	ui.label(output, "Динамики", 17)
	ui.label(output, "Устройство вывода", 14, ui.SUB)
	_toggle(main, "Звук системы", "Включён" if state.sound_on else "Выключен",
		state.sound_on, _sound_enabled, "SoundEnabled")
	var volume: VBoxContainer = ui.card(main)
	var volume_label: Label = ui.label(volume, "Громкость  %d%%" % state.volume, 15, ui.SUB)
	var slider := HSlider.new()
	slider.name = "Volume"
	slider.max_value = 100
	slider.value = state.volume
	slider.custom_minimum_size.y = 25
	slider.accessibility_name = "Громкость"
	volume.add_child(slider)
	slider.value_changed.connect(func(value: float) -> void:
		ui.lab.change("volume", int(value), "Громкость изменена на %d%%" % int(value))
		volume_label.text = "Громкость  %d%%" % int(value)
		messages.erase("sound")
		if is_instance_valid(ui.tone):
			ui.tone.volume_db = linear_to_db(maxf(0.001, value / 100.0))
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			ui.refresh()
	)
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			ui.refresh()
	)
	var test: Button = ui.button(main, "Воспроизвести тестовый сигнал", _test_sound, &"Primary")
	test.name = "TestSound"


func _sound_enabled(on: bool) -> void:
	if not on:
		ui.tone.stop()
	_change("sound_on", on, "Звук системы %s" % ("включён" if on else "выключен"), "sound")


func _test_sound() -> void:
	var passed: bool = ui.lab.check("sound")
	if passed:
		ui.tone.volume_db = linear_to_db(float(ui.lab.state.volume) / 100.0)
		ui.tone.play()
	_message("sound", "Проверка пройдена. Тестовый сигнал воспроизводится." if passed
		else "Тестовый сигнал не воспроизводится.", passed)


func _network(parent: Control) -> void:
	var main := _setting_layout(parent, "network")
	var state: Dictionary = ui.lab.state
	ui.heading(main, "Сеть и Интернет", "Подключено к учебной сети" if network_available() else "Нет подключения")
	_toggle(main, "Wi-Fi", "Включён" if state.wifi else "Выключен",
		state.wifi, func(on: bool) -> void: _change("wifi", on, "Wi-Fi %s" % ("включён" if on else "выключен"), "network"), "Wifi")
	_toggle(main, "Режим «В самолёте»", "Включён" if state.airplane else "Выключен",
		state.airplane, func(on: bool) -> void: _change("airplane", on, "Режим «В самолёте» %s" % ("включён" if on else "выключен"), "network"), "Airplane")
	ui.button(main, "Открыть браузер", ui.open_window.bind("browser"))


func _keyboard(parent: Control) -> void:
	var main := _setting_layout(parent, "keyboard")
	ui.heading(main, "Язык и ввод")
	ui.label(main, "Активная раскладка", 15, ui.SUB)
	var choices: OptionButton = ui.selector(main, ["Русский", "Английский"],
		0 if ui.lab.state.language == "RUS" else 1, _select_language)
	choices.name = "Language"
	var panel: VBoxContainer = ui.card(main)
	ui.label(panel, "Контрольный текст", 17)
	ui.label(panel, "Наберите «Привет, мир!»", 15, ui.SUB)
	var field := SimulatedKeyboard.new()
	field.placeholder_text = "Введите контрольный текст"
	field.text = keyboard_text
	field.russian = ui.lab.state.language == "RUS"
	field.clear_button_enabled = true
	panel.add_child(field)
	field.name = "KeyboardText"
	field.text_changed.connect(func(value: String) -> void: keyboard_text = value)
	var test: Button = ui.button(main, "Проверить ввод", _test_keyboard, &"Primary")
	test.name = "TestKeyboard"
	field.text_submitted.connect(func(_value: String) -> void: _test_keyboard())


func _select_language(index: int) -> void:
	var language := "RUS" if index == 0 else "ENG"
	_change("language", language, "Выбрана раскладка " + language, "keyboard")


func _test_keyboard() -> void:
	var passed: bool = ui.lab.check("keyboard", keyboard_text)
	_message("keyboard", "Контрольный текст принят." if passed else "Ввод не совпал с контрольным текстом или выбрана другая раскладка.", passed)


func _defaults(parent: Control) -> void:
	var main := _setting_layout(parent, "defaults")
	ui.heading(main, "Приложения по умолчанию")
	var panel: VBoxContainer = ui.card(main)
	ui.label(panel, "Файлы PDF  ·  .pdf", 17)
	ui.label(panel, "Использовать при открытии из папки «Документы»", 14, ui.SUB)
	var selector: OptionButton = ui.selector(panel, ["Просмотр PDF", "Учебный браузер"],
		0 if ui.lab.state.pdf_app == "viewer" else 1, _select_pdf_app)
	selector.name = "DefaultPdfApp"
	ui.button(main, "Открыть папку «Документы»", open_files.bind("documents"))


func _select_pdf_app(index: int) -> void:
	_change("pdf_app", "viewer" if index == 0 else "browser",
		"Изменено приложение для .pdf", "defaults")


func _pick_button(parent: Control, caption: String, chosen: bool, action: Callable, node_name: String) -> Button:
	var button: Button = ui.button(parent, caption, action, &"Selected" if chosen else &"Button")
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.name = node_name
	return button


func _drivers(parent: Control) -> void:
	ui.heading(parent, "Диспетчер устройств", "Выберите устройство, чтобы проверить драйвер.")
	var state: Dictionary = ui.lab.state
	_pick_button(parent, "Динамики  ·  %s" % ("Устройство работает" if state.audio_driver else "Ошибка драйвера"),
		driver_selection == 0, _select_driver.bind(0), "AudioDevice")
	_pick_button(parent, "Адаптер Wi-Fi  ·  %s" % ("Устройство работает" if state.wifi_driver else "Ошибка драйвера"),
		driver_selection == 1, _select_driver.bind(1), "WifiDevice")
	var action: Button = ui.button(parent, "Обновить драйвер", _update_driver, &"Primary")
	action.name = "UpdateDriver"
	action.disabled = driver_selection < 0


func _select_driver(index: int) -> void:
	driver_selection = index
	messages.erase("drivers")
	ui.refresh()


func _update_driver() -> void:
	if driver_selection < 0:
		return
	var audio := driver_selection == 0
	ui.lab.change("audio_driver" if audio else "wifi_driver", true,
		"Обновлён учебный драйвер %s" % ("динамиков" if audio else "адаптера Wi-Fi"))
	_message("drivers", "Учебный драйвер обновлён. Устройство готово к работе.", true)


func _tasks(parent: Control) -> void:
	var layout: HBoxContainer = ui.row(parent, 20)
	var nav: VBoxContainer = ui.column(layout, 7)
	nav.custom_minimum_size.x = 157
	_pick_button(nav, "Процессы", task_tab == "processes", _show_task_tab.bind("processes"), "Processes")
	_pick_button(nav, "Автозагрузка", task_tab == "startup", _show_task_tab.bind("startup"), "Startup")
	var main: VBoxContainer = ui.column(layout, 11)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if task_tab == "startup":
		_startup(main)
		return
	ui.heading(main, "Процессы")
	ui.label(main, "Приложение  /  Состояние", 14, ui.SUB)
	var state: Dictionary = ui.lab.state
	if state.word != "stopped":
		_pick_button(main, "Word  ·  %s" % ("Не отвечает" if state.word == "frozen" else "Работает"),
			task_selection == 0, _select_process.bind(0), "WordProcess")
	_pick_button(main, "Проводник  ·  Работает", task_selection == 1, _select_process.bind(1), "ExplorerProcess")
	_pick_button(main, "Incident Lab  ·  Работает", task_selection == 2, _select_process.bind(2), "LabProcess")
	var end: Button = ui.button(main, "Снять задачу", _end_task, &"Primary")
	end.name = "EndTask"
	end.disabled = task_selection != 0 or state.word == "stopped"


func _show_task_tab(tab: String) -> void:
	task_tab = tab
	messages.erase("tasks")
	ui.refresh()


func _select_process(index: int) -> void:
	task_selection = index
	ui.refresh()


func _end_task() -> void:
	if task_selection != 0:
		return
	ui.lab.change("word", "stopped", "Процесс Word завершён")
	ui.lab.change("word_reopened", false, "Окно Word закрыто")
	ui.dismiss_window("word")
	task_selection = -1
	_message("tasks", "Процесс Word завершён.", true)


func _startup(parent: Control) -> void:
	ui.heading(parent, "Автозагрузка", "Выберите приложение, чтобы изменить его запуск при входе.")
	var state: Dictionary = ui.lab.state
	_pick_button(parent, "PhotoCloud  ·  %s" % ("Включено" if state.startup_photos else "Отключено"),
		startup_selection == 0, _select_startup.bind(0), "PhotoCloud")
	_pick_button(parent, "Календарь  ·  %s" % ("Включено" if state.startup_calendar else "Отключено"),
		startup_selection == 1, _select_startup.bind(1), "CalendarStartup")
	if startup_selection >= 0:
		var on: bool = state.startup_photos if startup_selection == 0 else state.startup_calendar
		var toggle: Button = ui.button(parent, "Отключить" if on else "Включить", _toggle_startup)
		toggle.name = "ToggleStartup"
	var action: Button = ui.button(parent, "Проверить состояние автозапуска", _test_startup, &"Primary")
	action.name = "TestStartup"


func _select_startup(index: int) -> void:
	startup_selection = index
	ui.refresh()


func _toggle_startup() -> void:
	var is_photo := startup_selection == 0
	var key := "startup_photos" if is_photo else "startup_calendar"
	_change(key, not ui.lab.state[key], "Изменена автозагрузка: " + ("PhotoCloud" if is_photo else "Календарь"), "tasks")


func _test_startup() -> void:
	var passed: bool = ui.lab.check("startup")
	_message("tasks", "PhotoCloud отключён. Автозагрузка календаря включена." if passed
		else "Настройки автозапуска пока не соответствуют заявке.", passed)


func open_word() -> void:
	if ui.lab.state.word == "stopped":
		ui.lab.change("word", "running", "Word запущен повторно")
		ui.lab.change("word_reopened", true, "Документ Практика.docx открыт")
		messages.erase("word")
		ui.refresh()
	ui.open_window("word")


func _word(parent: Control) -> void:
	var tools: HBoxContainer = ui.row(parent, 14)
	ui.label(tools, "Файл     Главная     Вставка     Вид", 16, ui.SUB)
	ui.stretch(tools)
	var frozen: bool = ui.lab.state.word == "frozen"
	ui.pill(tools, "Не отвечает" if frozen else "Готов к вводу",
		ui.CREAM if frozen else ui.MINT, ui.AMBER if frozen else ui.GREEN)
	var page: VBoxContainer = ui.card(parent)
	ui.heading(page, "Практическое задание", "Проверка работы текстового редактора")
	ui.label(page, "Рабочая запись", 16, ui.SUB)
	var field := TextEdit.new()
	field.name = "WordText"
	field.custom_minimum_size.y = 133
	field.placeholder_text = "Введите текст"
	field.text = word_text
	field.editable = not frozen
	page.add_child(field)
	field.text_changed.connect(func() -> void: word_text = field.text)
	var action: Button = ui.button(parent, "Проверить ввод", _test_word, &"Primary")
	action.name = "TestWord"
	if frozen:
		ui.notice(parent, "Окно не реагирует на ввод текста.", false)


func _test_word() -> void:
	var passed: bool = ui.lab.check("word", word_text)
	_message("word", "Ввод текста работает." if passed else "Редактор не принял контрольный ввод.", passed)


func _printer(parent: Control) -> void:
	ui.heading(parent, "Очередь печати", "Учебный принтер")
	var state: Dictionary = ui.lab.state
	if state.job_stuck:
		_pick_button(parent, "Отчёт.pdf  ·  Ошибка печати", print_selection == 0,
			_select_print_job.bind(0), "StuckJob")
	_pick_button(parent, "Расписание.pdf  ·  %s" % ("Напечатано" if state.next_printed else "Ожидает"),
		print_selection == 1, _select_print_job.bind(1), "NextJob")
	var actions: HBoxContainer = ui.row(parent)
	var cancel: Button = ui.button(actions, "Отменить задание", _cancel_print)
	cancel.name = "CancelJob"
	cancel.disabled = print_selection != 0 or not state.job_stuck
	var run: Button = ui.button(actions, "Обработать очередь", _test_printer, &"Primary")
	run.name = "ProcessQueue"


func _select_print_job(index: int) -> void:
	print_selection = index
	ui.refresh()


func _cancel_print() -> void:
	print_selection = -1
	_change("job_stuck", false, "Задание Отчёт.pdf отменено", "print")


func _test_printer() -> void:
	if not ui.lab.state.job_stuck:
		ui.lab.change("next_printed", true, "Задание Расписание.pdf напечатано")
	var passed: bool = ui.lab.check("print")
	_message("print", "Расписание.pdf напечатано." if passed else "Следующее задание ожидает устранения ошибки печати.", passed)


func _browser(parent: Control) -> void:
	var tabs: HBoxContainer = ui.row(parent)
	_pick_button(tabs, "Вкладка", browser_tab == "page", _show_browser_tab.bind("page"), "BrowserPage")
	_pick_button(tabs, "Уведомления сайтов", browser_tab == "permissions", _show_browser_tab.bind("permissions"), "BrowserPermissions")
	if browser_tab == "permissions":
		_browser_permissions(parent)
		return
	var address: HBoxContainer = ui.row(parent)
	var field: LineEdit = ui.input_field(address, "Адрес учебной страницы", browser_address)
	field.name = "BrowserAddress"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(value: String) -> void: browser_address = value)
	var open: Button = ui.button(address, "Открыть страницу", _test_browser, &"Primary")
	open.name = "OpenTestPage"
	field.text_submitted.connect(func(_value: String) -> void: _test_browser())
	var page: VBoxContainer = ui.card(parent)
	match browser_page:
		"ready":
			ui.heading(page, "Учебная страница", "lab.example открылась. Подключение работает.")
		"offline":
			ui.heading(page, "Нет подключения", "Учебная страница недоступна.")
		"unknown":
			ui.heading(page, "Страница не найдена", "Введите адрес lab.example.")
		"pdf":
			ui.heading(page, "Памятка.pdf", "PDF открыт во встроенном просмотрщике браузера.")
		_:
			ui.heading(page, "Новая вкладка", "Введите lab.example, чтобы открыть учебную страницу.")


func _show_browser_tab(tab: String) -> void:
	browser_tab = tab
	messages.erase("browser")
	ui.refresh()


func _test_browser() -> void:
	var address := browser_address.strip_edges().to_lower().trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	if address != "lab.example":
		browser_page = "unknown"
	else:
		browser_page = "ready" if ui.lab.check("network") else "offline"
	ui.refresh()


func _browser_permissions(parent: Control) -> void:
	ui.heading(parent, "Разрешения на уведомления", "Выберите сайт, чтобы изменить его разрешение.")
	var state: Dictionary = ui.lab.state
	_pick_button(parent, "news.example  ·  %s" % ("Разрешено" if state.news_allowed else "Заблокировано"),
		permission_selection == 0, _pick_site.bind(0), "NewsSite")
	_pick_button(parent, "calendar.example  ·  %s" % ("Разрешено" if state.calendar_allowed else "Заблокировано"),
		permission_selection == 1, _pick_site.bind(1), "CalendarSite")
	if permission_selection >= 0:
		var allowed: bool = state.news_allowed if permission_selection == 0 else state.calendar_allowed
		var toggle: Button = ui.button(parent, "Заблокировать" if allowed else "Разрешить", _toggle_site)
		toggle.name = "ToggleSite"
	var test: Button = ui.button(parent, "Проверить разрешения", _test_permissions, &"Primary")
	test.name = "TestPermissions"


func _pick_site(index: int) -> void:
	permission_selection = index
	ui.refresh()


func _toggle_site() -> void:
	var news := permission_selection == 0
	var key := "news_allowed" if news else "calendar_allowed"
	_change(key, not ui.lab.state[key], "Изменено разрешение уведомлений: " + ("news.example" if news else "calendar.example"), "browser")


func _test_permissions() -> void:
	var passed: bool = ui.lab.check("notifications")
	_message("browser", "news.example заблокирован. Разрешение calendar.example сохранено." if passed
		else "Разрешения пока не соответствуют заявке.", passed)


func open_files(tab: String) -> void:
	files_tab = tab
	file_selection = -1
	messages.erase("files")
	ui.open_window("files")


func _files(parent: Control) -> void:
	var layout: HBoxContainer = ui.row(parent, 21)
	var nav: VBoxContainer = ui.column(layout, 7)
	nav.custom_minimum_size.x = 170
	for item in [["documents","Документы"],["apps","Приложения"],["trash","Корзина"]]:
		_pick_button(nav, item[1], files_tab == item[0], open_files.bind(item[0]), "Files_" + item[0])
	var main: VBoxContainer = ui.column(layout, 11)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match files_tab:
		"documents":
			ui.heading(main, "Документы")
			_pick_button(main, "Практика.docx", false, open_word, "PracticeFile")
			_pick_button(main, "Памятка.pdf", false, _open_pdf, "PdfFile")
			if not ui.lab.state.report_in_trash:
				_pick_button(main, "Отчёт.docx", false, _open_report, "ReportFile")
		"apps":
			ui.heading(main, "Установленные приложения")
			_pick_button(main, "Калькулятор", file_selection == 0, _select_file, "CalculatorApp")
			var shortcut: Button = ui.button(main, "Создать ярлык на рабочем столе", _create_shortcut, &"Primary")
			shortcut.name = "CreateShortcut"
			shortcut.disabled = file_selection < 0 or ui.lab.state.calculator_shortcut
		"trash":
			ui.heading(main, "Корзина")
			if ui.lab.state.report_in_trash:
				_pick_button(main, "Отчёт.docx", file_selection == 0, _select_file, "DeletedReport")
				var restore: Button = ui.button(main, "Восстановить", _restore_report, &"Primary")
				restore.name = "RestoreReport"
				restore.disabled = file_selection < 0
			else:
				ui.label(main, "Корзина пуста.", 15, ui.SUB)


func _open_pdf() -> void:
	var passed: bool = ui.lab.check("pdf")
	if passed:
		ui.open_window("viewer")
	else:
		browser_page = "pdf"
		browser_tab = "page"
		ui.open_window("browser")
	ui.refresh()


func _viewer(parent: Control) -> void:
	var page: VBoxContainer = ui.card(parent)
	ui.heading(page, "Памятка", "Памятка.pdf · Страница 1 из 1")
	ui.label(page, "Проверьте, что файл открывается в назначенном приложении.", 16, ui.INK, true)


func _open_report() -> void:
	ui.lab.check("deleted")
	ui.open_window("report")
	ui.refresh()


func _report(parent: Control) -> void:
	var page: VBoxContainer = ui.card(parent)
	ui.heading(page, "Отчёт о практической работе", "Отчёт.docx  ·  Документы")
	ui.label(page, "В ходе практической работы проверена работа приложений на учебном рабочем столе.", 16, ui.INK, true)


func _select_file() -> void:
	file_selection = 0
	ui.refresh()


func _create_shortcut() -> void:
	_change("calculator_shortcut", true, "Ярлык «Калькулятор» создан на рабочем столе", "files")
	_message("files", "Ярлык «Калькулятор» появился на рабочем столе.", true)


func open_shortcut() -> void:
	if ui.lab.check("shortcut"):
		ui.open_window("calculator")
		ui.refresh()


func _restore_report() -> void:
	file_selection = -1
	_change("report_in_trash", false, "Отчёт.docx восстановлен в папке «Документы»", "files")
	_message("files", "Документ восстановлен в папке «Документы».", true)


func _calculator(parent: Control) -> void:
	ui.heading(parent, "Калькулятор")
	var first: LineEdit = ui.input_field(parent, "Первое число")
	var operands := PackedStringArray(["+", "−", "×", "÷"])
	var op := OptionButton.new()
	for operand in operands:
		op.add_item(operand)
	parent.add_child(op)
	var second: LineEdit = ui.input_field(parent, "Второе число")
	var result: Label = ui.label(parent, "Результат", 21)
	ui.button(parent, "Вычислить", func() -> void: _calculate(first.text, op.selected, second.text, result), &"Primary")


func _calculate(first: String, op: int, second: String, label: Label) -> void:
	first = first.strip_edges().replace(",", ".")
	second = second.strip_edges().replace(",", ".")
	if not first.is_valid_float() or not second.is_valid_float():
		label.text = "Введите два числа."
		return
	var a := first.to_float()
	var b := second.to_float()
	var result := 0.0
	match op:
		0: result = a + b
		1: result = a - b
		2: result = a * b
		3:
			if is_zero_approx(b):
				label.text = "Деление на ноль."
				return
			result = a / b
	label.text = str(result).replace(".", ",")

