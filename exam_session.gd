extends RefCounted

const FILE := "user://exam-result.cfg"
const LENGTH := 10
const DURATION := 600

var tasks: Array = []
var submitted: Dictionary = {}
var finished := false
var abandoned := false
var last_score := -1
var deadline := 0.0
var save_error := OK
var _end_ticks := 0


func load_session() -> void:
	if OS.is_debug_build():
		return
	var file := ConfigFile.new()
	var error := file.load(FILE)
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			save_error = error
		return
	tasks = file.get_value("exam", "tasks", [])
	submitted = file.get_value("exam", "submitted", {})
	finished = file.get_value("exam", "finished", false)
	abandoned = file.get_value("exam", "abandoned", false)
	deadline = file.get_value("exam", "deadline", 0.0)
	last_score = file.get_value("exam", "last_score", score() if finished else -1)
	save_error = OK
	_end_ticks = Time.get_ticks_msec() + int(maxf(0.0, deadline - Time.get_unix_time_from_system()) * 1000)


func begin(ids: Array[String]) -> bool:
	load_session()
	if active() or ids.size() < LENGTH or save_error != OK:
		return false
	var previous_tasks := tasks
	var previous_submissions := submitted
	var previous_finished := finished
	var previous_abandoned := abandoned
	var previous_deadline := deadline
	var previous_ticks := _end_ticks
	ids.shuffle()
	tasks = ids.slice(0, LENGTH)
	submitted = {}
	finished = false
	abandoned = false
	deadline = Time.get_unix_time_from_system() + DURATION
	_end_ticks = Time.get_ticks_msec() + DURATION * 1000
	_save()
	if save_error != OK:
		tasks = previous_tasks
		submitted = previous_submissions
		finished = previous_finished
		abandoned = previous_abandoned
		deadline = previous_deadline
		_end_ticks = previous_ticks
		return false
	return true


func active() -> bool:
	return not tasks.is_empty() and not finished


func seconds_left() -> int:
	return maxi(0, ceili((_end_ticks - Time.get_ticks_msec()) / 1000.0))


func submit(id: String, success: bool) -> void:
	if active() and seconds_left() > 0 and id in tasks and not submitted.has(id):
		submitted[id] = success
		_save()


func finish(left_early: bool) -> void:
	if active():
		finished = true
		abandoned = left_early
		last_score = score()
		_save()


func score() -> int:
	return 0 if abandoned else submitted.values().count(true)


func _save() -> void:
	if OS.is_debug_build():
		return
	var file := ConfigFile.new()
	file.set_value("exam", "tasks", tasks)
	file.set_value("exam", "submitted", submitted)
	file.set_value("exam", "finished", finished)
	file.set_value("exam", "abandoned", abandoned)
	file.set_value("exam", "deadline", deadline)
	file.set_value("exam", "last_score", last_score)
	var pending := FILE + ".tmp"
	save_error = file.save(pending)
	if save_error == OK:
		save_error = DirAccess.rename_absolute(pending, FILE)
