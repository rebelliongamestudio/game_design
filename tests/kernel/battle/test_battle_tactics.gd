extends GutTest
## A unit's tactic: the two tables, what a pair of tactics makes of two units' strength, the
## commander's own pick and how far his hint is to be trusted.
const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_every_row_of_the_tables_is_whole() -> void:
	for tactic: String in repo.battle_tactics:
		var row := repo.battle_tactics[tactic]
		assert_has([BattleTactics._FOOT, BattleTactics._HORSE, BattleTactics._ARCHERS, SmallForce._ARM], row.arm, tactic)
		assert_eq(tactic in SmallForce._CHOICES, row.arm == SmallForce._ARM, tactic)
		assert_has(["attack", "hold"], row.stance, tactic)
		assert_true(row.flanked_permille in range(1, 1000), tactic + " fights worse when struck on the flank")
		for foe: String in row.against:
			assert_has(repo.battle_tactics, foe)
			assert_ne(foe, tactic, "no tactic has an edge over itself")
	assert_eq(BattleTactics._of_arm(repo, "guns"), [] as Array[String], "guns have no choice")


func test_strength_is_attack_by_matchup_by_defence() -> void:
	var advance := repo.battle_tactics["advance"]
	advance.attack_permille = 1200
	advance.defence_permille = 900
	advance.against["turtle"] = 800
	assert_eq(BattleTactics._strength_permille(repo, "advance", "turtle"), 864)
	assert_eq(BattleTactics._strength_permille(repo, "advance", ""), 1080, "a foe with no tactic changes nothing")
	assert_eq(BattleTactics._strength_permille(repo, "", "turtle"), 1000, "nor does a unit with none")
	assert_eq(BattleTactics._strength_permille(repo, "charge", "turtle", false), 1000, "horse that do not ride stand at 1000")


func test_a_ride_waits_for_its_rest() -> void:
	assert_true(BattleTactics._acts(repo, "charge", 0, 5))
	var rested := BattleTactics._ready_after(repo, "charge", 5)
	assert_false(BattleTactics._acts(repo, "charge", rested, 6), "it regroups the day after")
	assert_true(BattleTactics._acts(repo, "charge", rested, 7))
	assert_true(BattleTactics._acts(repo, "advance", 9, 5), "foot wait for nothing")


func test_flanked_a_turtle_suffers_most_and_no_tactic_as_before() -> void:
	assert_eq(BattleTactics._flanked_permille(repo, ""), int(repo.bal("battle_flanked_permille")))
	assert_lt(BattleTactics._flanked_permille(repo, "turtle"), BattleTactics._flanked_permille(repo, "advance"))
	assert_lt(BattleTactics._flanked_permille(repo, "advance"), BattleTactics._flanked_permille(repo, "guard_flanks"))


func test_the_panel_names_what_each_tactic_beats_and_what_beats_it() -> void:
	for tactic: String in repo.battle_tactics:
		if tactic in SmallForce._CHOICES:
			continue
		var named := BattleTactics.edges(repo, tactic)
		assert_false((named["strong"] + named["weak"]).any(func(foe: String) -> bool: return foe in SmallForce._CHOICES), "nor names what no foe can do")
		assert_false((named["strong"] as Array).is_empty(), "%s beats something" % tactic)
		assert_false((named["weak"] as Array).is_empty(), "%s has something to fear" % tactic)


func test_a_commander_picks_by_his_boldness_and_his_orders() -> void:
	var foot: Array[String] = [BattleTactics._FOOT]
	var none: Array[String] = []
	var offered := BattleTactics._of_arm(repo, BattleTactics._FOOT)
	assert_eq(BattleTactics._choose(repo, none, foot, 50, "attack"), "", "guns have nothing to pick from")
	assert_eq(BattleTactics._choose(repo, offered, none, 100, "attack"), "advance", "a bold man told to attack")
	assert_eq(BattleTactics._choose(repo, offered, none, 0, "hold"), "turtle", "a timid one told to hold")
	assert_eq(BattleTactics._choose(repo, ["charge", "wave_charge"] as Array[String], foot, 50, "attack"), "charge", "of the two that ride straight at foot")


func test_the_hint_is_right_between_half_and_most_of_the_time() -> void:
	assert_eq(BattleTactics._hint_permille(repo, 50, false), 667)
	assert_eq(BattleTactics._hint_permille(repo, 0, false), 500)
	assert_eq(BattleTactics._hint_permille(repo, 100, true), 850)
	assert_gt(BattleTactics._hint_permille(repo, 50, true), 667, "spies help")
	assert_eq([0, 50, 100].map(func(martial: int) -> int: return BattleTactics._hint_sureness(repo, martial)), [0, 1, 2])


func test_a_wrong_hint_names_another_tactic_of_that_arm() -> void:
	assert_eq(BattleTactics._hinted(repo, "charge", true, 7), "charge")
	for pick: int in 6:
		assert_has(["wave_charge", "strike_flank"], BattleTactics._hinted(repo, "charge", false, pick))


## What Samuel asked of the six pairs of horse, all else being equal.
func test_the_three_tactics_of_horse_against_each_other() -> void:
	var odds := func(own: String, foe: String, wide := false) -> int:
		return BattleRounds.odds_permille(BattleTactics._strength_permille(repo, own, foe, true, wide), BattleTactics._strength_permille(repo, foe, own))
	assert_eq(BattleTactics._of_arm(repo, BattleTactics._HORSE), ["charge", "wave_charge", "strike_flank"] as Array[String])
	for tactic in BattleTactics._of_arm(repo, BattleTactics._HORSE):
		assert_eq(odds.call(tactic, tactic), 500, tactic)
	assert_between(odds.call("wave_charge", "charge"), 570, 620, "waves are clearly better than one charge")
	assert_gt(odds.call("strike_flank", "charge"), 650, "enveloping is far better")
	assert_between(odds.call("wave_charge", "strike_flank"), 510, 570, "waves are a little better than enveloping")
	assert_gt(odds.call("strike_flank", "wave_charge", true), 600, "unless the wings go wide of them")

