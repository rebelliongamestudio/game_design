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
	assert_eq(SaveLoad.state_hash(loaded), SaveLoad.state_hash(s))

func __turn_a_manor(s: GameState) -> bool:
	for cell: int in data.cells:
		for focus: String in data.manor_focus:
			if ManorFocus.set_focus(data, s, cell, focus, Msg.legacy("turned")):
				return true
	return false

## Saves are versioned (GameState.SAVE_VERSION): the current version round
## trips, a save from a NEWER build is refused (null) rather than half-loaded,
## and a pre-versioning save (no field) still loads as version 1.
func test_save_version_written_and_newer_save_refused() -> void:
	var s := SuiteData.campaign(data, 42)
	var d := s.to_dict()
	assert_eq(int(d["version"]), GameState.SAVE_VERSION)
	var unversioned := d.duplicate(true)
	unversioned.erase("version")
	assert_not_null(GameState.from_dict(unversioned),
		"a pre-versioning save must still load")
	var newer := d.duplicate(true)
	newer["version"] = GameState.SAVE_VERSION + 1
	assert_null(GameState.from_dict(newer),
		"a save from a newer build must be refused, not half-loaded")


## A save before version 12 holds its army group, development and record lines
## as English sentences: they load as Msg.legacy, shown as written (I18N.md §7);
## a message already there is kept.
func test_an_older_save_s_step_19a_sentences_load_as_legacy() -> void:
	var d := SuiteData.campaign(data, 42).to_dict()
	d["version"] = 11
	var kept := Msg.make("development.reason.untended")
	d["army_group_log"] = [{"tick": 1, "day": 1, "group": "1", "change": "formed", "codes": "", "reason": "formed by the crown"}]
	d["development_log"] = [{"axis": "renaissance", "realm": "x", "delta": 1, "reason": "a school", "from_tier": 0, "to_tier": 0, "tick": 1},
		{"axis": "chivalry", "realm": "x", "delta": -1, "reason": kept, "from_tier": 0, "to_tier": 0, "tick": 1}]
	d["records"] = {"char_x": ["Caught skimming the war workshops, spring of year 1 (5 gold)"]}
	var s := GameState.from_dict(d)
	assert_eq(s.army_group_log[0].reason, Msg.legacy("formed by the crown"))
	assert_eq(s.development_log[0].reason, Msg.legacy("a school"))
	assert_eq(s.development_log[1].reason, kept)
	assert_eq(s.records["char_x"][0], Msg.legacy("Caught skimming the war workshops, spring of year 1 (5 gold)"))
	assert_eq(Words.text(NameAnswers.of(data, s), s.records["char_x"][0]), "Caught skimming the war workshops, spring of year 1 (5 gold)")


## A save before version 13 said by a flag of the story who was held: each becomes the mark on the
## person, and the preacher, who was in a cell, is not found about the court.
func test_an_older_save_s_prisoners_are_marked() -> void:
	var s := SuiteData.campaign(data, 42)
	EventEffects.apply("leave_court:char_chancellor:the knife", s, data)
	EventState.edit_of(s).flags.append_array(["c0_cassian_held", "chancellor_held", "aymer_held", "c0_charter"])
	var d := s.to_dict()
	d["version"] = 12
	var read := GameState.from_dict(d)
	assert_eq(read.event_state.flags, ["c0_charter"])
	for who: String in GameState.HELD_BY_FLAG.values():
		assert_eq((read.characters[who] as Character).is_held(), who != "char_duke_tomas", who)
	for who: String in ["char_prophet_cassian", "char_chancellor", "char_aymer"]:
		assert_eq(FactionSystem.at_court(read, who), who == "char_aymer", who)
	assert_eq(SaveLoad.state_hash(GameState.from_dict(read.to_dict())), SaveLoad.state_hash(read))


## A save before version 14 kept these lists as tables, each row under its id; three kinds of row did not
## carry it themselves. It loads as today's save of the same state does.
func test_an_older_save_s_tables_load_as_lists() -> void:
	var s := SuiteData.campaign(data, 42)
	var town: String = TownStores.realm_towns(data, s)[0]
	for id in [1, 2]:
		s.battle_events.append(BattleEvent.from_dict({"token": "e%d" % id, "day": id}))
		s.battle_records.append(BattleRecord.from_dict({"battle_id": id}))
		s.battle_orders.append(BattleOrder.new(BattleOrder.Request.new("w%d" % id)))
		s.army_tasks.append(ArmyTask.new("AT%d" % id))
		var levy := RecruitmentProject.new()
		levy.request.request_id = "r%d" % id
		s.recruitment_projects.append(levy)
		var batch := PrisonerBatch.new()
		batch.id = "b%d" % id
		s.prisoner_batches.append(batch)
		var proposal := PrisonerProposal.new()
		proposal.request.id = "p%d" % id
		s.prisoner_proposals.append(proposal)
		var group := ArmyGroup.new()
		group.id = str(id)
		s.army_groups.append(group)
	s.town_walls.append(TownWall.new(town, 3, 90))
	s.wall_damage.append(WallDamage.new(town, 300, true))
	s.learning.append(Learning.of(data.learnings["bombard"], 5))
	s.family_name = "Rex"
	var now := s.to_dict()
	var old := now.duplicate(true)
	old["version"] = 13
	var id_of := {"battle_events": func(row: Dictionary) -> String: return row["token"],
		"battle_records": func(row: Dictionary) -> String: return str(int(row["battle_id"])),
		"battle_orders": func(row: Dictionary) -> String: return row["request"]["id"],
		"army_tasks": func(row: Dictionary) -> String: return row["id"],
		"recruitment_projects": func(row: Dictionary) -> String: return row["request"]["request_id"],
		"prisoner_batches": func(row: Dictionary) -> String: return row["id"],
		"prisoner_proposals": func(row: Dictionary) -> String: return row["request"]["id"],
		"army_groups": func(row: Dictionary) -> String: return __take(row, "id"),
		"town_walls": func(row: Dictionary) -> String: return __take(row, "town"),
		"learning": func(row: Dictionary) -> String: return "%s:%s" % [__take(row, "axis"), GameState.decode_values(__take(row, "tier"))]}
	for list: String in id_of:
		var table := {}
		for row: Dictionary in old[list]:
			table[id_of[list].call(row)] = row
		old[list] = table
	old["player_setup"] = {"first_name": "Anne", "family_name": __take(old, "family_name"), "house_was": __take(old, "house_was")}
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(old))).to_dict()
	now = GameState.from_dict(JSON.parse_string(JSON.stringify(now))).to_dict()
	for key: String in now:
		assert_eq(back[key], now[key], key)


## A save before version 15 gave the king a place on the map, with what he had heard of his battles beside
## it: the news is read, the place and the orders to him go, and the reign plays on.
func test_an_older_save_with_the_king_on_the_road_loads_and_plays_on() -> void:
	var s := SuiteData.campaign(data, 42)
	s.battle_reports.append(KingReport.from_dict({"battle_id": 3, "day": 2, "received_day": 2, "title": "Battle of the Ford"}))
	s.battle_untold["4"] = BattleNews.Untold.new([BattleNews.Joined.of(4, "a", "att")])
	var garrison := OrderOutcome.new()
	garrison.action_code = "ARMY_GARRISON"
	s.recent_outcomes.append(garrison)
	var now := s.to_dict()
	var old: Dictionary = JSON.parse_string(JSON.stringify(now))
	old["version"] = 14
	old["king_state"] = {"x_m": 1000, "y_m": 2000, "route": [[21000, 2000]], "follow_code": "", "travel_state": "travelling",
		"last_advanced_day": 0, "battle_reports": __take(old, "battle_reports"), "battle_untold": __take(old, "battle_untold")}
	for code: String in ["KING_MOVE", "KING_FOLLOW", "KING_SAFE_DEPARTURE"]:
		var ride := garrison.to_dict()
		ride["action_code"] = code
		(old["recent_outcomes"] as Array).append(GameState.encode_values(ride))
	var back := GameState.from_dict(old)
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(GameState.from_dict(JSON.parse_string(JSON.stringify(now)))))
	assert_does_not_have(back.to_dict(), "king_state")
	assert_eq(back.battle_reports[0].title, "Battle of the Ford")
	assert_eq(TickEngine.new(data).resolve_day(back).status, "complete")


## `key` out of `row`, which has it no more.
func __take(row: Dictionary, key: String) -> Variant:
	var held: Variant = row[key]
	row.erase(key)
	return held


## A record line is a message with whole-number params (the year, the gold):
## after a save and a load, through JSON that hands every number back as a
## float, the state hashes the same (invariant 7).
func test_a_record_message_round_trips_bit_exact() -> void:
	var d := SuiteData.campaign(data, 42).to_dict()
	d["records"] = {"char_x": [Msg.make("record.caught_skimming", {"flow": "workshop", "season": "spring", "year": 1, "gold": 5})]}
	var s := GameState.from_dict(d)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(s))
	assert_eq(back.records["char_x"][0], s.records["char_x"][0])


func test_roster_and_seats_round_trip() -> void:
	var repo := SuiteData.repo()
	var s := SuiteData.campaign(repo, 11)
	var path := RunDir.dir("save_load").path_join("test_roster_round_trip.json")
	assert_true(SaveLoad.save_game(s, path))
	var back := SaveLoad.load_game(path)
	assert_not_null(back)
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(s))
	assert_eq(StateRecord.save_table(back.army_roster), StateRecord.save_table(s.army_roster))
	assert_eq(back.town_seat, s.town_seat)


func test_a_save_from_before_the_split_is_refused() -> void:
	var repo := SuiteData.repo()
	var d := SuiteData.campaign(repo, 11).to_dict()
	d["version"] = GameState.MIN_SAVE_VERSION - 1
	var path := RunDir.dir("save_load").path_join("test_old_save.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_null(SaveLoad.load_game(path))
	assert_eq(SaveLoad.last_error, "outdated")


func test_a_load_says_why_and_leaves_the_file_alone() -> void:
	var newer := SuiteData.campaign(SuiteData.repo(), 11).to_dict()
	newer["version"] = GameState.SAVE_VERSION + 1
	var path := RunDir.dir("save_load").path_join("test_refused_save.json")
	for case: Array in [[JSON.stringify(newer), "newer"], ["{\"version\": ", "corrupt"], ["[1]", "corrupt"]]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(case[0])
		f.close()
		assert_null(SaveLoad.load_game(path))
		assert_eq(SaveLoad.last_error, case[1])
		assert_eq(FileAccess.get_file_as_string(path), case[0])
