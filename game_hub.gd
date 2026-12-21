extends CenterContainer

const Data = preload("res://incident_state.gd")
const MenuAction = preload("res://menu_action.gd")

const ANIMATED_SCREENS := ["main", "catalog"]
const ENTER_TIME := 0.28
const EXIT_TIME := 0.13

const CASE_ICONS := {
	"sound": &"sound", "word": &"doc", "print": &"print", "startup": &"task",
	"pdf": &"doc", "notifications": &"network", "shortcut": &"calc",
	"keyboard": &"keyboard", "network": &"network", "deleted": &"trash"
}

var ui
var page: PanelContainer
var body: VBoxContainer
var screen := ""
var query := ""
var catalogue_rows: Array[Control] = []
var _slot: Control
var _outgoing: Control
var _entry_motion: Tween


func _init(desktop: Control) -> void:
	ui = desktop


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu()


func _open(next_screen: String, width: float) -> void:
	var animate := visible and not screen.is_empty() and (
		screen in ANIMATED_SCREENS or next_screen in ANIMATED_SCREENS
	)
	_retire_page(animate)
	screen = next_screen

	# The slot participates in container layout while the panel can move inside it.
	_slot = Control.new()
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slot)
	page = PanelContainer.new()
	page.custom_minimum_size.x = width
	page.add_theme_stylebox_override(
		"panel", ui.box(ui.PANEL, ui.LINE, 17, Vector4(30, 26, 30, 26), 17)
	)
	_slot.add_child(page)
	page.minimum_size_changed.connect(_size_slot.bind(page, _slot))
	_size_slot(page, _slot)
	body = ui.column(page, 13)
	ui.set_desktop_visible(false)
	show()
	if animate:
		_animate_page(0.0, 0.05, ENTER_TIME)


func _size_slot(panel: Control, slot: Control) -> void:
	var content_size := panel.get_combined_minimum_size()
	slot.custom_minimum_size = content_size
	panel.size = content_size


func _retire_page(animate: bool) -> void:
	if _entry_motion != null and _entry_motion.is_valid():
		_entry_motion.kill()
	if is_instance_valid(_outgoing):
		_discard_slot(_outgoing)
	if _slot == null:
		return
	if not animate:
		_discard_slot(_slot)
		return

	_outgoing = _slot
	_outgoing.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_outgoing.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	var departing := _outgoing
	var fade := departing.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.tween_property(page, "modulate:a", 0.0, EXIT_TIME)
	fade.finished.connect(_discard_slot.bind(departing))


func _discard_slot(slot: Control) -> void:
	if _outgoing == slot:
		_outgoing = null
	remove_child(slot)
	slot.queue_free()


func animate_startup() -> void:
	_animate_page(0.42, 0.0, 0.39)


func _animate_page(opacity: float, delay: float, duration: float) -> void:
	page.modulate.a = opacity
	page.position.y = 11.0
	_entry_motion = page.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if delay > 0.0:
		_entry_motion.tween_interval(delay)
	_entry_motion.tween_property(page, "modulate:a", 1.0, duration)
	_entry_motion.parallel().tween_property(page, "position:y", 0.0, duration)


func _action(parent: Control, name_id: String, caption: String, action: Callable, primary := false) -> Button:
	var control: Button = MenuAction.new() if screen in ANIMATED_SCREENS else Button.new()
	control.name = name_id
	control.text = caption
	control.theme_type_variation = &"Primary" if primary else &"Button"
	if action.is_valid():
		control.pressed.connect(action)
	parent.add_child(control)
	return control


func _brand(parent: Control) -> void:
	var brand: HBoxContainer = ui.row(parent, 11)
	brand.add_child(ui.tile(&"logo", 42))
	var title: Label = ui.label(brand, "Incident Lab", 20)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func main_menu() -> void:
	_open("main", 530)
	_brand(body)
	ui.heading(body, "Учебный симулятор", "Диагностируйте сбои на учебном рабочем столе и проверяйте свои решения.")
	var actions: VBoxContainer = ui.column(body, 9)
	_action(actions, "Play", "Начать игру", catalogue, true).grab_focus()
	var exam_button := _action(actions, "Exam", "Пройти тест", ui.begin_exam)
	exam_button.disabled = ui.exam.save_error != OK
	var grade := "%d/10" % ui.exam.last_score if ui.exam.last_score >= 0 else "—"
	ui.label(actions, "Оценка за тест: " + grade, 14, ui.SUB)
	if ui.exam.save_error != OK:
		ui.notice(actions, "Не удалось открыть хранилище результатов теста.", false)
	_action(actions, "Settings", "Настройки", settings)
	_action(actions, "Quit", "Выход", func() -> void: get_tree().quit())


func exam_catalogue() -> void:
	_open("exam", 845)
	_brand(body)
	var finished: bool = ui.exam.finished
	if finished:
		ui.heading(body, "Результат теста", "Оценка: %d/10" % ui.exam.score())
		if ui.exam.abandoned:
			ui.label(body, "Тест завершён выходом в главное меню.", 15, ui.SUB)
	else:
		ui.heading(body, "Практический тест", "10 случайных заявок за 10 минут. У каждой заявки одна попытка.")
	var layout: HBoxContainer = ui.row(body, 20)
	var controls: VBoxContainer = ui.column(layout, 9)
	controls.custom_minimum_size.x = 174
	_action(controls, "ExamMain", "Главное меню", main_menu if finished else ui.request_exam_exit)
	if finished:
		_action(controls, "ExamAgain", "Пройти тест ещё раз", ui.begin_exam)
	else:
		_action(controls, "ExamFinish", "Завершить тест", ui.finish_exam)
		var time_label: Label = ui.label(controls, "", 15)
		time_label.name = "ExamTime"
		time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var seconds: int = ui.exam.seconds_left()
		update_exam_clock("Осталось %02d:%02d" % [floori(seconds / 60.0), seconds % 60])
	if ui.exam.save_error != OK:
		ui.notice(body, "Не удалось сохранить результат теста.", false)
	var content: VBoxContainer = ui.column(layout, 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = ui.scroll_column(content, 396)
	for id: String in ui.exam.tasks:
		for index in Data.TICKETS.size():
			var entry: Dictionary = Data.TICKETS[index]
			if entry.id != id:
				continue
			var item: HBoxContainer = ui.row(ui.card(list), 12)
			var title: Label = ui.label(item, entry.title, 16, ui.INK, true)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if finished or ui.exam.submitted.has(id):
				var passed: bool = ui.exam.submitted.get(id, false)
				ui.pill(item, "Пройдено" if passed else "Не пройдено",
					ui.MINT if passed else ui.CREAM, ui.GREEN if passed else ui.AMBER)
			else:
				_action(item, "ExamOpen_" + id, "Открыть", ui.open_exam_ticket.bind(index), true)
			break


func update_exam_clock(display: String) -> void:
	if screen == "exam":
		var time_label := body.find_child("ExamTime", true, false) as Label
		if time_label != null:
			time_label.text = display


func settings() -> void:
	_open("settings", 570)
	_brand(body)
	ui.heading(body, "Настройки игры")
	var audio: VBoxContainer = ui.card(body)
	var volume: Label = ui.label(audio, "Громкость игры")
	var bus := AudioServer.get_bus_index(&"Master")
	var slider := HSlider.new()
	slider.name = "GameVolume"
	slider.max_value = 100
	slider.step = 1
	slider.value = 0 if AudioServer.is_bus_mute(bus) else db_to_linear(AudioServer.get_bus_volume_db(bus)) * 100
	slider.custom_minimum_size.y = 25
	slider.accessibility_name = "Громкость игры"
	volume.text = "Громкость игры  %d%%" % int(slider.value)
	audio.add_child(slider)
	slider.value_changed.connect(func(value: float) -> void:
		volume.text = "Громкость игры  %d%%" % int(value)
		AudioServer.set_bus_mute(bus, is_zero_approx(value))
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value / 100.0, 0.001)))
	)
	var display: VBoxContainer = ui.card(body)
	ui.label(display, "Режим экрана")
	var window := get_window()
	var selected_mode := 1 if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else 0
	var mode: OptionButton = ui.selector(display, ["Оконный", "Полноэкранный"], selected_mode, ui.set_display_mode)
	mode.name = "DisplayMode"
	_action(body, "BackToMain", "Назад", main_menu).grab_focus()


func catalogue() -> void:
	_open("catalog", 900)
	var layout: HBoxContainer = ui.row(body, 23)
	var nav: VBoxContainer = ui.column(layout, 10)
	nav.custom_minimum_size.x = 174
	_brand(nav)
	_action(nav, "BackToMain", "Главное меню", main_menu)
	var last_result := _action(nav, "LastResult", "Последний итог", result)
	last_result.visible = not ui.attempt_result.is_empty()
	var completed: Dictionary = ui.history.completed
	var badges: Array[Label] = []
	var reset := _action(nav, "ResetResults", "Сбросить результаты", Callable())
	reset.disabled = completed.is_empty() and not last_result.visible
	var feedback: Label = ui.label(nav, "", 13, ui.SUB, true)
	feedback.custom_minimum_size.x = 174
	reset.pressed.connect(_reset_results.bind(reset, last_result, feedback, badges))
	if OS.is_debug_build():
		_action(nav, "DebugCompleteTraining", "Зачесть все заявки", _debug_complete_training)
	var main: VBoxContainer = ui.column(layout, 12)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.heading(main, "Каталог заявок", "Выберите заявку для практики.")
	var search: LineEdit = ui.input_field(main, "Поиск по названию или категории", query)
	search.name = "CatalogSearch"
	catalogue_rows.clear()
	var list: VBoxContainer = ui.scroll_column(main, 398)
	var scroll := list.get_parent() as ScrollContainer
	scroll.follow_focus = true
	for index in Data.TICKETS.size():
		var entry: Dictionary = Data.TICKETS[index]
		var surface: VBoxContainer = ui.card(list)
		var item: HBoxContainer = ui.row(surface, 12)
		item.add_child(ui.tile(CASE_ICONS[entry.get("check", entry.id)], 36))
		var captions: VBoxContainer = ui.column(item, 2)
		captions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(captions, entry.title, 17, ui.INK, true)
		var metadata: HBoxContainer = ui.row(captions, 8)
		var category: Label = ui.label(metadata, entry.category, 13, ui.SUB)
		category.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var badge: Label = ui.pill(metadata, "Пройдено", ui.MINT, ui.GREEN)
		badge.name = "Completed"
		badge.visible = completed.has(entry.id)
		badges.append(badge)
		var action := _action(item, "Open_" + entry.id, "Открыть", ticket.bind(index), true)
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		catalogue_rows.append(surface.get_parent())
	var empty: Label = ui.label(list, "По этому запросу заявок нет.", 14, ui.SUB)
	_filter(query, empty)
	search.text_changed.connect(_filter.bind(empty))
	search.grab_focus()


func _debug_complete_training() -> void:
	if not OS.is_debug_build():
		return
	for entry: Dictionary in Data.TICKETS:
		ui.history.completed[entry.id] = true
	catalogue()


func _reset_results(reset: Button, last_result: Button, feedback: Label, badges: Array[Label]) -> void:
	if ui.history.reset_results() != OK:
		feedback.text = "Не удалось сбросить результаты."
		return
	ui.attempt_result.clear()
	last_result.hide()
	for badge in badges:
		badge.hide()
	reset.disabled = true
	feedback.text = "Результаты сброшены."


func _filter(value: String, empty: Label) -> void:
	query = value
	var needle := value.strip_edges().to_lower().replace("wi-fi", "wifi")
	var found := false
	for index in catalogue_rows.size():
		var entry: Dictionary = Data.TICKETS[index]
		var text := "%s %s %s" % [entry.title, entry.category, entry.get("keywords", "")]
		var matches := needle.is_empty() or text.to_lower().replace("wi-fi", "wifi").contains(needle)
		catalogue_rows[index].visible = matches
		found = found or matches
	empty.visible = not found


func ticket(index: int) -> void:
	_open("ticket", 710)
	var nav: HBoxContainer = ui.row(body)
	_action(nav, "BackToCatalog", "Назад", catalogue)
	ui.stretch(nav)
	var flags: HBoxContainer = ui.row(body, 8)
	var entry: Dictionary = Data.TICKETS[index]
	ui.pill(flags, "Заявка %02d" % (index + 1))
	ui.pill(flags, entry.category)
	if ui.history.completed.has(entry.id):
		ui.pill(flags, "Пройдено", ui.MINT, ui.GREEN)
	ui.heading(body, entry.title)
	ui.label(body, "Жалоба пользователя", 14, ui.SUB)
	var complaint: VBoxContainer = ui.card(body)
	ui.label(complaint, "«%s»" % entry.complaint, 17, ui.INK, true)
	ui.label(body, "Условие завершения", 16)
	ui.label(body, entry.goal, 15, ui.SUB, true)
	_action(body, "StartTicket", "Начать", ui.start_ticket.bind(index), true).grab_focus()


func result() -> void:
	var entry: Dictionary = ui.attempt_result
	if entry.is_empty():
		catalogue()
		return
	_open("result", 752)
	var success: bool = entry.success
	var highlight: Color = ui.GREEN if success else ui.AMBER
	var hero: VBoxContainer = ui.card(body, ui.MINT if success else ui.CREAM, ui.LINE)
	ui.label(hero, "Пройдено" if success else "Не пройдено", 31, highlight)
	ui.label(hero, entry.title, 17, highlight, true)
	if ui.progress_error != OK:
		ui.notice(body, "Не удалось сохранить отметку о прохождении.", false)
	if not success:
		ui.label(body, "Что осталось выполнить", 19)
		var remaining: VBoxContainer = ui.card(body)
		ui.label(remaining, entry.remaining, 15, ui.INK, true)
	ui.label(body, "Шаги решения", 20)
	for index in entry.steps.size():
		var item: VBoxContainer = ui.card(body)
		ui.label(item, "%d. %s" % [index + 1, entry.steps[index]], 16, ui.INK, true)
	var nav: HBoxContainer = ui.row(body, 8)
	_action(nav, "Replay", "Пройти ещё раз", ui.replay_ticket, true).grab_focus()
	_action(nav, "BackToCatalog", "К списку заявок", catalogue)
