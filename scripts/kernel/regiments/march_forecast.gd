class_name MarchForecast
extends RefCounted
## When a column will be somewhere: a march walked ahead day by day as ArmyMarch walks it, and with the
## courier's ride before it, the day it stands where it is sent. Nothing is written.
##
## A march with no end to tell is NEVER and no number of days: its battle holds the unit, or the walk does not
## get there (army_march_days_cap). `never_word` and `never_why` say which.

const NEVER := -1


## Whole days for a regiment to march from `from` to `to` (pack px) through
## `waypoints` (pack px, along the curve it would walk) starting on
## `start_day` (today when -1) under the load `carry` (days; -1 its own):
## the march walked day by day exactly as march_day will walk it
## (ArmyMarch.march_one), each day on the ground and in the weather where the column
## then stands — the weather is a seeded function of the day, so the figure
## is the day it will arrive, unless it meets a foe or a friend on the march.
## A regiment of the crown goes round its own side's camps (MarchGround.camps_beside). 0 for a regiment that cannot move. `max_days` >= 0
## stops the walk there (the figure is then min(the true days, max_days), never NEVER): a
## caller that only needs to know "more than N" (EnemyAi's supply reach) walks
## N + 1 days, never army_march_days_cap. `way`, when given, is filled with where
## each day of the walk ends (whole metres).
static func march_days_between(repo: DataRepository, state: GameState, code: String, from: Vector2,
		to: Vector2, start_day: int = -1, waypoints: Array = [], carry := -1, max_days: int = -1,
		way: Array[Vector2i] = []) -> int:
	if ArmyRoute.day_step_m(repo, state, code, carry) <= 0:
		return 0
	var a := MapCoords.pack_to_metres(repo, from)
	var b := MapCoords.pack_to_metres(repo, to)
	if a == b and waypoints.is_empty():
		return 0
	if not Battle.may_withdraw(state, code):
		return __endless(max_days)   # its battle keeps it: no day of the walk moves it
	var entry := __marcher(a, b)
	if carry >= 0:
		entry.carry_days = carry
	var wps: Array = []
	for w: Vector2 in waypoints:
		wps.append(MapCoords.pack_to_metres(repo, w))
	var route := ArmyRoute.route_m_of(repo, a, wps, b, ArmyRoute.is_naval(repo, state, code))
	if not waypoints.is_empty() or route.size() > 1:
		entry.march.route_m = StateRecord.to_pairs(route)
	var day := (state.absolute_day() if state != null else 0) if start_day < 0 else start_day
	var unit := Regiment.of(state, code)
	if unit != null and unit.camp_state != null and unit.x_m == a.x and unit.y_m == a.y:
		entry.camp_state = CampSystem.forecast_departure(unit.camp_state)
	return __days_walking(repo, state, code, entry, day, max_days, way)


## Days still on the road, rounded up; 0 for a regiment that is not marching.
## Its own route walked, as it stands.
static func days_out(repo: DataRepository, state: GameState, code: String) -> int:
	if ArmyRoute.order_of(repo, state, code) != ArmySystem.ORDER_MARCH or ArmyRoute.day_step_m(repo, state, code) <= 0:
		return 0
	var st := Units.record_or_start(repo, state, code)
	var entry := __marcher(st.at(), Vector2i(st.dest_x_m, st.dest_y_m))
	if not st.march.route_m.is_empty():
		entry.march.route_m = st.march.route_m.duplicate(true)
	if st.camp_state != null:
		entry.camp_state = st.camp_state.clone() as Regiment.Camp
	if st.march.departure != null:
		entry.march.departure = st.march.departure.clone() as Regiment.Departure
	if MarchRoute.length_from(st.at(), ArmyRoute.path_of(entry)) <= 0.0:
		return 0
	return __days_walking(repo, state, code, entry, state.absolute_day() if state != null else 0)


## A regiment to walk ahead with: at `from`, ordered to `to`.
static func __marcher(from: Vector2i, to: Vector2i) -> Regiment:
	var out := Regiment.new()
	out.x_m = from.x
	out.y_m = from.y
	out.dest_x_m = to.x
	out.dest_y_m = to.y
	out.order = ArmySystem.ORDER_MARCH
	return out


## Days an `entry` (a copy) takes to arrive, walked from `day`.
static func __days_walking(repo: DataRepository, state: GameState, code: String, entry: Regiment,
		day: int, max_days: int = -1, way: Array[Vector2i] = []) -> int:
	var cap := __days_cap(repo, max_days)
	var ground: MarchGround = MarchGround.camps_beside(repo, state, code) if state != null and state.force.regiments.has(code) else null
	for n in range(1, cap + 1):
		var walked := ArmyMarch.march_one(repo, state, code, entry, day + n - 1, ground)
		way.append(entry.at())
		if walked.arrived:
			return n
		if walked.held:
			# ponytail: nothing in a forecast ends the battle, so a held column never
			# arrives: said at once, not after cap days of rigid steps (minutes of
			# work while the march confirm waits). A step refused only at today's pace is not retried.
			break
	return __endless(max_days)


## What a march that does not arrive counts as: NEVER, or `max_days` for a caller that set a limit.
static func __endless(max_days: int) -> int:
	return NEVER if max_days < 0 else max_days


## In a word or two why one of `codes` is NEVER there, a message.
static func never_word(state: GameState, codes: Array) -> Dictionary:
	return Msg.make("army.march.never" if held(state, codes).is_empty() else "army.march.held")


## The same in a sentence, with what helps, a message.
static func never_why(state: GameState, codes: Array) -> Dictionary:
	var kept := held(state, codes)
	return Msg.make("army.march.never_why") if kept.is_empty() else Msg.make("army.march.held_why", {
		"regiments": Msg.list(kept.map(func(code: String) -> Dictionary: return Msg.make("words.regiment", {"regiment": code})))})


## Those of `codes` that their battle holds: no march moves them (Battle.may_withdraw).
static func held(state: GameState, codes: Array) -> Array:
	return codes.filter(func(code: String) -> bool: return not Battle.may_withdraw(state, code)) if state != null else []


## The most days a forecast counts: army_march_days_cap, or `max_days` (>= 0) if fewer.
static func __days_cap(repo: DataRepository, max_days: int) -> int:
	var cap := int(repo.bal("army_march_days_cap"))
	return cap if max_days < 0 else mini(cap, max_days)


## Days until `code` stands at `dest_px` if a march there were ordered now —
## ONE figure, the courier's ride and the march after it: his days (none for a
## regiment that takes its orders directly), then the march from where it
## stands, walked over the ground and the weather it will meet
## (march_days_between), each counted in day-ends. 0 for a regiment
## that cannot march. Through `waypoints` (pack px) along the curve it would
## walk, under the load
## `carry` (days; -1 its own); `way` as march_days_between fills it.
static func arrival_days(repo: DataRepository, state: GameState, code: String, dest_px: Vector2,
		from_px := Vector2(-1, -1), ride := -1, waypoints: Array = [], carry := -1, way: Array[Vector2i] = []) -> int:
	var reg := Units.row(repo, code, state)
	if reg == null or ArmyRoute.day_march_m(repo, state, code) <= 0:
		return 0
	if ride < 0:
		ride = CourierSystem.eta_days(repo, state, CourierKind.ORDINARY, code) if CourierSystem.carries_orders(reg) \
			and not CourierSystem.needs_none(state, code) else 0
	var from := from_px if from_px.x >= 0.0 else Units.position_of(repo, state, reg)
	# the march walked over its own ground and weather, from the day it starts
	var march := march_days_between(repo, state, code, from, dest_px,
		state.absolute_day() + ride, waypoints, carry, -1, way)
	return NEVER if march == NEVER else ride + march


## Days until `code` arrives where it was last ordered: a march order still
## riding with its courier counts his days left and then the march; a column on
## the march its days out; 0 when it is bound nowhere.
static func days_to_arrival(repo: DataRepository, state: GameState, code: String) -> int:
	var c := CourierSystem.pending_for(state, code)
	if c == null:
		return days_out(repo, state, code)
	var march := c.march_order() as CourierOrder.March
	if march == null:
		return 0   # a halt is riding: the column stops where it is
	return arrival_days(repo, state, code, march.dest_px(repo), Vector2(-1, -1), CourierSystem.days_left(repo, state, c),
		march.waypoints_px(repo))
