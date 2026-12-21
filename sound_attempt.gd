extends RefCounted

enum TestResult { NOT_RUN, FAILED, PASSED }

var active := false
var completed := false
var sound_enabled := true
var test_result := TestResult.NOT_RUN


func start() -> void:
	active = true
	completed = false
	sound_enabled = false
	test_result = TestResult.NOT_RUN


func set_sound_enabled(enabled: bool) -> void:
	if sound_enabled == enabled:
		return
	sound_enabled = enabled
	test_result = TestResult.NOT_RUN


func test_sound() -> bool:
	var passed := sound_enabled
	test_result = TestResult.PASSED if passed else TestResult.FAILED
	return passed


func can_complete() -> bool:
	return active and sound_enabled and test_result == TestResult.PASSED


func complete() -> bool:
	if not can_complete():
		return false
	active = false
	completed = true
	return true

