extends GutTest
## The letter of the day the crown's capital is besieged (CapitalLetters): it opens by itself, says how long the town
## may hold and what else counts, and offers to call regiments back.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const PARTY := "half_brother"

var repo: DataRepository
var s: GameState
var capital := ""
var away := ""   ## another town of the crown's, where its regiments stand
var host := ""
var guard := ""   ## the regiment in the capital


func before_each() -> void:
	repo = Play.open_on_invasion(SuiteData.repo())
	s = SuiteData.campaign(repo, 7)
	s.tick = 1
	s.day = 1
	capital = repo.capital_of(repo.resolve_realm("player_realm")).code
	away = TownStores.realm_towns(repo, s).filter(func(town: String) -> bool: return town != capital)[0]
	for code: String in s.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, away), ArmySystem.ORDER_STANDBY)
	guard = Play.by_size(repo, Play.land_regiments(repo).filter(func(c: String) -> bool: return HouseMen.is_kings(repo, s, c)), false)[0]
	Play.place(repo, s, guard, Play.town_m(repo, capital), ArmySystem.ORDER_GARRISON)


func __rebels_rise() -> void:
	FactionSystem.found(repo, s, PARTY, "conspiracy", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts.open(repo, s, PARTY))
	host = s.revolt.host


## `of` sits down before the capital; the events of the day.
func __besiege(of: String) -> Array:
	host = of
	for code in HostMind.columns_of(s, host):
		Play.place(repo, s, code, Play.town_m(repo, capital), ArmySystem.ORDER_GARRISON)
	HostMind.edit_of(s, host).enter(HostMind.MODE_SIEGE, true)
	s.ai_hosts[host].aim(HostMind.KIND_TOWN, capital)
	EnemyHostMarch.ensure_deployments(repo, s)
	SiegeOpening.ensure_for(repo, s, host)
	return HostSieges.settle_day(repo, s, [])


## The capital has `units` of food, all of it in its stores.
func __leave_food(units: int) -> void:
	s.town_stock[capital] = TownStock.new(units)
	for code: String in ArmyGround.defenders_of(repo, s, capital):
		Regiment.edit_of(s, code).supplies = 0


func __letters() -> Array:
	return s.missives.filter(func(m: Missive) -> bool: return m.kind == CapitalLetters.KIND)


func __rebels_besiege() -> Missive:
	__rebels_rise()
	CapitalLetters.route(repo, s, __besiege(s.revolt.host))
	assert_eq(__letters().size(), 1)
	return __letters()[0] if not __letters().is_empty() else null


func __lines(m: Missive) -> Array:
	return m.facts.map(func(f: Missive.Fact) -> String: return Msg.key_of(f.told()))


func __words(m: Missive, key: String) -> String:
	for f in m.facts:
		if Msg.key_of(f.told()) == key:
			return Words.text(repo, s, f.told())
	return ""


func test_the_rebels_siege_of_the_capital_opens_a_letter_of_its_own() -> void:
	var m := __rebels_besiege()
	assert_eq(m.title, Msg.make("letter.title.capital_besieged", {"town": capital}))
	assert_eq(__lines(m), ["letter.battle.siege_sat_down_rebels", "letter.capital.food", "letter.capital.help_none",
		"letter.capital.still_to_win", "letter.text.revolt_ways"])
	assert_true(MissiveBoard.opens_itself(m))


func test_a_foreign_host_makes_the_same_letter_without_the_war_to_win() -> void:
	CapitalLetters.route(repo, s, __besiege(Play.host(repo, RaidHost.ROLE_MAIN)))
	assert_eq(__letters().size(), 1)
	assert_eq(__lines(__letters()[0]), ["letter.battle.siege_sat_down", "letter.capital.food", "letter.capital.help_none"])
	assert_true(MissiveBoard.opens_itself(__letters()[0]))


func test_another_town_and_the_days_after_make_none() -> void:
	var events := __besiege(Play.host(repo, RaidHost.ROLE_MAIN))
	for e: Dictionary in events:
		if e.has("town"):
			e["town"] = away
	CapitalLetters.route(repo, s, events)
	CapitalLetters.route(repo, s, HostSieges.settle_day(repo, s, []))
	assert_eq(__letters(), [])


func test_it_counts_the_days_of_food() -> void:
	__rebels_rise()
	var events := __besiege(s.revolt.host)
	var need := SiegeBlockade.need(repo, s, capital)
	assert_gt(need, 0)
	__leave_food(need * 6 + need - 1)
	CapitalLetters.route(repo, s, events)
	assert_string_starts_with(__words(__letters()[0], "letter.capital.food"), "As things stand, the town has food for 6 days.")


func test_a_town_with_nothing_left_says_so() -> void:
	__rebels_rise()
	var events := __besiege(s.revolt.host)
	__leave_food(0)
	CapitalLetters.route(repo, s, events)
	assert_has(__lines(__letters()[0]), "letter.capital.food_none")


func test_it_knows_of_a_regiment_on_its_way() -> void:
	__rebels_rise()
	var events := __besiege(s.revolt.host)
	var code: String = Play.land_regiments(repo).filter(func(c: String) -> bool: return c != guard)[0]
	Play.place(repo, s, code, Play.town_m(repo, away), ArmySystem.ORDER_MARCH)
	var unit := Regiment.edit_of(s, code)
	unit.dest_x_m = Play.town_m(repo, capital).x
	unit.dest_y_m = Play.town_m(repo, capital).y
	unit.tie.disengaging = 0   # it has come away from the rebels it stood among
	CapitalLetters.route(repo, s, events)
	assert_has(__lines(__letters()[0]), "letter.capital.help_coming")


func test_a_garrison_that_may_not_give_up_its_town_is_not_said_to_make_terms() -> void:
	__rebels_rise()
	var events := __besiege(s.revolt.host)
	for code: String in ArmyGround.defenders_of(repo, s, capital):
		s.law_in_force["unit:" + code] = LawsHeld.new({"own_surrender": LawVersion.new("forbid", 1)})
	CapitalLetters.route(repo, s, events)
	assert_eq(__lines(__letters()[0]).slice(1, 3), ["letter.capital.food_no_terms", "letter.capital.help_none_no_terms"])


func test_it_offers_to_call_back_the_regiments_that_are_nearest() -> void:
	var m := __rebels_besiege()
	var most := int(repo.bal("capital_call_back_most"))
	var offers := MissiveBoard.orders_of(repo, s, m)
	assert_between(offers.size(), 1, most)
	var days: Array = []
	for offer in offers:
		assert_eq(offer.request.action_code, "ARMY_MARCH")
		assert_eq(Msg.key_of(offer.label), "letter.order.call_back_days")
		var code: String = offer.request.params["regiment"]
		assert_true(Units.can_fight(repo, s, code))
		assert_false(code in ArmyGround.defenders_of(repo, s, capital))
		days.append(int(offer.label["params"]["days"]))
	var sorted := days.duplicate()
	sorted.sort()
	assert_eq(days, sorted, "who is there first comes first")


func test_a_regiment_on_its_way_is_offered_no_more_and_a_lifted_siege_offers_nothing() -> void:
	var m := __rebels_besiege()
	var code: String = MissiveBoard.orders_of(repo, s, m)[0].request.params["regiment"]
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	Regiment.edit_of(s, code).dest_x_m = Play.town_m(repo, capital).x
	Regiment.edit_of(s, code).dest_y_m = Play.town_m(repo, capital).y
	assert_false(MissiveBoard.orders_of(repo, s, m).any(func(o: OrderOffer) -> bool: return o.request.params["regiment"] == code))
	s.sieges.clear()
	assert_eq(MissiveBoard.orders_of(repo, s, m), [])


## The day as the kernel plays it: the capital's siege is told in this letter alone.
func test_the_days_battle_letter_does_not_tell_it_a_second_time() -> void:
	var e := {"kind": "siege_begin", "town": capital}
	assert_true(CapitalLetters.tells(repo, e))
	assert_false(CapitalLetters.tells(repo, {"kind": "siege_begin", "town": away}))
	assert_false(CapitalLetters.tells(repo, {"kind": "siege_fallen", "town": capital}))
