extends Button

const DRAG_THRESHOLD := 6.0

var _home_position: Vector2
var _pointer_start: Vector2
var _position_start: Vector2
var _dragging := false


func _init(caption: String, launch: Callable, initial_position: Vector2) -> void:
	name = caption
	accessibility_name = caption
	theme_type_variation = &"DesktopShortcut"
	_home_position = initial_position
	pressed.connect(func() -> void:
		if not _dragging:
			launch.call()
	)


func _ready() -> void:
	set_process_input(false)
	var surface := get_parent() as Control
	surface.resized.connect(_keep_in_workspace)
	visibility_changed.connect(_release_if_hidden)
	_keep_in_workspace()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_start = get_transform() * event.position
		_position_start = position
		set_process_input(true)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var surface := get_parent() as Control
		var point: Vector2 = surface.get_global_transform_with_canvas().affine_inverse() * event.position
		var delta := point - _pointer_start
		if not _dragging:
			if delta.length() < DRAG_THRESHOLD:
				return
			_dragging = true
			move_to_front()
		position = _within_workspace(_position_start + delta)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_release_pointer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_processing_input():
		_release_pointer()


func _release_if_hidden() -> void:
	if not is_visible_in_tree() and is_processing_input():
		_release_pointer()


func _release_pointer() -> void:
	set_process_input(false)
	if _dragging:
		_home_position = position
		# Button handles the same release after _input. Keep it from launching the app.
		set_deferred("_dragging", false)


func _keep_in_workspace() -> void:
	position = _within_workspace(_home_position)


func _within_workspace(target: Vector2) -> Vector2:
	var surface := get_parent() as Control
	return target.clamp(Vector2.ZERO, (surface.size - size).max(Vector2.ZERO))
