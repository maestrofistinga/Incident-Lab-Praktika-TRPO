extends Control

const Icon = preload("res://desktop_icon.gd")
const INK := Color("#182438")
const SUB := Color("#4e6078")
const LINE := Color("#d5e0ec")
const PAPER := Color("#ffffff")
const PANEL := Color("#f4f7fb")
const ACCENT := Color("#394fb1")
const ACTIVE := Color("#e8edff")
const GREEN := Color("#11684c")
const MINT := Color("#e5f5ec")
const AMBER := Color("#8a4c10")
const CREAM := Color("#fff0df")

var heading_font: SystemFont


func box(fill: Color, border := Color.TRANSPARENT, radius := 8, padding := Vector4.ZERO, shadow := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding.x
	style.content_margin_top = padding.y
	style.content_margin_right = padding.z
	style.content_margin_bottom = padding.w
	style.shadow_size = shadow
	style.shadow_color = Color("#13263d50")
	style.shadow_offset = Vector2(0, 7) if shadow else Vector2.ZERO
	return style


func column(parent: Control, separation := 10) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


func row(parent: Control, separation := 10) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


func stretch(parent: Control) -> void:
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(space)


func label(parent: Control, value: String, size_px := 15, color := INK, wrap := false) -> Label:
	var node := Label.new()
	node.text = value
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size_px)
	if size_px >= 20 and heading_font != null:
		node.add_theme_font_override("font", heading_font)
	node.add_theme_color_override("font_color", color)
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node


func heading(parent: Control, title: String, description := "") -> void:
	label(parent, title, 30, INK, true)
	if not description.is_empty():
		label(parent, description, 15, SUB, true)


func button(parent: Control, caption: String, action: Callable, style: StringName = &"Button") -> Button:
	var node := Button.new()
	node.text = caption
	node.theme_type_variation = style
	node.pressed.connect(action)
	parent.add_child(node)
	return node


func tile(symbol: StringName, dimensions := 35) -> PanelContainer:
	var node := PanelContainer.new()
	var fill := ACTIVE
	var foreground := ACCENT
	var border := Color.TRANSPARENT
	match symbol:
		&"logo":
			fill = ACCENT
			foreground = PAPER
		&"start":
			fill = PAPER
			border = LINE
		&"folder":
			fill = Color("#ffebc9")
			foreground = Color("#805222")
		&"trash", &"check":
			fill = MINT
			foreground = GREEN
		&"sound", &"task", &"network":
			fill = Color("#dbf2f5")
			foreground = Color("#22657b")
	node.custom_minimum_size = Vector2(dimensions, dimensions)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.add_theme_stylebox_override("panel", box(fill, border, 8))
	node.add_child(Icon.new(symbol, 18, foreground))
	return node


func card(parent: Control, fill := PAPER, border := LINE) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(fill, border, 9, Vector4(14, 11, 14, 11)))
	parent.add_child(panel)
	return column(panel, 5)


func pill(parent: Control, caption: String, fill := ACTIVE, color := ACCENT) -> Label:
	var node := label(parent, caption, 13, color)
	node.add_theme_stylebox_override("normal", box(fill, Color.TRANSPARENT, 6, Vector4(9, 4, 9, 4)))
	return node


func notice(parent: Control, caption: String, good: bool) -> void:
	if caption.is_empty():
		return
	var panel := card(parent, MINT if good else CREAM, LINE)
	label(panel, caption, 14, GREEN if good else AMBER, true)


func input_field(parent: Control, placeholder: String, initial := "") -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.text = initial
	field.clear_button_enabled = true
	parent.add_child(field)
	return field


func selector(parent: Control, options: PackedStringArray, chosen: int, picked: Callable) -> OptionButton:
	var control := OptionButton.new()
	for option in options:
		control.add_item(option)
	control.select(chosen)
	control.item_selected.connect(picked)
	parent.add_child(control)
	return control


func check_button(parent: Control, checked: bool, action: Callable, accessible: String) -> CheckButton:
	var control := CheckButton.new()
	control.button_pressed = checked
	control.accessibility_name = accessible
	control.toggled.connect(action)
	parent.add_child(control)
	return control


func scroll_column(parent: Control, height: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = height
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := column(scroll, 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return list


func light_theme() -> Theme:
	var skin := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI"])
	skin.default_font = font
	heading_font = SystemFont.new()
	heading_font.font_names = font.font_names
	heading_font.font_weight = 600
	skin.default_font_size = 15
	skin.set_color("font_color", "Label", INK)
	for kind in [&"Primary", &"Quiet", &"WindowAction", &"DesktopShortcut", &"Selected"]:
		skin.set_type_variation(kind, &"Button")
	_button_style(skin, &"Button", PAPER, ACTIVE, Color("#dce4fb"), INK, LINE)
	_button_style(skin, &"Primary", ACCENT, Color("#3046a3"), Color("#253685"), PAPER)
	_button_style(skin, &"Quiet", Color.TRANSPARENT, ACTIVE, Color("#dce4fb"), INK)
	_button_style(skin, &"Selected", ACTIVE, Color("#dce4fb"), Color("#cbd7f7"), ACCENT)
	_button_style(skin, &"DesktopShortcut", Color.TRANSPARENT, Color("#ffffff29"), Color("#ffffff38"), PAPER)
	_button_style(skin, &"WindowAction", Color.TRANSPARENT, Color("#d9e4f2"), Color("#c8d6e8"), INK, Color.TRANSPARENT, Vector4(4, 4, 4, 4))
	for kind in [&"OptionButton", &"MenuButton", &"CheckButton"]:
		_button_style(skin, kind, PAPER, ACTIVE, Color("#dce4fb"), INK, LINE)
	for kind in [&"LineEdit", &"TextEdit"]:
		skin.set_color("font_color", kind, INK)
		skin.set_color("font_placeholder_color", kind, SUB)
		skin.set_color("caret_color", kind, INK)
		skin.set_color("selection_color", kind, Color("#cbd7f7"))
		skin.set_color("font_selected_color", kind, INK)
		skin.set_stylebox("normal", kind, box(PAPER, LINE, 7, Vector4(10, 8, 10, 8)))
		skin.set_stylebox("focus", kind, box(Color.TRANSPARENT, ACCENT, 7))
	skin.set_color("font_color", "PopupMenu", INK)
	skin.set_stylebox("panel", "PopupMenu", box(PAPER, LINE, 8, Vector4(5, 6, 5, 6), 5))
	skin.set_stylebox("hover", "PopupMenu", box(ACTIVE, Color.TRANSPARENT, 6))
	return skin


func _button_style(
	skin: Theme, kind: StringName, normal: Color, hover: Color, pressed: Color, foreground: Color,
	stroke := Color.TRANSPARENT, padding := Vector4(12, 8, 12, 8)
) -> void:
	skin.set_stylebox("normal", kind, box(normal, stroke, 7, padding))
	skin.set_stylebox("hover", kind, box(hover, stroke, 7, padding))
	skin.set_stylebox("pressed", kind, box(pressed, stroke, 7, padding))
	skin.set_stylebox("disabled", kind, box(Color("#eaf0f6"), LINE, 7, padding))
	var outline := box(Color.TRANSPARENT, Color("#5872c1"), 7)
	outline.set_border_width_all(2)
	skin.set_stylebox("focus", kind, outline)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		skin.set_color(state, kind, foreground)
	skin.set_color("font_disabled_color", kind, SUB)

