extends PanelContainer

const OPEN_TIME := 0.18
const CLOSE_TIME := 0.14
const REST_SCALE := 0.965

signal activated(window: PanelContainer)
signal minimized
signal closed

var content := VBoxContainer.new()
var moved := false
var needs_refresh := false
var maximized := false
var _restore_position := Vector2.ZERO

var _transition: Tween
var _dismissing := false
var _dragging := false
var _drag_offset := Vector2.ZERO


func configure(title: String, icon: Control, background: StyleBox, header_style: StyleBox) -> void:
	add_theme_stylebox_override("panel", background)
	focus_mode = Control.FOCUS_NONE
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", header_style)
	column.add_child(header)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	header.add_child(row)

	row.add_child(icon)
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 14)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)

	var minimize := _header_button("−", "Свернуть")
	minimize.name = "Minimize"
	row.add_child(minimize)
	minimize.pressed.connect(self.minimize)
	var maximize := _header_button("□", "Развернуть или восстановить")
	maximize.name = "Maximize"
	row.add_child(maximize)
	maximize.pressed.connect(func() -> void:
		maximized = not maximized
		if maximized:
			_restore_position = position
		else:
			position = _restore_position
			reset_size()
		var desktop := get_parent().get_parent()
		desktop.call_deferred("_place_windows")
	)
	var close := _header_button("×", "Закрыть")
	close.name = "Close"
	row.add_child(close)
	close.pressed.connect(self.close)

	var padding := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		padding.add_theme_constant_override("margin_" + side, 22)
	column.add_child(padding)
	content.add_theme_constant_override("separation", 12)
	padding.add_child(content)

	header.gui_input.connect(_on_header_input.bind(header))
	visibility_changed.connect(_end_drag_if_hidden)
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func is_open() -> bool:
	return visible and not _dismissing


func present() -> void:
	if is_open():
		return
	if not visible:
		modulate.a = 0.0
		scale = Vector2.ONE * REST_SCALE
		pivot_offset = size * 0.5
		show()
	_set_dismissing(false)
	_animate_to(1.0, 1.0, OPEN_TIME, Tween.EASE_OUT)


func minimize() -> void:
	_dismiss(false)


func close() -> void:
	_dismiss(true)


func _dismiss(release: bool) -> void:
	if _dismissing:
		return
	if not visible:
		if release:
			closed.emit()
		return
	_dragging = false
	_set_dismissing(true)
	_animate_to(0.0, REST_SCALE, CLOSE_TIME, Tween.EASE_IN)
	_transition.finished.connect(func() -> void:
		hide()
		_set_dismissing(false)
		if release:
			closed.emit()
		else:
			minimized.emit()
	)


func _set_dismissing(state: bool) -> void:
	_dismissing = state
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if state else Control.MOUSE_BEHAVIOR_INHERITED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if state else Control.FOCUS_BEHAVIOR_INHERITED


func _animate_to(opacity: float, zoom: float, duration: float, easing: Tween.EaseType) -> void:
	if _transition != null and _transition.is_valid():
		_transition.kill()
	_transition = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(easing)
	_transition.tween_property(self, "modulate:a", opacity, duration)
	_transition.tween_property(self, "scale", Vector2.ONE * zoom, duration)


func _header_button(caption: String, hint: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = hint
	button.accessibility_name = hint
	button.custom_minimum_size = Vector2(32, 29)
	button.theme_type_variation = &"WindowAction"
	return button


func keep_in_workspace() -> void:
	var workspace := get_parent() as Control
	position = position.clamp(Vector2.ZERO, (workspace.size - size).max(Vector2.ZERO))


func _on_header_input(event: InputEvent, header: Control) -> void:
	if not maximized and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			activated.emit(self)
			var workspace := get_parent() as Control
			var pointer: Vector2 = workspace.get_global_transform_with_canvas().affine_inverse() * header.get_global_transform_with_canvas() * event.position
			_drag_offset = pointer - position
		accept_event()


func _input(event: InputEvent) -> void:
	if not _dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragging = false
	elif event is InputEventMouseMotion:
		var workspace := get_parent() as Control
		var pointer: Vector2 = workspace.get_global_transform_with_canvas().affine_inverse() * event.position
		position = pointer - _drag_offset
		moved = true
		keep_in_workspace()


func _end_drag_if_hidden() -> void:
	if not visible:
		_dragging = false

