extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## LawAhead and LawJudgement: what the king is told a law would do is what it does once every courier has
## arrived, whom it would move is whom it moves, and asking changes nothing.

var repo: DataRepository
var s: GameState


func before_all() -> void:
	repo = SuiteData.repo()


func before_each() -> void:
	s = SuiteData.campaign(repo, 42)
	s.realm.treasury = 50000.0


## A law's values but the one that stands; a range's lowest and highest alone.
func __others(law: String) -> Array[String]:
	var rule := repo.laws[law]
	var out: Array[String] = rule.values().duplicate()
	if rule.is_range():
		out = [str(rule.lowest), str(rule.highest)]
	out.erase(LawSystem.decreed(repo, s, law))
	return out


func __decree(law: String, value: String) -> OrderOutcome:
	return ActionSystem.new(repo).execute(ActionRequest.make("LAW_SET", {"law": law, "value": value}), s)


func __all_arrive() -> void:
	for courier: Courier in s.post.couriers.duplicate():
		CourierArrivals._deliver(repo, s, courier)
	s.post.couriers.clear()


## Every figure told, a step at a time; the steps it took.
func __told(ahead: LawAhead) -> int:
	var steps := 0
	while not ahead.is_known():
		ahead.step()
		steps += 1
		assert(steps < 10000)
	return steps


## A law that reaches the markets has the price of bread two months on beside its figures, by the markets' own look
## ahead (MarketAhead), which takes longer than a frame has: it is told a step at a time. No other law has it.
func test_a_law_of_the_markets_tells_the_price_of_bread() -> void:
	for law: String in repo.laws:
		var value := __others(law)[0]
		var sheet := LawAhead._of(repo, s, law, value)
		var bread := __figure(sheet.monthly, LawAhead.BREAD)
		if not law in ProvinceMarkets.LAWS:
			assert_null(bread, law)
			assert_true(sheet.is_known(), law)
			assert_true(sheet.step(), "nothing to do")
			continue
		assert_false(sheet.is_known(), law)
		assert_eq([bread.now_known, bread.then_known, bread.moves()], [false, false, false], law)
		assert_gt(__told(sheet), s.land.provinces_of(repo.resolve_realm("player_realm")).size(), "a piece at a time")
		assert_eq([bread.now_known, bread.then_known], [true, true], law)
		var ahead := MarketAhead._of(repo, s, "", "civil", [MarketLever._decree(law, value)])
		assert_eq([bread.now, bread.then], [float(ahead.gold()), float(ahead.gold(0))], law)
		assert_eq(bread.good, -1, "cheaper is better for the crown")
	var rationed := LawAhead._of(repo, s, "grain_ration", "ration")
	__told(rationed)
	var bread := __figure(rationed.monthly, LawAhead.BREAD)
	assert_lt(bread.then, bread.now)


## As things stand is the same for every value of a law: a sheet of the law read before hands its look on.
func test_another_value_of_the_same_law_takes_the_look_over() -> void:
	var values := __others("tariff_rate")
	var first := LawAhead._of(repo, s, "tariff_rate", values[0])
	__told(first)
	var was := __figure(first.monthly, LawAhead.BREAD)
	var second := LawAhead._of(repo, s, "tariff_rate", values[1], first)
	var bread := __figure(second.monthly, LawAhead.BREAD)
	assert_eq([bread.now_known, bread.then_known], [true, false], "as it stands is told at once")
	assert_eq(bread.now, was.now)
	assert_eq(__told(second), MarketAhead._MONTHS + 2, "the value's trial alone")
	assert_eq(bread.then, float(MarketAhead._of(repo, s, "", "civil",
		[MarketLever._decree("tariff_rate", values[1])]).gold(0)))
	assert_true(LawAhead._of(repo, s, "tariff_rate", values[0], second).is_known(), "a value looked at before")
	var other := LawAhead._of(repo, s, "grain_ration", "ration", second)
	assert_false(__figure(other.monthly, LawAhead.BREAD).now_known, "another law looks for itself")


func test_the_sheet_of_a_law_of_the_markets_turns_with_them() -> void:
	var laws := LawAnswers.new(repo, func() -> GameState: return s)
	var home := s.land.provinces_of(repo.resolve_realm("player_realm"))[0]
	var keys := func() -> Array: return ["tariff_rate", "grain_ration", "tax_rate"].map(
		func(law: String) -> Array: return laws.ahead_key(law))
	var was: Array = keys.call()
	s.market.market_to_write(home).shelf("civil").stock += 1
	var now: Array = keys.call()
	assert_ne(now[0], was[0], "what lies on a market")
	assert_ne(now[1], was[1])
	assert_eq(now[2], was[2], "no price stands on the sheet of the tax")
	var seated: String = s.land.provinces_of(repo.resolve_realm("player_realm")).filter(
		func(c: String) -> bool: return s.land.seat_of(c) != "")[0]
	var seat := s.land.seat_of(seated)
	var unit: String = Play.land_regiments(repo, 200)[0]
	Play.place(repo, s, unit, Play.town_m(repo, seat), ArmySystem.ORDER_GARRISON)
	was = keys.call()
	var siege := Siege.new()
	siege.town = seat
	siege.attacker = repo.resolve_realm("player_realm")
	siege.units.assign([unit])
	s.siege.put("s", siege)
	assert_eq(TownPasses.besieged_seats(repo, s), [seat] as Array[String])
	assert_ne(keys.call()[0], was[0], "a seat besieged")


func __figure(of: Array[LawAhead.Figure], what: String) -> LawAhead.Figure:
	for figure in of:
		if figure.what == what:
			return figure
	return null


func test_asking_changes_nothing() -> void:
	var before := JSON.stringify(s.to_dict())
	for law: String in ["tax_rate", "grain_ration", "church_policy", "plunder"]:
		LawAhead._of(repo, s, law, __others(law)[0])
	assert_eq(JSON.stringify(s.to_dict()), before)


func test_the_figures_are_those_of_the_law_once_it_has_arrived() -> void:
	for law: String in repo.laws:
		for value in __others(law):
			before_each()
			var said := LawAhead._of(repo, s, law, value)
			var was: Dictionary = s.realm.figures()
			assert_true(__decree(law, value).ok, "%s %s" % [law, value])
			var fees := s.realm.treasury - float(was["treasury"])
			__all_arrive()
			var stands := LawAhead._of(repo, s, law, value)
			assert_eq(__rows(stands.monthly, "now"), __rows(said.monthly, "then"), "%s %s: a month" % [law, value])
			assert_true(stands.once.is_empty(), "%s %s: it is paid once" % [law, value])
			for figure in said.once:
				var moved: float = s.realm.figure(figure.what) - float(was[figure.what]) - (fees if figure.what == "treasury" else 0.0)
				assert_almost_eq(moved, figure.then, 0.001, "%s %s: %s at once" % [law, value, figure.what])


func __rows(of: Array[LawAhead.Figure], side: String) -> Dictionary:
	var out := {}
	for figure in of:
		if not is_zero_approx(float(figure.get(side))):
			out[figure.what] = figure.get(side)
	return out


func test_whom_it_would_move_is_whom_it_moves() -> void:
	var minded := 0
	for law: String in repo.laws:
		for value in __others(law):
			before_each()
			var said := LawAhead._of(repo, s, law, value).judged.judged()
			var did := __decree(law, value).judged()
			assert_eq(said, did, "%s %s" % [law, value])
			minded += said.size()
	assert_gt(minded, 0, "some law moves somebody")


func test_the_tax_brings_what_the_month_pays() -> void:
	var said := LawAhead._of(repo, s, "tax_rate", "7")
	assert_gt(__figure(said.monthly, LawAhead.DUES).then, __figure(said.monthly, LawAhead.DUES).now)
	__decree("tax_rate", "7")
	__all_arrive()
	var report := TickEngine.new(repo).advance(s)
	var dues := 0.0
	var mood := 0.0
	for change in report.metric_deltas:
		var why := Msg.key_of(change.reason)
		if change.metric == "treasury" and why in ["world.month.crown_tax", "world.month.empty_seat"]:
			dues += change.delta
		if why == "world.month.tax_pressure":
			mood += change.delta
	assert_eq(dues, __figure(said.monthly, LawAhead.DUES).then)
	assert_almost_eq(mood, __figure(said.monthly, "unrest").then, 0.001)


func test_a_law_says_which_of_the_realms_figures_it_moves() -> void:
	var tax := LawAhead._of(repo, s, "tax_rate", "7")
	assert_true(tax.touches("unrest"))
	assert_true(tax.touches("peasant_contentment"), "a higher tax costs the people's contentment too")
	assert_false(tax.touches("legitimacy"))
	assert_true(LawAhead._of(repo, s, "justice_severity", "5").touches("peasant_contentment"))


func test_the_councillor_who_minds_most_is_the_one_it_cost_most() -> void:
	var outcome := __decree("tax_rate", "10")
	var against := LawJudgement._objection(s, outcome)
	assert_not_null(against)
	var sums := outcome.judged()
	assert_true(against.speaker in s.people.council.values())
	assert_eq(-against.points, roundi(sums[against.speaker]))
	for id in sums:
		if id in s.people.council.values():
			assert_gte(sums[id], sums[against.speaker], id)
	assert_ne(against.why, "")


func test_nobody_objects_to_what_moved_nobody() -> void:
	assert_null(LawJudgement._objection(s, __decree("no_feuds", "on")))
	var refused := OrderOutcome.refused("LAW_SET", Msg.make("order.refused.law_no_gold"))
	assert_null(LawJudgement._objection(s, refused))


## The month as it is stays kept while the king looks at one value after another, and what a land yields is read anew as soon
## as anything it depends on moves.
func test_the_month_as_it_is_is_worked_out_once_and_follows_the_land() -> void:
	LawAhead._of(repo, s, "tax_rate", "7")
	var worked_out := RealmEconomy.compute_count
	var said := LawAhead._of(repo, s, "tax_rate", "8")
	assert_lte(RealmEconomy.compute_count - worked_out, s.land.provinces_of(repo.resolve_realm("player_realm")).size(), "each province for the value looked at, and no more")
	worked_out = RealmEconomy.compute_count
	RealmEconomy.realm(repo, s)
	assert_eq(RealmEconomy.compute_count, worked_out, "the looks left the month as it is in its place")
	var province := s.land.provinces_of(repo.resolve_realm("player_realm"))[0]
	var cell: int = Array(s.land.manors_of(province)).filter(func(c: int) -> bool:
		return MapManors.is_manor(repo, c) and MapManors.is_crowns(repo, s, c) and MapManors.burg_of(repo, c) == "")[0]
	var people := WorldField.people_path(province, "rural_population")
	var moves: Dictionary[String, Callable] = {
		"more people": func() -> void: s.land.set_people(province, "rural_population", 2 * WorldFigures.whole(repo, s, people)),
		"a building": func() -> void: s.land.raise_building(cell, "market"),
		"it stands idle": func() -> void: s.land.set_idle({cell: ["market"]}),
		"another crop": func() -> void: s.land.set_focus(cell, "iron", s.tick - 40),
		"another lord": func() -> void: s.land.give(cell, HouseContract.houses(repo, s)[0]),
		"another month": func() -> void: s.tick += 3,
		"the tariff there": func() -> void: LawsHeld.follow(s, LawsHeld.PROVINCE_PREFIX + province, "tariff_rate", LawVersion.new("9", 5)),
		"the tax there": func() -> void: LawsHeld.follow(s, LawsHeld.PROVINCE_PREFIX + province, "tax_rate", LawVersion.new("1", 5)),
	}
	for what: String in moves:
		var was := __figures(said)
		var before := RealmEconomy._province_key(repo, s, province)
		moves[what].call()
		assert_ne(RealmEconomy._province_key(repo, s, province), before, what)
		said = LawAhead._of(repo, s, "tax_rate", "8")
		assert_eq(__figures(said), __figures(LawAhead._of(repo, s.copy(), "tax_rate", "8")), what + ": as one works it out who has kept nothing")
		if what in ["more people", "another lord", "the tax there"]:
			assert_ne(__figures(said), was, what)


func __figures(ahead: LawAhead) -> Array:
	return (ahead.monthly + ahead.once).map(func(f: LawAhead.Figure) -> Array: return [f.what, f.now, f.then])
