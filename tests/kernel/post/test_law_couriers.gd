extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## A law's couriers: one to each held province for an economy or political
## law; one to each camp and one to each land unit outside a camp for a
## military law; none to a fleet. A place courier rides for a fixed point and
## is never lost on his first day; delivery writes his place alone, a newer
## decree beats an older courier, a province lost meanwhile drops him.

var repo: DataRepository
var s: GameState
var realm: String


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	realm = repo.resolve_realm("player_realm")
	s.realm.treasury = 5000.0


## Ride every courier home; the events of every day.
func _ride_all() -> Array[CourierRide]:
	var events: Array[CourierRide] = []
	for i in int(repo.bal("courier_max_days")) + 2:
		if s.post.couriers.is_empty():
			break
		events.append_array(CourierArrivals.ride_day(repo, s))
	return events


func _land_units() -> Array:
	var out: Array = []
	for r: Unit in Units.regiments_of(repo, realm, s):
		if not r.is_naval:
			out.append(r.regiment_code)
	return out


func _another_kingdom() -> String:
	var codes: Array = repo.kingdoms.keys()
	codes.sort()
	for k: String in codes:
		if k != realm:
			return k
	return ""


## A land unit sent marching to a land point beside it (it leaves its camp).
func _march_one() -> String:
	for code: String in _land_units():
		var reg := Units.row(repo, code, s)
		if ArmyRoute.base_pace_km(repo, reg) <= 0:
			continue
		var home: Vector2 = Units.position_of(repo, s, reg)
		for i in range(20, 200, 5):
			var probe := home + Vector2(float(i), 0.0)
			if MapEconomy.cell_at(repo, probe) >= 0:
				ArmyRoute.set_march(repo, s, code, probe)
				if ArmyRoute.order_of(repo, s, code) == ArmySystem.ORDER_MARCH:
					return code
	return ""


func test_a_province_law_sends_one_courier_to_each_held_province() -> void:
	var held := s.land.provinces_of(realm)
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	assert_eq(sent.size(), held.size(), "one courier a province")
	var keys: Array = []
	for c: Courier in sent:
		assert_true(c.target.begins_with("province:"), "his target is the place")
		assert_eq(c.target, c.first().scope_key)
		assert_eq(c.kind, CourierKind.ORDINARY)
		assert_eq(c.first().action_code, "LAW_SET")
		keys.append(c.target.trim_prefix("province:"))
	keys.sort()
	var want: Array = held.duplicate()
	want.sort()
	assert_eq(keys, want)
	var events := CourierArrivals.ride_day(repo, s)
	for e: CourierRide in events:
		assert_ne(e.what, "lost", "a place courier is not lost on his first day")
	var delivered := events.filter(func(e: CourierRide) -> bool: return e.what == "delivered").size()
	assert_eq(s.post.couriers.size(), sent.size() - delivered, "every courier not home yet still rides")


func test_a_province_courier_ends_at_its_capital() -> void:
	for r: Dictionary in LawDecrees._recipients(repo, s, "tax_rate"):
		var code := String(r["scope_key"]).trim_prefix("province:")
		var row := repo.provinces[code]
		var cap := row.capital_burg
		var want := repo.burgs[cap].at if repo.burgs.has(cap) \
			else row.at
		assert_eq(r["to_px"], want, code)
		assert_eq(String(r["kind"]), "province")


func test_a_camp_law_sends_one_per_camp_and_one_per_field_unit() -> void:
	var marcher := _march_one()
	assert_ne(marcher, "", "a unit takes the road")
	var towns := {}
	var field: Array = []
	for code: String in _land_units():
		var town := ArmySeats.camped_by(repo, s, code)
		if town != "":
			towns[town] = true
		else:
			field.append(code)
	assert_true(marcher in field, "a marching unit is in the field")
	assert_false(towns.is_empty(), "the realm has camps")
	var recips := LawDecrees._recipients(repo, s, "plunder")
	assert_eq(recips.size(), towns.size() + field.size())
	var keys: Array = recips.map(func(r: Dictionary) -> String: return r["scope_key"])
	var sorted_keys := keys.duplicate()
	sorted_keys.sort()
	assert_eq(keys, sorted_keys, "recipients come sorted by scope key")
	var sent := LawDecrees._decree(repo, s, "plunder", "allow")
	assert_eq(sent.size(), recips.size())
	var to_marcher := sent.filter(func(c: Courier) -> bool: return c.target == marcher)
	assert_eq(to_marcher.size(), 1, "the marching unit gets its own courier")
	assert_eq(to_marcher[0].first().scope_key, "unit:" + marcher)
	for c: Courier in sent:
		var t := c.target
		if t.begins_with("town:"):
			assert_true(towns.has(t.trim_prefix("town:")), t)
		else:
			assert_true(t in field, t)


func test_fleets_get_no_courier() -> void:
	var fleets: Array = []
	for r: Unit in Units.regiments_of(repo, realm, s):
		if r.is_naval:
			fleets.append(r.regiment_code)
	assert_gt(fleets.size(), 0, "the realm has a fleet in its roster, or this test proves nothing")
	for c: Courier in LawDecrees._decree(repo, s, "plunder", "allow"):
		assert_false(c.target in fleets, "no courier rides for a fleet")
		assert_false(c.first().scope_key.trim_prefix("unit:") in fleets)


func test_delivery_writes_the_place_and_not_the_others() -> void:
	var was := LawSystem.decreed(repo, s, "tax_rate")
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	var one: Courier = sent[0]
	var place := one.target.trim_prefix("province:")
	s.post.couriers = [one]
	var events := _ride_all()
	assert_eq(events[events.size() - 1].what, "delivered")
	assert_eq(LawSystem.value(repo, s, "tax_rate", place), "7", "his place follows the decree")
	for code: String in s.land.provinces_of(realm):
		if code != place:
			assert_eq(LawSystem.value(repo, s, "tax_rate", code), was, code + " still follows the old rate")
	var d := LawDecrees.delivery(repo, s, "tax_rate")
	assert_eq(d.reached, 1)
	assert_eq(d.total, sent.size())
	assert_eq(d.riding.size(), 0)
	assert_eq(d.missing.size(), sent.size() - 1)
	assert_false(("province:" + place) in d.missing)


func test_the_delivery_counts_riders_and_days() -> void:
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	var d := LawDecrees.delivery(repo, s, "tax_rate")
	assert_eq(d.total, sent.size())
	assert_eq(d.riding.size(), sent.size())
	assert_eq(d.reached, 0)
	assert_eq(d.missing.size(), 0)
	var longest := 0
	for c: Courier in sent:
		longest = maxi(longest, CourierSystem.days_left(repo, s, c))
	assert_eq(d.last_days, longest)
	_ride_all()
	d = LawDecrees.delivery(repo, s, "tax_rate")
	assert_eq(d.reached, sent.size(), "all home")
	assert_eq(d.riding.size(), 0)


func test_a_newer_decree_beats_an_older_courier() -> void:
	var older := LawDecrees._decree(repo, s, "tax_rate", "6")
	var newer := LawDecrees._decree(repo, s, "tax_rate", "7")
	assert_eq(newer[0].first().decree_id, older[0].first().decree_id + 1)
	# the newer couriers happen to arrive first; the older ones come after
	s.post.couriers = newer.duplicate()
	_ride_all()
	s.post.couriers = older.duplicate()
	var events := _ride_all()
	assert_eq(events.filter(func(e: CourierRide) -> bool: return e.what == "stale").size(),
		older.size(), "every older courier is set aside")
	for code: String in s.land.provinces_of(realm):
		assert_eq(LawSystem.value(repo, s, "tax_rate", code), "7", code)


func test_a_courier_to_a_lost_province_is_dropped() -> void:
	var was := LawSystem.decreed(repo, s, "tax_rate")
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	var one: Courier = sent[0]
	var place := one.target.trim_prefix("province:")
	assert_true(MapOwnership.set_owner(repo, s, place, _another_kingdom(), "test: the province falls"))
	s.post.couriers = [one]
	var events := _ride_all()
	assert_eq(events[events.size() - 1].what, "lost")
	assert_eq(s.country.law_in_force["province:" + place].laws["tax_rate"].value, was, "nothing written")
	assert_eq(s.country.law_in_force["province:" + place].laws["tax_rate"].decree_id, 0)


func test_a_law_courier_never_moves_a_columns_arrival() -> void:
	var marcher := _march_one()
	assert_ne(marcher, "")
	var days := MarchForecast.days_to_arrival(repo, s, marcher)
	LawDecrees._decree(repo, s, "plunder", "allow")
	assert_true(s.post.couriers.any(func(c: Courier) -> bool: return c.target == marcher))
	assert_true(CourierSystem.pending_for(s, marcher) == null, "a law courier is no march or halt")
	assert_eq(MarchForecast.days_to_arrival(repo, s, marcher), days)
	var order_id := int(s.force.regiments[marcher].order_id)
	_ride_all()
	assert_eq(int(s.force.regiments[marcher].order_id), order_id, "a decree is no order to the column")
	assert_eq(s.country.law_in_force["unit:" + marcher].laws["plunder"].value, "allow", "its own entry is written")


func test_no_recipients_is_refused() -> void:
	var other := _another_kingdom()
	for code: String in s.land.provinces_of(realm):
		MapOwnership.set_owner(repo, s, code, other, "test: the realm is lost")
	for code: String in s.force.army_roster:
		if s.force.army_roster[code].kingdom_code == realm:
			s.force.unit_to_write(code).kingdom_code = other
	var actions := ActionSystem.new(repo)
	assert_eq(actions.validate(ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": "7"}), s),
		Msg.make("order.refused.law_no_recipient"))
	assert_eq(actions.validate(ActionRequest.make("LAW_SET", {"law": "plunder", "value": "allow"}), s),
		Msg.make("order.refused.law_no_recipient"))
	assert_eq(LawDecrees.preview(repo, s, "plunder", "allow").error, Msg.make("order.refused.law_no_recipient"))


func test_the_headline_words_a_law_courier() -> void:
	var c: Courier = LawDecrees._decree(repo, s, "tax_rate", "7")[0]
	for type: String in ["set_out", "delivered", "stale", "fuse", "lost"]:
		var line := Words.text(NameAnswers.of(repo, s), CourierNews._headline(repo, CourierSystem.event_of(type, c)))
		assert_ne(line, "", type)
		assert_string_contains(line, "Tax rate", type)
		assert_false(line.contains("province:"), type + " names the place, not its key")
	var leaving := CourierSystem.event_of("set_out", c)
	leaving.from_capital = true
	assert_string_contains(Words.text(NameAnswers.of(repo, s), CourierNews._headline(repo, leaving)), "Tax rate")


func test_the_card_says_decree_not_stand_and_no_receipt_is_filed() -> void:
	var c: Courier = LawDecrees._decree(repo, s, "tax_rate", "7")[0]
	var card := CourierCard.card(repo, s, c.id)
	var title := Words.text(NameAnswers.of(repo, s), card.title)
	assert_true(title.begins_with("Decree to "), title)
	assert_false(title.contains("province:"))
	var carrying := Words.text(NameAnswers.of(repo, s), card.fact("carrying").text)
	assert_string_contains(carrying, "Decree: Tax rate")
	assert_string_contains(carrying, "7")
	# a decree's courier files no receipt: the reach letter speaks for the
	# decree (LawDecrees.close_rides), delivered or set aside
	s.post.missives = []
	assert_eq(CourierArrivals.deliver(repo, s, c).what, "delivered")
	assert_eq(CourierArrivals.deliver(repo, s, c).what, "stale")
	assert_true(s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "receipt").is_empty(),
		"no receipt for a decree's courier")
	var u_sent := LawDecrees._decree(repo, s, "plunder", "allow")
	var unit: Array = u_sent.filter(func(x: Courier) -> bool: return not x.target.begins_with("town:"))
	if not unit.is_empty():
		assert_true(Words.text(NameAnswers.of(repo, s), CourierCard.card(repo, s, unit[0].id).title).begins_with("Decree to "))


func test_law_couriers_round_trip_the_save() -> void:
	LawDecrees._decree(repo, s, "tax_rate", "7")
	LawDecrees._decree(repo, s, "plunder", "allow")
	var before := SaveLoad.state_hash(s)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var back := SuiteData.load_save(repo, d)
	assert_eq(SaveLoad.state_hash(back), before)
	assert_eq(back.post.couriers.size(), s.post.couriers.size())
	var o: CourierOrder.Decree = back.post.couriers[0].first()
	assert_eq(typeof(o.decree_id), TYPE_INT)
	assert_eq(typeof(o["value"]), TYPE_STRING)
	assert_eq(String(o["value"]), "7")
	# and they ride the same in the loaded state
	var a := CourierArrivals.ride_day(repo, s)
	var b := CourierArrivals.ride_day(repo, back)
	assert_eq(a.size(), b.size())
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(s))


func test_a_law_courier_is_no_regiment_edge_in_the_ledger() -> void:
	LawDecrees._decree(repo, s, "tax_rate", "7")
	for c in s.post.couriers:
		var links := LedgerLinks.couriers(repo, s, "courier:%d" % c.id, false)
		assert_eq(links.size(), 0, "a courier to a province carries no orders to a regiment")


## The laws screen's count by kind of place ("8 / 10 camps and 3 / 5 units in
## the field"): a camp law's towns and field units counted apart, a province
## law's provinces.
func test_the_delivery_counts_each_kind_of_place_apart() -> void:
	var marcher := _march_one()
	assert_ne(marcher, "")
	var towns := 0
	var field := 0
	for r: Dictionary in LawDecrees._recipients(repo, s, "plunder"):
		if String(r["kind"]) == "town":
			towns += 1
		else:
			field += 1
	assert_gt(towns, 0)
	assert_gt(field, 0)
	LawDecrees._decree(repo, s, "plunder", "allow")
	var kinds: Dictionary = LawDecrees.delivery(repo, s, "plunder").kinds
	assert_eq(kinds["town"], [0, towns])
	assert_eq(kinds["unit"], [0, field])
	assert_false(kinds.has("province"))
	_ride_all()
	kinds = LawDecrees.delivery(repo, s, "plunder").kinds
	assert_eq(kinds["town"], [towns, towns], "every camp told")
	assert_eq(kinds["unit"], [field, field], "every unit in the field told")
	var n := s.land.provinces_of(realm).size()
	assert_eq(LawDecrees.delivery(repo, s, "tax_rate").kinds, {"province": [n, n]},
		"undecreed: every province follows the seeded value")


## The places not yet told: each riding courier's place with
## the days he has left, each missing place marked lost (a re-send sends it again),
## sorted by scope key; empty once every courier is home.
func test_the_untold_list_names_each_place_with_its_days_or_lost() -> void:
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	var gone_key: String = sent[0].first().scope_key
	s.post.couriers.remove_at(0)
	var days := {}
	for c in s.post.couriers:
		days[c.first().scope_key] = CourierSystem.days_left(repo, s, c)
	var rows := LawDecrees.untold(repo, s, "tax_rate")
	assert_eq(rows.size(), sent.size(), "every place is untold: one lost, the rest ridden for")
	var keys: Array = rows.map(func(r: LawDecrees.Untold) -> String: return r.scope_key)
	var sorted_keys := keys.duplicate()
	sorted_keys.sort()
	assert_eq(keys, sorted_keys)
	for r in rows:
		var key := r.scope_key
		assert_eq(r.label, LawDecrees.place_label(repo, s, key))
		if key == gone_key:
			assert_true(r.lost, key + " lost")
			assert_eq(r.days, -1)
		else:
			assert_false(r.lost, key)
			assert_eq(r.days, int(days[key]), key + "'s courier's days left")
	_ride_all()
	rows = LawDecrees.untold(repo, s, "tax_rate")
	assert_eq(rows.size(), 1, "only the lost place is left")
	assert_eq(rows[0].scope_key, gone_key)


## A place gained since the decree is missing but was never sent to: not
## "lost" (its courier lost) but "not sent" — the decree keeps the places its
## couriers set out for (`sent`), a re-send adds to them, the save keeps them.
func test_a_place_gained_since_is_not_sent_not_lost() -> void:
	var sent := LawDecrees._decree(repo, s, "tax_rate", "7")
	var gone_key: String = sent[0].first().scope_key
	s.post.couriers.remove_at(0)
	var other := _another_kingdom()
	var gained := ""
	var codes: Array = repo.provinces.keys()
	codes.sort()
	for code: String in codes:
		if s.land.realm_of(code) == other:
			gained = code
			break
	assert_ne(gained, "")
	assert_true(MapOwnership.set_owner(repo, s, gained, realm, "test: the province comes over"))
	var d := LawDecrees.delivery(repo, s, "tax_rate")
	assert_eq(d.lost, 1, "the courier lost on the road")
	assert_eq(d.not_sent, 1, "the province gained since")
	for u in LawDecrees.untold(repo, s, "tax_rate"):
		var key := u.scope_key
		if key == "province:" + gained:
			assert_true(u.lost and not u.sent, key + ": none set out for it")
		elif key == gone_key:
			assert_true(u.lost and u.sent, key + ": its courier lost")
		else:
			assert_true(u.sent and not u.lost, key)
	# the re-send rides for both, and both are then sent for
	LawDecrees._decree(repo, s, "tax_rate", "7")
	assert_true("province:" + gained in s.country.law_decree["tax_rate"].sent)
	var back := SuiteData.reloaded(s)
	assert_eq(back.country.law_decree["tax_rate"].sent, s.country.law_decree["tax_rate"].sent, "the save keeps them")
