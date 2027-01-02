extends GutTest
## Which news of the army writes a letter of its own, which is gathered, and what a letter offers.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var codes: Array
var towns: Array


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	s.post.missives.clear()
	codes = s.force.regiments.keys().filter(func(c: String) -> bool: return not Units.is_naval(repo, c, s))
	codes = codes.filter(func(c: String) -> bool: return HouseMen.is_kings(repo, s, c))
	codes.sort()
	towns = TownStores.realm_towns(repo, s)


func _event(type: String, regiment := 0, town := 0) -> RegimentNews:
	return RegimentNews._of_rows([{"type": type, "regiment": codes[regiment], "town": towns[town], "days": 3, "depot": towns[0],
		"by": repo.kingdoms.keys()[0], "province": repo.provinces.keys()[0], "kingdom": repo.kingdoms.keys()[0]}])[0]


## `type` of each of the first `n` regiments.
func _events(type: String, n: int) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	for i in n:
		out.append(_event(type, i))
	return out


func _titles() -> Array:
	return s.post.missives.map(func(m: Missive) -> String: return Words.text(NameAnswers._of(repo, s), m.title))


func _label(regiment: int) -> String:
	return Units.label_of(repo, codes[regiment], s)


func _town(i: int) -> String:
	return repo.burgs[towns[i]].label


func _province() -> String:
	return (repo.provinces.values()[0] as MapProvince).label


func _wait(days: int) -> void:
	var before := s.absolute_day() - 1 + days
	@warning_ignore("integer_division")  # whole months
	s.tick = before / Calendar.DAYS_PER_TICK + 1
	s.day = before % Calendar.DAYS_PER_TICK + 1


func test_a_week_of_news_is_one_letter_that_grows() -> void:
	ArmyLetters._file(repo, s, [_event("town_low", 0, 0)])
	var id := int(s.post.missives[0].id)
	MissiveLog.mark_read(s, id)
	_wait(int(repo.bal("army_letter_days")) - 1)
	ArmyLetters._file(repo, s, [_event("low", 1, 0)])
	assert_eq(_titles(), ["Supplies: %s and %s" % [_town(0), _label(1)]])
	var letter := MissiveLog.find(s, id)
	assert_eq(letter.facts.size(), 2)
	assert_false(letter.opened, "what was added has not been read")
	assert_string_starts_with(Words.text(NameAnswers._of(repo, s), letter.facts[1].label),
		Words.text(NameAnswers._of(repo, s), Calendar.date_of_day(s.absolute_day())))
	_wait(1)
	ArmyLetters._file(repo, s, [_event("low", 2, 0)])
	assert_eq(s.post.missives.size(), 2, "the week is over")


func test_hunger_and_a_cut_road_each_write_at_once() -> void:
	ArmyLetters._file(repo, s, [_event("low", 0), _event("empty", 1), _event("empty", 2), _event("cut", 3)])
	assert_eq(_titles(), ["Out of supplies: %s and %s" % [_label(1), _label(2)], "Supply road cut: %s" % _label(3),
		"Supplies: %s" % _label(0)])
	ArmyLetters._file(repo, s, [_event("low", 4)])
	assert_eq(s.post.missives.size(), 3)
	assert_eq(_titles()[2], "Supplies: %s and %s" % [_label(0), _label(4)], "only the gathered letter grows")


func test_deserters_and_plunder_gather_apart_from_supplies() -> void:
	ArmyLetters._file(repo, s, [_event("low", 0), _event("deserting", 1), _event("forage_unlawful", 2)])
	assert_eq(_titles(), ["Desertion: %s" % _label(1), "Plunder: %s" % _label(2), "Supplies: %s" % _label(0)])
	_wait(1)
	ArmyLetters._file(repo, s, [_event("deserting", 3), _event("stripped_bare", 2)])
	assert_eq(_titles(), ["Desertion: %s and %s" % [_label(1), _label(3)],
		"Plunder: %s and %s" % [_label(2), _province()], "Supplies: %s" % _label(0)])
	assert_eq(s.post.missives.map(func(m: Missive) -> int: return m.facts.size()), [2, 2, 1])
	assert_eq(s.post.missives[0].column, "credible", "the Marshal's word, not a count")
	assert_false(MissiveBoard._orders_of(repo, s, s.post.missives[0]).any(func(o: OrderOffer) -> bool:
		return o.request.action_code.begins_with("SUPPLY_")), "their towns feed them")


func test_mass_desertion_and_havoc_write_at_once() -> void:
	ArmyLetters._file(repo, s, [_event("deserting", 0), _event("forage_havoc", 1)])
	_wait(1)
	ArmyLetters._file(repo, s, [_event("deserting_big", 0)])
	assert_eq(_titles(), ["Havoc: %s" % _province(), "Desertion: %s" % _label(0), "Mass desertion: %s" % _label(0)])
	var target := s.post.missives[0].subject
	assert_eq([target.kind, target.code], [MapTarget.Kind.PROVINCE, repo.provinces.keys()[0]])


## The same trouble of the same regiment again: its letter grows, and the next one waits for the week.
func test_no_title_stands_twice_in_a_week() -> void:
	ArmyLetters._file(repo, s, [_event("empty", 0), _event("forage_havoc")])
	MissiveLog.mark_read(s, s.post.missives[0].id)
	_wait(int(repo.bal("army_letter_days")) - 1)
	ArmyLetters._file(repo, s, [_event("empty", 0), _event("forage_havoc")])
	assert_eq(_titles(), ["Out of supplies: %s" % _label(0), "Havoc: %s" % _province()])
	assert_eq(s.post.missives[0].facts.size(), 2)
	assert_false(s.post.missives[0].opened, "what was added has not been read")
	ArmyLetters._file(repo, s, [_event("empty", 1)])
	assert_eq(s.post.missives.size(), 3, "another regiment's hunger is a letter of its own")
	_wait(1)
	ArmyLetters._file(repo, s, [_event("empty", 0)])
	assert_eq(s.post.missives.size(), 4, "the week is over")


## What a title keeps is codes, so that a saved letter follows the language and the data.
func test_a_title_keeps_no_finished_name() -> void:
	ArmyLetters._file(repo, s, [_event("deserting", 0), _event("town_low", 0, 1)])
	assert_eq(s.post.missives[0].title["params"]["who"], Msg.make("words.regiment", {"regiment": codes[0]}))
	assert_eq(s.post.missives[1].title["params"]["who"], Msg.make("words.town", {"town": towns[1]}))


func test_a_long_title_counts_the_rest() -> void:
	ArmyLetters._file(repo, s, _events("empty", 5))
	assert_eq(_titles(), ["Out of supplies: %s, %s and 3 more" % [_label(0), _label(1)]])


## Its stores fill at the month's end and are empty again days later.
func test_an_empty_town_is_told_of_once_a_season() -> void:
	ArmyLetters._file(repo, s, [_event("town_dry")])
	_wait(30)
	ArmyLetters._file(repo, s, [_event("town_dry")])
	assert_eq(s.post.missives.size(), 1)
	_wait(int(repo.bal("supply_told_days")) - 30)
	ArmyLetters._file(repo, s, [_event("town_dry")])
	assert_eq(s.post.missives.size(), 2)


func test_a_letter_about_a_town_leads_to_the_town() -> void:
	ArmyLetters._file(repo, s, [_event("low", 0, 1), _event("town_low", 1, 2)])
	var target := s.post.missives[0].subject
	assert_eq(target.kind, MapTarget.Kind.BURG)
	assert_eq(target.code, towns[2])


## The order is worked out when the letter is read: gone once it has been given.
func test_a_hungry_regiment_in_the_field_is_offered_a_town_that_feeds_it() -> void:
	var code := String(codes[0])
	var at := Units.position_of(repo, s, Units.row(repo, code, s))
	ArmyLetters._file(repo, s, [_event("empty")])
	if SupplyLines.home_town(repo, s, code) != "":
		assert_eq(MissiveBoard._orders_of(repo, s, s.post.missives[0]), [], "its town feeds it")
	for d: Vector2 in [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -40)]:
		if MapEconomy.is_dry(repo, at + d):
			ArmyRoute.set_march(repo, s, code, at + d)
			var m := MapCoords.pack_to_metres(repo, at + d)
			for k: String in ["x_m", "dest_x_m"]: Regiment.edit_of(s, code).set(k, m.x)
			for k: String in ["y_m", "dest_y_m"]: Regiment.edit_of(s, code).set(k, m.y)
			break
	assert_eq(SupplyLines.home_town(repo, s, code), "")
	var offered := MissiveBoard._orders_of(repo, s, s.post.missives[0])
	assert_eq(offered.size(), 1)
	assert_true(offered[0].allowed(), Words.text(NameAnswers._of(repo, s), offered[0].error))
	assert_string_starts_with(Words.text(NameAnswers._of(repo, s), offered[0].label), "Supply %s from " % _label(0))
	var params := offered[0].request.params
	ActionSystem.new(repo).execute(offered[0].request, s)
	assert_eq(MissiveBoard._orders_of(repo, s, s.post.missives[0]), [], "the order is on its way")
	s.march.set_line(code, SupplyLines._new_record(params["town"], 1000, 0))
	s.march.line_to_write(code).state = SupplyLines.FLOWING
	offered = MissiveBoard._orders_of(repo, s, s.post.missives[0])
	assert_eq(int(offered[0].request.params["rate"]), 1200, "more from the town that feeds it")


## Puts regiment `i` in the field beside its town, off every line, with `days` of food.
func _in_field(i: int, days := 0) -> void:
	var code: String = codes[i]
	var entry := Regiment.edit_of(s, code)
	entry.camp_town = ""
	@warning_ignore("integer_division")  # a day's food, whole
	entry.supplies = ArmyStores.supply_use(repo, Units.row(repo, code, s), s) * days / Calendar.DAYS_PER_TICK + (1 if days > 0 else 0)
	s.march.drop_line(code)
	assert_eq(SupplyLines.home_town(repo, s, code), "")


## The lines of `m` for today: `now_` a regiment's numbers, `today_` what is wrong and what helps.
func _now(m: Missive, key := "now_") -> Array:
	return MissiveBoard._facts_of(repo, s, m).filter(func(f: Missive.Fact) -> bool: return f.key.begins_with(key)) \
		.map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers._of(repo, s), f))


func _stores(days: int) -> void:
	for town: String in towns:
		SuiteData.store_in(s, town, 100000 if days > 0 else 0, 0, 0)
	TownStores.sync_metrics(repo, s)


func test_each_hungry_regiment_has_a_line_and_one_order_feeds_them() -> void:
	_stores(100)
	for i in 5:
		_in_field(i, 2 if i == 0 else 0)
	ArmyLetters._file(repo, s, _events("empty", 5))
	var said := _now(s.post.missives[0])
	assert_eq(said.size(), 5)
	for i in 5:
		assert_string_starts_with(said[i], "%s: %d men, " % [_label(i), ArmySystem.fit_count(repo, s, codes[i])])
	for wrong: String in _now(s.post.missives[0], "today_"):
		assert_string_contains(wrong, "No town supplies them. ")
		assert_string_contains(wrong, " can feed them for ")
	assert_string_contains(said[0], "with food for 2 days")
	assert_string_contains(said[1], "no food left")
	var offers := MissiveBoard._orders_of(repo, s, s.post.missives[0])
	var sent: Array = []
	for offer in offers:
		assert_eq(offer.request.action_code, SupplyRelief.ORDER)
		assert_true(offer.allowed(), Words.text(NameAnswers._of(repo, s), offer.error))
		sent.append_array(offer.request.params["regiments"])
	sent.sort()
	assert_eq(sent, codes.slice(0, 5), "an order for each")
	for offer in offers:
		assert_true(ActionSystem.new(repo).execute(offer.request, s).ok)
	assert_eq(MissiveBoard._orders_of(repo, s, s.post.missives[0]), [])
	assert_string_contains(_now(s.post.missives[0], "today_")[0], "is still on its way")


func test_a_regiment_no_town_can_feed_is_called_back() -> void:
	_stores(0)
	var refuge: String = towns.back()
	SuiteData.store_in(s, refuge, 1, 0, 0)
	_in_field(0)
	ArmyLetters._file(repo, s, [_event("empty")])
	var offers := MissiveBoard._orders_of(repo, s, s.post.missives[0])
	assert_eq(offers.map(func(o: OrderOffer) -> String: return o.request.action_code), ["ARMY_MARCH"])
	assert_true(offers[0].allowed(), Words.text(NameAnswers._of(repo, s), offers[0].error))
	assert_eq(Words.text(NameAnswers._of(repo, s), offers[0].label), "Call %s back to %s" % [_label(0), repo.burgs[refuge].label])
	assert_string_contains(_now(s.post.missives[0], "today_")[0], "Called back to %s" % repo.burgs[refuge].label)


func test_deserters_are_counted_with_the_cause() -> void:
	_stores(100)
	_in_field(0)
	Regiment.edit_of(s, codes[0]).morale = 5
	Regiment.edit_of(s, codes[0]).desertion.deserters = 38
	Regiment.edit_of(s, codes[0]).house_service.owed_months = 2
	ArmyLetters._file(repo, s, [_event("deserting")])
	assert_string_contains(_now(s.post.missives[0])[0], "Deserted so far: 38.")
	assert_string_starts_with(_now(s.post.missives[0], "today_")[0], "Today: More will go: their morale is down to 5, they have nothing to eat and they have had no full pay for 2 months.")
	assert_eq(MissiveBoard._orders_of(repo, s, s.post.missives[0]).map(func(o: OrderOffer) -> String: return o.request.action_code),
		[SupplyRelief.ORDER, "LAW_SET"])
	Regiment.edit_of(s, codes[0]).morale = 80
	Regiment.edit_of(s, codes[0]).house_service.owed_months = 0
	Regiment.edit_of(s, codes[0]).supplies = 100000
	assert_string_contains(_now(s.post.missives[0], "today_")[0], "No more are leaving.")


## Men who desert because their town's stores are empty are offered the town that can take over.
func test_deserters_whose_town_runs_dry_are_offered_another() -> void:
	_stores(100)
	_in_field(0)
	var dry := TownStores.nearest(repo, Units.position_of(repo, s, Units.row(repo, codes[0], s)), towns)
	SuiteData.store_in(s, dry, 0, 0, 0)
	s.march.set_line(codes[0], SupplyLines._new_record(dry, 1000, 0))
	s.march.line_to_write(codes[0]).state = SupplyLines.FLOWING
	ArmyLetters._file(repo, s, [_event("deserting")])
	assert_string_contains(_now(s.post.missives[0], "today_")[0], " can feed them for ")
	var offers := MissiveBoard._orders_of(repo, s, s.post.missives[0])
	assert_eq(offers.map(func(o: OrderOffer) -> String: return o.request.action_code), [SupplyRelief.ORDER, "LAW_SET"])
	assert_eq(offers[0].request.params["from"], dry)
	assert_true(offers[0].allowed(), Words.text(NameAnswers._of(repo, s), offers[0].error))


## The decree in the letter is the order of the laws page: its price told and paid, its refusals the same.
func test_the_decree_to_hang_costs_and_is_refused_as_any_other() -> void:
	_stores(100)
	_in_field(0)
	Regiment.edit_of(s, codes[0]).morale = 5
	ArmyLetters._file(repo, s, [_event("deserting")])
	var quote := LawDecrees.preview(repo, s, ArmyPlight._LAW, ArmyPlight._HARSHEST)
	var price := quote.gold + quote.fee
	assert_gt(price, 0)
	s.realm.treasury = price - 1
	var poor := _decree()
	assert_false(poor.allowed(), "no gold for it")
	assert_eq(poor.error, LawDecrees.refusal_of(repo, s, ArmyPlight._LAW, ArmyPlight._HARSHEST).error)
	s.realm.treasury = price + 100
	var decree := _decree()
	assert_true(decree.allowed(), Words.text(NameAnswers._of(repo, s), decree.error))
	assert_string_contains(Words.text(NameAnswers._of(repo, s), decree.hint), "%d gold in all" % price)
	assert_true(ActionSystem.new(repo).execute(decree.request, s).ok)
	assert_eq(int(s.realm.treasury), 100, "it pays what it said")
	assert_eq(LawSystem.decreed(repo, s, ArmyPlight._LAW), ArmyPlight._HARSHEST)
	assert_null(_decree(), "it is the law already")
	s.country.law_decree.erase(ArmyPlight._LAW)
	assert_eq(_decree().error["key"], "order.refused.law_cooldown", "changed too lately")


func _decree() -> OrderOffer:
	for offer in MissiveBoard._orders_of(repo, s, s.post.missives[0]):
		if offer.request.action_code == "LAW_SET":
			return offer
	return null


func test_what_is_true_of_all_is_said_once() -> void:
	_stores(100)
	for i in 3:
		_in_field(i)
		Regiment.edit_of(s, codes[i]).morale = 60 + i
	ArmyLetters._file(repo, s, _events("deserting", 3))
	assert_eq(_now(s.post.missives[0], "today_").size(), 1, "their morale differs, but it drives nobody away")
	assert_eq(_now(s.post.missives[0]).size(), 3)


## An old letter offers nothing for a regiment that is gone.
func test_a_regiment_that_is_no_more() -> void:
	_stores(100)
	_in_field(0)
	ArmyLetters._file(repo, s, [_event("empty"), _event("deserting")])
	s.force.regiments.erase(codes[0])
	for m in s.post.missives:
		assert_eq(_now(m), ["%s: This regiment is no more." % _label(0)])
		assert_eq(MissiveBoard._orders_of(repo, s, m), [])


func test_plunder_and_havoc_of_one_day_are_one_letter() -> void:
	ArmyLetters._file(repo, s, [_event("forage_unlawful", 0), _event("forage_havoc", 0), _event("forage_unlawful", 1)])
	assert_eq(_titles(), ["Havoc: %s" % _province(), "Plunder: %s" % _label(1)])
	assert_eq(s.post.missives[0].facts.size(), 2)


## The bus brings the news as it happened: what a regiment has left is looked at after its conduct. Each has titles
## of its own, so the letters do not depend on it.
func test_food_and_conduct_may_come_in_either_order() -> void:
	var both := func(types: Array) -> Array[RegimentNews]:
		var out: Array[RegimentNews] = []
		for i in 2:
			for type: String in types:
				out.append(_event(type, i, i))
		return out
	var roads: Array[RegimentNews] = both.call(["set_out", "order_void", "town_dry", "order_lost", "cancelled", "opened", "cut",
		"front", "front_cleared", "restored"])
	var left: Array[RegimentNews] = both.call(["low", "empty", "town_low"])
	var conduct: Array[RegimentNews] = both.call(["forage_incident", "forage_havoc", "forage_unlawful", "stripped_bare",
		"deserting", "deserting_big"])
	var written: Array = []
	for news: Array[RegimentNews] in [roads + left + conduct, roads + conduct + left]:
		before_each()
		for day in 2:
			ArmyLetters._file(repo, s, news)
			_wait(1)
		written.append(StateRecord.save_list(s.post.missives))
	assert_gt(written[0].size(), 5)
	assert_eq(written[1], written[0])

func test_the_order_for_the_unfed_refuses_one_that_is_fed() -> void:
	_in_field(0)
	s.march.set_line(codes[0], SupplyLines._new_record(towns[0], 1000, 0))
	var request := ActionRequest.make(SupplyRelief.ORDER, {"from": "", "town": towns[0], "regiments": [codes[0]]})
	assert_eq(ActionSystem.new(repo).validate(request, s)["key"], "order.refused.is_fed")
