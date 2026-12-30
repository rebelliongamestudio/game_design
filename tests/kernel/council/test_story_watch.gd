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
