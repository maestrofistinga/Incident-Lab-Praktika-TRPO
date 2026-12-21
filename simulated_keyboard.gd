extends LineEdit

const LATIN := "qwertyuiop[]asdfghjkl;'zxcvbnm,./"
const CYRILLIC := "йцукенгшщзхъфывапролджэячсмитьбю."
const PUNCTUATION := {
	KEY_BRACKETLEFT:"[", KEY_BRACKETRIGHT:"]", KEY_SEMICOLON:";",
	KEY_APOSTROPHE:"'", KEY_COMMA:",", KEY_PERIOD:".", KEY_SLASH:"/"
}
const SHIFT_LATIN := {
	KEY_BRACKETLEFT:"{", KEY_BRACKETRIGHT:"}", KEY_SEMICOLON:":",
	KEY_APOSTROPHE:'"', KEY_COMMA:"<", KEY_PERIOD:">", KEY_SLASH:"?"
}
const SHIFT_DIGITS_RUS := ")!\"№;%:?*("
const SHIFT_DIGITS_ENG := ")!@#$%^&*("

var russian := true


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and has_focus() and editable):
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	var code: Key = event.physical_keycode
	var text := _character(code, event.shift_pressed)
	if text.is_empty():
		return
	insert_text_at_caret(text)
	text_changed.emit(self.text)
	get_viewport().set_input_as_handled()


func _character(code: Key, shifted: bool) -> String:
	if code >= KEY_0 and code <= KEY_9:
		if shifted:
			var digits := SHIFT_DIGITS_RUS if russian else SHIFT_DIGITS_ENG
			return digits[code - KEY_0]
		return String.chr(code)
	if code == KEY_QUOTELEFT:
		return ("Ё" if shifted else "ё") if russian else ("~" if shifted else String.chr(96))
	if russian and code == KEY_SLASH and shifted:
		return ","
	if not russian and shifted and SHIFT_LATIN.has(code):
		return SHIFT_LATIN[code]
	var latin := String.chr(code).to_lower() if code >= KEY_A and code <= KEY_Z else str(PUNCTUATION.get(code, ""))
	if latin.is_empty():
		return ""
	var character := CYRILLIC[LATIN.find(latin)] if russian else latin
	return character.to_upper() if shifted else character

