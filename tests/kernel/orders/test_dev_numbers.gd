extends GutTest
## The numbers DEV MODE sets (DevNumbers, #2352): each through the writer that owns it, within its limits, and
## the save made afterwards reads back the same.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	__ask(&"start_campaign", [44])
	__ask(&"next_tick")
	DevMode.on = true


## DEV MODE is a static: one test's switch must not outlive it.
func after_each() -> void:
	DevMode.on = false


func __ask(kind: StringName, args: Array = []) -> Variant:
	var id := k.post(kind, args)
	k.step()
	for out in k.drain_outbox():
		if out.id == id:
			return out.reply
	return null


func __set(path: String, value: Variant) -> Dictionary:
	return (__ask(&"dev_set", [path, value]) as Answer).error


func __now(path: String) -> float:
	return DevNumbers._figure_at(k.data, k.state, path).now


## One of the regiments with men to spare and room for more.
func __regiment() -> String:
	for code in k.dev.subjects(DevNumbers.REGIMENT):
		var men := DevNumbers._figure_at(k.data, k.state, "regiment.%s.men" % code)
		if men != null and men.now - men.least > 20 and not HouseLevies.engaged(k.data, k.state, code):
			return code
	return ""


func test_nothing_is_shown_or_set_while_dev_mode_is_off() -> void:
	DevMode.on = false
	var before := SaveLoad._state_hash(k.state)
	assert_eq(__set("metrics.treasury", 5.0)["key"], "dev.refused.off")
	assert_eq(SaveLoad._state_hash(k.state), before)
	for kind in DevNumbers.KINDS:
		assert_eq(k.dev.subjects(kind).size(), 0, kind)


## Every number offered stands within its own limits, and is found again by its path.
func test_every_kind_has_numbers_and_each_is_found_by_its_path() -> void:
	for kind in DevNumbers.KINDS:
		var codes := k.dev.subjects(kind)
		assert_gt(codes.size(), 0, kind)
		var wrong: Array[String] = []
		for code in codes.slice(0, 40):
			var figures := k.dev.figures(kind, code)
			if figures.is_empty():
				wrong.append(code)
			for figure in figures:
				var again := DevNumbers._figure_at(k.data, k.state, figure.path)
				if again == null or again.now != figure.now or figure.now < figure.least or figure.now > figure.most \
						or (figure.law != "" and not figure.chosen in figure.choices):
					wrong.append(figure.path)
		assert_eq(wrong, [] as Array[String], kind)
	assert_eq(k.dev.subjects(DevNumbers.REALM)[0], k.data.resolve_realm("player_realm"))


## One number of each kind, set, kept, and the same after a save is read back.
func test_a_number_is_what_it_was_set_to_and_the_save_keeps_it() -> void:
	var raider := k.data.resolve_realm("raider_realm")
	var province := k.dev.subjects(DevNumbers.PROVINCE)[0]
	var house := k.dev.subjects(DevNumbers._HOUSE)[0]
	var person := k.dev.subjects(DevNumbers.PERSON)[0]
	var regiment := __regiment()
	assert_ne(regiment, "")
	var asked := {
		"metrics.treasury": 777.0, "metrics.grain": 1234.0, "metrics.peasant_contentment": 12.5,
		"development.%s.renaissance" % k.data.resolve_realm("player_realm"): 210.0,
		"development.%s.chivalry" % raider: 510.0,
		"economy.kingdoms.%s.treasury" % raider: 4321.0,
		"economy.provinces.%s.rural_population" % province: __now("economy.provinces.%s.rural_population" % province) + 500.0,
		"house.%s.purse" % house: 99.0, "house.%s.memory" % house: -40.0,
		"regiment.%s.morale" % regiment: 17.0, "regiment.%s.training" % regiment: 81.0,
		"regiment.%s.supplies" % regiment: 0.0,
		"opinion." + person: -33.0, "attribute.%s.wealth" % person: 91.0,
	}
	for path: String in asked:
		assert_eq(__set(path, asked[path]), Msg.ok(), path)
	var read := GameState._from_dict(JSON.parse_string(JSON.stringify(k.state.to_dict(), "", true, true)))
	for path: String in asked:
		assert_almost_eq(__now(path), float(asked[path]), 0.001, path)
	assert_eq(SaveLoad._state_hash(read), SaveLoad._state_hash(k.state))
	assert_eq(DevelopmentSystem.tier(k.state, raider, "chivalry"), 2, "the tier goes with the score")
	assert_string_contains(str(k.state.to_dict()["purse_month"]), "dev.reason.gold")


## A province with a market has its five numbers: stocks in units, up to a hundred months of its people's need and
## never less than what lies there; prices per mille, between the market's floor and ceiling; its hands per mille,
## between the fewest and the most. One without has none.
func test_a_market_s_numbers_are_set_and_read_back() -> void:
	var mine := k.data.resolve_realm("player_realm")
	var code: String = k.state.land.provinces_of(mine)[0]
	var path := "market.%s." % code
	var asked := {path + "civil_stock": 123.0, path + "strategic_stock": 45.0,
		path + "civil_price": 1450.0, path + "strategic_price": 700.0, path + "hands": 1200.0}
	var offered := k.dev.figures(DevNumbers.PROVINCE, code).map(func(f: DevNumbers.Figure) -> String: return f.path)
	for one: String in asked:
		assert_has(offered, one)
		assert_eq(__set(one, asked[one]), Msg.ok(), one)
		assert_eq(__now(one), float(asked[one]), one)
	var market := k.state.market.provinces[code]
	assert_eq([market.civil.stock, market.strategic.stock, market.civil.price, market.strategic.price], [123, 45, 1450, 700])
	assert_eq(market.hands, 1200)
	var read := GameState._from_dict(JSON.parse_string(JSON.stringify(k.state.to_dict(), "", true, true)))
	assert_eq(SaveLoad._state_hash(read), SaveLoad._state_hash(k.state))

	for pool: String in GoodWorth.POOLS:
		var stock := DevNumbers._figure_at(k.data, k.state, path + pool + "_stock")
		var need := MarketPrice._need(k.data, RealmEconomy.people_of(k.data, k.state, code), pool)
		assert_eq([stock.least, stock.most], [0.0, 100.0 * need], pool)
		var price := DevNumbers._figure_at(k.data, k.state, path + pool + "_price")
		assert_eq([price.least, price.most], [k.data.bal("market_price_floor"), k.data.bal("market_price_ceiling")], pool)
		for wrong: Array in [[stock.path, -1.0], [stock.path, stock.most + 1], [price.path, price.least - 1], [price.path, price.most + 1]]:
			assert_eq(__set(wrong[0], wrong[1])["key"], "dev.refused.out_of_range", str(wrong))
	var hands := DevNumbers._figure_at(k.data, k.state, path + "hands")
	assert_eq([hands.least, hands.most], [k.data.bal("market_hands_least"), k.data.bal("market_hands_most")])
	for wrong: float in [hands.least - 1, hands.most + 1]:
		assert_eq(__set(hands.path, wrong)["key"], "dev.refused.out_of_range", str(wrong))
	var much := 200 * MarketPrice._need(k.data, RealmEconomy.people_of(k.data, k.state, code), "civil")
	__ask(&"fixture", [func(s: GameState) -> void: s.market.market_to_write(code).civil.stock = much])
	assert_eq(DevNumbers._figure_at(k.data, k.state, path + "civil_stock").most, float(much), "never less than what lies there")

	var abroad: String = k.state.land.provinces_of(k.data.resolve_realm("neighbor_realm"))[0]
	for figure in k.dev.figures(DevNumbers.PROVINCE, abroad):
		assert_false(figure.path.begins_with("market."), figure.path)
	assert_eq(__set("market.%s.civil_stock" % abroad, 1.0)["key"], "dev.refused.no_number")
	assert_eq(__set(path + "nothing", 1.0)["key"], "dev.refused.no_number")


## Men go home and come again, the officers stay, and nobody is made or lost: the province has as many as before.
func test_men_go_home_and_come_again() -> void:
	var code := __regiment()
	var path := "regiment.%s.men" % code
	var had := int(__now(path))
	var origin := WorldField.people_path(k.state.force.military_cohorts[UnitRoster.cohort_ids_of(k.state, code)[0]].source_province, "rural_population")
	var people := WorldFigures.whole(k.data, k.state, origin)
	assert_eq(__set(path, had - 15), Msg.ok())
	assert_eq(MilitaryRoster.fit(k.state, code), had - 15)
	assert_eq(__set(path, had - 5), Msg.ok())
	assert_eq(__set(path, had - 15), Msg.ok(), "asked for again on the same day")
	assert_eq(__set(path, had), Msg.ok())
	assert_eq(MilitaryRoster.fit(k.state, code), had)
	assert_eq(WorldFigures.whole(k.data, k.state, origin), people)
	var most := DevNumbers._figure_at(k.data, k.state, path).most
	assert_eq(__set(path, most + 1)["key"], "dev.refused.out_of_range")


func test_a_law_stands_everywhere_at_once() -> void:
	assert_eq(__set("law.tax_rate", "8"), Msg.ok())
	assert_eq(LawSystem.decreed(k.data, k.state, "tax_rate"), "8")
	assert_eq(RealmFigures.now(k.data, k.state, "tax_rate"), 8.0)
	assert_eq(k.state.post.couriers.filter(func(c: Courier) -> bool: return c.first() is CourierOrder.Decree).size(), 0)
	assert_eq(__set("law.tax_rate", "11")["key"], "dev.refused.no_number")


func test_what_is_out_of_range_or_no_number_changes_nothing() -> void:
	var person := k.dev.subjects(DevNumbers.PERSON)[0]
	var before := SaveLoad._state_hash(k.state)
	var revision := k.revision
	for asked: Array in [["metrics.unrest", 101.0], ["metrics.unrest", -1], ["metrics.unrest", NAN], ["metrics.unrest", "many"],
			["attribute.%s.health" % person, 0]]:
		assert_eq(__set(asked[0], asked[1])["key"], "dev.refused.out_of_range", str(asked))
	for path: String in ["metrics.tax_income", "metrics.army_quality", "metrics.tax_rate", "house.nobody.purse", "law.none", "nothing", ""]:
		assert_eq(__set(path, 1)["key"], "dev.refused.no_number", path)
	assert_eq(SaveLoad._state_hash(k.state), before)
	assert_eq(k.revision, revision)


## The reign goes on from numbers that were set, to the month's end and past it.
func test_a_month_is_played_from_what_was_set() -> void:
	var code := __regiment()
	__set("regiment.%s.men" % code, __now("regiment.%s.men" % code) - 10)
	__set("metrics.treasury", 0)
	__set("metrics.peasant_contentment", 0)
	var month := k.state.tick
	assert_true((__ask(&"dev_run_on", [month + 1]) as Answer).is_ok())
	assert_eq(k.state.tick, month + 1)
