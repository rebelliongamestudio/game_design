extends GutTest
## What the king has his realm learn (REALM_LEARN, Learnings, GAME_RULES.md "Development axes"): one thing
## a tier, its price and its days, and what each brings from the day it is mastered.

const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")

const OTHER := {"renaissance": "chivalry", "chivalry": "renaissance"}

var repo: DataRepository
var s: GameState
var sys: ActionSystem
var player: String


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 12345)
	s.tick = 1   # month 0 has the days of month 1 (Calendar.absolute_day)
	sys = ActionSystem.new(repo)
	player = repo.resolve_realm("player_realm")
	s.realm.treasury = 20000.0


## The realm's score comes to the first tier of `axis`.
func __reach(axis: String) -> void:
	DevelopmentSystem.move(repo, s, player, axis, 1 + __bound(axis) - DevelopmentSystem.score(s, player, axis), Msg.make("test"))


func __bound(axis: String) -> int:
	return repo.development_axes.filter(func(t: DevelopmentTier) -> bool: return t.axis == axis and t.tier == 1)[0].min_score


func __ask(code: String) -> ActionRequest:
	return ActionRequest.make(Learnings.ORDER, {"learning": code})


func __refusal(code: String) -> String:
	return Msg.key_of(sys.validate(__ask(code), s))


## `code` as good as mastered today in `state`.
func __worth(code: String, channel: String) -> float:
	return repo.learning_effects.filter(func(r: LearningEffect) -> bool: return r.code == code and r.channel == channel)[0].worth(repo)


func __next_day() -> void:
	s.day += 1
	if s.day > Calendar.DAYS_PER_TICK:
		s.day = 1
		s.tick += 1


## Three at the first tier of each axis, each with something it brings; a bound the balance may move.
func test_the_table_offers_three_a_side() -> void:
	for axis: String in DevelopmentTier.AXES:
		assert_eq(repo.learnings.values().filter(func(r: LearningRule) -> bool: return r.axis == axis and r.tier == 1).size(), 3, axis)
	for code in repo.learnings:
		var rule := repo.learnings[code]
		assert_true(repo.learning_effects.any(func(r: LearningEffect) -> bool: return r.code == code), code + " brings something")
		assert_gt(rule.gold, 0, code)
		assert_gt(rule.days, 0, code)
		assert_eq(rule.other_axis(), OTHER[rule.axis], code)


func test_nothing_is_open_below_the_tier() -> void:
	assert_eq(Learnings._choices(repo, s), [] as Array[LearningRule])
	assert_eq(__refusal("bombard"), "order.refused.learning_tier")
	assert_eq(__refusal("no_such_thing"), "order.refused.learning_unknown")
	__reach("renaissance")
	assert_eq(Learnings._choices(repo, s).map(func(r: LearningRule) -> String: return r.code), ["bombard", "masons_school", "printing_house"])
	assert_eq(__refusal("couched_lance"), "order.refused.learning_tier", "each side by its own score")
	s.realm.treasury = repo.learnings["bombard"].gold - 1.0
	s.realm.lord_gold = 0.0
	assert_eq(__refusal("bombard"), "order.refused.no_gold")


## What the page of what the realm learns asks the rules (LearningScreen).
func test_the_choices_that_wait_and_what_was_chosen() -> void:
	assert_eq(Learnings.waiting(repo, s), 0)
	__reach("renaissance")
	__reach("chivalry")
	assert_eq(Learnings.waiting(repo, s), 2, "one a side, however many things it is between")
	assert_null(Learnings.chosen(s, "renaissance", 1))
	sys.execute(__ask("bombard"), s)
	assert_eq(Learnings.waiting(repo, s), 1)
	assert_eq(Learnings.chosen(s, "renaissance", 1).code, "bombard")
	assert_eq(DevelopmentTier.score_for(repo, "renaissance", 1), __bound("renaissance"))


func test_a_choice_costs_its_gold_and_the_other_score_and_closes_the_tier() -> void:
	__reach("renaissance")
	var rule := repo.learnings["bombard"]
	var chivalry := DevelopmentSystem.score(s, player, "chivalry")
	var outcome := sys.execute(__ask("bombard"), s)
	assert_true(outcome.ok)
	assert_eq(int(s.realm.treasury), 20000 - rule.gold, "its price and no fee")
	assert_eq(DevelopmentSystem.score(s, player, "chivalry"), chivalry + rule.other_score)
	assert_eq(s.country.development_log[-1].reason["key"], "development.reason.learning_chosen")
	assert_eq([s.country.learning.size(), s.country.learning[0].axis, s.country.learning[0].tier], [1, "renaissance", 1])
	for code: String in ["bombard", "masons_school", "printing_house"]:
		assert_eq(__refusal(code), "order.refused.learning_chosen", code)
	__reach("chivalry")
	assert_true(sys.execute(__ask("knights_oath"), s).ok, "the other side has its own choice, at the same time")


## Every line of the order's outcome has its words.
func test_the_outcome_says_what_was_paid_begun_and_lost() -> void:
	__reach("renaissance")
	sys.execute(__ask("masons_school"), s)
	var effects: Array[Effect] = s.orders.recent_outcomes[-1].effects
	var said := effects.map(func(e: Effect) -> String: return Words.text(NameAnswers._of(repo, s), e.reason))
	assert_eq(said, ["The Masons' School: its price", "The Masons' School: mastered in 120 days", "the realm chose to learn: The Masons' School"])


## Mastered on its day and not before; the score that fell since takes nothing back.
func test_it_is_mastered_on_its_day_for_good() -> void:
	__reach("renaissance")
	sys.execute(__ask("bombard"), s)
	var ready := Learnings.chosen(s, "renaissance", 1).ready_day()
	assert_eq(ready, s.absolute_day() + repo.learnings["bombard"].days)
	for i in repo.learnings["bombard"].days:
		assert_eq(Learning.mastered(s), [] as Array[String])
		assert_eq(__mastered_today(), 0)
		__next_day()
	assert_eq(Learning.mastered(s), ["bombard"] as Array[String])
	assert_eq(__mastered_today(), 1)
	assert_true("learned_bombard" in s.court.event_state.flags)
	DevelopmentSystem.move(repo, s, player, "renaissance", -1000, Msg.make("test"))
	assert_true("bombard" in DevelopmentSystem.unlocked(repo, s, player))
	__next_day()
	assert_eq(__mastered_today(), 0, "told once")


## The engine's day tells it by letter, once.
func test_the_day_brings_the_letter() -> void:
	SuiteData.master(repo, s, "knights_oath")
	Learnings.chosen(s, "chivalry", 1).begun += 1
	var engine := TickEngine.new(repo)
	for i in 3:
		assert_true(engine._advance_day(s))
	var letters := s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "learned")
	assert_eq(letters.size(), 1)
	assert_true("learned_knights_oath" in s.court.event_state.flags, "and the story knows of it")
	assert_eq(Words.text(NameAnswers._of(repo, s), letters[0].title), "Mastered: The Knights' Oath")


## The day a choice opens has its letter, once, even if the score falls and comes back.
func test_the_day_a_choice_opens_brings_the_letter() -> void:
	var engine := TickEngine.new(repo)
	var told := func() -> Array[Missive]: return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == MissiveLog.LEARNING_OPEN)
	assert_true(engine._advance_day(s))
	assert_eq(told.call().size(), 0)
	__reach("renaissance")
	assert_true(engine._advance_day(s))
	assert_eq(told.call().size(), 1)
	var letter: Missive = told.call()[0]
	assert_eq(letter.day, s.absolute_day(), "on the day the king has before him")
	assert_eq(Words.text(NameAnswers._of(repo, s), letter.title), "A choice for the realm to learn: the Renaissance")
	assert_string_contains(Words.fact_line(NameAnswers._of(repo, s), letter.facts[0]), "The Bombard, The Masons' School and The Printing House")
	DevelopmentSystem.move(repo, s, player, "renaissance", -100, Msg.make("test"))
	assert_true(engine._advance_day(s))
	__reach("renaissance")
	assert_true(engine._advance_day(s))
	assert_eq(told.call().size(), 1, "told once")
	__reach("chivalry")
	assert_true(engine._advance_day(s))
	assert_eq(told.call().size(), 2, "the other side has its own")


func test_a_choice_made_at_once_brings_no_letter() -> void:
	__reach("renaissance")
	sys.execute(__ask("bombard"), s)
	Learnings.tell_open(repo, s)
	assert_eq(__letters(MissiveLog.LEARNING_OPEN), 0)


## To the player's realm the bombard comes by the choice alone; the others have it with the tier and choose nothing.
func test_the_bombard_is_the_kings_choice_and_the_others_tier() -> void:
	var raider := repo.resolve_realm("raider_realm")
	for realm: String in [player, raider]:
		s.country.development_to_write(realm).tier_renaissance = 1
	assert_false("bombard" in DevelopmentSystem.unlocked(repo, s, player))
	assert_true("bombard" in DevelopmentSystem.unlocked(repo, s, raider))
	SuiteData.master(repo, s, "printing_house")
	assert_false("bombard" in DevelopmentSystem.unlocked(repo, s, player))
	SuiteData.master(repo, s, "bombard")
	assert_true("bombard" in DevelopmentSystem.unlocked(repo, s, player))
	s.country.development_to_write(player).tier_renaissance = 2
	assert_true("arquebus" in DevelopmentSystem.unlocked(repo, s, player), "what no choice offers comes with the tier")


## One place answers for the tiers and for what is mastered, and only the player's realm masters anything.
func test_effect_rows_hold_the_tiers_and_the_mastered() -> void:
	s.country.development_to_write(player).tier_renaissance = 1
	SuiteData.master(repo, s, "printing_house")
	var rows := DevelopmentSystem._effect_rows(repo, s, player, "church_opinion")
	assert_eq(rows.map(func(r: DevelopmentEffect) -> bool: return r is LearningEffect), [false, true])
	assert_eq(DevelopmentSystem._effect_rows(repo, s, repo.resolve_realm("raider_realm"), "church_opinion").filter(
		func(r: DevelopmentEffect) -> bool: return r is LearningEffect).size(), 0)
	var lines := DevelopmentSystem.month_lines(repo, s, 0).filter(func(l: Change.OfMetric) -> bool: return l.metric == "legitimacy")
	assert_eq(lines.size(), 1)
	assert_almost_eq(lines[0].delta, __worth("printing_house", "legitimacy"), 0.001)


func test_the_masons_school_walls_a_town_cheaper_and_sooner() -> void:
	var gold := TownWalls.price(repo, s)
	var days := TownWalls.days_of_work(repo, s)
	assert_eq([gold, days], [int(repo.bal("town_wall_gold")), int(repo.bal("town_wall_days"))])
	SuiteData.master(repo, s, "masons_school")
	assert_eq([TownWalls.price(repo, s), TownWalls.days_of_work(repo, s)], [2800, 60])
	var town := TownWalls.most_exposed(repo, s, Siege.towns(s))
	assert_true(sys.execute(ActionRequest.make("TOWN_WALL", {"town": town}), s).ok)
	assert_eq([int(s.realm.treasury), s.land.town(town).wall.days], [20000 - 2800, 60])


func test_the_college_of_arms_raises_every_houses_regard() -> void:
	var houses := HouseContract.houses(repo, s)
	for family: String in houses:
		HouseBook.edit_of(s, family).memory = -20
	var before := HouseContract.regards(repo, s, houses)
	assert_false(__says_learned(houses[0]))
	SuiteData.master(repo, s, "college_of_arms")
	var after := HouseContract.regards(repo, s, houses)
	for family: String in houses:
		assert_eq(int(after[family]), mini(int(before[family]) + 10, 100), family)
	assert_true(__says_learned(houses[0]), "the house's page says where it comes from")


func __says_learned(family: String) -> bool:
	return MapCards._house_card(repo, s, family).facts.any(func(f: Variant) -> bool: return f.code == "learned")


## The crown's men break later, and are called shaken later; a foe's do not.
func test_the_knights_oath_lets_the_crowns_men_stand_longer() -> void:
	var f := Drawn.draw_up(Drawn.field(repo, 9461, ["infantry"], ["infantry"], 50))
	var ours: String = f.att[0] if Units.realm_of(f.repo, f.att[0], f.state) == player else f.def[0]
	var theirs: String = f.def[0] if ours == f.att[0] else f.att[0]
	var at := int(f.repo.bal("battle_break_morale"))
	Regiment.edit_of(f.state, ours).morale = at
	Regiment.edit_of(f.state, theirs).morale = at
	assert_true(MilitaryQuality.worn(f.repo, f.state, ours))
	SuiteData.master(repo, f.state, "knights_oath")
	assert_eq([MilitaryQuality.break_morale(f.repo, f.state, ours), MilitaryQuality.break_morale(f.repo, f.state, theirs)], [14, 20])
	assert_false(MilitaryQuality.worn(f.repo, f.state, ours))
	assert_true(MilitaryQuality.worn(f.repo, f.state, theirs))


## A charge of the crown's horse costs the block it meets 15% more; a foe's costs what it did.
func test_the_couched_lance_makes_the_charge_strike_harder() -> void:
	var f := Drawn.draw_up(Drawn.field(repo, 9461, ["cavalry"], ["infantry"], 50))
	assert_true(BattleCharge._charging(f.repo, f.state, f.battle, f.att[0], f.def[0]))
	var plain := Drawn.context(f, f.def[0]).loss_permille
	SuiteData.master(repo, f.state, "couched_lance")
	var crowns := Units.realm_of(f.repo, f.att[0], f.state) == player
	@warning_ignore("integer_division")
	assert_eq(Drawn.context(f, f.def[0]).loss_permille, plain * 1150 / 1000 if crowns else plain)
	assert_true(crowns, "the fixture's horse are the crown's")


func test_a_save_keeps_it() -> void:
	__reach("renaissance")
	sys.execute(__ask("bombard"), s)
	var saved := s.to_dict()
	var back := SuiteData.load_save(repo, JSON.parse_string(JSON.stringify(saved)))
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(saved))
	assert_eq([Learnings.chosen(back, "renaissance", 1).code, Learnings.chosen(back, "renaissance", 1).ready_day()],
		["bombard", Learnings.chosen(s, "renaissance", 1).ready_day()])


## How many things the day's end tells the king his realm has mastered.
func __mastered_today() -> int:
	var before := __letters(MissiveLog.LEARNED)
	Learnings.settle_day(repo, s)
	return __letters(MissiveLog.LEARNED) - before


func __letters(kind: String) -> int:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == kind).size()
