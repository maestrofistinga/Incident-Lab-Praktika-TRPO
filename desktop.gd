extends "res://desktop_style.gd"

const Data = preload("res://incident_state.gd")
const History = preload("res://incident_history.gd")
const ExamSession = preload("res://exam_session.gd")
const GameHub = preload("res://game_hub.gd")
const BootScreen = preload("res://boot_screen.gd")
const DesktopShortcut = preload("res://desktop_shortcut.gd")
const DesktopWindow = preload("res://desktop_window.gd")
const Tools = preload("res://desktop_tools.gd")

const WINDOW_SETTINGS := "user://window-settings.cfg"

const PINNED_APPS := ["files", "word", "tasks", "ticket"]

const APPS := {
	"ticket":["Текущая заявка", &"logo", 710],
	"sound":["Настройки · Звук", &"sound", 810],
	"network":["Настройки · Сеть и Интернет", &"network", 780],
	"keyboard":["Настройки · Язык и ввод", &"keyboard", 780],
	"defaults":["Настройки · Приложения по умолчанию", &"settings", 780],
	"drivers":["Диспетчер устройств", &"settings", 805],
	"tasks":["Диспетчер задач", &"task", 785],
	"word":["Практика.docx — Редактор текста", &"doc", 795],
	"print":["Очередь печати", &"print", 775],
	"browser":["Учебный браузер", &"browser", 765],
	"files":["Файлы", &"folder", 775],
	"calculator":["Калькулятор", &"calc", 440],
	"viewer":["Памятка.pdf — Просмотр PDF", &"doc", 640],
	"report":["Отчёт.docx — Просмотр документов", &"doc", 680]
}

@onready var workspace: Control = $Workspace
@onready var tone: AudioStreamPlayer = $TestTone

var lab := Data.new()
var hub: GameHub
var boot := BootScreen.new()
var _boot_timeline: Tween
var _boot_steps: Array[Callable]
var taskbar: PanelContainer
var tools_ui := Tools.new(self)
var windows: Dictionary = {}
var history := History.new()
var exam := ExamSession.new()
var exam_banner: CenterContainer
var exam_clock: Label
var exam_exit: CenterContainer
var exam_exit_stay: Button
var exam_exit_motion: Tween
var exam_exit_was_desktop := false
var exam_exit_previous_focus: Control
var exam_timer: Timer
var progress_error := OK
var attempt_result: Dictionary = {}
var current_index := -1
var ticket_docked := false
var shortcuts: Control
var start_menu: PanelContainer
var start_search: LineEdit
var start_apps: Array[Button] = []
var taskbar_apps: HBoxContainer
var running: MenuButton
var language_button: Button
var network_button: Button
var audio_button: Button
var clock: Label
var shell_buttons: Dictionary = {}
var refresh_pending := false


func _ready() -> void:
	get_tree().root.min_size = Vector2i(850, 530)
	_restore_display_mode()
	theme = light_theme()
	workspace.hide()
	boot.skip_requested.connect(_skip_boot)
	add_child(boot)

	_boot_steps = [_prepare_interface, _prepare_workspace, _prepare_main_menu]
	_boot_timeline = create_tween()
	for delay in [0.28, 0.37, 0.40]:
		_boot_timeline.tween_interval(delay)
		_boot_timeline.tween_callback(_run_boot_step)
	_boot_timeline.tween_interval(0.46)
	_boot_timeline.tween_callback(_reveal_main_menu)


func _restore_display_mode() -> void:
	var settings := ConfigFile.new()
	if settings.load(WINDOW_SETTINGS) == OK:
		var fullscreen: bool = settings.get_value("display", "fullscreen", false) == true
		get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


func set_display_mode(index: int) -> void:
	var fullscreen := index == 1
	get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var settings := ConfigFile.new()
	settings.set_value("display", "fullscreen", fullscreen)
	var pending := WINDOW_SETTINGS + ".tmp"
	var error := settings.save(pending)
	if error == OK:
		error = DirAccess.rename_absolute(pending, WINDOW_SETTINGS)
	if error != OK:
		push_warning("Не удалось сохранить режим экрана: " + error_string(error))


func _run_boot_step() -> void:
	var step: Callable = _boot_steps.pop_front()
	step.call()


func _skip_boot() -> void:
	if not _boot_timeline.is_running():
		return
	_boot_timeline.kill()
	while not _boot_steps.is_empty():
		_run_boot_step()
	_reveal_main_menu()


func _reveal_main_menu() -> void:
	hub.animate_startup()
	boot.reveal_menu()


func _prepare_interface() -> void:
	_build_shortcuts()
	_build_taskbar()
	taskbar.hide()
	boot.move_to_front()
	boot.report(31, "Подготовка интерфейса")


func _prepare_workspace() -> void:
	_build_start_menu()
	_build_exam_controls()
	workspace.resized.connect(_place_windows)
	tone.stream = _make_test_tone()
	boot.report(72, "Подготовка учебного рабочего стола")


func _prepare_main_menu() -> void:
	history.load_history()
	exam.load_session()
	hub = GameHub.new(self)
	add_child(hub)
	if exam.active():
		exam_timer.start()
		if exam.seconds_left() == 0:
			finish_exam()
		else:
			hub.exam_catalogue()
	boot.move_to_front()
	boot.report(100, "Открытие главного меню")


func set_desktop_visible(show_desktop: bool) -> void:
	workspace.visible = show_desktop
	taskbar.visible = show_desktop
	if is_instance_valid(exam_banner):
		exam_banner.visible = show_desktop and exam.active()
	if not show_desktop:
		change_start_menu(false)


func _build_shortcuts() -> void:
	shortcuts = Control.new()
	shortcuts.name = "Shortcuts"
	shortcuts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workspace.add_child(shortcuts)
	shortcuts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var initial_position := Vector2(9, 12)
	var shortcut_size := Vector2(118, 55)
	for item in [
		["Заявка", &"logo", _show_current_ticket],
		["Файлы", &"folder", func() -> void: open_window("files")],
		["Редактор текста", &"doc", tools_ui.open_word],
		["Настройки", &"settings", func() -> void: open_window("sound")],
		["Корзина", &"trash", func() -> void: tools_ui.open_files("trash")],
		[APPS.browser[0], APPS.browser[1], open_window.bind("browser")],
		[APPS.tasks[0], APPS.tasks[1], open_window.bind("tasks")],
		["Калькулятор", &"calc", tools_ui.open_shortcut]
	]:
		var shortcut := DesktopShortcut.new(item[0], item[2], initial_position)
		shortcut.custom_minimum_size = shortcut_size
		shortcuts.add_child(shortcut)
		initial_position.y += shortcut_size.y + 6
		var layout := column(shortcut, 3)
		layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layout.alignment = BoxContainer.ALIGNMENT_CENTER
		layout.add_child(tile(item[1], 32))
		label(layout, item[0], 13, PAPER).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_taskbar() -> void:
	var bar := PanelContainer.new()
	taskbar = bar
	bar.name = "Taskbar"
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -54
	bar.add_theme_stylebox_override("panel", box(Color("#edf4fb"), LINE, 0, Vector4(18, 5, 15, 5)))
	var layout := Control.new()
	layout.custom_minimum_size.y = 42
	bar.add_child(layout)
	var center := HBoxContainer.new()
	layout.add_child(center)
	center.add_theme_constant_override("separation", 6)
	var start := _icon_button(center, "Пуск", &"start", func() -> void: change_start_menu(not start_menu.visible))
	start.name = "Start"
	button(center, "⌕   Поиск     ", func() -> void:
		change_start_menu(true)
		start_search.grab_focus()
	)
	taskbar_apps = row(center, 6)
	for key: String in PINNED_APPS:
		_add_taskbar_button(key)
	running = MenuButton.new()
	running.text = "Окна"
	center.add_child(running)
	running.about_to_popup.connect(_list_windows)
	running.get_popup().id_pressed.connect(_window_menu_selected)
	var tray := HBoxContainer.new()
	layout.add_child(tray)
	tray.add_theme_constant_override("separation", 4)
	language_button = button(tray, "РУС", _toggle_window.bind("keyboard"), &"Quiet")
	language_button.tooltip_text = "Раскладка клавиатуры"
	network_button = _icon_button(tray, "Сеть и Интернет", &"network", _toggle_window.bind("network"), 27)
	audio_button = _icon_button(tray, "Звук", &"sound", _toggle_window.bind("sound"), 27)
	clock = label(tray, "", 13, SUB)
	clock.custom_minimum_size.x = 88
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var place := _place_taskbar_items.bind(layout, center, tray)
	layout.resized.connect(place)
	center.resized.connect(place)
	center.minimum_size_changed.connect(func() -> void:
		center.reset_size()
		place.call()
	)
	tray.resized.connect(place)
	place.call_deferred()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_update_clock)
	add_child(timer)
	_update_clock()
	_update_shell()


func _place_taskbar_items(layout: Control, center: Control, tray: Control) -> void:
	tray.position.x = layout.size.x - tray.size.x
	var last_x := maxf(0.0, tray.position.x - center.size.x - 12.0)
	center.position.x = clampf((layout.size.x - center.size.x) / 2.0, 0.0, last_x)


func _add_taskbar_button(key: String) -> void:
	var info: Array = APPS[key]
	var app := _icon_button(taskbar_apps, info[0], info[1], _toggle_window.bind(key))
	app.name = "App_" + key
	shell_buttons[key] = app
	var marker := ColorRect.new()
	marker.name = "RunningMark"
	marker.color = ACCENT
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app.add_child(marker)
	marker.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	marker.offset_left = -5
	marker.offset_right = 5
	marker.offset_top = -4
	marker.offset_bottom = -2


func _icon_button(parent: Control, caption: String, symbol: StringName, action: Callable, dimensions := 32) -> Button:
	var app := button(parent, "", action, &"Quiet")
	app.custom_minimum_size = Vector2(42, 42)
	app.accessibility_name = caption
	app.tooltip_text = caption
	var badge := tile(symbol, dimensions)
	app.add_child(badge)
	badge.set_anchors_preset(Control.PRESET_CENTER)
	badge.offset_left = -dimensions / 2.0
	badge.offset_top = -dimensions / 2.0
	badge.offset_right = dimensions / 2.0
	badge.offset_bottom = dimensions / 2.0
	return app


func _build_start_menu() -> void:
	start_menu = PanelContainer.new()
	start_menu.name = "StartMenu"
	start_menu.custom_minimum_size.x = 540
	start_menu.add_theme_stylebox_override("panel", box(PANEL, LINE, 17, Vector4(22, 20, 22, 20), 14))
	workspace.add_child(start_menu)
	var content := column(start_menu, 12)
	start_search = input_field(content, "Поиск приложений и настроек")
	start_search.name = "AppSearch"
	label(content, "Закреплено", 20)
	var pinned := GridContainer.new()
	pinned.columns = 2
	pinned.add_theme_constant_override("h_separation", 8)
	pinned.add_theme_constant_override("v_separation", 5)
	content.add_child(pinned)
	for key: String in ["ticket", "sound", "files", "word", "tasks", "drivers", "print", "browser", "network", "keyboard"]:
		var app: Array = APPS[key]
		var shortcut := button(pinned, app[0], _launch.bind(key))
		shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start_apps.append(shortcut)
	start_search.text_changed.connect(_filter_start_apps)
	start_search.text_submitted.connect(func(_value: String) -> void:
		for app in start_apps:
			if app.visible:
				app.pressed.emit()
				return
	)
	start_menu.resized.connect(_place_menu)
	start_menu.hide()


func _filter_start_apps(query: String) -> void:
	query = query.strip_edges().to_lower()
	for app in start_apps:
		app.visible = query.is_empty() or app.text.to_lower().contains(query)
	start_menu.reset_size()


func change_start_menu(show_menu: bool) -> void:
	if not is_instance_valid(start_menu):
		return
	start_menu.visible = show_menu
	if show_menu:
		start_search.clear()
		_filter_start_apps("")
		start_menu.move_to_front()
		_place_menu.call_deferred()


func _place_menu() -> void:
	if is_instance_valid(start_menu):
		start_menu.position = Vector2(
			(workspace.size.x - start_menu.size.x) / 2.0,
			workspace.size.y - start_menu.size.y - 12.0
		)


func _launch(key: String) -> void:
	if key == "word":
		tools_ui.open_word()
	else:
		open_window(key)


func _window_menu_selected(id: int) -> void:
	var key: String = running.get_popup().get_item_metadata(id)
	if windows.has(key):
		_present_window(windows[key])


func _list_windows() -> void:
	var popup := running.get_popup()
	popup.clear()
	for key: String in windows:
		popup.add_item(APPS[key][0])
		popup.set_item_metadata(popup.item_count - 1, key)


func _update_clock() -> void:
	var time := Time.get_datetime_dict_from_system()
	clock.text = "%02d:%02d\n%02d.%02d.%04d" % [time.hour, time.minute, time.day, time.month, time.year]


func _update_shell() -> void:
	shortcuts.get_node("Калькулятор").visible = lab.state.calculator_shortcut
	language_button.text = "РУС" if lab.state.language == "RUS" else "ENG"
	network_button.tooltip_text = "Сеть подключена" if tools_ui.network_available() else "Нет подключения"
	audio_button.tooltip_text = "Звук включён" if lab.state.sound_on else "Звук выключен"
	for key: String in shell_buttons:
		var app: Button = shell_buttons[key]
		var window := windows.get(key) as DesktopWindow
		var active := window != null and window.is_open()
		app.theme_type_variation = &"Selected" if active else &"Quiet"
		app.get_node("RunningMark").visible = window != null
		var status := " — свёрнуто" if window != null and not active else ""
		app.tooltip_text = APPS[key][0] + status
		app.accessibility_name = app.tooltip_text
	running.disabled = windows.is_empty()


func open_window(key: String) -> void:
	if lab.is_active() and not ticket_docked and key != "ticket":
		ticket_docked = true
		if windows.has("ticket"):
			_draw_window("ticket")
	if not windows.has(key):
		_create_window(key)
	_draw_window(key)
	_present_window(windows[key])


func _present_window(window: DesktopWindow) -> void:
	change_start_menu(false)
	if window.needs_refresh:
		_draw_window(window.name)
	window.present()
	window.move_to_front()
	_update_shell()
	_fit_windows.call_deferred()


func _toggle_window(key: String) -> void:
	var window := windows.get(key) as DesktopWindow
	if window == null:
		_launch(key)
	elif window == _front_window():
		window.minimize()
		_update_shell()
	else:
		_present_window(window)


func _front_window() -> DesktopWindow:
	for index in range(workspace.get_child_count() - 1, -1, -1):
		var window := workspace.get_child(index) as DesktopWindow
		if window != null and window.is_open():
			return window
	return null


func _create_window(key: String) -> void:
	var info: Array = APPS[key]
	var window := DesktopWindow.new()
	window.name = key
	window.configure(
		info[0], Icon.new(info[1], 21, ACCENT),
		box(PANEL, LINE, 13, Vector4.ZERO, 15),
		box(Color("#eaf1fa"), Color.TRANSPARENT, 0, Vector4(13, 5, 8, 5))
	)
	window.minimum_size_changed.connect(_fit_windows, CONNECT_DEFERRED)
	window.minimized.connect(_update_shell)
	window.closed.connect(_close_window.bind(key))
	window.activated.connect(func(raised: PanelContainer) -> void: raised.move_to_front())
	window.hide()
	workspace.add_child(window)
	windows[key] = window
	if not shell_buttons.has(key):
		_add_taskbar_button(key)


func dismiss_window(key: String) -> void:
	if windows.has(key):
		windows[key].close()


func _close_window(key: String) -> void:
	if windows.has(key):
		var window: DesktopWindow = windows[key]
		windows.erase(key)
		workspace.remove_child(window)
		window.queue_free()
		if key not in PINNED_APPS:
			var app: Button = shell_buttons[key]
			shell_buttons.erase(key)
			taskbar_apps.remove_child(app)
			app.queue_free()
		_update_shell()


func _fit_windows() -> void:
	for key: String in windows:
		var window: DesktopWindow = windows[key]
		if window.visible and not window.maximized:
			window.reset_size()
	_place_windows()


func _place_windows() -> void:
	var available := workspace.size
	for key: String in windows:
		var window: DesktopWindow = windows[key]
		if window.maximized:
			window.position = Vector2(7, 7)
			window.size = available - Vector2(14, 14)
			continue
		if not window.moved:
			if key == "ticket" and ticket_docked:
				window.position = Vector2(available.x - window.size.x - 26, 73)
			elif key == "ticket":
				window.position = Vector2((available.x - window.size.x) / 2, 78)
			else:
				var dock_offset := 160.0 if ticket_docked and windows.has("ticket") and windows.ticket.visible else 0.0
				window.position = Vector2(maxf(128.0, (available.x - window.size.x) / 2 - dock_offset), 101)
		window.keep_in_workspace()
	_place_menu()


func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if is_instance_valid(exam_exit) and exam_exit.visible:
		if event.is_action_pressed("ui_cancel"):
			_cancel_exam_exit()
			get_viewport().set_input_as_handled()
		return
	if not workspace.visible:
		return
	if event.is_action_pressed("ui_cancel") and start_menu.visible:
		change_start_menu(false)
		get_viewport().set_input_as_handled()
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var pointer: Vector2 = workspace.get_global_transform_with_canvas().affine_inverse() * event.position
	if start_menu.visible and start_menu.get_rect().has_point(pointer):
		return
	if not Rect2(Vector2.ZERO, workspace.size).has_point(pointer):
		return
	change_start_menu(false)
	for index in range(workspace.get_child_count() - 1, -1, -1):
		var window := workspace.get_child(index) as DesktopWindow
		if window != null and window.is_open() and window.get_rect().has_point(pointer):
			window.move_to_front()
			break


func refresh() -> void:
	if refresh_pending:
		return
	refresh_pending = true
	_refresh_visible.call_deferred()


func _refresh_visible() -> void:
	refresh_pending = false
	for key: String in windows:
		var window: DesktopWindow = windows[key]
		if window.is_open():
			_draw_window(key)
		else:
			window.needs_refresh = true
	_update_shell()
	_fit_windows.call_deferred()


func _draw_window(key: String) -> void:
	var window: DesktopWindow = windows[key]
	window.needs_refresh = false
	var content := window.content
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	window.custom_minimum_size.x = 328 if key == "ticket" and ticket_docked else APPS[key][2]
	if key == "ticket":
		_draw_ticket(content)
	else:
		tools_ui.draw(key, content)


func begin_exam() -> void:
	var ids: Array[String] = []
	for entry: Dictionary in Data.TICKETS:
		ids.append(entry.id)
	if exam.begin(ids) or exam.active():
		exam_timer.start()
		hub.exam_catalogue()
	else:
		hub.main_menu()


func open_exam_ticket(index: int) -> void:
	if not exam.active() or index < 0 or index >= Data.TICKETS.size():
		return
	if exam.seconds_left() == 0:
		finish_exam()
		return
	var id: String = Data.TICKETS[index].id
	if id in exam.tasks and not exam.submitted.has(id):
		start_ticket(index)
		_update_exam_clock()


func finish_exam(left_early := false) -> void:
	if not exam.active():
		return
	exam.finish(left_early and exam.seconds_left() > 0)
	exam_timer.stop()
	var was_confirming := exam_exit.visible
	_hide_exam_exit()
	tone.stop()
	for key: String in windows.keys():
		_close_window(key)
	if exam.abandoned:
		hub.main_menu()
	else:
		hub.exam_catalogue()
	if was_confirming:
		hub.animate_startup()


func request_exam_exit() -> void:
	if not exam.active() or exam_exit.visible:
		return
	if exam.seconds_left() == 0:
		finish_exam()
		return
	exam_exit_was_desktop = workspace.visible
	exam_exit_previous_focus = get_viewport().gui_get_focus_owner()
	hub.hide()
	set_desktop_visible(false)
	exam_exit.move_to_front()
	exam_exit.modulate.a = 0.0
	exam_exit.show()
	exam_exit_stay.grab_focus()
	exam_exit_motion = exam_exit.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	exam_exit_motion.tween_property(exam_exit, "modulate:a", 1.0, 0.22)


func _hide_exam_exit() -> void:
	if exam_exit_motion != null and exam_exit_motion.is_valid():
		exam_exit_motion.kill()
	exam_exit.hide()


func _cancel_exam_exit() -> void:
	if not exam.active() or not exam_exit.visible:
		return
	if exam.seconds_left() == 0:
		finish_exam()
		return
	_hide_exam_exit()
	if exam_exit_was_desktop:
		set_desktop_visible(true)
	else:
		hub.show()
		hub.animate_startup()
	if is_instance_valid(exam_exit_previous_focus) and exam_exit_previous_focus.is_visible_in_tree():
		exam_exit_previous_focus.grab_focus()


func _build_exam_controls() -> void:
	exam_banner = CenterContainer.new()
	exam_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(exam_banner)
	exam_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	exam_banner.offset_bottom = 56
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(PANEL, LINE, 9, Vector4(12, 4, 8, 4)))
	exam_banner.add_child(panel)
	var controls := row(panel, 9)
	exam_clock = label(controls, "", 15)
	exam_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button(controls, "Главное меню", request_exam_exit)
	button(controls, "Завершить тест", finish_exam)
	exam_banner.hide()

	exam_exit = CenterContainer.new()
	exam_exit.name = "ExamExit"
	exam_exit.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(exam_exit)
	exam_exit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var exit_panel := PanelContainer.new()
	exit_panel.custom_minimum_size.x = 530
	exit_panel.add_theme_stylebox_override("panel", box(PANEL, LINE, 17, Vector4(30, 26, 30, 26), 17))
	exam_exit.add_child(exit_panel)
	var content := column(exit_panel, 13)
	var brand := row(content, 11)
	brand.add_child(tile(&"logo", 42))
	label(brand, "Incident Lab", 20).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading(content, "Выход из теста", "Вы действительно хотите вернуться в главное меню?")
	notice(content, "При выходе итоговая оценка будет 0/10.", false)
	label(content, "Пока окно открыто, время теста продолжает идти.", 14, SUB, true)
	var choices := row(content, 10)
	var leave := button(choices, "Выйти", finish_exam.bind(true))
	leave.name = "ConfirmExamExit"
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exam_exit_stay = button(choices, "Остаться", _cancel_exam_exit, &"Primary")
	exam_exit_stay.name = "CancelExamExit"
	exam_exit_stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exam_exit.hide()
	exam_timer = Timer.new()
	exam_timer.wait_time = 0.2
	exam_timer.timeout.connect(_update_exam_clock)
	add_child(exam_timer)


func _update_exam_clock() -> void:
	if not exam.active():
		return
	var seconds := exam.seconds_left()
	if seconds == 0:
		finish_exam()
		return
	var display := "Осталось %02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	exam_clock.text = display
	hub.update_exam_clock(display)


func replay_ticket() -> void:
	start_ticket(current_index)


func start_ticket(index: int) -> void:
	current_index = index
	lab.start(index)
	attempt_result.clear()
	progress_error = OK
	tools_ui.reset()
	tone.stop()
	for key: String in windows.keys():
		_close_window(key)
	ticket_docked = false
	hub.hide()
	set_desktop_visible(true)
	_show_current_ticket()


func _show_current_ticket() -> void:
	if lab.is_active():
		open_window("ticket")


func _draw_ticket(parent: Control) -> void:
	var flags := row(parent, 8)
	if not exam.active():
		pill(flags, "Заявка %02d" % (current_index + 1))
	pill(flags, "В работе", CREAM, AMBER)
	heading(parent, lab.ticket.title)
	label(parent, "Жалоба пользователя", 14, SUB)
	var complaint := card(parent)
	label(complaint, "«%s»" % lab.ticket.complaint, 17, INK, true)
	label(parent, "Условие завершения", 16)
	label(parent, lab.ticket.goal, 15, SUB, true)
	if not ticket_docked and lab.check_kind == "sound":
		var audio := button(parent, "Открыть настройки звука", _launch.bind("sound"), &"Primary")
		audio.name = "OpenSound"
	notice(parent, lab.status, lab.status == "Проверка пройдена")
	if not lab.checked:
		label(parent, "Для статуса «Пройдено» нужна успешная проверка.", 13, SUB, true)
	var finish := button(parent, "Завершить заявку", _finish_ticket, &"Primary")
	finish.name = "Finish"


func _finish_ticket() -> void:
	if not lab.is_active():
		return
	if exam.active():
		if exam.seconds_left() == 0:
			finish_exam()
			return
		var outcome := lab.finish()
		exam.submit(outcome.ticket_id, outcome.success)
		tone.stop()
		if exam.submitted.size() == ExamSession.LENGTH or exam.seconds_left() == 0:
			finish_exam()
		else:
			hub.exam_catalogue()
			_update_exam_clock()
		return
	attempt_result = lab.finish()
	if attempt_result.success:
		progress_error = history.record_completion(attempt_result)
	tone.stop()
	hub.result()


func _make_test_tone() -> AudioStreamWAV:
	const RATE := 22050
	var pcm := PackedByteArray()
	pcm.resize(RATE)
	for index in RATE / 2:
		var sample_time := float(index) / RATE
		var envelope := minf(1.0, minf(sample_time / 0.035, (0.5 - sample_time) / 0.12))
		var sample := sin(TAU * 523.25 * sample_time) + 0.18 * sin(TAU * 783.99 * sample_time)
		pcm.encode_s16(index * 2, int(sample * envelope * 8500.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream
