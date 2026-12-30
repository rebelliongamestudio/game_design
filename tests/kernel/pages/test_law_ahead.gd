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
	assert_true(against.speaker in s.council.values())
	assert_eq(-against.points, roundi(sums[against.speaker]))
	for id in sums:
		if id in s.council.values():
			assert_gte(sums[id], sums[against.speaker], id)
	assert_ne(against.why, "")


func test_nobody_objects_to_what_moved_nobody() -> void:
	assert_null(LawJudgement.objection(s, __decree("no_feuds", "on")))
	var refused := OrderOutcome.refused("LAW_SET", Msg.make("order.refused.law_no_gold"))
	assert_null(LawJudgement.objection(s, refused))
