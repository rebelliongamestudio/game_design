extends GutTest
## The works the first month is told about (StoryWorks): which they are, who of the king's men stands by
## them, what a scene calls them, and the answers and conditions that name them.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var s: GameState
var fields: Array


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 44)
	fields = ManorBuildings.grain_manors(data, s)


func after_each() -> void:
	TranslationServer.set_locale("en")


func __begin(cell: int, building: String) -> void:
	assert_true(ManorBuildings.start_work(data, s, cell, building, "test"))


func __seen() -> Array:
	var site := StoryWorks.site(data, s)
	return [site.cell, site.building, site.stands]


## The first of the king's regiments of `arm`, set down `off_m` metres from the works.
func __stand(arm: String, off_m := 0) -> String:
	var code := StoryWorks.nearest(data, s, arm)
	var unit := Regiment.edit_of(s, code)
	var at := MapManors.target_point_m(data, EnemyHost.KIND_MANOR, str(StoryWorks.site(data, s).cell))
	unit.x_m = at.x + off_m
	unit.y_m = at.y
	return code


func test_with_nothing_begun_it_is_the_grain_manor_with_the_most_people() -> void:
	assert_eq(__seen(), [fields[0], "", false])
	assert_false(TriggerDsl.evaluate("works_begun", s, data))


func test_the_first_begun_is_the_storys_until_one_stands() -> void:
	__begin(fields[2], "mill")
	s.day += 1
	__begin(fields[0], "granary")
	assert_eq(__seen(), [fields[2], "mill", false], "the one begun first, not the bigger manor's")
	assert_true(TriggerDsl.evaluate("works_begun", s, data))
	assert_false(TriggerDsl.evaluate("grain_works>=1", s, data), "begun is not standing")


func test_a_building_that_is_no_grain_work_is_not_the_storys() -> void:
	for code: String in data.manor_buildings:
		if not code in StoryWorks._BUILDINGS and ManorBuildings.start_work(data, s, fields[0], code, "test"):
			assert_eq(__seen(), [fields[0], "", false], code)
			return
	pending("no other building can go up there")


func test_men_are_there_once_they_have_halted_by_the_works() -> void:
	__begin(fields[0], "granary")
	var reach := int(data.bal("works_men_km") * 1000.0)
	var code := __stand("cavalry", reach + 100)
	assert_false(TriggerDsl.evaluate("men_at_works=cavalry", s, data), "too far off")
	__stand("cavalry", reach - 100)
	assert_true(TriggerDsl.evaluate("men_at_works", s, data))
	assert_true(TriggerDsl.evaluate("men_at_works=cavalry", s, data))
	assert_false(TriggerDsl.evaluate("men_at_works=infantry", s, data), "no foot among them")
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	assert_false(TriggerDsl.evaluate("men_at_works", s, data), "they only pass through")


func test_a_houses_regiment_is_not_the_kings() -> void:
	for code in StoryWorks._men_there(data, s) + [StoryWorks.nearest(data, s, "infantry"), StoryWorks.nearest(data, s, "cavalry")]:
		assert_true(HouseMen.is_kings(data, s, code), code)


func test_the_answers_name_a_regiment_and_a_law_and_change_nothing() -> void:
	var before := s.to_dict()
	var said := EventEffects.apply("show_regiment:infantry; show_law:tax_rate", s, data)
	assert_eq(s.to_dict(), before)
	assert_eq(said.map(func(e: Effect) -> Array: return [(e as Effect.Deed).kind, (e as Effect.Deed).about]),
		[["show_regiment", StoryWorks.nearest(data, s, "infantry")], ["show_law", "tax_rate"]])
	assert_ne((said[0] as Effect.Deed).about, "")


func test_a_scene_calls_the_works_by_name_in_either_language() -> void:
	__begin(fields[0], "granary")
	var words := StoryWorks.words(data, s)
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		var told := "{Works_manor}, {works_manor}: {works_building}".format(Words.args(NameAnswers._of(data, s), words))
		assert_eq(told, "%s, %s: %s" % [ManorPlace.label_of(data, fields[0]), ManorPlace.label_of(data, fields[0]),
			Words.building_name(NameAnswers.of_the_tables(data), "granary").to_lower()])
