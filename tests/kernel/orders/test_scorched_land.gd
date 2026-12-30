extends GutTest
## Laying a province waste (ScorchedLand; GAME_RULES.md, "Laying land waste"): when it burns, what it takes from a hungry
## host and from the realm, when it is refused, and that the sheet says what comes of it.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var actions: ActionSystem
## A province a house controls, with members of its at court.
var province := ""
var house := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 44)
	actions = ActionSystem.new(repo)
	s.metrics["treasury"] = 1000.0
	__know_an_enemy()
	for code: String in s.land.provinces_of(repo.resolve_realm("player_realm")):
		house = MapManors.controller_of(repo, s, code)
		if house != MapManors.crown(s) and not __kin().is_empty():
			province = code
			return
	fail_test("the pack has no province of a house that is at court")


func __kin() -> Array:
	return s.people.characters.keys().filter(func(id: String) -> bool:
		return (s.people.characters[id] as Character).family_name == house and FactionSystem.at_court(s, id))


## The main host has its camp, and the crown has seen it.
func __know_an_enemy() -> void:
	var main: String = repo.raid_hosts.filter(func(row: RaidHost) -> bool: return row.role == RaidHost.ROLE_MAIN)[0].host_code
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	EnemyMuster._ensure_depots(repo, s)
	s.sight.enemy_food_news.append(EnemyFoodNews._make(main, s.absolute_day(), Sighting.SEEN, EnemyFood.AMPLE, EnemyHost.home_m(repo, s, main), ""))


func __order(of := province) -> ActionRequest:
	return ActionRequest.make("PROVINCE_WASTE", {"province": of})


func __refused(of := province) -> String:
	return Msg.key_of(actions.validate(__order(of), s))


func __ride() -> Array[CourierRide]:
	var events: Array[CourierRide] = []
	for day in 60:
		if s.post.couriers.is_empty():
			break
		events.append_array(CourierArrivals.ride_day(repo, s))
	return events


func __letters() -> Array:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "waste")


func __month() -> void:
	s.day = Calendar.DAYS_PER_TICK
	ArmyConduct._settle_provinces(repo, s)
	s.day = 1
	s.tick += 1


func test_nothing_burns_before_the_courier_arrives() -> void:
	assert_true(actions.execute(__order(), s).ok)
	assert_eq(s.post.couriers.size(), 1)
	assert_eq(Forage.stripped(s, province), 0)
	assert_false(Hazards.is_active(s, "wasted:" + province))
	__ride()
	assert_eq(Forage.stripped(s, province), 1000)
	assert_true(Hazards.is_active(s, "wasted:" + province))
	assert_eq(__letters().size(), 1)


func test_a_hungry_host_finds_nothing_and_the_land_recovers_in_ten_months() -> void:
	actions.execute(__order(), s)
	__ride()
	assert_eq(Forage.day_capacity(repo, s, province, 5), 0)
	for i in 9:
		__month()
	assert_eq(Forage.stripped(s, province), 100)
	assert_true(Hazards.is_active(s, "wasted:" + province))
	__month()
	assert_eq(Forage.stripped(s, province), 0)
	assert_false(Hazards.is_active(s, "wasted:" + province))


func test_the_province_s_card_says_it_and_when_it_is_whole_again() -> void:
	var said := func() -> Array: return MapCards.province_card(repo, s, province).facts.filter(
		func(f: FactCard.Fact) -> bool: return f.code == "wasted").map(func(f: FactCard.Fact) -> Variant: return f.text)
	assert_eq(said.call(), [])
	actions.execute(__order(), s)
	__ride()
	assert_eq(said.call(), [Msg.make("card.wasted", {"n": 10})])
	for i in 9:
		__month()
	assert_eq(said.call(), [Msg.make("card.wasted", {"n": 1})])
	__month()
	assert_eq(said.call(), [])


func test_a_card_in_full_says_it_once() -> void:
	var crowns: String = MapManors.controlled_provinces(repo, s)[0]
	actions.execute(__order(crowns), s)
	__ride()
	var card := MapCards.province_card(repo, s, crowns)
	assert_true(card.is_full())
	var codes := card.facts.map(func(f: FactCard.Fact) -> String: return f.code)
	assert_eq(codes.count("wasted"), 1)
	assert_false(card.facts.any(func(f: FactCard.Fact) -> bool: return f.code == "hazard" \
		and (f.text as Dictionary)["params"]["hazard"] == Msg.make("hazard.label.wasted", {"province": crowns})))


func test_what_is_left_of_the_fire_goes_down_by_the_day() -> void:
	assert_eq(ScorchedLand.burnt_permille(s).size(), 0)
	actions.execute(__order(), s)
	__ride()
	var burnt := ScorchedLand.burnt_permille(s)
	assert_eq(burnt.keys(), [province])
	s.day = 1
	assert_eq(ScorchedLand.burnt_permille(s)[province], 1000)
	s.day = 16
	assert_eq(ScorchedLand.burnt_permille(s)[province], 950)
	var asked := LandAnswers.new(repo, func() -> GameState: return s).burnt_cells()
	assert_eq(asked.size(), s.land.manors_of(province).size(), "a view asks by the cell")
	assert_eq(asked.values().min(), 950)
	for i in 10:
		__month()
	assert_eq(ScorchedLand.burnt_permille(s).size(), 0)


func test_the_harvest_of_its_grain_and_herds_falls_and_nothing_else_s() -> void:
	actions.execute(__order(), s)
	__ride()
	var seen := {}
	for cell: int in s.land.manors_of(province):
		for good: String in ["grain", "iron"]:
			seen[good] = Hazards.yield_permille(repo, s, cell, good)
	assert_lt(seen["grain"], 1000)
	assert_eq(seen["iron"], 1000)


## Every figure of the sheet is what the realm pays.
func test_what_it_costs_is_what_the_sheet_said() -> void:
	var card := ScorchedLand.terms(repo, s, province)
	var people: Dictionary = card.fact("waste_people").text["params"]
	var grudge: Dictionary = card.fact("waste_house").text["params"]
	var court := card.facts.filter(func(f: FactCard.Fact) -> bool: return f.code == "waste_council").map(func(f: FactCard.Fact) -> Array:
		return [f.label["params"]["character"], f.text["params"]["points"], f.warns])
	assert_eq(court, [[s.people.council["chaplain"], 6, true], [s.people.council["marshal"], 3, false]])
	var ride: int = card.fact("waste_ride").text["params"]["n"]
	var priest: String = s.people.council["chaplain"]
	var marshal: String = s.people.council["marshal"]
	var before := {}
	for who: String in [priest, marshal] + __kin():
		before[who] = (s.people.characters[who] as Character).opinion
	var gold: float = s.metrics["treasury"]
	assert_true(actions.execute(__order(), s).ok)
	assert_eq(gold - float(s.metrics["treasury"]), float(CourierKind.fee_of(repo, CourierKind.ORDINARY)))
	assert_eq((s.people.characters[priest] as Character).opinion - int(before[priest]), -6)
	assert_eq((s.people.characters[marshal] as Character).opinion - int(before[marshal]), 3)
	assert_eq(CourierSystem.days_left(repo, s, s.post.couriers[0]), ride)
	var mood := {"peasant_contentment": s.metrics["peasant_contentment"], "unrest": s.metrics["unrest"]}
	for who: String in __kin():
		before[who] = (s.people.characters[who] as Character).opinion
	__ride()
	assert_eq(float(mood["peasant_contentment"]) - float(s.metrics["peasant_contentment"]), float(people["contentment"]))
	assert_eq(float(s.metrics["unrest"]) - float(mood["unrest"]), float(people["unrest"]))
	assert_eq(grudge["house"], house)
	for who: String in __kin():
		assert_eq(int(before[who]) - (s.people.characters[who] as Character).opinion, int(grudge["points"]), who)
		assert_eq(Msg.key_of((s.people.characters[who] as Character).opinion_log[-1].reason), "opinion.reason.land_wasted")


func test_what_is_refused() -> void:
	assert_eq(__refused("nowhere"), "order.refused.no_such_province")
	var abroad: String = repo.provinces.keys().filter(func(code: String) -> bool:
		return s.land.realm_of(code) == repo.resolve_realm("raider_realm"))[0]
	assert_eq(__refused(abroad), "order.refused.waste_not_ours")
	s.land.strip_to(province, 500)
	assert_eq(__refused(), "order.refused.waste_bare")
	s.land.strip_to(province, 499)
	assert_eq(__refused(), "")
	s.metrics["treasury"] = 0.0
	s.metrics["lord_gold"] = 0.0
	assert_ne(__refused(), "")
	s.metrics["treasury"] = 1000.0
	actions.execute(__order(), s)
	assert_eq(__refused(), "order.refused.waste_rides")


## A house in open obstruction lays the order aside as it does a decree (FactionSystem.lays_aside).
func test_a_house_in_open_obstruction_lays_the_order_aside() -> void:
	assert_null(ScorchedLand.terms(repo, s, province).fact("waste_aside"), "a house that obeys is not warned of")
	FactionSystem.found(repo, s, "half_brother", "obstruction", 60, [__kin()[0]])
	assert_true(FactionSystem.lays_aside(repo, s, province))
	var warning := ScorchedLand.terms(repo, s, province).fact("waste_aside")
	assert_eq(warning.text, Msg.make("card.waste_land.aside", {"house": house}))
	assert_true(warning.warns)
	assert_eq(ScorchedLand.terms(repo, s, province).facts.map(func(f: FactCard.Fact) -> String: return f.code),
		["waste_ride", "waste_aside", "waste_council", "waste_council"], "nothing that will not come of it")
	var before := {"unrest": s.metrics["unrest"], "peasant_contentment": s.metrics["peasant_contentment"]}
	assert_true(actions.execute(__order(), s).ok)
	var mind := (s.people.characters[__kin()[0]] as Character).opinion
	var events := __ride()
	assert_eq(Forage.stripped(s, province), 0)
	assert_false(Hazards.is_active(s, "wasted:" + province))
	assert_eq({"unrest": s.metrics["unrest"], "peasant_contentment": s.metrics["peasant_contentment"]}, before)
	assert_eq((s.people.characters[__kin()[0]] as Character).opinion, mind)
	assert_eq(__letters()[0].facts[0].text, Msg.make("letter.waste.aside", {"house": house, "province": province}))
	assert_eq(CourierNews._headline(repo, events[-1]), Msg.make("news.courier.waste_laid_aside", {"province": province}))
	assert_eq(__refused(), "", "he may send it again")


func test_a_province_lost_while_he_rode_is_not_burned_and_a_letter_says_so() -> void:
	actions.execute(__order(), s)
	s.land.move_province(province, repo.resolve_realm("raider_realm"))
	var events := __ride()
	assert_eq(Forage.stripped(s, province), 0)
	assert_eq(Msg.key_of(__letters()[0].facts[0].text), "letter.waste.too_late")
	assert_eq(CourierNews._headline(repo, events[-1]), Msg.make("news.courier.waste_lost", {"province": province}))


## The order is its name and the place its courier rides to: a save keeps nothing new.
func test_the_courier_reads_back_from_a_save() -> void:
	actions.execute(__order(), s)
	var back := SuiteData.reloaded(s)
	assert_eq(back.post.couriers[0].wastes(), province)
	assert_eq(back.post.couriers[0].orders[0].to_dict(), {"action_code": "PROVINCE_WASTE"})
	assert_eq(back.to_dict(), s.to_dict())


func test_another_order_to_the_same_province_rides_by_itself() -> void:
	actions.execute(__order(), s)
	assert_null(CourierSystem.joinable(s, CourierKind.ORDINARY, LawsHeld.PROVINCE_PREFIX + province, CourierOrder.new("ARMY_GARRISON")))


func test_it_is_offered_and_taken_only_while_an_enemy_is_known() -> void:
	var offered := func() -> Array:
		return MapCards.province_card(repo, s, province).actions.filter(func(o: OrderOffer) -> bool: return o.request.action_code == "PROVINCE_WASTE")
	assert_eq(offered.call().size(), 1)
	assert_eq(offered.call()[0].sheet, ScorchedLand.SHEET)
	s.sight.enemy_food_news.clear()
	s.foes.clear()
	assert_eq(offered.call(), [])
	assert_eq(__refused(), "order.refused.waste_no_enemy", "a typed order is held to what the card offers")


func test_only_those_still_at_court_remember_it() -> void:
	var gone: String = __kin()[0]
	Character.edit_of(s, gone).flags.append(Character.LEFT_COURT)
	var before := (s.people.characters[gone] as Character).opinion
	actions.execute(__order(), s)
	__ride()
	assert_eq((s.people.characters[gone] as Character).opinion, before)
	for who: String in __kin():
		Character.edit_of(s, who).flags.append(Character.LEFT_COURT)
	assert_null(ScorchedLand.terms(repo, s, province).fact("waste_house"), "nobody of the house is left to mind")
