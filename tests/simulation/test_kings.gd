extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const KingPlay := preload("res://tools/balance/king_play.gd")
## Explicit opt-in: every kind of king of tools/balance/king_play.gd reigns, does what his
## kind does, and reigns the same way again on the same seed. Whole reigns are played by
## tools/balance/kings.gd, not here.

const SEED := 3
const MONTHS := 1
## Orders each king gives in his first month whatever the seed.
const HIS_OWN := {"quiet": [], "steward": [], "builder": ["MANOR_BUILD"], "soldier": ["ARMY_RECRUIT"],
	"gentle": ["LAW_SET"], "hard": ["LAW_SET"], "random": [], "mended": [], "dumper": ["MANOR_BUILD"], "warden": [], "asker": ["AID_ASK"], "almoner": ["ROYAL_RELIEF"], "mason": [], "castellan": [], "captain": ["ARMY_RECRUIT"], "hirer": [], "raiser": [], "starver": [], "burner": [], "reclaimer": ["ARMY_RECRUIT"]}


## The reign's treasury is empty every morning.
class Penniless extends "res://tools/balance/chapter0_policies.gd":
	func play_day() -> DayReply:
		var day := super()
		run(&"fixture", [func(live: GameState) -> void: Purses.put(live, "treasury", 0.0, Msg.ok())])
		return day


func test_each_king_reigns_and_the_same_seed_gives_the_same_reign(king: String = use_parameters(KingPlay.KINGS + KingPlay.PROBES)) -> void:
	var player := KingPlay.new(SuiteData.loaded())
	var reign := player.play(king, SEED, MONTHS)
	assert_eq(reign["error"], "", king)
	assert_eq((reign["month"] as Array).size(), MONTHS, "%s: a row a month" % king)
	assert_true((reign["year"] as Dictionary).has(str(MONTHS)), "%s: the last month has the fuller row" % king)
	assert_eq(reign["year"][str(MONTHS)]["revolt"], "none", "%s: nobody rises in the first month" % king)
	for code: String in HIS_OWN[king]:
		assert_gt(int((reign["orders"] as Dictionary).get(code, {}).get("given", 0)), 0, "%s gives %s" % [king, code])
	if king == "quiet":
		assert_eq(reign["orders"], {}, "the quiet king gives no order")
	assert_eq(JSON.stringify(player.play(king, SEED, MONTHS)), JSON.stringify(reign), "%s: the same reign again" % king)


func test_a_nudge_moves_a_host_a_little_and_the_same_number_moves_it_the_same_way() -> void:
	var repo := SuiteData.loaded()
	var here := SuiteData.campaign(repo, SEED)
	var host: String = EnemyHost.host_codes(here)[0]
	var again := here.copy()
	var before := here.copy()
	KingPlay.move_columns(repo, here, host, 1)
	KingPlay.move_columns(repo, again, host, 1)
	var moved := 0
	for code: String in ArmySystem.live_regiments(repo, before, host):
		var step := Vector2i(here.force.foes[code].x_m - before.force.foes[code].x_m, here.force.foes[code].y_m - before.force.foes[code].y_m)
		assert_lte(maxi(absi(step.x), absi(step.y)), KingPlay.NUDGE_M, code)
		moved += int(step != Vector2i.ZERO)
	assert_gt(moved, 0, "the host has moved")
	assert_eq(again.to_dict(), here.to_dict(), "the same number, the same places")
	KingPlay.move_columns(repo, before, host, 2)
	assert_ne(before.to_dict(), here.to_dict(), "another number, other places")


func test_an_order_left_out_is_never_given() -> void:
	var player := KingPlay.new(SuiteData.loaded())
	player.without.assign(["LAW_SET"])
	assert_false((player.play("gentle", SEED, MONTHS)["orders"] as Dictionary).has("LAW_SET"))


## The captain's two months with a rising in the first, as the test of the revolt played them; {} before.
var __rising := {}


func test_a_revolt_begins_in_the_month_asked_for_and_the_captain_goes_for_its_seat() -> void:
	var player := KingPlay.new(SuiteData.loaded())
	player.rising = 1
	var reign := player.play("captain", SEED, 2)
	__rising = reign
	assert_eq(reign["error"], "")
	assert_eq(int(reign["revolt"]["day"]), 1, "they rise on the month's first day")
	assert_gt(int(reign["rose"]["rebels"]), 0, "with men")
	assert_gt(int((reign["orders"] as Dictionary).get("ARMY_TASK", {}).get("given", 0)), 0, "he sends his men to the town they muster at")
	player.rising = 0
	assert_eq(player.play("captain", SEED, MONTHS)["revolt"], {}, "nobody rises where it is not asked for")


func test_a_king_answers_by_another_policy_when_told_and_the_reign_says_so() -> void:
	var player := KingPlay.new(SuiteData.loaded())
	var own := player.play("captain", SEED, 2)
	player.policy = "cheapest"
	var other := player.play("captain", SEED, 2)
	assert_eq(other["error"], "")
	assert_eq([own["policy"], other["policy"]], ["", "cheapest"])
	assert_ne(other["events"], own["events"], "he answers otherwise")
	assert_gt(int((other["orders"] as Dictionary).get("ARMY_RECRUIT", {}).get("given", 0)), 0, "and rules as before")


func test_a_king_whose_treasury_is_empty_pays_his_orders_from_his_own_purse() -> void:
	var player := KingPlay.new(SuiteData.loaded())
	player.player = Penniless.new(SuiteData.loaded())
	player.rising = 1
	var orders: Dictionary = player.play("captain", SEED, 2)["orders"]
	assert_gt(int(orders.get("TREASURY_GIFT", {}).get("given", 0)), 0, "he gives of his own gold")
	assert_gt(int(orders.get("ARMY_TASK", {}).get("given", 0)), 0, "and his men go to the town the rebels muster at")


func test_a_king_who_heeds_the_warnings_sends_a_regiment_to_the_capital_he_has_left_empty() -> void:
	var player := KingPlay.new(SuiteData.loaded())
	player.rising = 1
	var deaf := __rising if not __rising.is_empty() else player.play("captain", SEED, 2)
	player.heeds = true
	var reign := player.play("captain", SEED, 2)
	assert_eq(reign["error"], "")
	assert_eq([deaf["heeds"], reign["heeds"], deaf["capital"]], [false, true, []])
	assert_eq((reign["capital"] as Array).map(func(row: Array) -> String: return row[1]).count("guard"), 1, "one guard, and he keeps it")
	assert_eq(JSON.stringify(player.play("captain", SEED, 2)), JSON.stringify(reign), "the same reign again")
