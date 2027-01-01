class_name CourierSystem
extends RefCounted
## Couriers: an order to a regiment rides from the king's physical position and takes effect
## only when the courier reaches the column. One courier per TARGET BATCH: an order for a
## regiment whose courier has not yet set out rides with him (`orders`, run in sequence on
## delivery, one fee, one receipt); gone on delivery. The route is the road network's
## fastest (RoadGraph); the pace each day is the stretch's kind, the height tier it starts
## on and the province's weather (Weather). Whole metres and whole per-mille throughout;
## couriers ride in id order.
##
## A courier rides EVENLY to the end of the day he arrives: each day he rides
## only his share of what is left — the clear-road metres still ahead over the
## whole days they take (day_pace) — so a trip of N days is covered at one
## pace over all N and ends exactly as the Nth day ends; the order takes
## effect then. The day's march is set up BEFORE the couriers ride (TickEngine),
## so the column acts on it from the next day. Every day count shown is a count of day-ends, the day
## the clock is started on being the first.


## Whether a regiment's orders ride by courier: every land regiment; a fleet
## takes its orders directly.
static func carries_orders(reg: Unit) -> bool:
	return not reg.is_naval


## Clear-road metres a courier of this kind rides in a day.
static func __day_budget(repo: DataRepository, kind: String) -> int:
	return int(repo.bal("courier_base_km_per_day")) * CourierKind._find(repo, kind).speed_permille


## A stretch's pace as a product of per-milles out of 10^9: its kind x the
## height tier where it starts (none at sea) x the weather there.
static func _stretch_factor(repo: DataRepository, kind: String, at_m: Vector2i, weather: String) -> int:
	var tier := 1000 if kind == "sea" else RoadGraph.tier_permille(repo, Vector2(at_m))
	return RoadGraph.factor_permille(repo, kind) * tier * Weather.speed_permille(repo, weather)


## Clear-road metres from a point along a path, each stretch at its start's
## weather on `abs_day`. The sum of what each stretch asks at its stretch_factor. A decree asks this of a road to every place
## in the realm, some hundred stretches, so a province's weather is asked for once, and where a point of the road
## network lies is kept.
static func _need_along(repo: DataRepository, state: GameState, from_m: Vector2i, path: Array,
		abs_day: int) -> int:
	var need := 0
	var here := from_m
	var paces: Dictionary[int, int] = {}      # cell -> per mille of its weather
	var weathers: Dictionary[String, int] = {}   # province -> the same
	for i in path.size():
		var to := Vector2i(int(path[i][0]), int(path[i][1]))
		var kind := String(path[i][2])
		# a stretch of the network begins at one of its points, but for the first, which begins where he rides
		var cell := RoadGraph.cell_of_point(repo, here) if i > 0 and not kind in RoadGraph.ACROSS \
			else MapEconomy.cell_at(repo, MapCoords.metres_to_pack(repo, here))
		if not paces.has(cell):
			var province := state.land.province_of(cell) if cell >= 0 else ""
			if not weathers.has(province):
				weathers[province] = Weather.speed_permille(repo, Weather.of(repo, state, province, abs_day))
			paces[cell] = weathers[province]
		var tier := 1000 if kind == "sea" else RoadGraph.tier_of_cell(repo, cell)
		need += RoadGraph.stretch_need(int(round(Vector2(here).distance_to(Vector2(to)))),
			RoadGraph.factor_permille(repo, kind) * tier * paces[cell])
		here = to
	return need


## Whole days to ride `need` clear-road metres, rounded up, at least one.
static func _days_for(repo: DataRepository, kind: String, need: int) -> int:
	var b := maxi(1, __day_budget(repo, kind))
	@warning_ignore("integer_division")  # whole days, rounded up
	return maxi(1, (need + b - 1) / b)


## Whether an order to `code` takes no courier: it is a unit of the crown's in a battle, and every order
## of a battle is the player's, at once.
static func needs_none(state: GameState, code: String) -> bool:
	return state.force.regiments.has(code) and Battle.of(state, code) != null


## Send a courier of `kind` with `order` for regiment `code` — or hand it to
## the courier already waiting to ride there (`joinable`). Charges nothing:
## the fee is ActionSystem's ledger line, paid only for a new courier.
static func dispatch(repo: DataRepository, state: GameState, kind: String, code: String,
		order: CourierOrder) -> Courier:
	return dispatch_to(repo, state, kind, code, order,
		Units.position_of(repo, state, Units.row(repo, code, state)))


## A courier for regiment `code` whose road ends at `to_px` — the regiment
## itself (dispatch), or its supply TOWN (`order.to_town`): such a courier is
## never re-aimed at the column. Null for a foe's code (ForceData.foes): callers must validate first.
static func dispatch_to(repo: DataRepository, state: GameState, kind: String, code: String,
		order: CourierOrder, to_px: Vector2) -> Courier:
	if Units.is_foe(state, code):
		return null   # a foe is nobody's to command: Units.record_or_start reads it, the crown's couriers never ride to it
	var waiting := joinable(state, kind, code, order)
	if waiting != null:
		waiting = state.post.courier_to_write(waiting.id)
		waiting.orders.append(order)
		return waiting
	return __set_out(repo, state, kind, code, order, RealmRear.of(repo, state), to_px)


## A spy bound for a point: a courier whose target is
## the point itself; his road is set once and never re-aimed.
static func dispatch_spy(repo: DataRepository, state: GameState, to_px: Vector2) -> Courier:
	return __set_out(repo, state, CourierKind.SPY, "", CourierOrder.new("SPY_SEND"), RealmRear.of(repo, state), to_px)


## The spy on his road to the place `to_px` stands in (the same cell, or the very point off any cell),
## the first there when several ride; null for none.
static func spy_bound_for(repo: DataRepository, state: GameState, to_px: Vector2) -> Courier:
	var cell := MapEconomy.cell_at(repo, to_px)
	var first: Courier = null
	for c in state.post.couriers:
		if c.kind != CourierKind.SPY or (first != null and first.id <= c.id):
			continue
		var aim := MapCoords.metres_to_pack(repo, c.aim())
		if aim.is_equal_approx(to_px) or (cell >= 0 and MapEconomy.cell_at(repo, aim) == cell):
			first = c
	return first


## A letter of no battle rides from `from_m` to the king in his capital, or in the realm's rear once that
## is lost (RealmRear): its road is made anew the day the rear moves (aim_anew).
static func dispatch_letter(repo: DataRepository, state: GameState, letter: Missive, from_m: Vector2i) -> Courier:
	var order := CourierOrder.Report.new(letter, MapManors.field_label(repo, state,
		letter.subject.code if letter.subject.kind == MapTarget.Kind.BURG else "", from_m))
	return __set_out(repo, state, CourierKind.KING_REPORT, "", order,
		MapCoords.metres_to_pack(repo, from_m), RealmRear.of(repo, state))


## A new courier with `order`, who leaves `from` today for `to`, pack px.
static func __set_out(repo: DataRepository, state: GameState, kind: String, target: String, order: CourierOrder,
		from: Vector2, to: Vector2) -> Courier:
	var c := Courier.new(state.post.number_an_order(), kind, target, MapCoords.pack_to_metres(repo, from),
		MapCoords.pack_to_metres(repo, to), state.absolute_day())
	c.path = RoadGraph.ride_between(repo, from, to)
	c.orders = [order]
	state.post.send_out(c)
	return c


## The courier an order for `code` rides with instead of a courier of its own
## (null for none): the NEWEST courier for that regiment, of
## the same kind, not yet set out (issued today, no day ridden), who carries
## nothing that rides alone; never for an order that rides alone itself
## (CourierOrder.rides_alone; `order` null: an order like any other). The newest only, so the orders a
## column receives keep the order they were given in.
static func joinable(state: GameState, kind: String, code: String, order: CourierOrder = null) -> Courier:
	if kind == CourierKind.SPY or (order != null and order._rides_alone()):
		return null
	var newest: Courier = null
	for c in state.post.couriers:
		if c.target == code and (newest == null or c.id > newest.id):
			newest = c
	if newest == null or newest.kind != kind or not newest.waits(state.absolute_day()) \
			or newest.id < __newest_order(state, code) \
			or newest.orders.any(func(o: CourierOrder) -> bool: return o._rides_alone()):
		return null
	return newest


## The fee an order for `code` would pay its courier now: none when it would
## ride with one already waiting to set out (`joinable`).
static func fee_for(repo: DataRepository, state: GameState, code: String, local_ok := true) -> int:
	if local_ok and needs_none(state, code):
		return 0
	if joinable(state, CourierKind.ORDINARY, code) != null:
		return 0
	return CourierKind.fee_of(repo, CourierKind.ORDINARY)


## The number of the newest order `code` has had, of any sort; 0 for none.
static func __newest_order(state: GameState, code: String) -> int:
	var newest := 0
	var entry: Regiment = state.force.regiments.get(code)
	if entry != null:
		newest = maxi(entry.order_id, maxi(entry.stance_order_id, entry.carry_order_id))
	var supply := SupplyLines.line(state, code)
	if supply != null:
		newest = maxi(newest, maxi(supply.order_id, supply.pending.order_id if supply.pending != null else 0))
	return newest


## Days a courier still has to ride — the day now running the first, his last
## ending as he delivers — the weather of his next day held.
static func days_left(repo: DataRepository, state: GameState, c: Courier) -> int:
	return _days_for(repo, c.kind, _need_along(repo, state, c.at(), c.path, state.absolute_day()))


## Days a spy sent now would ride to reach `to_px`, the route and today's
## weather held (SPY_SEND's refusal past the fuse).
static func spy_eta_days(repo: DataRepository, state: GameState, to_px: Vector2) -> int:
	var from := RealmRear.of(repo, state)
	var path := RoadGraph.ride_between(repo, from, to_px)
	return _days_for(repo, CourierKind.SPY, _need_along(repo, state, MapCoords.pack_to_metres(repo, from),
		path, state.absolute_day()))


## The aim ruler's estimate: days for a courier sent now to reach the
## regiment — counted in day-ends, the day now running (or about to run) the
## first — the route and his first day's weather held. 0 for no regiment.
static func eta_days(repo: DataRepository, state: GameState, kind: String, code: String) -> int:
	var reg := Units.row(repo, code, state)
	if reg == null:
		return 0
	var from := RealmRear.of(repo, state)
	var path := RoadGraph.ride_between(repo, from, Units.position_of(repo, state, reg))
	return _days_for(repo, kind, _need_along(repo, state, MapCoords.pack_to_metres(repo, from),
		path, state.absolute_day()))


## Days for a courier sent now to reach `to_px` (a supply town: the supply
## orders ride to the town, not the column) — eta_days to a place.
static func eta_days_to(repo: DataRepository, state: GameState, kind: String, to_px: Vector2) -> int:
	var from := RealmRear.of(repo, state)
	var path := RoadGraph.ride_between(repo, from, to_px)
	return _days_for(repo, kind, _need_along(repo, state, MapCoords.pack_to_metres(repo, from),
		path, state.absolute_day()))


## The couriers on the road, by number: a list of its own, the records to be read.
static func riders(state: GameState) -> Array[Courier]:
	return state.post.couriers.duplicate()


## The number the newest courier got, or the newest order the king gave himself.
static func last_number(state: GameState) -> int:
	return state.post.next_courier_id


## A new number, for a courier or for an order that needs none.
static func number_an_order(state: GameState) -> int:
	return state.post.number_an_order()


## `rider` sets out, with the number he was made with.
static func send_out(state: GameState, rider: Courier) -> void:
	state.post.send_out(rider)


## The courier numbered `id`, to be written; null for none.
static func to_write(state: GameState, id: int) -> Courier:
	return state.post.courier_to_write(id)


## Every courier is to be written: each rides a day.
static func take_to_write(state: GameState) -> void:
	state.post.take_couriers_to_write()


## Those of `still` are on the road and nobody else, in that order.
static func keep_riding(state: GameState, still: Array[Courier]) -> void:
	state.post.keep_couriers(still)


## The couriers on the road sorted by number, the order in which a day is ridden.
static func in_order(state: GameState) -> Array[Courier]:
	var list := state.post.couriers.duplicate()
	list.sort_custom(func(a: Courier, b: Courier) -> bool: return a.id < b.id)
	return list


## Whether the unit he rides for is gone, or nobody is left in it to take an order.
static func lost_his_unit(repo: DataRepository, state: GameState, c: Courier) -> bool:
	return c.chases() and (Units.row(repo, c.target, state) == null or Units.is_foe(state, c.target)
		or Units.record_or_start(repo, state, c.target) == null
		or (state.force.military_rosters.has(c.target) and not MilitaryRoster.has_living(state, c.target)))


## Turns his road after whomever he rides to: the king, whose capital may be lost, or a column that has moved.
static func aim_anew(repo: DataRepository, state: GameState, c: Courier) -> void:
	if c.is_king_report():
		var king := RealmRear.at_m(repo, state)
		if king != c.aim():
			c.aim_at(king)
			c.path = RoadGraph.ride_between(repo, MapCoords.metres_to_pack(repo, c.at()), MapCoords.metres_to_pack(repo, king))
	elif not c._fixed_point():
		reaim(repo, state, c)


## The news bar's "he leaves" lines for the couriers whose FIRST day is the
## one now running (days 0), in id order, past `after` (the last id already
## said) — said when the clock runs that day, so the leaving and a one-day
## delivery are never the same moment. Nothing is written.
static func setting_out(repo: DataRepository, state: GameState, after: int) -> Array[CourierRide]:
	var out: Array[CourierRide] = []
	for c in in_order(state):
		if c.id <= after or c.days > 0:
			continue
		var ride := spy_placed(repo, state, c, event_of(CourierRide.SET_OUT, c))
		ride.from_capital = __at_capital(repo, c)
		out.append(ride)
	return out


## The points (whole metres) a courier passed on a day: the waypoints his road
## dropped from its front, then where he stands.
static func passed_points(old_path: Array, new_size: int, now: Vector2i) -> Array:
	var out: Array = []
	for i in range(maxi(old_path.size() - new_size, 0)):
		out.append(Vector2i(int(old_path[i][0]), int(old_path[i][1])))
	out.append(now)
	return out


## The clear-road metres a courier rides on `today`: what
## is still ahead of him, under `today`'s weather, over the whole days it takes
## (days_for), rounded up — never more than his day_budget — so he keeps one
## pace to the end of his last day and reaches the column as it ends, never
## part-way through it. A day of worse weather adds a day and slows him; each
## day re-reckons, so the count only ever falls by one a day while the
## weather and the column hold.
static func day_pace(repo: DataRepository, state: GameState, c: Courier, today: int) -> int:
	var need := _need_along(repo, state, c.at(), c.path, today)
	var days := _days_for(repo, c.kind, need)
	@warning_ignore("integer_division")  # whole metres, rounded up
	return mini(__day_budget(repo, c.kind), (need + days - 1) / days)


## One day's ride along `c`'s road, which it writes: his spot, his road, day_m.
## He rides day_pace, not his whole day_budget. Returns the pace left unridden
## (0 but for rounding: on his last day the pace is exactly what was left).
static func advance(repo: DataRepository, state: GameState, c: Courier, today: int, events: Array[CourierRide]) -> int:
	var budget := day_pace(repo, state, c, today)
	var here := c.at()
	var start := here
	var path := c.path
	# a stretch needing nothing (no length) is passed even on a spent pace
	while not path.is_empty():
		var to := Vector2i(int(path[0][0]), int(path[0][1]))
		var wx := Weather.at(repo, state, MapCoords.metres_to_pack(repo, here), today)
		var f := _stretch_factor(repo, String(path[0][2]), here, wx)
		var length := int(round(Vector2(here).distance_to(Vector2(to))))
		var need := RoadGraph.stretch_need(length, f)
		if budget <= 0 and need > 0:
			break  # the day's pace is ridden
		__note_slow(repo, state, c, wx, today, events)
		if need <= budget:
			budget -= need
			here = to
			path.pop_front()
			continue
		@warning_ignore("integer_division")  # whole metres into the stretch
		var adv := budget * f / 1_000_000_000
		if length > 0:
			var way := (Vector2(to) - Vector2(here)) / float(length)
			here = Vector2i(roundi(float(here.x) + way.x * float(adv)), roundi(float(here.y) + way.y * float(adv)))
		budget = 0
		break
	c.day_m = int(round(Vector2(start).distance_to(Vector2(here))))
	c.stand(here)
	return budget


## The column has moved more than courier_reaim_m since his road was set:
## his off-road tail now runs to where it stands, round ground a horse cannot
## climb (a column is far slower than a courier, so the network route itself
## is not re-planned).
static func reaim(repo: DataRepository, state: GameState, c: Courier) -> void:
	var at := MapCoords.pack_to_metres(repo, Units.position_of(repo, state, Units.row(repo, c.target, state)))
	if Vector2(at).distance_to(Vector2(c.aim())) <= repo.bal("courier_reaim_m"):
		return
	c.aim_at(at)
	# the off-road tail (stretches across country or water) is planned again
	# from where it begins to the column's new place; the network before it stays
	var path := c.path
	var keep := path.size()
	while keep > 0 and RoadGraph.ACROSS.has(String(path[keep - 1][2])):
		keep -= 1
	var from := c.at() if keep == 0 else Vector2i(int(path[keep - 1][0]), int(path[keep - 1][1]))
	path.resize(keep)
	path.append_array(RoadGraph.across(repo, MarchPath.of_pack(repo, true), from, at))


static func __note_slow(repo: DataRepository, state: GameState, c: Courier, weather: String,
		today: int, events: Array[CourierRide]) -> void:
	if Weather.speed_permille(repo, weather) >= int(repo.bal("courier_slow_news_permille")):
		return
	var spell := Weather.spell_of(repo, today)
	if c.slow_spell == spell:
		return
	c.slow_spell = spell
	events.append(spy_placed(repo, state, c, event_of(CourierRide.SLOW, c, weather)))


## A spy rides for no regiment: his event names the place he was sent to,
## so the news bar can say where.
static func spy_placed(repo: DataRepository, state: GameState, c: Courier, ride: CourierRide) -> CourierRide:
	if ride is CourierRide.Spy:
		(ride as CourierRide.Spy).place = MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, c.aim()))
	return ride


## Whether he stands on the capital's own spot — where dispatch puts him when
## the realm holds its capital (origin), and nowhere else it would.
static func __at_capital(repo: DataRepository, c: Courier) -> bool:
	var capital := repo.capital_of(repo.resolve_realm("player_realm"))
	return capital != null and MapCoords.pack_to_metres(repo, capital.at) == c.at()


## The turn `what` (CourierRide) of the errand of `c`.
static func event_of(what: String, c: Courier, weather: String = "") -> CourierRide:
	var ride := __ride_for(c)
	ride.what = what
	ride.courier = c.id
	ride.regiment = c.target
	ride.weather = weather
	return ride


## A new one of the class of what `c` rides for.
static func __ride_for(c: Courier) -> CourierRide:
	var decree := c.first() as CourierOrder.Decree
	if decree != null:
		var law := CourierRide.Decree.new()
		law.law = decree.law
		law.decree_id = decree.decree_id
		return law
	if c.wastes() != "":
		var waste := CourierRide.Waste.new()
		waste.province = c.wastes()
		return waste
	if c.house_bound():
		var summons := CourierRide.Summons.new()
		summons.house = (c.first() as CourierOrder.Summons).house
		return summons
	if not Msg.is_blank(c.report_place()):
		var report := CourierRide.Report.new()
		report.battle_place = c.report_place()
		return report
	if c.is_spy():
		return CourierRide.Spy.new()
	if c.is_letter() or c.is_king_report():
		return CourierRide.new()
	var orders := CourierRide.Orders.new()
	orders.town = c.to_town()
	return orders


## The newest courier riding for a regiment with a MARCH or a HALT among his
## orders, null when none. The supply orders (SUPPLY_*), the battle stance
## (ARMY_STANCE), the seat order (ARMY_SEAT) and a decree (LAW_SET) are not
## the march: they never move a column's arrival day, so this reader
## (days_to_arrival, riding_march) passes a courier carrying only those by.
static func pending_for(state: GameState, code: String) -> Courier:
	if state == null:
		return null
	var entry: Regiment = state.force.regiments.get(code)
	var applied_id := entry.order_given() if entry != null else 0
	var best: Courier = null
	for c in state.post.couriers:
		if c.target == code and c.id >= applied_id and c.march_order() != null and (best == null or c.id > best.id):
			best = c
	return best


## The march still riding to `code`, null when none does or a halt overtakes it.
static func riding_march(state: GameState, code: String) -> CourierOrder.March:
	var c := pending_for(state, code)
	return c.march_order() as CourierOrder.March if c != null else null
