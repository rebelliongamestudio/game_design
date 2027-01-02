extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## The page of the king's own siege (SiegePage): whose it is, what the men's work buys, and the orders
## it offers with their price.

var siege: CrownSiege


func before_each() -> void:
	siege = CrownSiege.new("walls")
	siege.besiege([siege.near])
	siege.besiege([siege.far])
	siege.until_open()


func _page(code: String) -> SiegePage:
	return SiegePage._of(siege.repo, siege.state, code)


func _buys(tactic: String, men: int) -> Dictionary:
	return SiegePage._buys(siege.repo, siege.state, siege.town, tactic, men)


## Who serves the guns, of what `men` at them buy.
func _crews(men: int) -> Dictionary:
	return _buys("bombard", men)["params"]["crews"]


func test_a_unit_before_the_town_has_the_page_and_no_other() -> void:
	var page := _page(siege.near)
	assert_eq(page.town, siege.town)
	assert_eq(page.men, SiegeTactics.pool(siege.repo, siege.state, Siege.of_town(siege.state, siege.town)))
	assert_eq(page.works.map(func(work: SiegePage.Work) -> String: return work.tactic), ["blockade", "mine", "bombard", "ladders", "engines"])
	assert_eq(page.works[0].men, page.men, "undivided, all of them blockade")
	var other: String = siege.state.force.regiments.keys().filter(func(code: String) -> bool: return not code in [siege.near, siege.far])[0]
	assert_null(_page(other))


func test_the_folio_says_that_the_unit_besieges_the_town() -> void:
	var told: Array = WarFolio._brief(siege.repo, siege.state, siege.near).rows.map(func(row: WarFolio.Row) -> Array: return row.said())
	assert_true(told.any(func(row: Array) -> bool: return Msg.make("army.folio.besieging", {"town": siege.town}) in row), str(told))


## Before he orders a storm the king sees the odds, as far as he knows the garrison, and how many
## days the ladders still need.
func test_the_page_says_the_odds_and_the_ladders_days() -> void:
	var rec := siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town))
	rec.alloc = {"ladders": 100}
	rec._set_ladders(TownMilitia.works_rule(siege.repo, siege.state, siege.town).ladder_man_days - 250)
	var stands := _page(siege.near).stands
	var keys := stands.map(Msg.key_of)
	assert_has(keys, "letter.siege.odds")
	assert_has(keys, "letter.siege.ladders_days")
	assert_eq(stands[keys.find("letter.siege.ladders_days")]["params"]["days"], 3)


func test_each_figure_says_what_it_buys() -> void:
	var rec := siege.record()
	assert_eq(_buys("ladders", 0), Msg.make("siege.buys.nothing"))
	assert_eq(_buys("ladders", 100), Msg.make("siege.buys.ladders", {"days": 15}), "1,500 days' work for walls")
	assert_eq(_buys("engines", 100), Msg.make("siege.buys.engine", {"days": 3, "gold": 50, "daily": 17}))
	assert_eq(_buys("blockade", 200)["params"]["closed"], 1)
	assert_eq(_buys("blockade", 199)["params"]["closed"], 0)
	assert_eq(_buys("blockade", 100000)["params"]["closed"], 1, "one unit closes one way")
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town))._set_ladders(1500)
	assert_eq(_buys("ladders", 0), Msg.make("siege.buys.ladders_ready"))
	assert_eq(rec.town, siege.town)


## `works`: a siege of a town of these works by one regiment with `guns` guns; the realm has mastered the
## bombard, if `mastered`.
func __besiege(works: String, guns: int, mastered := true) -> void:
	siege = CrownSiege.new(works)
	if mastered:
		SuiteData.master(siege.repo, siege.state, "bombard")
	siege.besiege([siege.near])
	siege.until_open()
	siege.repo.balance["siege_engine_crew"] = 1.0
	var row := Units.row(siege.repo, siege.near, siege.state).clone()
	row.artillery = guns
	siege.state.force.put_unit(siege.near, row)


func __told() -> Array:
	return _page(siege.near).stands.map(Msg.key_of)


## The king sees on the page why engines are no use before a citadel, and how many of his guns fire.
func test_a_citadel_wants_guns() -> void:
	__besiege("citadel", 0)
	assert_eq(_buys("engines", 100), Msg.make("siege.buys.no_harm"))
	assert_eq(_buys("bombard", 100), Msg.make("siege.buys.no_guns_only"))
	assert_has(__told(), "siege.page.engines_harmless")
	assert_does_not_have(__told(), "siege.page.guns_at_once")
	assert_does_not_have(__told(), "siege.page.guns_harmless")


## A king whose realm has not mastered the bombard is told so before any works, whether or not he has
## brought guns, and before an open town he is not.
func test_the_page_says_that_guns_want_the_bombard() -> void:
	__besiege("citadel", 0, false)
	assert_has(__told(), "siege.page.guns_harmless")
	assert_eq(_buys("bombard", 100), Msg.make("siege.buys.guns_harmless"))
	__besiege("walls", 24, false)
	assert_has(__told(), "siege.page.guns_harmless")
	assert_does_not_have(__told(), "siege.page.guns_at_once")
	assert_eq(_buys("bombard", 100), Msg.make("siege.buys.guns_harmless"))
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town))._bombarded(2, 0, 0, 1000, false)
	assert_eq(_crews(100), Msg.make("siege.buys.crews", {"crewed": 2, "have": 2}), "the men serve the engines")
	__besiege("walls", 0, false)
	assert_eq(_buys("bombard", 100), Msg.make("siege.buys.no_guns"))
	__besiege("town", 24, false)
	assert_does_not_have(__told(), "siege.page.guns_harmless")


func test_the_page_says_how_many_guns_fire() -> void:
	__besiege("walls", 24)
	assert_eq(_crews(4), Msg.make("siege.buys.crews_guns", {"crewed": 4, "have": 10}))
	assert_eq(_crews(100), Msg.make("siege.buys.crews_guns", {"crewed": 10, "have": 10}))
	var there := SiegeTactics._fit_guns(siege.repo, siege.state, siege.near)
	assert_gt(there, 10)
	assert_has(_page(siege.near).stands, Msg.make("siege.page.guns_at_once", {"most": 10, "guns": there}))
	assert_does_not_have(__told(), "siege.page.engines_harmless")
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town))._bombarded(2, 0, 0, 1000, false)
	assert_eq(_crews(100), Msg.make("siege.buys.crews", {"crewed": 12, "have": 12}), "engines need no room of theirs")


## Fire and mending side by side: the same guns against few defenders, then against as many as could mend it all.
func test_the_page_sets_the_fire_against_the_mending() -> void:
	__besiege("walls", 24)
	var id := Siege.of_town(siege.state, siege.town)
	var harm := 10 * TownMilitia.works_rule(siege.repo, siege.state, siege.town).gun_damage
	var inside := SiegeSystem.garrison_fit(siege.repo, siege.state, siege.town)
	siege.state.siege.siege_to_write(id).alloc = {"bombard": 10}
	var walls := siege.record().integrity
	for mended: Array in [[harm * 50.0 / inside, harm / 2], [harm * 1000.0 / inside, harm * 8 / 10]]:
		siege.repo.balance["siege_repair_per_100_men"] = mended[0]
		var day := SiegeTactics.wall_day(siege.repo, siege.state, siege.record(), SiegeTactics.battery(siege.repo, siege.state, siege.record(), 0), 10)
		assert_eq(day.harm, harm)
		assert_between(day.repair, mended[1] - 1, mended[1])
		assert_has(_page(siege.near).stands, Msg.make("letter.siege.fire_tells", {"harm": SiegeLetters.percent_of(harm),
			"mended": SiegeLetters.percent_of(day.repair), "days": day.days}))
		assert_eq(Msg.key_of(_buys("bombard", 10)), "siege.buys.fire")
		assert_false(__told().any(func(key: String) -> bool: return key.begins_with("letter.siege.fire_wants")), "all ten fire")
		var days := 0
		while not siege.record().breach and days < 40:
			SiegeTactics._bombard(siege.repo, siege.state, id)
			days += 1
		assert_eq(days, day.days, "as many days as it said")
		siege.state.siege.siege_to_write(id).breach = false
		siege.state.siege.siege_to_write(id).integrity = walls


## `tip` on the page: the days with all of `men` at `guns` guns, sooner than now.
func __wants(tip: String, more: Dictionary, guns: int, men: int) -> void:
	var ready := SiegeTactics.battery(siege.repo, siege.state, siege.record(), 0)
	ready.guns = guns
	var days := SiegeTactics.wall_day(siege.repo, siege.state, siege.record(), ready, men).days
	assert_has(_page(siege.near).stands, Msg.make(tip, more.merged({"days": days})))


## With too few men at the guns, that is what is missing.
func test_more_men_at_the_guns_would_be_quicker() -> void:
	__besiege("walls", 24)
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town)).alloc = {"bombard": 1}
	__wants("letter.siege.fire_wants_men", {"men": 10}, 10, 10)


## With all of too few guns served, more guns are.
func test_more_guns_would_be_quicker() -> void:
	__besiege("walls", 24)
	var row := Units.row(siege.repo, siege.near, siege.state).clone()
	row.artillery = 3
	siege.state.force.put_unit(siege.near, row)
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town)).alloc = {"bombard": 20}
	__wants("letter.siege.fire_wants_guns", {"guns": 10}, 10, 10)


## The guns that go are told the day they go, once, and what became of them; men left at the guns have none.
func test_the_guns_that_march_off_are_told() -> void:
	__besiege("walls", 24)
	var id := Siege.of_town(siege.state, siege.town)
	var at := Play.town_m(siege.repo, siege.town)
	siege.repo.balance["siege_repair_per_100_men"] = 1000.0   # the walls stand
	siege.state.siege.siege_to_write(id).alloc = {"bombard": 20}
	SiegeTactics._bombard(siege.repo, siege.state, id)
	assert_eq(SiegeTactics._guns_line(siege.record()).kind, Siege.GUNS_HERE)
	SiegeTactics._bombard(siege.repo, siege.state, id)
	assert_eq(siege.record().history.size(), 1, "once")
	Play.place(siege.repo, siege.state, siege.far, at, ArmySystem.ORDER_GARRISON)
	siege.state.siege.siege_to_write(id)._add_units([siege.far])
	var entry := Regiment.edit_of(siege.state, siege.near)
	entry.supplies = 0
	entry.tie.disengaging = 5
	var events := Play.sieges_tell(siege.state, func() -> void: SiegeSystem._siege_day(siege.repo, siege.state, "", id, []))
	var gone := events.filter(func(e: SiegeNews) -> bool: return e.get("kind") == "siege_ours_guns_left")
	assert_eq(gone.map(func(e: SiegeNews.Reasoned) -> Dictionary: return e.reason),
		[Msg.make("letter.siege.guns_hungry", {"regiment": siege.near, "town": siege.town})])
	siege.state.post.couriers.clear()
	SiegeLetters._route(siege.repo, siege.state,
		LettersOfTheDay._told_in(siege.repo, gone, LettersOfTheDay._Teller.SIEGE))
	CourierArrivals._deliver(siege.repo, siege.state, siege.state.post.couriers.pop_back())
	var told: Array = siege.state.post.missives[-1].facts.map(func(f: Missive.Fact) -> Variant: return f.told())
	assert_eq(told[0], (gone[0] as SiegeNews.Reasoned).reason)
	assert_has(told, Msg.make("letter.siege.guns_none", {"men": 20}))
	assert_eq(_buys_at(siege.far), "siege.buys.no_guns")
	siege.state.day += 1
	var again := Play.sieges_tell(siege.state, func() -> void: SiegeSystem._siege_day(siege.repo, siege.state, "", id, []))
	assert_eq(again.filter(func(e: SiegeNews) -> bool: return e.get("kind") == "siege_ours_guns_left").size(), 0)
	var saved := SuiteData.reloaded(siege.state)
	assert_eq(saved.to_dict(), siege.state.to_dict())


func _buys_at(code: String) -> String:
	return Msg.key_of(SiegePage._buys(siege.repo, siege.state, _page(code).town, "bombard", 100))


func test_the_quotes_are_the_orders_with_their_price() -> void:
	var plan := SiegePage._plan_quote(siege.repo, siege.state, siege.town, {"ladders": 100})
	assert_eq(plan.reason, Msg.ok())
	assert_eq([plan.filing_gold, plan.courier_gold, plan.local], [int(OrderCost.gold_of(siege.repo, "SIEGE_PLAN")),
		CourierKind.fee_of(siege.repo, CourierKind.ORDINARY), false])
	assert_eq(siege.give(plan.requests[0]), Msg.ok())
	assert_eq(_page(siege.near).works[3].men, 100)
	assert_eq(SiegePage._storm_quote(siege.repo, siege.state, siege.town).reason,
		Msg.make("order.refused.siege_no_way_in", {"town": siege.town}))


func test_an_order_on_the_road_is_told() -> void:
	siege.rides = true
	siege.give(SiegePage._plan_quote(siege.repo, siege.state, siege.town, {"ladders": 100}).requests[0])
	assert_eq(_page(siege.near).riding, [Msg.make("siege.page.riding_plan")] as Array[Dictionary])


func test_lifting_the_siege_calls_every_task_off() -> void:
	var quote := SiegePage._lift_quote(siege.repo, siege.state, siege.town)
	assert_eq(quote.requests.size(), 2, "one order besieged with each regiment")
	assert_eq(quote.reason, Msg.ok())
	for request in quote.requests:
		assert_eq(siege.give(request), Msg.ok())
	siege.day()
	assert_null(siege.record())
	assert_eq(SiegePage._lift_quote(siege.repo, siege.state, siege.town).reason, Msg.make("order.refused.siege_none", {"town": siege.town}))


## `kernel.sieges` hands out the same page and the same quotes.
func test_the_kernel_answers_with_the_page_and_its_quotes() -> void:
	var sieges := SiegeAnswers.new(siege.repo, func() -> GameState: return siege.state)
	var page := sieges.page_of(siege.near)
	assert_eq([page.town, page.men, page.stands], [siege.town, _page(siege.near).men, _page(siege.near).stands])
	assert_eq(sieges.buys(siege.town, "blockade", 200), _buys("blockade", 200))
	var row := func(quote: SiegePage.Quote) -> Array:
		return [quote.requests.map(func(r: ActionRequest) -> Array: return [r.action_code, r.params]), quote.reason, quote.filing_gold, quote.courier_gold, quote.local]
	var alloc := {"blockade": 300}
	var offer := {"garrison": "free", "spared": true, "respite": 0, "gold": 10}
	assert_eq(row.call(sieges.plan_quote(siege.town, alloc)), row.call(SiegePage._plan_quote(siege.repo, siege.state, siege.town, alloc)))
	assert_eq(row.call(sieges.storm_quote(siege.town)), row.call(SiegePage._storm_quote(siege.repo, siege.state, siege.town)))
	assert_eq(row.call(sieges.terms_quote(siege.town, offer)), row.call(SiegePage._terms_quote(siege.repo, siege.state, siege.town, offer)))
	assert_eq(row.call(sieges.lift_quote(siege.town)), row.call(SiegePage._lift_quote(siege.repo, siege.state, siege.town)))
