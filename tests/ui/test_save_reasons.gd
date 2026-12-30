extends SessionTest
## A save that cannot be opened: the player reads which of the three it is, on the title and in the
## pause menu, and the file is left byte for byte as it was (issue #2122).
const RunDir := preload("res://tests/run_dir.gd")
const SuiteData := preload("res://tests/suite_data.gd")

var _kept_path: String
var _kept_locale: String

func before_each() -> void:
	_kept_path = session.save_path
	_kept_locale = TranslationServer.get_locale()
	session.save_path = RunDir.dir("save_reasons").path_join("save.json")

func after_each() -> void:
	session.save_path = _kept_path
	TranslationServer.set_locale(_kept_locale)

func _write(bytes: String) -> void:
	var f := FileAccess.open(session.save_path, FileAccess.WRITE)
	f.store_string(bytes)
	f.close()

func _save_with(key: String, value: Variant) -> String:
	var d := SuiteData.campaign(SuiteData.repo(), 11).to_dict()
	d[key] = value
	return JSON.stringify(d, "\t", false, true)

## The title's and the pause menu's doors refuse `bytes` with `result`, in `key`'s words.
func _refused(bytes: String, result: int, key: String) -> void:
	_write(bytes)
	var before := FileAccess.get_file_as_bytes(session.save_path)
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	assert_eq(session.run(&"load_campaign", [session.save_path]), result)
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		await root.continue_saved_reign()
		await wait_process_frames(2)
		var said := String(TranslationServer.translate(key)).get_slice("{", 0)
		assert_ne(said, key, locale + " has the sentence")
		var title := root.current_screen.find_child("Status", true, false) as Label
		assert_string_contains(title.text, said)
		await root.load_saved_reign()
		var pause := root.find_child("PauseMenu", true, false).get_node("Panel/Col/Status") as Label
		assert_string_contains(pause.text, said)
	assert_eq(FileAccess.get_file_as_bytes(session.save_path), before, "the save is as it was")

func test_a_save_from_a_newer_game() -> void:
	await _refused(_save_with("version", GameState.SAVE_VERSION + 1), Kernel.Result.NEWER_SAVE, "campaign.newer_save")

func test_a_damaged_save() -> void:
	await _refused(_save_with("version", GameState.SAVE_VERSION).left(200), Kernel.Result.DAMAGED_SAVE, "campaign.damaged_save")

func test_a_save_on_a_map_this_copy_lacks() -> void:
	await _refused(_save_with("map_id", "no_such_map"), Kernel.Result.MAP_MISSING, "campaign.map_missing")
