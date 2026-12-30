extends GutTest
## Which town takes over when one that feeds supply lines runs low (SupplyRelief), the Marshal's letter about
## it and the one order that moves all its regiments.

const SuiteData := preload("res://tests/suite_data.gd")
const HOME := Vector2(40, 0)

var repo: DataRepository
var s: GameState
var codes: Array[String] = []  ## the king's regiments whose lines draw on `low`
var low := ""
var _drawn: GameState   ## the campaign with those lines; every test starts from a copy


func before_each() -> void:
	repo = SuiteData.repo()
	if _drawn == null:
		__draw_lines()
	assert_eq(codes.size(), 4, "four regiments with a town in reach of them all")
	s = _drawn.copy()


func after_all() -> void:
	_drawn = null


## Four regiments of the king's together in the field, their lines open from `low`, no town with stores.
func __draw_lines() -> void:
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 42))
	state.post.missives.clear()
	state.metrics["treasury"] = 1000.0
	var land: Array = state.regiments.keys().filter(func(c: String) -> bool:
		return not Units.is_naval(repo, c, state) and HouseMen.is_kings(repo, state, c) and ArmySeats.seated_in(repo, state, c) == "")
	land.sort()
	for lead: String in land:
		var at := MapCoords.pack_to_metres(repo, Units.position_of(repo, state, Units.row(repo, lead, state)) + HOME)
		if not MapEconomy.is_dry(repo, MapCoords.metres_to_pack(repo, at)):
			continue
		var trial := state.copy()
		for code: String in land.slice(0, 4):
			var entry := Regiment.edit_of(trial, code)
			entry.x_m = at.x
			entry.y_m = at.y
			entry.camp_town = ""
		if SupplyLines.home_town(repo, trial, land[0]) != "":
			continue
		var near := __near(trial, land[0])
		if near.size() < 3:
			continue
		codes.assign(land.slice(0, 4))
		low = near[0]
		for town: String in TownStores.realm_towns(repo, trial):
			trial.town_stock[town] = TownStock.new(0, 0, 0)
		for code in codes:
			trial.march.set_line(code, SupplyLines.new_record(low, 1000, 0))
			trial.march.line_to_write(code).state = SupplyLines.FLOWING
		TownStores.sync_metrics(repo, trial)
		_drawn = trial
		return


## The towns that may supply `code` by an open road, the nearest first.
func __near(state: GameState, code: String) -> Array:
	var ok := SupplyLines.mark_ahead(repo, state, code, SupplyLines.eligibility(repo, state, code))
	return SupplyLines.rear_order(repo, state, code, ok).filter(func(town: String) -> bool:
		return Msg.is_ok(ok[town]) and SupplyLines.cut_point(repo, state, SupplyLines.road_px(repo, state, code, town)).is_empty())


## What `town` sends the regiments `of` in a month so that each has its ration.
func __sent(town: String, of: Array) -> int:
	return of.reduce(func(sum: int, code: String) -> int:
		var road := SupplyRoad.along(repo, s, code, town, SupplyLines.road_px(repo, s, code, town))
		return sum + SupplyLines.month_sent(repo, s, code, 1000, road.loss_permille), 0)


## Stores for `days` of what `town` sends the regiments `of`.
func __stock(town: String, of: Array, days: int) -> void:
	@warning_ignore("integer_division")
	s.town_stock[town] = TownStock.new(__sent(town, of) * days / Calendar.DAYS_PER_TICK + 1, 0, 0)
	TownStores.sync_metrics(repo, s)


func __letter() -> Missive:
	ArmyLetters.file(repo, s, SupplyLines.warn_day(repo, s).filter(func(e: RegimentNews) -> bool: return e.kind == "town_low"))
	return s.post.missives[0]


func __said(letter: Missive) -> Array:
	return MissiveBoard.facts_of(repo, s, letter).map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers.of(repo, s), f))


func __town(town: String) -> String:
	return repo.burgs[town].label


func test_the_nearest_town_that_feeds_them_all_takes_over() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes, 20)
	__stock(near[2], codes, 45)
	var plan := SupplyRelief.plan(repo, s, low)
	assert_eq(plan.shares.size(), 1, "one town for all")
	assert_eq(plan.shares[0].town, near[2], "the nearer one lasts twenty days only")
	assert_eq(plan.shares[0].regiments, codes)
	assert_between(plan.shares[0].days, 45, 46)
	assert_true(plan.left.is_empty())
	__stock(near[1], codes, 40)
	assert_eq(SupplyRelief.plan(repo, s, low).shares[0].town, near[1], "of two that will do the nearer")


func test_a_town_s_days_count_what_the_road_and_the_marshal_take() -> void:
	var near := __near(s, codes[0])
	var eaten: int = codes.reduce(func(sum: int, code: String) -> int:
		return sum + ArmyStores.supply_use(repo, Units.row(repo, code, s), s), 0)
	assert_gt(__sent(near[1], codes), eaten, "more leaves the town than arrives")
	s.town_stock[near[1]] = TownStock.new(eaten * 2, 0, 0)
	TownStores.sync_metrics(repo, s)
	var share := SupplyRelief.plan(repo, s, low).shares[0]
	@warning_ignore("integer_division")
	assert_eq(share.days, eaten * 2 * Calendar.DAYS_PER_TICK / __sent(near[1], codes))
	assert_lt(share.days, 2 * Calendar.DAYS_PER_TICK)


func test_what_a_town_has_promised_others_counts() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes, 40)
	__stock(near[2], codes, 40)
	var point := SupplyLine.Point.new()
	point.town = near[1]
	point.rate = 1000
	point.order_id = 1
	s.march.line_to_write(codes[3]).pending = point
	var plan := SupplyRelief.plan(repo, s, low)
	assert_eq(plan.shares[0].regiments, codes.slice(0, 3), "one is on its way to another town already")
	assert_eq(plan.shares[0].town, near[1])
	assert_between(plan.shares[0].days, 40, 41, "with the one that is on its way")


func test_the_letter_counts_those_no_town_can_take() -> void:
	__stock(__near(s, codes[0])[1], codes.slice(0, 2), 32)
	var plan := SupplyRelief.plan(repo, s, low)
	assert_gt(plan.left.size(), 0)
	var said := __said(__letter())
	assert_string_starts_with(said[1], "Next town: %s can feed %d of them for " % [__town(plan.shares[0].town), plan.shares[0].regiments.size()])
	assert_eq(said[2], "%s: No town behind them has stores enough to take over." % ("The last one" if plan.left.size() == 1 else "The other %d" % plan.left.size()))


func test_two_towns_share_them_where_none_feeds_all() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes.slice(0, 2), 32)
	__stock(near[2], codes.slice(0, 2), 32)
	var plan := SupplyRelief.plan(repo, s, low)
	assert_eq(plan.shares.size(), 2)
	var sent: Array = []
	for share in plan.shares:
		assert_gte(share.days, int(repo.bal("supply_next_town_days")))
		sent.append_array(share.regiments)
	sent.sort()
	assert_eq(sent.size() + plan.left.size(), 4, "each is sent once or left")
	var once := {}
	for code: String in sent:
		once[code] = true
	assert_eq(once.size(), sent.size())


## The search leaves out the roads that cannot matter: what it finds is what asking every town finds.
func test_the_search_finds_what_asking_every_town_finds() -> void:
	var towns := TownStores.realm_towns(repo, s)
	var rng := RandomNumberGenerator.new()
	for turn in 6:
		rng.seed = turn
		for town: String in towns:
			__stock(town, codes.slice(0, rng.randi_range(1, 4)), rng.randi_range(0, 45))
		__stock(low, codes, 0)
		var most := 0
		var km := 0
		for town: String in towns:
			if town == low:
				continue
			var able := codes.filter(func(code: String) -> bool:
				return Msg.is_ok(SupplyLines.may_supply(repo, s, code, town)) \
					and SupplyLines.cut_point(repo, s, SupplyLines.road_px(repo, s, code, town)).is_empty())
			able.sort_custom(func(a: String, b: String) -> bool:
				return __road_km(a, town) < __road_km(b, town) if __road_km(a, town) != __road_km(b, town) else a < b)
			var units := 0
			var n := 0
			var sum := 0
			for code: String in able:
				if TownStores.days_of_stock(s, town, units + __sent(town, [code])) >= int(repo.bal("supply_next_town_days")):
					units += __sent(town, [code])
					n += 1
					sum += __road_km(code, town)
			if n > most or (n == most and n > 0 and sum < km):
				most = n
				km = sum
		var plan := SupplyRelief.plan(repo, s, low)
		assert_eq([plan.shares[0].regiments.size(), plan.shares[0].km] if not plan.shares.is_empty() else [0, 0], [most, km], "turn %d" % turn)


func __road_km(code: String, town: String) -> int:
	return SupplyLines.road_km(repo, SupplyLines.road_px(repo, s, code, town))


func test_the_letter_says_which_it_is_when_no_town_will_do() -> void:
	assert_eq(SupplyRelief.plan(repo, s, low).why["key"], "letter.supply.no_town_small")
	var letter := __letter()
	assert_has(__said(letter), "Next town: No town behind them has stores enough to take over.")
	assert_eq(MissiveBoard.orders_of(repo, s, letter), [])
	var near := __near(s, codes[0])
	__stock(near[1], codes, 60)
	assert_eq(SupplyRelief.plan(repo, s, low).shares[0].town, near[1])
	__cut(near[1])
	var plan := SupplyRelief.plan(repo, s, low)
	assert_true(plan.shares.is_empty())
	assert_eq(plan.why, Msg.make("letter.supply.no_town_cut", {"town": near[1]}))
	assert_has(__said(letter), "Next town: %s has the stores to take over, but its road is cut." % __town(near[1]))


## A foe stands at `town`, on the first step of its road.
func __cut(town: String) -> void:
	var roster := ArmySystem.roster(repo, s)
	for code: String in roster:
		var foe: Unit = roster[code]
		if foe.kingdom_code != repo.resolve_realm("player_realm") and not foe.is_naval:
			ForeignRealm.edit_of(s, foe.kingdom_code).band = "Enemy"
			var moved := Unit.edit_of(s, code)
			moved.x = Burg.px_of(repo, town).x
			moved.y = Burg.px_of(repo, town).y
			break
	assert_false(SupplyLines.cut_point(repo, s, SupplyLines.road_px(repo, s, codes[0], town)).is_empty(), "the road is cut")


func test_one_letter_and_one_order_for_all_of_them() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes, 40)
	var letter := __letter()
	assert_eq(s.post.missives.size(), 1)
	assert_eq(__said(letter), ["Town stores low: %s feeds 4 regiments, and its stores do not last them another whole day." % __town(low),
		"Next town: %s can feed them for 40 days." % __town(near[1])])
	var offers := MissiveBoard.orders_of(repo, s, letter)
	assert_eq(offers.size(), 1)
	assert_eq(Words.text(NameAnswers.of(repo, s), offers[0].label), "Supply all 4 from %s" % __town(near[1]))
	assert_true(offers[0].allowed(), Words.text(NameAnswers.of(repo, s), offers[0].error))
	for code in codes:
		s.march.line_to_write(code).rate = 1200
	__stock(near[1], codes, 80)
	var single := s.copy()
	var actions := ActionSystem.new(repo)
	var before := float(s.metrics["treasury"])
	actions.execute(MissiveBoard.orders_of(repo, s, letter)[0].request, s)
	for code in codes:
		actions.execute(ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": near[1], "rate": 1200}), single)
	assert_lt(float(s.metrics["treasury"]), before)
	assert_eq(s.metrics["treasury"], single.metrics["treasury"], "it costs what the four orders cost")
	assert_eq(s.post.couriers.size(), single.post.couriers.size(), "a courier each")
	for code in codes:
		var line := SupplyLines.line(s, code)
		assert_eq([line.town, line.state], [low, SupplyLines.FLOWING], "the old wagons roll on")
		assert_eq([line.pending.town, line.pending.rate], [near[1], 1200], "at the load it had")
	assert_eq(MissiveBoard.orders_of(repo, s, letter), [], "the order is on its way")


func test_the_page_says_and_offers_what_asking_for_each_does() -> void:
	__stock(__near(s, codes[0])[1], codes, 40)
	var letter := __letter()
	var letters := LetterAnswers.new(repo, func() -> GameState: return s)
	var page := letters.page_of(letter, true)
	assert_eq([page.whole, page.facts.size(), page.orders], [false, 1, []], "what was written stands at once")
	while not letters.read_on(page):
		assert_eq(page.orders, [], "and the rest comes together")
	assert_eq(page.facts.map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers.of(repo, s), f)), __said(letter))
	assert_eq(page.orders.map(func(o: OrderOffer) -> Dictionary: return o.to_dict()),
		MissiveBoard.orders_of(repo, s, letter).map(func(o: OrderOffer) -> Dictionary: return o.to_dict()))
	assert_eq([page.facts.size(), page.orders.size()], [2, 1], "the low stores and the next town; the order to it")


func test_a_few_regiments_are_named() -> void:
	s.march.drop_line(codes[2])
	s.march.drop_line(codes[3])
	__stock(__near(s, codes[0])[1], codes, 40)
	assert_eq(__said(__letter())[0], "Town stores low: %s cannot feed %s and %s for another whole day." % [__town(low),
		Units.label_of(repo, codes[0], s), Units.label_of(repo, codes[1], s)])


func test_the_price_is_told_and_is_what_is_paid() -> void:
	__stock(__near(s, codes[0])[1], codes, 40)
	var offer := MissiveBoard.orders_of(repo, s, __letter())[0]
	var before := float(s.metrics["treasury"])
	var outcome := ActionSystem.new(repo).execute(offer.request, s)
	assert_eq(int(before - float(s.metrics["treasury"])), int(offer.hint["params"]["gold"]))
	var paid := outcome.effects.filter(func(e: Effect) -> bool: return e is Change.OfMetric and (e as Change.OfMetric).metric == "treasury")
	assert_eq(paid.size(), 1, "one line, not two a regiment")
	assert_eq(int((paid[0] as Change.OfMetric).delta), -int(offer.hint["params"]["gold"]))


func test_a_hungry_regiment_of_a_low_town_is_offered_the_next_one() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes, 40)
	ArmyLetters.file(repo, s, [RegimentNews.of_supply(RegimentNews.LOW, codes[0], low)])
	var offers := MissiveBoard.orders_of(repo, s, s.post.missives[0])
	assert_eq(offers.map(func(o: OrderOffer) -> String: return o.request.action_code), [SupplyRelief.ORDER], "not more from the empty one")
	__stock(low, codes, 90)
	offers = MissiveBoard.orders_of(repo, s, s.post.missives[0])
	assert_eq(offers[0].request.action_code, "SUPPLY_POINT_SET", "a town with stores sends more")


func test_an_order_that_has_grown_old_is_refused() -> void:
	var near := __near(s, codes[0])
	__stock(near[1], codes, 40)
	var request := MissiveBoard.orders_of(repo, s, __letter())[0].request
	var actions := ActionSystem.new(repo)
	s.metrics["treasury"] = 1.0
	s.metrics["lord_gold"] = 0.0
	assert_eq(actions.validate(request, s)["key"], "order.refused.no_gold")
	s.metrics["treasury"] = 1000.0
	s.march.line_to_write(codes[1]).town = near[2]
	assert_eq(actions.validate(request, s), Msg.make("order.refused.not_drawing", {"regiment": codes[1], "town": low}))
	assert_eq(actions.validate(ActionRequest.make(SupplyRelief.ORDER, {"from": low, "town": near[1], "regiments": []}), s)["key"],
		"order.refused.none_draw_on")
