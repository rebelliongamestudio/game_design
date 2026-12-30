extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## LawAhead and LawJudgement: what the king is told a law would do is what it does once every courier has
## arrived, whom it would move is whom it moves, and asking changes nothing.

var repo: DataRepository
var s: GameState


func before_all() -> void:
	repo = SuiteData.repo()


func before_each() -> void:
	s = SuiteData.campaign(repo, 42)
	s.metrics["treasury"] = 50000.0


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
		CourierArrivals.deliver(repo, s, courier)
	s.post.couriers.clear()


func __figure(of: Array[LawAhead.Figure], what: String) -> LawAhead.Figure:
	for figure in of:
		if figure.what == what:
			return figure
	return null


func test_asking_changes_nothing() -> void:
	var before := JSON.stringify(s.to_dict())
	for law: String in ["tax_rate", "grain_ration", "church_policy", "plunder"]:
		LawAhead.of(repo, s, law, __others(law)[0])
	assert_eq(JSON.stringify(s.to_dict()), before)


func test_the_figures_are_those_of_the_law_once_it_has_arrived() -> void:
	for law: String in repo.laws:
		for value in __others(law):
			before_each()
			var said := LawAhead.of(repo, s, law, value)
			var was: Dictionary = s.metrics.duplicate()
			assert_true(__decree(law, value).ok, "%s %s" % [law, value])
			var fees := float(s.metrics["treasury"]) - float(was["treasury"])
			__all_arrive()
			var stands := LawAhead.of(repo, s, law, value)
			assert_eq(__rows(stands.monthly, "now"), __rows(said.monthly, "then"), "%s %s: a month" % [law, value])
			assert_true(stands.once.is_empty(), "%s %s: it is paid once" % [law, value])
			for figure in said.once:
				var moved: float = float(s.metrics[figure.what]) - float(was[figure.what]) - (fees if figure.what == "treasury" else 0.0)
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
			var said := LawAhead.of(repo, s, law, value).judged.judged()
			var did := __decree(law, value).judged()
			assert_eq(said, did, "%s %s" % [law, value])
			minded += said.size()
	assert_gt(minded, 0, "some law moves somebody")


func test_the_tax_brings_what_the_month_pays() -> void:
	var said := LawAhead.of(repo, s, "tax_rate", "7")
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
	var tax := LawAhead.of(repo, s, "tax_rate", "7")
	assert_true(tax.touches("unrest"))
	assert_true(tax.touches("peasant_contentment"), "a higher tax costs the people's contentment too")
	assert_false(tax.touches("legitimacy"))
	assert_true(LawAhead.of(repo, s, "justice_severity", "5").touches("peasant_contentment"))


func test_the_councillor_who_minds_most_is_the_one_it_cost_most() -> void:
	var outcome := __decree("tax_rate", "10")
	var against := LawJudgement.objection(s, outcome)
	assert_not_null(against)
	var sums := outcome.judged()
	assert_true(against.speaker in s.people.council.values())
	assert_eq(-against.points, roundi(sums[against.speaker]))
	for id in sums:
		if id in s.people.council.values():
			assert_gte(sums[id], sums[against.speaker], id)
	assert_ne(against.why, "")


func test_nobody_objects_to_what_moved_nobody() -> void:
	assert_null(LawJudgement.objection(s, __decree("no_feuds", "on")))
	var refused := OrderOutcome.refused("LAW_SET", Msg.make("order.refused.law_no_gold"))
	assert_null(LawJudgement.objection(s, refused))


## The month as it is stays kept while the king looks at one value after another, and what a land yields is read anew as soon
## as anything it depends on moves.
func test_the_month_as_it_is_is_worked_out_once_and_follows_the_land() -> void:
	LawAhead.of(repo, s, "tax_rate", "7")
	var worked_out := RealmEconomy.compute_count
	var said := LawAhead.of(repo, s, "tax_rate", "8")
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
		var before := RealmEconomy.province_key(repo, s, province)
		moves[what].call()
		assert_ne(RealmEconomy.province_key(repo, s, province), before, what)
		said = LawAhead.of(repo, s, "tax_rate", "8")
		assert_eq(__figures(said), __figures(LawAhead.of(repo, s.copy(), "tax_rate", "8")), what + ": as one works it out who has kept nothing")
		if what in ["more people", "another lord", "the tax there"]:
			assert_ne(__figures(said), was, what)


func __figures(ahead: LawAhead) -> Array:
	return (ahead.monthly + ahead.once).map(func(f: LawAhead.Figure) -> Array: return [f.what, f.now, f.then])
