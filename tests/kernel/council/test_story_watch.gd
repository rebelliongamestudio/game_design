extends SessionTest
## StoryWatch keeps GameState.story_hold as the story's conditions stand, whatever changed them.

const SuiteData := preload("res://tests/suite_data.gd")
const PARTY := "half_brother"

var data: DataRepository


func before_each() -> void:
	data = session.kernel.data
	session.run(&"start_campaign", [42])


func test_a_reign_opens_with_it_written() -> void:
	var hold := session.kernel.state.story_hold
	assert_eq(hold.needed.size(), data.story_needs.size(), "in the first month everybody is needed")
	assert_eq([hold.may_be_taken, hold.put_down], [[], []])


## Each thing the conditions ask, changed by a command: the table is right when the command has been answered.
func test_a_command_that_changes_a_condition_changes_the_table() -> void:
	var hold := func() -> StoryHold: return session.kernel.state.story_hold
	session.fixture(func(s: GameState) -> void: s.tick = 14)
	assert_does_not_have(hold.call().needed, "char_lady_corina", "month 14 and no party of the Duke's")
	session.fixture(func(s: GameState) -> void: FactionSystem.found(data, s, PARTY, "petition", 50, []))
	assert_has(hold.call().needed, "char_lady_corina", "his party stands")
	session.fixture(func(s: GameState) -> void: EventState.edit_of(s).raise_flag("spears_turned"))
	assert_has(hold.call().may_be_taken, "char_marshal")
	session.fixture(func(s: GameState) -> void: EventState.edit_of(s).raise_flag("crown_officers"))
	assert_eq(hold.call().put_down, [PARTY] as Array[String])
	session.fixture(func(s: GameState) -> void: EventState.edit_of(s).drop_flag("crown_officers"))
	assert_eq(hold.call().put_down, [] as Array[String])


## The month's turn is a condition too: what follows that night already asks for the new month.
func test_the_turn_of_the_month_changes_it() -> void:
	session.fixture(func(s: GameState) -> void: s.tick = 13)
	assert_has(session.kernel.state.story_hold.needed, "char_chancellor")
	assert_not_null(session.run(&"next_tick"))
	assert_eq(session.kernel.state.tick, 14)
	assert_does_not_have(session.kernel.state.story_hold.needed, "char_chancellor")


## A save from before the table was kept gets it as it loads, and a save of today brings its own.
func test_an_older_save_gets_it_as_it_loads() -> void:
	session.fixture(func(s: GameState) -> void:
		s.tick = 24
		FactionSystem.found(data, s, PARTY, "petition", 50, [])
		EventState.edit_of(s).raise_flag("petition_split")
		EventState.edit_of(s).raise_flag("crown_officers"))
	var kept := session.kernel.state.story_hold.to_dict()
	var saved := session.kernel.state.to_dict()
	assert_true(saved.has("story_hold"))
	saved.erase("story_hold")
	var file := FileAccess.open(session.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved, "\t", false, true))
	file.close()
	session.run(&"restart")
	assert_eq(session.run(&"load_campaign", [session.save_path]), Kernel.Result.OK)
	assert_eq(session.kernel.state.story_hold.to_dict(), kept)
	DirAccess.remove_absolute(session.save_path)


## Effects of one line follow each other: what the first changes of the story, the second finds written down.
func test_an_effect_finds_what_the_one_before_it_changed() -> void:
	var s := session.kernel.state.copy()
	s.tick = 24
	EventEffects.apply("flag:crown_officers", s, data)
	assert_eq(s.story_hold.put_down, [] as Array[String], "alone, it is written down by whoever had it applied")
	s = session.kernel.state.copy()
	s.tick = 24
	EventEffects.apply("flag:crown_officers;flag:something_else", s, data)
	assert_eq(s.story_hold.put_down, [PARTY] as Array[String])


## What the tables' conditions ask is what the table is written again for (StoryWatch.__asked). One that asks
## something else would stand unnoticed until one of these moved: the key has to know of it first.
func test_the_conditions_ask_only_what_the_key_knows() -> void:
	var known := RegEx.create_from_string("^(always|never|flag=[a-z0-9_|]+|faction>=[a-z_]+:[a-z_]+|revolt=[a-z_]+:open|faction_scene_waits)$")
	var asked: Array[String] = []
	for rows: Array in data.story_needs.values():
		for need: StoryNeed in rows:
			asked.append_array([need.done_when, need.taken_when])
	for faction: String in data.factions:
		asked.append(data.factions[faction].enforced_by)
	for expression in asked:
		for clause in expression.split("&", false):
			assert_not_null(known.search(clause.strip_edges().trim_prefix("!")), clause)


## Each of them moved by itself, with nothing else: the table that stood is not taken for today's.
func test_whatever_of_it_moves_the_table_is_written_again() -> void:
	var s := session.kernel.state.copy()
	var needed := func(who: String) -> bool:
		StoryWatch.settle(data, s)
		return who in s.story_hold.needed
	s.tick = 24
	assert_false(needed.call("char_lady_corina"), "no party")
	FactionSystem.found(data, s, PARTY, "petition", 50, [])
	assert_true(needed.call("char_lady_corina"), "a faction")
	EventState.edit_of(s).raise_flag("petition_split")
	assert_false(needed.call("char_lady_corina"), "a flag")
	EventState.edit_of(s).schedule("c0_32", 25)
	assert_true(needed.call("char_lady_corina"), "a scene that waits")
	s.tick = 42
	EventState.edit_of(s).raise_flag("chapter_closed")
	assert_false(needed.call("char_duke_tomas"), "the month")
	s.revolt = Revolt.of(PARTY, "rebels", 1, [], "")
	assert_true(needed.call("char_duke_tomas"), "a revolt")
	Revolt.edit_of(s).verdict = Revolt.WON
	assert_false(needed.call("char_duke_tomas"), "its end")


## A copy tried and thrown away leaves the live state's table to itself.
func test_a_copy_that_went_another_way_does_not_answer_for_the_state() -> void:
	var s := session.kernel.state.copy()
	StoryWatch.settle(data, s)
	var tried := StateTx.trial(s)
	EventState.edit_of(tried).raise_flag("crown_officers")
	StoryWatch.settle(data, tried)
	assert_eq([tried.story_hold.put_down.size(), s.story_hold.put_down.size()], [1, 0])
	EventState.edit_of(s).raise_flag("crown_officers")
	StoryWatch.settle(data, s)
	assert_eq(s.story_hold.put_down.size(), 1)
