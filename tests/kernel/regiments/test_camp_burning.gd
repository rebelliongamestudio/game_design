extends GutTest
## Burning the depot at an enemy host's camp (CampBurning; GAME_RULES.md, "Burning the camp"): who may be sent, when it
## burns, what ends the errand, and what the sheet and the letters say.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var engine: TickEngine
var main := ""
var guard := ""
var ours := ""
var other := ""
var camp: Vector2i


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.summoned(repo, SuiteData.campaign(repo, 11))
	engine = TickEngine.new(repo)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	guard = EnemyGarrison._key_of(main, EnemyGarrison._CAMP)
	var land := Play.by_size(repo, Play.land_regiments(repo), false)
	ours = land[0]
	other = land[1]
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	s.tick = 20
	s.day = 5
	EnemyMuster._ensure_depots(repo, s)
	camp = EnemyHost.home_m(repo, s, main)
	EnemyMuster._set_out(repo, s, main)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)) + Vector2i(60000, 0), ArmySystem.ORDER_STANDBY)
	s.sight.enemy_food_news.append(EnemyFoodNews._make(main, s.absolute_day(), Sighting.SEEN, EnemyFood.AMPLE, camp, ""))
	s.realm.treasury = 1000


## Our regiment stands `metres` from the camp with the errand on its record.
func __at_the_camp(metres := 0, code := ours) -> void:
	Play.place(repo, s, code, camp + Vector2i(metres, 0), ArmySystem.ORDER_STANDBY)
	Regiment.edit_of(s, code).burn_camp = main


## The guard is days away.
func __no_guard() -> void:
	for code: String in EnemyHost.regiments_of(s, guard):
		Play.place(repo, s, code, s.force.foes[HostRoad.lead_of(repo, s, main)].at(), ArmySystem.ORDER_STANDBY)


func __keys(said: Array[Dictionary]) -> Array:
	return said.map(func(m: Dictionary) -> String: return m["key"])


func test_it_burns_the_depot_on_the_day_it_stands_there_alone() -> void:
	__no_guard()
	__at_the_camp(3000)
	assert_eq(__keys(CampBurning.day_step(repo, s)), [CampBurning.BURNT])
	assert_eq([s.force.hosts[main].units, s.force.hosts[main].burnt_day], [0, s.absolute_day()])
	assert_eq(s.force.regiments[ours].burn_camp, "")
	assert_eq(CampBurning.day_step(repo, s), [] as Array[Dictionary])


func test_not_while_the_guard_stands_there() -> void:
	assert_eq(EnemyHost.regiments_of(s, guard).size(), 1)
	__at_the_camp()
	assert_eq(CampBurning.day_step(repo, s), [] as Array[Dictionary])
	assert_eq(s.force.regiments[ours].burn_camp, main, "it waits")
	assert_gt(s.force.hosts[main].units, 0)
	Regiment.edit_of(s, EnemyHost.regiments_of(s, guard)[0]).tie.disengaging = 1
	assert_eq(__keys(CampBurning.day_step(repo, s)), [CampBurning.BURNT], "a guard who falls back keeps nobody off")


func test_nothing_comes_from_a_burnt_camp_to_the_host_in_the_field() -> void:
	__no_guard()
	__at_the_camp()
	CampBurning.day_step(repo, s)
	for code: String in s.force.regiments.keys():   # nobody stands on its road
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)) - Vector2i(90000, 0), ArmySystem.ORDER_STANDBY)
	var before := EnemyHost.regiments_of(s, main).map(func(c: String) -> int: return s.force.foes[c].supplies)
	assert_eq(EnemyHostMarch._bring_food(repo, s, main, HostRoad.blockers(repo, s)).size(), 0)
	assert_eq(EnemyHost.regiments_of(s, main).map(func(c: String) -> int: return s.force.foes[c].supplies), before)


func test_one_halted_short_of_it_is_sent_on() -> void:
	__at_the_camp(int(repo.bal("camp_burn_reach_m")) + 4000)
	assert_eq(CampBurning.day_step(repo, s), [] as Array[Dictionary])
	var entry := s.force.regiments[ours]
	assert_eq([entry.order, Vector2i(entry.dest_x_m, entry.dest_y_m), entry.burn_camp], [ArmySystem.ORDER_MARCH, camp, main])


func test_a_battle_on_the_way_does_not_end_the_errand() -> void:
	__at_the_camp(40000)
	ArmyRoute.set_march_m(repo, s, ours, camp)
	Regiment.edit_of(s, ours).burn_camp = main
	BattleMarch._halt(s, ours)
	assert_not_null(s.force.regiments[ours].march.departure)
	BattleMarch.take_up(repo, s, ours)
	assert_eq([s.force.regiments[ours].order, s.force.regiments[ours].burn_camp], [ArmySystem.ORDER_MARCH, main])


func test_one_beaten_back_gives_up_no_march_that_a_letter_could_offer_again() -> void:
	__at_the_camp(40000)
	ArmyRoute.set_march_m(repo, s, ours, camp)
	Regiment.edit_of(s, ours).burn_camp = main
	BattleMarch._halt(s, ours)
	assert_eq(BattleMarch._give_up(s, ours), [])
	assert_eq(BattleMarch.given_up(repo, s, ours), CampSlots.NONE)


func test_a_guard_left_far_from_the_depot_comes_to_it_and_stays() -> void:
	var sentry: String = EnemyHost.regiments_of(s, guard)[0]
	var reach := int(repo.bal("camp_burn_reach_m"))
	Play.place(repo, s, sentry, camp + Vector2i(0, 13000), ArmySystem.ORDER_STANDBY)
	for i in 5:
		Play.day(engine, s, true)
	assert_true(MapCoords.within_m(s.force.foes[sentry].at(), camp, reach), "%s from %s" % [s.force.foes[sentry].at(), camp])
	var stood := s.force.foes[sentry].at()
	for i in 3:
		Play.day(engine, s, true)
	assert_eq(s.force.foes[sentry].at(), stood)


func test_another_order_takes_the_errand_away() -> void:
	__at_the_camp(40000)
	ArmyRoute.set_march_m(repo, s, ours, camp + Vector2i(50000, 0))
	assert_eq(s.force.regiments[ours].burn_camp, "")
	Regiment.edit_of(s, ours).burn_camp = main
	ArmyRoute.set_garrison(repo, s, ours)
	assert_eq(s.force.regiments[ours].burn_camp, "")


func test_a_camp_another_burned_first_is_found_empty_and_one_that_falls_back_gives_up() -> void:
	__no_guard()
	__at_the_camp()
	__at_the_camp(2000, other)
	assert_eq(__keys(CampBurning.day_step(repo, s)), [CampBurning.BURNT, CampBurning.EMPTY])
	__at_the_camp(30000)
	Regiment.edit_of(s, ours).tie.battle_retreat = true
	assert_eq(__keys(CampBurning.day_step(repo, s)), [CampBurning.BROKEN_OFF])
	assert_eq(s.force.regiments[ours].burn_camp, "")


func test_who_may_be_sent_and_to_what() -> void:
	assert_eq(CampBurning.refusal(repo, s, ours, main), Msg.ok())
	assert_eq(CampBurning.refusal(repo, s, ours, Play.host(repo, RaidHost.ROLE_RAIDER)), Msg.make("order.refused.camp_unknown"))
	Regiment.edit_of(s, ours).burn_camp = main
	assert_eq(CampBurning.refusal(repo, s, ours, main), Msg.make("order.refused.camp_sent", {"regiment": ours}), "one order is enough")
	assert_eq(CampBurning.refusal(repo, s, other, main), Msg.ok())
	s.sight.enemy_food_news.clear()
	s.sight.sightings.clear()
	assert_eq(CampBurning.refusal(repo, s, other, main), Msg.make("order.refused.camp_unknown"), "nobody was told of it")
	HostDepots.burn(s, main)
	assert_eq(CampBurning.refusal(repo, s, other, main), Msg.make("order.refused.camp_burnt"), "the king knows of a camp he burned")
	assert_eq(EnemyFood.camp_card(repo, s, main).fact("camp_days").text, Msg.make("card.camp.burnt"))


## Order, courier, march and fire, on the real day loop.
func test_the_order_rides_the_regiment_marches_and_the_letter_comes() -> void:
	__no_guard()
	Play.place(repo, s, ours, camp + Vector2i(12000, 0), ArmySystem.ORDER_STANDBY)
	var out := engine.actions.execute(ActionRequest.make("ARMY_MARCH", {"regiment": ours, "burn": main}), s)
	assert_true(out.ok, str(out.to_dict()))
	var courier: Courier = s.post.couriers.back()
	var order: CourierOrder.March = courier.orders.back()
	assert_eq([order.burn, order.dest()], [main, camp])
	assert_eq((CourierOrder._of_row(order.to_dict()) as CourierOrder.March).burn, main)
	assert_eq(CampBurning.refusal(repo, s, ours, main), Msg.make("order.refused.camp_sent", {"regiment": ours}))
	CourierArrivals.deliver(repo, s, s.post.couriers.pop_back())
	assert_eq(s.force.regiments[ours].burn_camp, main)
	assert_eq(SuiteData.reloaded(s).force.regiments[ours].burn_camp, main)
	var ended: Array = []
	for i in 6:
		if ended.is_empty():
			Play.day(engine, s, true)
			ended = engine.outside.attacks_over
	assert_eq(ended.map(func(m: Dictionary) -> String: return m["key"]), [CampBurning.BURNT])
	assert_true(HostDepots.is_burnt(repo, s, main))
	assert_eq(s.post.missives.filter(func(m: Missive) -> bool: return Msg.key_of(m.title) == "letter.title.camp_burnt").size(), 1)


func test_the_sheet_says_what_the_way_asks_and_what_the_fire_brings() -> void:
	var sheet := CampBurning.terms(repo, s, ours, main)
	for code in ["burn_ride", "burn_march", "burn_food", "burn_guard", "burn_town", "burn_host", "burn_depot"]:
		assert_not_null(sheet.fact(code), code)
	assert_eq(sheet.fact("burn_guard").text, Msg.make("card.burn_camp.guard_unclear"))
	Sighting._record(s, EnemyHost.regiments_of(s, guard)[0],
		Sighting.unit_entry(s, EnemyHost.regiments_of(s, guard)[0], Sighting.SPY, 300))
	assert_eq(Msg.key_of(CampBurning.terms(repo, s, ours, main).fact("burn_guard").text), "card.burn_camp.guard")
	assert_null(CampBurning.terms(repo, s, "", main).fact("burn_march"), "no way there before somebody is chosen")


func test_the_cards_say_that_the_camp_is_burned() -> void:
	HostDepots.burn(s, main)
	assert_eq(EnemyFood.camp_card(repo, s, main).fact("camp_days").text, Msg.make("card.camp.burnt"))
	var card := FactCard.new("army", "x", "", "", "")
	EnemyFood.say_on(card, repo, s, main)
	assert_eq(card.fact("foe_road").text, Msg.make("card.foe_food.camp_burnt"))


func test_no_wagon_is_shown_on_the_road_from_a_burned_camp() -> void:
	var town := Play.town_m(repo, TownStores.depot(repo, s))
	s.sight.enemy_food_news.assign([EnemyFoodNews._make(main, s.absolute_day(), Sighting.SEEN, EnemyFood.AMPLE, town, "")])
	assert_false(EnemyFood.roads(repo, s)[0].open.is_empty())
	HostDepots.burn(s, main)
	var road := EnemyFood.roads(repo, s)[0]
	assert_eq([road.open.size(), road.beyond.size(), road.cut_by], [0, 1, ""])
	var held: String = repo.burgs.keys().filter(func(b: String) -> bool: return b != TownStores.depot(repo, s))[0]
	s.sight.enemy_food_news.assign([EnemyFoodNews._make(main, s.absolute_day(), Sighting.SEEN, EnemyFood.AMPLE, town, held)])
	var card := FactCard.new("army", "x", "", "", "")
	EnemyFood.say_on(card, repo, s, main)
	assert_ne(card.fact("foe_road").text, Msg.make("card.foe_food.camp_burnt"), "a town it holds feeds it still")
