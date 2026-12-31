extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const CrownSiege := preload("res://tests/crown_siege.gd")
## Terms for a besieged town (SiegeTerms): when it hears them, what it answers and why, the days it waits
## for help, and how its garrison leaves; the crown's order (SiegeOrders), a host's own offer, and the
## king asked when he is in the town.

var siege: CrownSiege
var repo: DataRepository
var state: GameState
var town := ""


func _id() -> String:
	return Siege.of_town(state, town)


## The king's two regiments lie before a walled town of the raiders'.
func _before_walls() -> void:
	siege = CrownSiege.new("walls")
	repo = siege.repo
	state = siege.state
	town = siege.town
	siege.besiege([siege.near, siege.far])
	siege.until_open()


func _offer(garrison: String, respite := 0, gold := 0) -> SiegeOffer:
	return SiegeOffer._make(garrison, true, respite, gold)


## The town's food, per mille of what it holds when full.
func _feed(permille: int) -> void:
	@warning_ignore("integer_division")
	state.siege.siege_to_write(_id())._set_stores(SiegeBlockade.need(repo, state, town)
		* TownMilitia.works_rule(repo, state, town).stores_days * permille / 1000)


func _break_the_wall() -> void:
	var rec := state.siege.siege_to_write(_id())
	rec.integrity = 0
	rec.breach = true


func _answer(offer: SiegeOffer) -> String:
	return Msg.key_of(SiegeTerms.objection(repo, state, _id(), offer))


func _request(more := {}) -> ActionRequest:
	return ActionRequest.make("SIEGE_TERMS", {"town": town, "garrison": "armed", "spared": true, "respite": 0, "gold": 0}.merged(more, true))


func _told(kind: String) -> Array:
	return siege.engine.outside.sieges.filter(func(e: SiegeNews) -> bool: return e.get("kind") == "siege_ours_" + kind)


# --- What the town answers ---------------------------------------------------------

func test_whole_walls_and_food_open_no_gate() -> void:
	_before_walls()
	_feed(1000)
	for garrison in SiegeOffer.GARRISON:
		assert_eq(_answer(_offer(garrison, 0, 1000)), "siege.terms.no.walls", garrison)


func test_half_the_food_or_a_breach_opens_it_to_a_garrison_that_leaves_armed() -> void:
	_before_walls()
	_feed(500)
	assert_eq(_answer(_offer("armed")), "", "half its food is gone")
	assert_eq(_answer(_offer("captive")), "siege.terms.no.hard")
	_feed(1000)
	_break_the_wall()
	assert_eq(_answer(_offer("armed")), "", "its wall is broken")
	assert_eq(_answer(_offer("captive")), "siege.terms.no.hard", "a breach alone makes no captives")


func test_an_open_town_has_no_walls_to_lose() -> void:
	siege = CrownSiege.new("town")
	repo = siege.repo
	state = siege.state
	town = siege.town
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	_feed(1000)
	assert_eq(_answer(_offer("armed")), "siege.terms.no.bread")
	_feed(300)
	assert_eq(_answer(_offer("armed")), "", "hunger moves it as any other")


func test_captivity_only_when_nearly_starving() -> void:
	_before_walls()
	_feed(200)
	assert_ne(_answer(_offer("captive")), "")
	_feed(50)
	assert_eq(_answer(_offer("captive")), "")


func test_the_law_of_the_crown_binds_its_own_garrison_only() -> void:
	_before_walls()
	_feed(400)
	assert_eq(_answer(_offer("armed")), "", "the raiders' town asks no law of the king's")


# --- The king's order --------------------------------------------------------------

func test_the_order_is_refused_with_its_reason() -> void:
	siege = CrownSiege.new("walls")
	town = siege.town
	assert_eq(siege.give(_request()), Msg.make("order.refused.siege_none", {"town": town}))
	_before_walls()
	for bad: Dictionary in [{"garrison": "gone"}, {"respite": 3}, {"gold": -5}, {"gold": 1.5}]:
		assert_eq(Msg.key_of(siege.give(_request(bad))), "order.refused.task_bad_params", str(bad))
	var most := SiegeTerms.most_gold(repo, state, town)
	assert_gt(most, 0)
	assert_eq(siege.give(_request({"gold": most + 1})), Msg.make("order.refused.siege_terms_gold", {"gold": most}))
	var lead := SiegeOrders.commander(repo, state, town)
	state.country.hold("unit:" + lead, LawsHeld.new({"quarter": LawVersion.new("refuse", 1)}))
	assert_eq(siege.give(_request({"garrison": "captive"})), Msg.make("order.refused.siege_terms_quarter"))


func test_a_refused_offer_is_told_and_not_asked_again_at_once() -> void:
	_before_walls()
	_feed(1000)
	assert_eq(siege.give(_request()), Msg.ok())
	assert_true(state.siege.sieges[_id()].terms.waits(), "the herald is in the town")
	siege.day()
	assert_eq(_told("terms_refused").size(), 1)
	assert_eq(Msg.key_of(_told("terms_refused")[0]["reason"]), "siege.terms.no.walls")
	assert_eq(Msg.key_of(siege.give(_request())), "order.refused.siege_terms_same")
	assert_eq(siege.give(_request({"respite": int(repo.bal("siege_terms_respite_days"))})), Msg.ok(), "other terms may be offered")


func test_the_gates_open_the_same_day_and_the_garrison_leaves() -> void:
	_before_walls()
	_feed(400)
	var inside := ArmyGround.defenders_of(repo, state, town)
	assert_eq(siege.give(_request()), Msg.ok())
	siege.day()
	assert_eq(_told("taken").size(), 1)
	assert_eq(_told("taken")[0]["terms"], "armed")
	assert_eq(_told("taken")[0].yielded, 0)
	assert_eq(int(_told("taken")[0]["sack"]), 0, "the town was promised it")
	assert_eq(MapOwnership.town_holder(repo, state, town), repo.resolve_realm("player_realm"))
	assert_true(state.force.prisoner_batches.is_empty(), "nobody is taken")
	assert_false(inside.is_empty())
	assert_true(state.battle.battles.is_empty(), "nobody falls on those who leave")


func test_the_town_taken_the_besiegers_camp_is_gone_and_leaves_nothing() -> void:
	_before_walls()
	_feed(400)
	var entry := Regiment.edit_of(state, siege.near)
	var camp := entry.camp_part()
	camp.phase = CampSystem.CAMPED
	camp.build_progress = CampSystem.WHOLE
	camp.site = Regiment.Site.new(entry.at())
	camp.last_updated_day = state.absolute_day()
	assert_true(CampSystem.lives_in(state.force.regiments[siege.near]), "premise")
	siege.give(_request())
	siege.day()
	assert_eq(_told("taken").size(), 1, "premise")
	assert_eq(CampSystem.standing(state.force.regiments[siege.near]), 0)
	assert_eq(state.march.abandoned_camps.size(), 0)


func test_captives_are_the_besiegers() -> void:
	_before_walls()
	_feed(50)
	assert_eq(siege.give(_request({"garrison": "captive"})), Msg.ok())
	siege.day()
	assert_eq(_told("taken")[0]["terms"], "captive")
	assert_false(state.force.prisoner_batches.is_empty())


func test_gold_is_paid_when_the_gates_open() -> void:
	_before_walls()
	_feed(400)
	var gold := SiegeTerms.most_gold(repo, state, town)
	state.siege.siege_to_write(_id())._put_terms(_offer("armed", 0, gold), state.absolute_day(), false)
	state.siege.siege_to_write(_id())._write_terms()._agree(state.absolute_day(), ArmyGround.defenders_of(repo, state, town))
	state.realm.treasury = gold + 5
	assert_true(SiegeTerms._open_gates(repo, state, _id()).is_ok())
	assert_eq(int(state.realm.treasury), 5)


func test_without_the_gold_the_agreement_is_off() -> void:
	_before_walls()
	_feed(400)
	state.siege.siege_to_write(_id())._put_terms(_offer("armed", 0, 10), state.absolute_day(), false)
	state.siege.siege_to_write(_id())._write_terms()._agree(state.absolute_day(), ArmyGround.defenders_of(repo, state, town))
	state.realm.treasury = 5
	var events := Play.sieges_tell(state, func() -> void:
		assert_false(SiegeTerms._day(repo, state, _id(), "siege_ours_", "")))
	assert_eq(Msg.key_of((events[0] as SiegeNews.Terms).reason), "siege.terms.off.gold")
	assert_false(siege.record().has_agreed())


func test_in_a_truce_nobody_fights_and_the_day_comes() -> void:
	_before_walls()
	_feed(400)
	var days := int(repo.bal("siege_terms_respite_days"))
	state.siege.siege_to_write(_id())._set_ladders(100000)
	assert_eq(siege.give(_request({"respite": days})), Msg.ok())
	siege.day()
	assert_eq(int(_told("terms_agreed")[0]["days"]), days)
	assert_true(siege.record().has_agreed())
	assert_eq(Msg.key_of(siege.give(ActionRequest.make("SIEGE_ASSAULT", {"town": town}))), "order.refused.siege_agreed")
	assert_eq(Msg.key_of(siege.give(_request({"gold": 10}))), "order.refused.siege_agreed")
	var saved := SuiteData.reloaded(state)
	assert_eq(JSON.stringify(saved.to_dict()), JSON.stringify(state.to_dict()), "the agreement is saved")
	var walls := siege.record().integrity
	for _i in days - 1:
		siege.day()
		assert_not_null(siege.record(), "not before the day")
		assert_eq(siege.record().integrity, walls)
	siege.day()
	assert_eq(_told("taken").size(), 1, "on the day it opens")


func test_an_old_save_has_nothing_offered() -> void:
	_before_walls()
	var row: Dictionary = state.siege.sieges[_id()].to_dict()
	assert_false(row.has("terms"))
	assert_null(Siege.from_dict(row).terms)


func test_a_courier_carries_the_terms() -> void:
	_before_walls()
	siege.rides = true
	_feed(400)
	assert_eq(siege.give(_request({"gold": 10})), Msg.ok())
	assert_null(siege.record().terms, "not before he arrives")
	var riding := []
	for courier in state.post.couriers:
		riding.append_array(courier.orders.filter(func(o: CourierOrder) -> bool: return o is CourierOrder.Terms))
	assert_eq(riding.size(), 1)
	assert_has(SiegePage.of(repo, state, siege.near).riding, Msg.make("siege.page.riding_terms"))
	var order := CourierOrder._of_row(JSON.parse_string(JSON.stringify((riding[0] as CourierOrder).to_dict()))) as CourierOrder.Terms
	assert_eq([order.town, order.offer.garrison, order.offer.gold], [town, "armed", 10])


# --- A town of the king's ----------------------------------------------------------

var main := ""   ## the enemy's host before the king's town


## The enemy's main host lies before a town of the king's that has a way in, ready to storm it.
func _king_besieged() -> void:
	repo = SuiteData.open_country(SuiteData.repo())
	state = SuiteData.campaign(repo, 7)
	town = _own_town()
	main = Play.host(repo, "main")
	Play.park_army(repo, state, Play.town_m(repo, town))
	for code: String in EnemyHost.regiments_of(state, main):
		Play.place(repo, state, code, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var record: EnemyHost = state.force.hosts[main]
	HostIntent.turn(repo, state, main, "SIEGE", "test")
	record.target_kind = "town"
	record.target_id = town
	EnemyHostMarch._ensure_deployments(repo, state)
	state.siege.sieges.clear()
	SiegeOpening.ensure_for(repo, state, main)
	_break_the_wall()
	Play.storm_rest(repo, 0)


func _own_town() -> String:
	var towns := repo.burgs.keys()
	towns.sort()
	for code: String in towns:
		if MapOwnership.town_holder(repo, state, code) == repo.resolve_realm("player_realm") and not repo.burgs[code].is_capital \
				and ArmySeats.seat_of(repo, state, code) == "" and ArmyGround.defenders_of(repo, state, code).is_empty() \
				and TownWalls.is_fortified(repo, state, code):
			return code
	return ""


func _of(events: Array, kind: String) -> Array:
	return events.filter(func(e: SiegeNews) -> bool: return e.get("kind") == kind)


## The law on yielding binds his commanders, not the crown: the terms are put to the player all the same.
func test_a_law_that_forbids_yielding_leaves_the_answer_to_the_player() -> void:
	_king_besieged()
	var defender: String = ArmyGround.defenders_of(repo, state, town)[0]
	state.country.hold("unit:" + defender, LawsHeld.new({"own_surrender": LawVersion.new("forbid", 1)}))
	assert_true(_of(Play.sieges_day(repo, state), "siege_terms_refused").is_empty())
	assert_eq(SiegeTerms.question(repo, state)["choices"], [SiegeTerms.ACCEPT, SiegeTerms.REFUSE])


## A host offers terms before its storm, and they are the player's to answer.
func test_a_hosts_terms_are_put_to_the_player_before_its_storm() -> void:
	for choice: String in [SiegeTerms.ACCEPT, SiegeTerms.REFUSE]:
		_king_besieged()
		HostSieges.settle_day(repo, state)
		assert_true(state.siege.sieges[_id()].terms.waits(), "nobody answers for him")
		assert_false(state.siege.sieges[_id()].assault_due, "and no storm goes in meanwhile")
		var pending := SiegeTerms.question(repo, state)
		assert_eq(pending["kind"], SiegeTerms.KIND)
		var view := BattlePresentation.decision(repo, state, pending) as DecisionView.Event
		assert_eq(view.options.map(func(o: DecisionView.Option) -> String: return o.id), [SiegeTerms.ACCEPT, SiegeTerms.REFUSE])
		assert_true(SiegeTerms.choose(repo, state, pending, choice).is_ok())
		assert_true(SiegeTerms.question(repo, state).is_empty(), "once")
		var events := Play.sieges_day(repo, state)
		if choice == SiegeTerms.ACCEPT:
			assert_eq(_of(events, "siege_fallen").size(), 1)
			assert_eq(_of(events, "siege_fallen")[0]["terms"], "armed")
			assert_true(_of(LettersOfTheDay.told_in(repo, events, LettersOfTheDay.Teller.BATTLE), "siege_terms_agreed").is_empty(), "the fall tells it")
		else:
			assert_true(_of(events, "siege_fallen").is_empty())
			assert_true(state.siege.sieges[_id()].assault_due, "it storms")


func test_the_day_waits_for_the_players_answer() -> void:
	_king_besieged()
	state.siege.siege_to_write(_id())._put_terms(_offer("armed"), state.absolute_day(), false)
	var engine := TickEngine.new(repo)
	var day := engine.resolve_day(state)
	for _i: int in 20:
		if day.status != Progress.BLOCKED or day.decision["kind"] == SiegeTerms.KIND:
			break
		engine.resolve_decision(state, String(day.decision["token"]), Play.unattended_choice(repo, state, day.decision))
		day = engine.resolve_day(state)
	assert_eq(day.status, Progress.BLOCKED)
	var saved := SuiteData.reloaded(state)
	assert_true(saved.day_resolution.refusal().is_empty(), "a save made while it waits is read")
	var decision: Dictionary = saved.day_resolution.pending_decision
	assert_eq(decision["kind"], SiegeTerms.KIND)
	assert_true(engine.resolve_decision(saved, String(decision["token"]), SiegeTerms.REFUSE).is_ok())
	assert_eq(engine.resolve_day(saved).status, Progress.COMPLETE)
	assert_eq(Msg.key_of(saved.siege.sieges[Siege.of_town(saved, town)].terms.reason), "siege.terms.no.king")


## A regiment of the crown's that stands in the field by the town and does not hold it.
func _camped_by() -> String:
	var code: String = Play.land_regiments(repo, 200).filter(func(c: String) -> bool:
		return not c in ArmyGround.defenders_of(repo, state, town))[0]
	Play.place(repo, state, code, Play.town_m(repo, town) + Vector2i(1500, 0), ArmySystem.ORDER_STANDBY)
	assert_false(code in ArmyGround.defenders_of(repo, state, town), "it does not hold the town")
	return code


func test_who_stood_by_the_town_when_it_agreed_is_no_help_that_came() -> void:
	for disengaging: int in [0, 2]:
		_king_besieged()
		var by := _camped_by()
		Regiment.edit_of(state, by).tie.disengaging = disengaging
		HostSieges.settle_day(repo, state)
		assert_true(SiegeTerms.choose(repo, state, SiegeTerms.question(repo, state), SiegeTerms.ACCEPT).is_ok())
		Regiment.edit_of(state, by).tie.disengaging = 0   # it has rallied since
		assert_eq(SiegeTerms._help_at(repo, state, state.siege.sieges[_id()]), [])
		var events := Play.sieges_day(repo, state)
		assert_eq(_of(events, "siege_terms_off").size(), 0)
		assert_eq(_of(events, "siege_fallen").size(), 1, "the gates open as the king said")
		assert_eq(_of(events, "siege_fallen")[0]["terms"], "armed")


func test_an_agreement_of_the_kings_that_falls_through_stops_the_clock() -> void:
	_king_besieged()
	state.siege.siege_to_write(_id())._put_terms(_offer("armed", 10), state.absolute_day(), false)
	state.siege.siege_to_write(_id())._write_terms()._agree(state.absolute_day(), SiegeTerms._there(repo, state, state.siege.sieges[_id()]))
	assert_true(SiegeTerms.question(repo, state).is_empty(), "it stands")
	repo.balance["battle_contact_km"] = 0.1   # nobody fights it, so it has come through
	_camped_by()
	var pending := SiegeTerms.question(repo, state)
	assert_eq(pending["choices"], [SiegeTerms.ON])
	var view := BattlePresentation.decision(repo, state, pending) as DecisionView.Event
	assert_eq(view.options.map(func(o: DecisionView.Option) -> String: return o.id), [SiegeTerms.ON])
	assert_eq(Msg.key_of(view.scene), "siege.terms.off.scene")
	assert_eq(SiegeTerms.choose(repo, state, pending, SiegeTerms.ACCEPT).status, DecisionReply.INVALID)
	var engine := TickEngine.new(repo)
	var day := engine.resolve_day(state)
	var told := 0
	for _i: int in 20:
		if day.status != Progress.BLOCKED:
			break
		told += int(day.decision["kind"] == SiegeTerms.KIND)
		engine.resolve_decision(state, String(day.decision["token"]), Play.unattended_choice(repo, state, day.decision))
		day = engine.resolve_day(state)
	assert_eq(day.status, Progress.COMPLETE)
	assert_eq(told, 1, "he is told once")
	assert_eq(state.siege.sieges[_id()].terms.answer, SiegeOffer.VOID)
	assert_eq(Msg.key_of(state.siege.sieges[_id()].terms.reason), "siege.terms.off.relieved")


func test_help_from_outside_undoes_what_was_agreed() -> void:
	_king_besieged()
	state.siege.siege_to_write(_id())._put_terms(_offer("armed", 10), state.absolute_day(), false)
	state.siege.siege_to_write(_id())._write_terms()._agree(state.absolute_day(), ArmyGround.defenders_of(repo, state, town))
	assert_eq(SiegeTerms._help_at(repo, state, state.siege.sieges[_id()]), [], "those in the town are no help from outside")
	var help: String = Play.land_regiments(repo, 200)[0]
	Play.place(repo, state, help, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	assert_eq(SiegeTerms._help_at(repo, state, state.siege.sieges[_id()]), [help])
	var events := Play.sieges_tell(state, func() -> void:
		assert_false(SiegeTerms._day(repo, state, _id(), "siege_", main)))
	assert_eq(Msg.key_of((events[0] as SiegeNews.Terms).reason), "siege.terms.off.relieved")
	assert_false(state.siege.sieges[_id()].has_agreed())


func test_while_help_still_fights_the_gates_stay_shut() -> void:
	_king_besieged()
	state.siege.siege_to_write(_id())._put_terms(_offer("armed"), state.absolute_day(), false)
	state.siege.siege_to_write(_id())._write_terms()._agree(state.absolute_day(), ArmyGround.defenders_of(repo, state, town))
	var help: String = Play.land_regiments(repo, 200)[0]
	Play.place(repo, state, help, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var foe: String = EnemyHost.regiments_of(state, main)[0]
	state.battle.add_battle(Battle.from_dict({"id": 990, "att": {"units": [help]}, "def": {"units": [foe]}, "town": "", "place_x_m": 0, "place_y_m": 0}))
	assert_false(SiegeTerms._day(repo, state, _id(), "siege_", main))
	assert_true(state.siege.sieges[_id()].has_agreed(), "it is neither off nor due")
