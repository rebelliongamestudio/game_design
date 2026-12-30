extends GutTest
## `kernel.realm`, `kernel.laws` and `kernel.learning` (RealmAnswers, LawAnswers, LearningAnswers,
## docs/architecture/KERNEL_INTERFACE.md §6): the realm's month, what is said of the others, its laws, and
## how each thing it may learn stands.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel
var mine: String


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [44])
	k.step()
	mine = k.data.resolve_realm("player_realm")


func after_each() -> void:
	DevMode.on = false


func __edit(edit: Callable) -> void:
	k.post(&"fixture", [edit])
	k.step()


## A part a call, until nothing is left; the figures are those worked out at once, and the reign is not written.
func test_the_month_is_reckoned_a_part_at_a_time() -> void:
	__edit(func(s: GameState) -> void: s.tick += 1)
	assert_false(k.realm.is_reckoned())
	var key := k.realm.month_key()
	var before := k.state.fingerprints()
	var parts := 0
	while not k.realm.reckon_a_part():
		parts += 1
		if parts > 500:
			break
	assert_eq(parts, k.land.provinces_of(mine).size() + 1, "each province, then the realm")
	assert_true(k.realm.is_reckoned())
	assert_eq(k.state.fingerprints(), before)
	assert_eq(k.realm.month_key(), key)
	var fresh := RealmEconomy.recompute_all(k.data, k.state)
	for province in k.land.provinces_of(mine):
		assert_eq(RealmEconomy.province(k.data, k.state, province).tax, fresh[province].tax, province)


func test_another_realms_strength_is_common_talk() -> void:
	var other: String = k.data.kingdoms[mine].neighbor_codes[0]
	assert_true(Msg.is_message(k.realm.told_strength_of(other)))
	DevMode.on = true
	assert_true(k.realm.told_strength_of(other) is String, "the number, in DEV MODE")


func test_who_is_at_court() -> void:
	var minister := String(k.state.people.council.values()[0])
	assert_true(k.realm.is_at_court(minister))
	assert_false(k.realm.is_at_court("you"), "the king himself")
	assert_false(k.realm.is_at_court("nobody"))


func test_a_decree_is_answered_at_once_and_has_its_number() -> void:
	var law: String = k.data.laws.keys()[0]
	assert_eq(k.laws.decreed(law), LawSystem.decreed(k.data, k.state, law))
	assert_eq(k.laws.decree_id(law), LawDecree.id_of(k.state, law))
	assert_eq(k.laws.decreed("no such law"), "")
	__edit(func(s: GameState) -> void: s.country.decree(law, LawDecree.new("x", 9, 1)))
	assert_eq(k.laws.decreed(law), "x")
	assert_eq(k.laws.decree_id(law), 9)


func test_how_a_thing_stands_with_the_king() -> void:
	var things := LearningRule.at_tier(k.data, "renaissance", 1)
	var stands := func() -> Array: return things.map(func(r: LearningRule) -> int: return k.learning.stand_of(r.code))
	__edit(func(s: GameState) -> void: s.country.learning.clear())
	assert_eq(stands.call(), [0, 0, 0], "SHUT below the score")
	assert_eq(k.learning.stand_of("no such thing"), LearningAnswers.Stand.SHUT)
	var need := DevelopmentTier.score_for(k.data, "renaissance", 1)
	__edit(func(s: GameState) -> void:
		DevelopmentSystem.move(k.data, s, mine, "renaissance", 1 + need - DevelopmentSystem.score(s, mine, "renaissance"), Msg.make("test")))
	assert_eq(stands.call(), [1, 1, 1], "OPEN")
	assert_gt(k.learning.score("renaissance"), need)
	assert_eq(k.learning.waiting(), Learnings.waiting(k.data, k.state))
	assert_null(k.learning.chosen("renaissance", 1))
	var today := k.state.absolute_day()
	__edit(func(s: GameState) -> void: s.country.learn(Learning.of(things[1], today)))
	assert_eq(stands.call(), [LearningAnswers.Stand.CLOSED, LearningAnswers.Stand.AT_WORK, LearningAnswers.Stand.CLOSED])
	assert_eq(k.learning.chosen("renaissance", 1).ready_day, today + things[1].days)
	__edit(func(s: GameState) -> void:
		s.country.learning.clear()
		s.country.learn(Learning.of(things[1], today - things[1].days)))
	assert_eq(k.learning.stand_of(things[1].code), LearningAnswers.Stand.MASTERED)


func test_a_figure_by_its_name() -> void:
	for metric: String in k.state.metrics.keys() + [ArmyTraining.FIGURE, "no such figure"]:
		assert_eq([k.realm.figure(metric), k.realm.has_figure(metric)],
			[RealmFigures.now(k.data, k.state, metric), RealmFigures.has(k.state, metric)], metric)


func test_a_faction_is_there_once_it_is_founded() -> void:
	assert_false(k.realm.has_faction("half_brother"))
	__edit(func(s: GameState) -> void: FactionSystem.found(k.data, s, "half_brother", "conspiracy", 45, ["char_player_ansel_harrow"]))
	assert_true(k.realm.has_faction("half_brother"))
