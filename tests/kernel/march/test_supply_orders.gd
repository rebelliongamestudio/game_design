extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Supply orders ride by courier.

var repo: DataRepository
var s: GameState
var actions: ActionSystem
var engine: TickEngine

func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.summoned(repo, SuiteData.campaign(repo, 42))
	actions = ActionSystem.new(repo)
	engine = TickEngine.new(repo)
	s.realm.treasury = 1000.0

func _land() -> String:
	var codes: Array = s.force.regiments.keys()
	codes.sort()
	for c in codes:
		if not Units.is_naval(repo, String(c)):
			return String(c)
	return ""

func _eligible(code: String) -> String:
	var e := SupplyLines.eligibility(repo, s, code)
	var towns: Array = e.keys()
	towns.sort()
	for t: String in towns:
		if Msg.is_ok(e[t]):
			return t
	return ""

func _run_until_no_couriers() -> void:
	for i in int(repo.bal("courier_max_days")) + 1:
		if s.post.couriers.is_empty():
			return
		engine._advance_day(s)

func test_set_rides_to_the_town_and_opens_the_line_on_delivery() -> void:
	var code := _land()
	var town := _eligible(code)
	var req := ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": town, "rate": 1200})
	assert_eq(actions.validate(req, s), Msg.ok())
	actions.execute(req, s)
	assert_eq(s.post.couriers.size(), 1)
	var c: Courier = s.post.couriers[0]
	var b := repo.burgs[town]
	assert_eq(c.aim(),
		MapCoords.pack_to_metres(repo, b.at), "he rides for the town")
	assert_eq(SupplyLines.state_of(s, code), SupplyLines.ORDERED)
	_run_until_no_couriers()
	var ln := SupplyLines.line(s, code)
	assert_true(String(ln.state) in [SupplyLines.RIDING, SupplyLines.FLOWING])
	assert_eq(String(ln.town), town)
	assert_eq(int(ln.rate), 1200)

func test_refusals() -> void:
	var code := _land()
	assert_ne(actions.validate(ActionRequest.make("SUPPLY_POINT_SET",
		{"regiment": code, "town": _eligible(code), "rate": 900}), s), Msg.ok(), "a rate not in the table")
	assert_ne(actions.validate(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": code}), s), Msg.ok(),
		"no line to withdraw")
	assert_ne(actions.validate(ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": code, "days": 12}), s), Msg.ok(),
		"12 days is not a load")
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), s):
		if r.is_naval:
			assert_ne(actions.validate(ActionRequest.make("SUPPLY_CARRY_SET",
				{"regiment": r.regiment_code, "days": 20}), s), Msg.ok(), "a fleet carries no train")
			break

func test_carry_rides_to_the_regiment_and_sets_the_load() -> void:
	var code := _land()
	actions.execute(ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": code, "days": 30}), s)
	assert_eq(ArmyStores.carry_of(repo, s.force.regiments[code]), 20, "not before he arrives")
	_run_until_no_couriers()
	assert_eq(ArmyStores.carry_of(repo, s.force.regiments[code]), 30)

func test_a_unit_in_a_battle_takes_its_supply_load_without_a_courier() -> void:
	var code := _land()
	var pos := MapCoords.pack_to_metres(repo, Units.position_of(repo, s, Units.row(repo, code)))
	Regiment.edit_of(s, code).x_m = pos.x
	Regiment.edit_of(s, code).y_m = pos.y
	Regiment.edit_of(s, code).camp_town = ""
	Play.in_battle(s, [code])
	var req := ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": code, "days": 30})
	assert_eq(actions.validate(req, s), Msg.ok())
	var before := s.realm.treasury
	actions.execute(req, s)
	assert_eq(ArmyStores.carry_of(repo, s.force.regiments[code]), 30)
	assert_true(s.post.couriers.is_empty())
	assert_eq(before - s.realm.treasury, OrderCost.gold_of(repo, "SUPPLY_CARRY_SET"))

func test_the_supply_order_of_a_unit_in_a_battle_starts_its_line_at_once() -> void:
	var code := ""
	var town := ""
	var codes: Array = s.force.regiments.keys()
	codes.sort()
	for candidate: String in codes:
		var reg := Units.row(repo, candidate, s)
		if reg == null or reg.is_naval:
			continue
		var ahead := SupplyLines.mark_ahead(repo, s, candidate, SupplyLines.eligibility(repo, s, candidate))
		var towns: Array = ahead.keys()
		towns.sort()
		for possible: String in towns:
			if Msg.is_ok(ahead[possible]):
				code = candidate
				town = possible
				break
		if town != "":
			break
	assert_ne(town, "", "an eligible town lies behind the column")
	Play.in_battle(s, [code])
	var req := ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": town,
		"rate": 1000, "with_column": true})
	assert_eq(actions.validate(req, s), Msg.ok())
	var before := s.realm.treasury
	actions.execute(req, s)
	assert_true(s.post.couriers.is_empty())
	assert_eq(String(SupplyLines.line(s, code).state), SupplyLines.RIDING)
	assert_eq(String(SupplyLines.line(s, code).town), town)
	assert_eq(before - s.realm.treasury, OrderCost.gold_of(repo, "SUPPLY_POINT_SET"))

func test_clear_ends_the_line_when_its_courier_reaches_the_town() -> void:
	var code := _land()
	actions.execute(ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": _eligible(code), "rate": 1000}), s)
	_run_until_no_couriers()
	actions.execute(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": code}), s)
	assert_false(SupplyLines.line(s, code) == null, "the wagons run until he arrives")
	_run_until_no_couriers()
	assert_true(SupplyLines.line(s, code) == null)

func _order_set(code: String, town: String, rate: int) -> Courier:
	actions.execute(ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": town, "rate": rate}), s)
	return s.post.couriers[s.post.couriers.size() - 1]

func test_a_newer_set_survives_an_older_clear() -> void:
	var code := _land()
	var town := _eligible(code)
	_order_set(code, town, 1000)
	_run_until_no_couriers()
	actions.execute(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": code}), s)
	var again := _order_set(code, town, 1200)
	_run_until_no_couriers()
	var ln := SupplyLines.line(s, code)
	assert_false(ln == null, "the second SET outlives the CLEAR before it")
	assert_eq(int(ln.rate), 1200)
	assert_eq(int(ln.order_id), again.id)
	assert_true(String(ln.state) in [SupplyLines.RIDING, SupplyLines.FLOWING])

func test_an_older_clear_arriving_first_leaves_the_new_point_waiting() -> void:
	var code := _land()
	var town := _eligible(code)
	_order_set(code, town, 1000)
	_run_until_no_couriers()
	actions.execute(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": code}), s)
	var clear: Courier = s.post.couriers[s.post.couriers.size() - 1]
	var again := _order_set(code, town, 800)
	Errands.of(repo, s, clear, clear.first())._arrive(false)
	var ln := SupplyLines.line(s, code)
	assert_false(ln == null)
	assert_eq(String(ln.state), SupplyLines.ORDERED, "waiting for the SET's courier")
	assert_eq(int(ln.order_id), again.id)
	Errands.of(repo, s, again, again.first())._arrive(false)
	assert_eq(String(SupplyLines.line(s, code).state), SupplyLines.RIDING)
	assert_eq(int(SupplyLines.line(s, code).rate), 800)

func test_a_clear_issued_before_the_set_arrives_leaves_no_line() -> void:
	var code := _land()
	_order_set(code, _eligible(code), 1000)
	actions.execute(ActionRequest.make("SUPPLY_POINT_CLEAR", {"regiment": code}), s)
	_run_until_no_couriers()
	assert_true(SupplyLines.line(s, code) == null)

func test_a_replacing_point_keeps_the_months_counters() -> void:
	var code := _land()
	var town := _eligible(code)
	_order_set(code, town, 1000)
	_run_until_no_couriers()
	var ln := s.march.line_to_write(code)
	ln.m_drawn = 7
	ln.m_fee = 3
	ln.fee_milli = 450
	ln.m_bought = {"grain": 2}
	_order_set(code, town, 1200)
	_run_until_no_couriers()
	ln = SupplyLines.line(s, code)
	assert_eq(int(ln.rate), 1200)
	assert_eq(int(ln.m_drawn), 7)
	assert_eq(int(ln.m_fee), 3)
	assert_eq(int(ln.fee_milli), 450)
	assert_eq(ln.m_bought, {"grain": 2})

func test_a_supply_courier_does_not_move_the_march_readers() -> void:
	var code := _land()
	var at := Units.position_of(repo, s, Units.row(repo, code))
	var dest := Vector2.ZERO
	var towns: Array = SupplyLines.eligibility(repo, s, code).keys()
	towns.sort()
	for t: String in towns:
		var p := repo.burgs[t].at
		if p.distance_to(at) > 5.0:
			dest = p
			break
	assert_ne(dest, Vector2.ZERO, "a town to march to")
	actions.execute(ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": dest.x, "y": dest.y}), s)
	var before := MarchForecast.days_to_arrival(repo, s, code)
	var march := CourierSystem.pending_for(s, code)
	assert_true(march.first() is CourierOrder.March)
	actions.execute(ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": code, "days": 10}), s)
	assert_eq(CourierSystem.pending_for(s, code).id, march.id, "the carry courier is not the march's")
	assert_eq(MarchForecast.days_to_arrival(repo, s, code), before)

func test_a_town_bound_courier_is_named_by_its_town() -> void:
	var code := _land()
	var town := _eligible(code)
	var c := _order_set(code, town, 1000)
	var tl := repo.burgs[town].label
	var rl := Units.label_of(repo, code)
	assert_eq(Words.text(NameAnswers._of(repo, s), CourierCard._title(repo, s, c.id)), "Courier to " + tl)
	assert_eq(Words.text(NameAnswers._of(repo, s), CourierCard._card(repo, s, c.id).fact("carrying").text), "Supply orders for " + rl)
	var e := CourierSystem.setting_out(repo, s, 0)[0] as CourierRide.Orders
	assert_eq(e.town, town)
	assert_eq(Words.text(NameAnswers._of(repo, s), CourierNews._headline(repo, e)), "A courier %s %s with supply orders for %s." % [
		"leaves the capital for" if e.from_capital else "rides for", tl, rl])
	assert_eq(Errands.of(repo, s, c, c.first())._arrive(false).type, Delivery.DELIVERED)
	assert_eq(Words.text(NameAnswers._of(repo, s), CourierNews._headline(repo, CourierSystem.event_of("delivered", c))), "Supply orders for %s delivered at %s." % [rl, tl])
	actions.execute(ActionRequest.make("SUPPLY_CARRY_SET", {"regiment": code, "days": 25}), s)
	var carry: Courier = s.post.couriers[s.post.couriers.size() - 1]
	assert_eq(Words.text(NameAnswers._of(repo, s), CourierCard._card(repo, s, carry.id).fact("carrying").text), "Orders to carry 25 days")

## A new rate from the town the line already draws on keeps
## the wagons rolling — only the rate (and the order) change, no fresh ride.
func test_a_new_rate_from_the_same_town_keeps_the_line_flowing() -> void:
	var code := _land()
	var town := _eligible(code)
	for st: String in [SupplyLines.FLOWING, SupplyLines.CUT]:
		s.march.drop_line(code)
		s.post.couriers.clear()
		_order_set(code, town, 1000)
		_run_until_no_couriers()
		var ln := s.march.line_to_write(code)
		ln.state = st
		ln.ready_day = 3
		ln.cut_by = "x" if st == SupplyLines.CUT else ""
		ln.m_drawn = 7
		ln.fee_milli = 450
		ln.warned = "town_low"
		var c := _order_set(code, town, 1200)
		assert_not_null(SupplyLines.line(s, code).pending)
		Errands.of(repo, s, c, c.first())._arrive(false)
		ln = SupplyLines.line(s, code)
		assert_eq(String(ln.state), st, "still %s" % st)
		assert_eq(int(ln.rate), 1200)
		assert_eq(int(ln.order_id), c.id)
		assert_null(ln.pending)
		assert_eq(int(ln.ready_day), 3)
		assert_eq(String(ln.cut_by), "x" if st == SupplyLines.CUT else "")
		assert_eq(int(ln.m_drawn), 7)
		assert_eq(int(ln.fee_milli), 450)
		assert_eq(String(ln.warned), "town_low")

## Another town is a new line: its wagons ride first.
func test_a_new_town_rides_afresh() -> void:
	var code := _land()
	var e := SupplyLines.eligibility(repo, s, code)
	var towns: Array = e.keys().filter(func(t: String) -> bool: return Msg.is_ok(e[t]))
	towns.sort()
	if towns.size() < 2:
		pending("one town in reach")
		return
	_order_set(code, String(towns[0]), 1000)
	_run_until_no_couriers()
	s.march.line_to_write(code).state = SupplyLines.FLOWING
	var c := _order_set(code, String(towns[1]), 1000)
	Errands.of(repo, s, c, c.first())._arrive(false)
	assert_eq(String(SupplyLines.line(s, code).state), SupplyLines.RIDING)
	assert_eq(String(SupplyLines.line(s, code).town), String(towns[1]))

## The supply courier rides to the TOWN, and the estimate the
## rate menu shows is his ride there.
func test_the_town_estimate_is_the_supply_couriers_ride() -> void:
	var code := _land()
	var e := SupplyLines.eligibility(repo, s, code)
	var towns: Array = e.keys().filter(func(t: String) -> bool: return Msg.is_ok(e[t]))
	towns.sort()
	var town := String(towns[towns.size() - 1])
	var b := repo.burgs[town]
	var eta := CourierSystem.eta_days_to(repo, s, CourierKind.ORDINARY, b.at)
	var c := _order_set(code, town, 1000)
	assert_eq(CourierSystem.days_left(repo, s, c), eta)
	assert_gt(eta, 0)


## A regiment fed from one town, with an order for another riding to it: [regiment, town that feeds it, town ordered].
func _ordered_to_another_town(with_column := false) -> Array[String]:
	var code := _land()
	var e := SupplyLines.mark_ahead(repo, s, code, SupplyLines.eligibility(repo, s, code))
	var towns: Array = e.keys().filter(func(t: String) -> bool: return Msg.is_ok(e[t]))
	towns.sort()
	var feeds: String = towns[0]
	var other: String = towns.filter(func(t: String) -> bool:
		return repo.burgs[t].province_code != repo.burgs[feeds].province_code).back()  # days away
	s.march.set_line(code, SupplyLines._new_record(feeds, 1000, 1))
	s.march.line_to_write(code).state = SupplyLines.FLOWING
	actions.execute(ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": other, "rate": 1200,
		"with_column": with_column}), s)
	return [code, feeds, other]


func _falls(town: String) -> void:
	MapOwnership.set_owner(repo, s, repo.burgs[town].province_code, repo.resolve_realm("raider_realm"), "a test conquest")


## The town ordered falls while the courier rides: the line that works stays, and the Marshal writes why.
func test_an_order_for_a_town_that_fell_on_the_way_leaves_the_line_that_works() -> void:
	var of := _ordered_to_another_town()
	_falls(of[2])
	_run_until_no_couriers()
	var ln := SupplyLines.line(s, of[0])
	assert_not_null(ln, "still fed")
	if ln == null:
		return
	assert_eq([ln.town, ln.state, ln.rate, ln.order_id], [of[1], SupplyLines.FLOWING, 1000, 1], "the line as it was")
	assert_null(ln.pending, "the order is spent")
	var said: Array = []
	for m in s.post.missives:
		if m.supply != null and "order_void@" + of[0] in m.supply.about:
			said.append_array(m.facts.map(func(f: Missive.Fact) -> String: return Words.text(NameAnswers._of(repo, s), f.told())))
	assert_eq(said.filter(func(t: String) -> bool:
		return t.contains(repo.burgs[of[1]].label) and t.contains("%s is no longer ours" % repo.burgs[of[2]].label)).size(), 1,
		"one letter says what became of the order: %s" % [said])


## The same with the column's own courier: the regiment's receipt says it, and no second letter.
func test_an_order_with_the_columns_courier_says_it_in_the_receipt() -> void:
	var of := _ordered_to_another_town(true)
	assert_eq(s.post.couriers.size(), 1, "it rides")
	_falls(of[2])
	var ev := CourierArrivals._deliver(repo, s, s.post.couriers[0]) as CourierRide.Orders
	assert_eq(ev.what, Delivery.LAPSED)
	assert_eq(LettersListener._of_the_day(s).of_regiments.size(), 0, "no dispatch beside the receipt")
	assert_eq(SupplyLines.town_of(s, of[0]), of[1])
	var letter: Missive = s.post.missives.back()
	assert_eq(letter.kind, "receipt")
	assert_true(letter.facts.any(func(f: Missive.Fact) -> bool:
		return Words.text(NameAnswers._of(repo, s), f.told()).contains("%s is no longer ours" % repo.burgs[of[2]].label)))


## The town that feeds a regiment falls while the courier rides to the next one: the order he carries is kept, and
## the line runs from there.
func test_an_order_survives_the_fall_of_the_town_it_replaces() -> void:
	var of := _ordered_to_another_town()
	assert_gt(CourierSystem.days_left(repo, s, s.post.couriers[0]), 1, "he does not arrive on the first day")
	var order := s.post.couriers[0].id
	_falls(of[1])
	engine._advance_day(s)
	var ln := SupplyLines.line(s, of[0])
	assert_not_null(ln, "the order still rides")
	if ln == null:
		return
	assert_eq([ln.town, ln.state, ln.rate, ln.order_id], [of[2], SupplyLines.ORDERED, 1200, order])
	assert_eq(_told(of[0], "cancelled", of[1]), 1, "the king reads that the old line is gone")
	_run_until_no_couriers()
	ln = SupplyLines.line(s, of[0])
	assert_not_null(ln, "the order was obeyed")
	if ln != null:
		assert_eq(ln.town, of[2])
		assert_true(ln.state in [SupplyLines.RIDING, SupplyLines.FLOWING], ln.state)


## Both towns fall while the courier rides: no line is left, and the king reads of each town.
func test_an_order_lost_with_both_towns_is_told() -> void:
	var of := _ordered_to_another_town()
	assert_gt(CourierSystem.days_left(repo, s, s.post.couriers[0]), 1, "he does not arrive on the first day")
	_falls(of[1])
	_falls(of[2])
	_run_until_no_couriers()
	assert_null(SupplyLines.line(s, of[0]))
	assert_eq(_told(of[0], "cancelled", of[1]), 1, "the town that fed it")
	assert_eq(_told(of[0], "cancelled", of[2]), 1, "the town ordered")


## How many lines of the Marshal's letters tell news of `type` about the regiment and the town.
func _told(code: String, type: String, town: String) -> int:
	var said := Words.text(NameAnswers._of(repo, s), Msg.make("letter.supply." + type, {"regiment": code, "town": town}))
	var n := 0
	for m in s.post.missives:
		if m.supply != null:
			n += m.facts.filter(func(f: Missive.Fact) -> bool: return Words.text(NameAnswers._of(repo, s), f.told()).contains(said)).size()
	return n
