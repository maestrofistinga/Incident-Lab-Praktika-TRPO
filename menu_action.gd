extends Button

const RESPONSE_TIME := 0.14
const PRESS_TIME := 0.08

var _normal: StyleBoxFlat
var _hover: StyleBoxFlat
var _pressed: StyleBoxFlat
var _surface: StyleBoxFlat
var _response: Tween
var _pointer_inside := false
var _held := false


func _ready() -> void:
	_normal = get_theme_stylebox("normal") as StyleBoxFlat
	_hover = get_theme_stylebox("hover") as StyleBoxFlat
	_pressed = get_theme_stylebox("pressed") as StyleBoxFlat
	if not (_normal and _hover and _pressed):
		return

	_surface = _normal.duplicate()
	for state in [&"normal", &"hover", &"pressed"]:
		add_theme_stylebox_override(state, _surface)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_update_surface)
	focus_exited.connect(_update_surface)
	button_down.connect(_set_pressed.bind(true))
	button_up.connect(_set_pressed.bind(false))
	_update_surface()


func _set_hover(inside: bool) -> void:
	_pointer_inside = inside
	_update_surface()


func _set_pressed(held: bool) -> void:
	_held = held
	_update_surface()


func _update_surface() -> void:
	var target := _normal
	if _held:
		target = _pressed
	elif _pointer_inside or has_focus():
		target = _hover
	if _response != null and _response.is_valid():
		_response.kill()
	if _surface.bg_color == target.bg_color and _surface.border_color == target.border_color:
		return
	var duration := PRESS_TIME if _held else RESPONSE_TIME
	_response = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_response.tween_property(_surface, "bg_color", target.bg_color, duration)
	_response.tween_property(_surface, "border_color", target.border_color, duration)

