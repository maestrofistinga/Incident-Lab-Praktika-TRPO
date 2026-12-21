extends RefCounted

const FILE := "user://incident-history.jsonl"
var completed: Dictionary = {}


func load_history() -> void:
	completed.clear()
	if OS.is_debug_build() or not FileAccess.file_exists(FILE):
		return
	var file := FileAccess.open(FILE, FileAccess.READ)
	if file == null:
		return
	while file.get_position() < file.get_length():
		var line := file.get_line().strip_edges()
		if line.is_empty():
			continue
		var parser := JSON.new()
		if parser.parse(line) != OK:
			continue
		var parsed: Variant = parser.data
		if not (parsed is Dictionary and parsed.get("success") == true):
			continue
		var id: String = str(parsed.get("ticket_id", ""))
		# Earlier builds recorded these grouped tickets with a separate variant ID.
		if id == "sound" or id == "network":
			id = str(parsed.get("variant_id", ""))
		if not id.is_empty():
			completed[id] = true


func record_completion(entry: Dictionary) -> Error:
	var id: String = entry.ticket_id
	if completed.has(id):
		return OK
	if OS.is_debug_build():
		completed[id] = true
		return OK
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(FILE) else FileAccess.WRITE
	var file := FileAccess.open(FILE, mode)
	if file == null:
		return FileAccess.get_open_error()
	file.seek_end()
	var data := ("\n" if file.get_position() > 0 else "") + JSON.stringify(entry) + "\n"
	file.store_string(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		completed[id] = true
	return error



func reset_results() -> Error:
	if OS.is_debug_build():
		completed.clear()
		return OK
	if FileAccess.file_exists(FILE):
		var error := DirAccess.remove_absolute(FILE)
		if error != OK:
			return error
	completed.clear()
	return OK
