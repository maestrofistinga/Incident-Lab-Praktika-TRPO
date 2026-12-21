extends "res://desktop_style.gd"

signal skip_requested

const BACKGROUND := Color("#071022")
const STATUS_COLOR := Color("#b6c8df")
const LIGHT := Color("#ecf3ff")

var _progress: ProgressBar
var _status: Label
var _progress_tween: Tween
var _revealing := false


func _ready() -> void:
	name = "BootScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content := column(center, 20)
	content.custom_minimum_size.x = 322
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_mark(content)
	var title := label(content, "Incident Lab", 38, LIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status = label(content, "Запуск учебной системы", 16, STATUS_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_progress = ProgressBar.new()
	_progress.name = "BootProgress"
	_progress.value = 6.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(248, 4)
	_progress.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.accessibility_name = "Подготовка учебной среды"
	_progress.add_theme_stylebox_override("background", box(Color("#2a405e"), Color.TRANSPARENT, 2))
	_progress.add_theme_stylebox_override("fill", box(Color("#a5c6ff"), Color.TRANSPARENT, 2))
	content.add_child(_progress)

	var hint := label(self, "Enter или Esc — пропустить", 13, STATUS_COLOR)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -49
	hint.offset_bottom = -27

	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.28)


func _build_mark(parent: Control) -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(88, 88)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", box(Color("#14294b"), Color("#46688f"), 23))
	parent.add_child(frame)
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(host)
	var glyph := Icon.new(&"logo", 18, Color("#c2d8ff"))
	host.add_child(glyph)
	glyph.set_anchors_preset(Control.PRESET_CENTER)
	glyph.offset_left = -9
	glyph.offset_right = 9
	glyph.offset_top = -9
	glyph.offset_bottom = 9
	glyph.pivot_offset = Vector2(9, 9)
	glyph.scale = Vector2.ONE * 2.85


func report(percent: float, description: String) -> void:
	_status.text = description
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	_progress_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_progress_tween.tween_property(_progress, "value", percent, 0.30)


func reveal_menu() -> void:
	_revealing = true
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	_progress.value = 100
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(self, "modulate:a", 0.0, 0.32)
	fade.finished.connect(queue_free)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not _revealing and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		skip_requested.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	var center := size * Vector2(0.5, 0.45)
	var radius := minf(size.x, size.y) * 0.53
	for ring in range(36, 0, -1):
		var fraction := float(ring) / 36.0
		draw_circle(center, radius * fraction, Color(0.19, 0.33, 0.58, 0.025 * (1.0 - fraction)), true, -1, true)

