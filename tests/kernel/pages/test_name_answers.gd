extends GutTest
## `kernel.names` (NameAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what a person and a unit are called
## now, which is all that Words asks of a reign.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var state: GameState
var names: NameAnswers


func after_each() -> void:
	TranslationServer.set_locale("en")


func before_each() -> void:
	data = SuiteData.repo()
	state = SuiteData.campaign(data, 42)
	names = NameAnswers._of(data, state)


func test_a_person_is_called_as_the_reign_has_them() -> void:
	for id: String in state.people.characters:
		assert_eq(names.person(id), (state.people.characters[id] as Character).display_name, id)
	assert_eq(names.person("nobody"), "")
	assert_eq(Words.person_name(names, "nobody"), "nobody", "the id for one neither holds")
	Character.edit_of(state, "char_steward").display_name = "Somebody Else"
	assert_eq(Words.person_name(names, "char_steward"), "Somebody Else", "a name the tables did not write stands")


## A company by its own name, any other by its label; a foe out of sight too, for a letter that names him.
func test_a_unit_by_its_label_or_its_companys_name() -> void:
	for code: String in ArmySystem.roster(data, state):
		assert_eq(names.unit(code), Units.label_of(data, code, state, code), code)
	var hired: String = state.force.regiments.keys()[0]
	state.force.unit_to_write(hired).company = "ravens"
	assert_eq(names.unit(hired), data.companies["ravens"].named())
	assert_eq(names.unit("nobody"), "nobody")
	assert_string_contains(Words.say(names, "ui.war.deploy.halt", {"who": Msg.make("words.person", {"character": "char_steward"})}),
		Words.person_name(names, "char_steward"))


## Before a reign the tables' own names stand.
func test_without_a_reign_the_tables_say_it() -> void:
	var person := data.authored_person("char_steward")
	var their_names := NameAnswers.of_the_tables(data)
	assert_eq(Words.person_name(their_names, "char_steward"), Words.text(their_names, person.named()))
	var code: String = ArmySystem.roster(data, null).keys()[0]
	assert_eq(their_names.unit(code), Units.label_of(data, code, null, code))
	assert_eq(their_names.person("char_steward"), "")


## A line that names nothing needs nobody to ask. One that does is a mistake of who words it, and is reported.
func test_a_line_without_names_is_worded_with_nobody_to_ask() -> void:
	var fixed := Msg.make("words.days", {"n": 3})
	assert_eq(Words.text(null, fixed), Words.text(names, fixed))
	for told: Array in [["words.person", "character", "char_steward"], ["words.regiment", "regiment", "r_x"]]:
		assert_string_contains(Words.text(null, Msg.make(told[0], {told[1]: told[2]})), told[2], "the bare id")


## The title stands before any reign: `kernel.names` has the tables alone then, and says every line of it.
func test_the_title_is_worded_before_a_reign() -> void:
	var kernel := Kernel.new(data)
	assert_null(kernel.state)
	var shown := TitleRealm.caption_of(data, ReignAnswers.of(data, state))
	var town: String = shown["place"]
	var house: String = shown["house"]
	for want: Array in [["en", "Sixty years · one crown · %s seats at the table", "%s, seat of House %s", "Spring, the first year of the reign", "House %s"],
			["zh", "六十年 · 一顶王冠 · 议事桌旁%s个席位", "%s，%s家族的治所", "春季，在位第一年", "%s家族"]]:
		TranslationServer.set_locale(want[0])
		var seats := Words.say(kernel.names, "ui.menu.number.%d" % data.seats.size())
		assert_false(seats.begins_with("ui."), "a number in words")
		assert_eq(Words.say(kernel.names, "ui.menu.tagline", {"count": seats}), want[1] % seats)
		assert_eq(Words.say(kernel.names, "ui.menu.caption_place", {"place": town, "house": house}), want[2] % [town, house])
		assert_eq(Words.say(kernel.names, "ui.menu.caption_when", {"season": shown["season"]}), want[3])
		assert_eq(Words.say(kernel.names, "ui.manors.house", {"family": house}), want[4] % house)
