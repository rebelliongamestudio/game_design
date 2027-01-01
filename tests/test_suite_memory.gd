extends GutTest
## A finished test file is freed at the end of its frame (tests/pre_run.gd), so a run does not
## hold every file's repository and campaign until its end. Nor does it hold the text of every assert that passed.

const PreRun := preload("res://tests/pre_run.gd")


## What the hook reads of GUT: the file that has just finished.
class FinishedFile extends RefCounted:
	var file: Variant
	func get_current_script_object() -> Variant:
		return file


func test_the_run_frees_each_file_as_it_ends() -> void:
	var called: Array = gut.end_script.get_connections().map(
		func(c: Dictionary) -> StringName: return (c["callable"] as Callable).get_method())
	assert_has(called, &"free_finished", "the pre-run hook listens for a file's end")


func test_the_finished_file_is_freed() -> void:
	var ended := FinishedFile.new()
	var file := Node.new()
	ended.file = file
	var id := file.get_instance_id()
	var hook := PreRun.new()
	hook.gut = ended
	hook.free_finished()
	assert_true(is_instance_id_valid(id), "not inside the signal that ended it")
	await get_tree().process_frame
	assert_false(is_instance_id_valid(id), "the file is freed with what its fields hold")
	hook.free_finished()   # a file already gone is left alone


func test_a_passed_assert_leaves_its_count_and_no_text() -> void:
	if DisplayServer.get_name() != "headless":
		pass_test("the editor's panel shows the texts")
		return
	var texts: Array = gut.get_current_test_object().pass_texts
	assert_true(true, "a message")
	assert_eq(1, 1, "another")
	assert_eq(texts.size(), 2, "each is counted")
	assert_eq("".join(texts), "", "and none is kept")


## GUT would write both values out first: for a mesh's bytes that is a text of many MB.
func test_long_values_are_compared_without_being_written_out() -> void:
	var bytes := PackedByteArray()
	bytes.resize(1000)
	for value: Variant in [bytes, "x".repeat(1000), PackedFloat32Array([1.5]), [1], {1: 2}]:
		assert_true(__same_bulky_type(value, value), type_string(typeof(value)))
	assert_false(__same_bulky_type("a", &"a"), "two types go GUT's own way")
	assert_false(__same_bulky_type(1, 1))
	assert_eq(bytes, bytes.duplicate())
	assert_ne(bytes, PackedByteArray([1]))
