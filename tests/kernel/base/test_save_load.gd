extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

const RunDir := preload("res://tests/run_dir.gd")
var data: DataRepository

func before_each() -> void:
	data = SuiteData.repo()

## A played state hashes the same after a save and a load — including a
## pending action_request in recent_outcomes whose params carry an
## int (a LAW_SET's {"value": 7}): without
## to_dict()'s normalisation, JSON's int->float round trip would make the loaded
## state's canonical JSON diverge from the in-memory state's.
func test_save_load_round_trip_hash_equal() -> void:
	var engine := TickEngine.new(data)
	var s := SuiteData.campaign(data, 42)
	engine.advance(s)
	engine.actions.execute(ActionRequest.make("LAW_SET", {"law": "church_policy", "value": "tithe"}), s)
	engine.actions.execute(ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": 7}), s)
	assert_true(__turn_a_manor(s), "a manor set to other work")
	var path := RunDir.dir("save_load").path_join("test_save.json")
	assert_true(SaveLoad.save_game(s, path))
	var loaded := SaveLoad.load_game(path)
	assert_not_null(loaded)
	assert_eq(SaveLoad._state_hash(loaded), SaveLoad._state_hash(s))

func __turn_a_manor(s: GameState) -> bool:
	for cell: int in data.cells:
		for focus: String in data.manor_focus:
			if ManorFocus.set_focus(data, s, cell, focus, Msg.make("manor.reason.town_passed")):
				return true
	return false

## Saves are versioned (GameState._SAVE_VERSION): a save from a NEWER build is refused (null) rather than
## half-loaded.
func test_save_version_written_and_newer_save_refused() -> void:
	var s := SuiteData.campaign(data, 42)
	var d := s.to_dict()
	assert_eq(int(d["version"]), GameState._SAVE_VERSION)
	var newer := d.duplicate(true)
	newer["version"] = GameState._SAVE_VERSION + 1
	assert_null(GameState._from_dict(newer),
		"a save from a newer build must be refused, not half-loaded")


## A record line is a message with whole-number params (the year, the gold):
## after a save and a load, through JSON that hands every number back as a
## float, the state hashes the same (invariant 7).
func test_a_record_message_round_trips_bit_exact() -> void:
	var d := SuiteData.campaign(data, 42).to_dict()
	d["records"] = {"char_x": {"lines": [Msg.make("record.caught_skimming", {"flow": "workshop", "season": "spring", "year": 1, "gold": 5})]}}
	var s := GameState._from_dict(d)
	var back := SuiteData.reloaded(s)
	assert_eq(SaveLoad._state_hash(back), SaveLoad._state_hash(s))
	assert_eq(back.people.record_of("char_x")[0], s.people.record_of("char_x")[0])


func test_roster_and_seats_round_trip() -> void:
	var repo := SuiteData.repo()
	var s := SuiteData.campaign(repo, 11)
	var path := RunDir.dir("save_load").path_join("test_roster_round_trip.json")
	assert_true(SaveLoad.save_game(s, path))
	var back := SuiteData.load_file(repo, path)
	assert_not_null(back)
	assert_eq(SaveLoad._state_hash(back), SaveLoad._state_hash(s))
	assert_eq(StateRecord.save_table(back.force.army_roster), StateRecord.save_table(s.force.army_roster))
	assert_eq(back.land.seated, s.land.seated)


## A save is read only by the version that wrote it.
func test_a_save_of_the_version_before_is_refused() -> void:
	var repo := SuiteData.repo()
	var d := SuiteData.campaign(repo, 11).to_dict()
	assert_eq(GameState._MIN_SAVE_VERSION, GameState._SAVE_VERSION)
	d["version"] = GameState._SAVE_VERSION - 1
	var path := RunDir.dir("save_load").path_join("test_old_save.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_null(SaveLoad.load_game(path))
	assert_eq(SaveLoad.last_error, "outdated")


func test_a_load_says_why_and_leaves_the_file_alone() -> void:
	var newer := SuiteData.campaign(SuiteData.repo(), 11).to_dict()
	newer["version"] = GameState._SAVE_VERSION + 1
	var path := RunDir.dir("save_load").path_join("test_refused_save.json")
	for case: Array in [[JSON.stringify(newer), "newer"], ["{\"version\": ", "corrupt"], ["[1]", "corrupt"]]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(case[0])
		f.close()
		assert_null(SaveLoad.load_game(path))
		assert_eq(SaveLoad.last_error, case[1])
		assert_eq(FileAccess.get_file_as_string(path), case[0])


## Words that look like a number of the save's own, or like the mark that tells them apart, are words still: the
## king may say them.
func test_words_that_look_like_a_saved_number_stay_words() -> void:
	var words: Array[String] = ["i5", "i-12", "f0000000000001440", "=", "=i5", "==x", "i05", "if", "", "five"]
	assert_eq(SavedValues.decode_values(JSON.parse_string(JSON.stringify(SavedValues.encode_values(words)))), Array(words))
	assert_eq(SavedValues.decode_values(SavedValues.encode_values({"a": [5, "i5", 1.5, true]})), {"a": [5, "i5", 1.5, true]})
	var s := SuiteData.campaign(data, 42)
	for said: String in ["i5", "=i5"]:
		AgentMemory.remember(data, s, "char_steward", "you", said, ["char_steward"], "council_chamber", s.tick)
	var back := SuiteData.reloaded(s)
	assert_eq(AgentMemory.exchanges_for(back, "char_steward").map(func(heard: AgentMemory.Exchange) -> String: return heard.text), ["i5", "=i5"])
	assert_eq(SaveLoad._state_hash(back), SaveLoad._state_hash(s))
