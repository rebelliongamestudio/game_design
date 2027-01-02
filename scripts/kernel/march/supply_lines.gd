class_name SupplyLines
extends RefCounted
## Supply lines: ONE per regiment at most, from a realm town, over the road
## to where the column stands each day. A line is ORDERED while the courier
## rides to the town, RIDING while its first wagons are on the road, then
## FLOWING — or CUT on a day a hostile regiment stands by its road (no
## rerouting), or FRONT on a day its town lies AHEAD of the column.
## MarchData.supply_lines; whole numbers; regiment code order.

const ORDERED := "ordered"
const RIDING := "riding"
const FLOWING := "flowing"
const CUT := "cut"
## Broken because its town lies on the frontier side of the column (`__front_of`):
## it draws and pays nothing, like a cut line, and flows again by itself.
const FRONT := "front"
const RATES := [800, 1000, 1200]


## The line of `code` to read, or null when it has none.
static func line(state: GameState, code: String) -> SupplyLine:
	return state.march.supply_lines.get(code) if state != null else null


## The regiments that have a line, in code order.
static func codes(state: GameState) -> Array[String]:
	var out: Array[String] = state.march.supply_lines.keys()
	out.sort()
	return out


## The regiments whose line draws on `town`, in code order, in whatever state the line is.
static func drawing_on(state: GameState, town: String) -> Array[String]:
	return codes(state).filter(func(code: String) -> bool: return state.march.supply_lines[code].town == town)


## Notes that the order the courier `order_id` carries is the last word on the line of `code`, which has one.
static func rides_with(state: GameState, code: String, order_id: int) -> void:
	state.march.line_to_write(code).order_id = order_id


## Whether `code`'s line stands to bring it its whole ration, as far as the crown knows: open, at a
## load that covers it, from a town with stores left. For the screens; what the day really brought is `SupplyToday`'s.
static func feeds(state: GameState, code: String) -> bool:
	var ln := line(state, code)
	return ln != null and ln.state == FLOWING and ln.rate >= 1000 and TownStores.stock_of(state, ln.town).total() > 0


## The ArmyStores.supply_score a screen shows as what morale is heading by: whole for a regiment its
## line feeds, whatever it holds.
static func heart_score(repo: DataRepository, state: GameState, code: String, supplies: int, use_per_month: int) -> int:
	return 1000 if feeds(state, code) else ArmyStores.supply_score(repo, supplies, use_per_month)


## The town `code`'s line draws on; "" when it has none.
static func town_of(state: GameState, code: String) -> String:
	var ln := line(state, code)
	return ln.town if ln != null else ""


## The state of `code`'s line (ORDERED, RIDING, …); "" when it has none.
static func state_of(state: GameState, code: String) -> String:
	var ln := line(state, code)
	return ln.state if ln != null else ""


## The road from `town` to the regiment, pack px (the courier's road:
## RoadGraph.ride_between), the town first and the column last.
static func road_px(repo: DataRepository, state: GameState, code: String, town: String) -> PackedVector2Array:
	var reg := Units.row(repo, code, state)
	if reg == null:
		return PackedVector2Array()
	return road_between_px(repo, town, Units.position_of(repo, state, reg))


## The road from `town` to any pack point (the courier's road), the town first
## and the point last — a march's end, for the supply town chosen on its
## confirm. The courier's road already goes round ground a horse cannot climb
## and crosses water.
static func road_between_px(repo: DataRepository, town: String, to: Vector2) -> PackedVector2Array:
	return road_from_px(repo, Burg.px_of(repo, town), to) if repo.burgs.has(town) else PackedVector2Array()


## The same road from any pack point, a camp's depot (HostRoad).
static func road_from_px(repo: DataRepository, from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	for p: Array in RoadGraph.ride_between(repo, from, to):
		out.append(MapCoords.metres_to_pack(repo, Vector2i(int(p[0]), int(p[1]))))
	if out[out.size() - 1].distance_to(to) > 0.001:
		out.append(to)
	return out


## How long a road is, whole kilometres.
static func road_km(repo: DataRepository, route: PackedVector2Array) -> int:
	var m := 0.0
	for i in range(1, route.size()):
		m += route[i - 1].distance_to(route[i]) * float(MapCoords.metres_per_pack_px(repo))
	return int(m / 1000.0)


## What comes through of a million units sent: `loss` per mille stays on the road, and the
## marshal's efficiency takes its part. What he skims is not counted: nobody has told the crown.
static func __through_of_million(repo: DataRepository, state: GameState, loss: int) -> int:
	return maxi(1, (1000 - loss) * Governance.factors(repo, state, "supply_line").efficiency)


## The units a town sends `code` in a month on a line of rate `rate`. The rate is what ARRIVES, in
## parts of the month's use, so the town sends as much more as is lost on the way
## (`__through_of_million`).
static func month_sent(repo: DataRepository, state: GameState, code: String, rate: int, loss: int) -> int:
	return __to_send(ArmyStores.supply_use(repo, Units.row(repo, code, state), state), rate, __through_of_million(repo, state, loss))


## The units to send so that `rate` parts of `use` come through, `through` of a million units doing so.
static func __to_send(use: int, rate: int, through: int) -> int:
	@warning_ignore("integer_division")  # whole units, rounded up
	return (use * rate * 1000 + through - 1) / through


## About what a line of rate `rate` costs a day on a road `km` long that loses `loss` per mille, in
## MILLIGOLD (the card's and the rate menu's one formula): what the town sends in a month over the
## road's km, a day of thirty.
static func day_fee_milli(repo: DataRepository, state: GameState, code: String, rate: int, km: int, loss: int) -> int:
	@warning_ignore("integer_division")
	return month_sent(repo, state, code, rate, loss) * km * int(repo.bal("supply_cart_milligold_per_unit_km")) \
		/ Calendar.DAYS_PER_TICK


## How many days wagons need for `km`, at least one.
static func wagon_days(repo: DataRepository, km: int) -> int:
	var per := maxi(1, int(repo.bal("supply_wagon_km_per_day")))
	@warning_ignore("integer_division")  # whole days, rounded up
	return maxi(1, (km + per - 1) / per)


## Every realm town -> Msg.ok() when it may supply `code` now, else why not
## (a message, order.refused.supply_too_far).
static func eligibility(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	var out: Dictionary = {}
	for town: String in TownStores.realm_towns(repo, state):
		out[town] = __in_reach(repo, state, code, town)
	return out


## Msg.ok() when the wagons of `town` reach `code` within supply_point_max_days, else why not.
static func __in_reach(repo: DataRepository, state: GameState, code: String, town: String) -> Dictionary:
	var max_days := int(repo.bal("supply_point_max_days"))
	var days := wagon_days(repo, road_km(repo, road_px(repo, state, code, town)))
	return Msg.ok() if days <= max_days else Msg.make("order.refused.supply_too_far",
		{"town": town, "days": days, "max": max_days})


## Whether the one realm town `town` may supply `code` where it stands: near enough and not ahead of it
## (`eligibility` and `mark_ahead` for one town); Msg.ok() or why not.
static func may_supply(repo: DataRepository, state: GameState, code: String, town: String) -> Dictionary:
	return mark_ahead(repo, state, code, {town: __in_reach(repo, state, code, town)})[town]


## The towns that may supply `code` on a march to `dest_px`: those the
## kernel takes NOW (eligibility, measured from where the column stands, as
## the order is validated when sent) whose wagons also reach the march's
## end within supply_point_max_days, and none AHEAD of the column
## (`mark_ahead`); town -> Msg.ok() or why not (a message:
## order.refused.supply_too_far_end, supply_ahead).
static func march_eligibility(repo: DataRepository, state: GameState, code: String, dest_px: Vector2) -> Dictionary:
	var out := eligibility(repo, state, code)
	var max_days := int(repo.bal("supply_point_max_days"))
	for town: String in out:
		if not Msg.is_ok(out[town]):
			continue
		var days := wagon_days(repo, road_km(repo, road_between_px(repo, town, dest_px)))
		if days > max_days:
			out[town] = Msg.make("order.refused.supply_too_far_end", {"town": town, "days": days, "max": max_days})
	return mark_ahead(repo, state, code, out)


## `why` (town -> Msg.ok() or why not) with every allowed town AHEAD of `code`
## greyed, whichever way or whether it marches; the column is where the
## kernel has it. Returns `why`, changed in place.
static func mark_ahead(repo: DataRepository, state: GameState, code: String, why: Dictionary) -> Dictionary:
	var reg := Units.row(repo, code, state)
	if reg == null:
		return why
	var at := Units.position_of(repo, state, reg)
	var rear := RealmRear.of(repo, state)
	for town: String in why:
		if Msg.is_ok(why[town]) and _is_ahead(repo, rear, at, Burg.px_of(repo, town)):
			why[town] = Msg.make("order.refused.supply_ahead", {"town": town})
	return why


## A town is AHEAD of a column at `at` when it lies FARTHER from the crown's
## rear `rear` (its capital's point) than the column by more than
## supply_ahead_km: the frontier side, whichever way the column marches.
## Nearer the rear, or within the tolerance, is not ahead.
## `less_km` narrows the tolerance (a broken line's way back, `__front_of`).
static func _is_ahead(repo: DataRepository, rear: Vector2, at: Vector2, town: Vector2, less_km := 0.0) -> bool:
	var tol := (repo.bal("supply_ahead_km") - less_km) * 1000.0 / float(MapCoords.metres_per_pack_px(repo))
	return town.distance_to(rear) > at.distance_to(rear) + tol


## Whether `code`'s line from `town` is broken today because the town lies
## AHEAD of the column where it stands now: past supply_ahead_km it
## breaks; a line already broken (`broken`) flows again only within
## supply_ahead_km less supply_front_resume_km, so a column on the
## boundary does not flicker.
static func __front_of(repo: DataRepository, state: GameState, code: String, town: String, broken: bool) -> bool:
	var reg := Units.row(repo, code, state)
	if reg == null or not repo.burgs.has(town):
		return false
	return _is_ahead(repo, RealmRear.of(repo, state), Units.position_of(repo, state, reg),
		Burg.px_of(repo, town), repo.bal("supply_front_resume_km") if broken else 0.0)


## A supply row's words, a message: order.supply.<key>.<col> ("label" or
## "hint") with `fields` ({town}, {regiment} codes, {days}).
static func words(key: String, fields: Dictionary, col := "hint") -> Dictionary:
	return Msg.make("order.supply.%s.%s" % [key, col], fields)


## The words of a line broken FRONT for the cards ("Broken: Walborough lies on
## the frontier side of the column — …", `front_card`); "" for any other line.
static func front_words(repo: DataRepository, state: GameState, code: String) -> Variant:
	if state_of(state, code) != FRONT:
		return ""
	return words("front_card", {"town": town_of(state, code)})


## The WAR ROOM piece slip's words for a FRONT line (`front_slip`): {title:
## the rubric ("Line broken"), text: the sentence}; {} for any other line.
static func slip_words(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	if state_of(state, code) != FRONT:
		return {}
	return {"title": words("front_slip", {}, "label"),
		"text": words("front_slip", {"town": town_of(state, code)})}


## A front / front_cleared / set_out event in words (`key`: front_news,
## front_cleared_news, set_out_news).
static func event_words(news: RegimentNews.Supply, key: String) -> Dictionary:
	return words(key, {"regiment": news.regiment, "town": news.town, "days": (news as RegimentNews.Lasts).days if news is RegimentNews.Lasts else 0})


## The towns in the order the march's confirm lists them: the allowed ones
## first, nearest the column by road first, a tie to the one nearer the
## crown's capital, then by code; the refused after, the same way.
## `km` town -> road km to the column, `to_capital` town -> distance to it.
static func _rear_sorted(why: Dictionary, km: Dictionary, to_capital: Dictionary) -> Array:
	var towns: Array = why.keys()
	towns.sort_custom(func(a: String, b: String) -> bool:
		var ra := not Msg.is_ok(why[a])
		var rb := not Msg.is_ok(why[b])
		if ra != rb:
			return rb
		if int(km.get(a, 0)) != int(km.get(b, 0)):
			return int(km.get(a, 0)) < int(km.get(b, 0))
		if float(to_capital.get(a, 0.0)) != float(to_capital.get(b, 0.0)):
			return float(to_capital.get(a, 0.0)) < float(to_capital.get(b, 0.0))
		return a < b)
	return towns


## `_rear_sorted` on the pack's roads: each town's road km to `code` where it
## stands, and its distance to the crown's capital.
static func rear_order(repo: DataRepository, state: GameState, code: String, why: Dictionary) -> Array:
	var km := {}
	var to_capital := {}
	var cap_px := RealmRear.of(repo, state)
	for town: String in why:
		km[town] = road_km(repo, road_px(repo, state, code, town))
		to_capital[town] = Burg.px_of(repo, town).distance_to(cap_px)
	return _rear_sorted(why, km, to_capital)


## The hostile regiments' positions (data/army/army_hostile_stances.csv), [[px, kingdom, unit]], without those
## the crown shuts up in a town (ArmyGround._shut_in): they reach a road only by a way out (`__ways_out`).
static func _hostiles(repo: DataRepository, state: GameState) -> Array:
	var out: Array = []
	var shut := ArmyGround._shut_in(repo, state)
	var realm := repo.resolve_realm("player_realm")
	var rows: Array[Unit] = ArmySystem.roster(repo, state).values()
	rows.sort_custom(func(a: Unit, b: Unit) -> bool:
		return a.regiment_code < b.regiment_code)
	for r: Unit in rows:
		var k := r.kingdom_code
		if k == realm or shut.has(r.regiment_code) or not ForeignCourts.stance_of(repo, state, k) in repo.army_hostile_stances:
			continue
		out.append([Units.position_of(repo, state, r), k, r.regiment_code])
	return out


## The road entries the crown's besiegers have not shut, of the towns where they shut foes up (SiegeBlockade;
## never the countryside or a sea entry), [[px, kingdom, town]]: there the garrison still comes out upon a road.
static func __ways_out(repo: DataRepository, state: GameState) -> Array:
	var out: Array = []
	var shut := ArmyGround._shut_in(repo, state)
	var towns: Array = []
	for code: String in shut:
		if not shut[code] in towns:
			towns.append(shut[code])
	for town: String in towns:
		var rec := Siege.at_town(state, town)
		var ids: Array = rec.entries.keys()
		ids.sort()
		for e: String in ids:
			var way := rec.entries[e]
			if way.closed_by == "" and not way.group in [Siege.COUNTRYSIDE, Siege.SEA]:
				out.append([MapCoords.metres_to_pack(repo, Vector2i(way.x_m, way.y_m)), rec.defender, town])
	return out


## Where a supply road is cut, PACK px, and by whose men.
class Cut:
	var at := Vector2.ZERO
	var by := ""     ## their kingdom
	var host := ""   ## the host that besieges the town the road comes out of, "" for any other foe

	static func of(p_at: Vector2, p_by: String, p_host := "") -> Cut:
		var out := Cut.new()
		out.at = p_at
		out.by = p_by
		out.host = p_host
		return out


## A line whose regiment GARRISONS a town under siege (ArmyGround.garrison_town,
## SiegeGround.besieged) is cut by the besiegers only where its road (`route`,
## pack px; its line's road_px when empty) passes within siege_entry_reach_m of
## a CLOSED road entry of the town (SiegeBlockade; never the countryside or a
## sea entry; entry id order): at that entry's point; null otherwise.
static func siege_cut(repo: DataRepository, state: GameState, code: String,
		route := PackedVector2Array()) -> Cut:
	var held := ArmyGround.garrison_town(repo, state, code)
	if held == "" or not SiegeGround.besieged(repo, state, held):
		return null
	if route.is_empty() and line(state, code) != null:
		route = road_px(repo, state, code, town_of(state, code))
	var rec := Siege.at_town(state, held)
	var entries: Dictionary[String, Siege.Entry] = rec.entries if rec != null else {}
	var reach := float(repo.bal("siege_entry_reach_m")) / float(MapCoords.metres_per_pack_px(repo))
	var ids: Array = entries.keys()
	ids.sort()
	for e: String in ids:
		var en := entries[e]
		if en.closed_by == "" or en.group in [Siege.COUNTRYSIDE, Siege.SEA]:
			continue
		var p := MapCoords.metres_to_pack(repo, Vector2i(int(en.x_m), int(en.y_m)))
		for i in range(1, route.size()):
			if Geometry2D.get_closest_point_to_segment(p, route[i - 1], route[i]).distance_to(p) <= reach:
				var host := SiegeGround.lead_of(repo, state, held)
				var kingdom := ""
				for c: String in EnemyHost.regiments_of(state, host):
					kingdom = Units.realm_of(repo, c, state)
					break
				return Cut.of(p, kingdom if kingdom != "" else host, host)
	return null


## What can cut a road, the same for every road: the hostile regiments (`_hostiles`) and the ways out of the
## besieged garrisons (`__ways_out`), as they stand now. The whole roster is read for it, so it is read once a day.
class Foes:
	extends RefCounted
	var regiments: Array = []
	var ways_out: Array = []

	static func of(repo: DataRepository, state: GameState) -> Foes:
		var found := Foes.new()
		found.regiments = SupplyLines._hostiles(repo, state)
		found.ways_out = SupplyLines.__ways_out(repo, state)
		return found


## Where a hostile regiment stands within supply_cut_reach_m of the road, or a besieged garrison has a way out
## within siege_entry_reach_m of it: at the nearest road point; null when clear.
## `foes` is where they stand (`Foes.of`), for a caller that asks for many roads on one day.
static func _cut_point(repo: DataRepository, state: GameState, route: PackedVector2Array, foes: Foes = null) -> Cut:
	if route.size() < 2:
		return null
	if foes == null:
		foes = Foes.of(repo, state)
	var cut := __first_within(route, foes.regiments, float(repo.bal("supply_cut_reach_m")) / float(MapCoords.metres_per_pack_px(repo)))
	return cut if cut != null else __first_within(route, foes.ways_out,
		float(repo.bal("siege_entry_reach_m")) / float(MapCoords.metres_per_pack_px(repo)))


## One foe on a road: a `unit` that stands beside it, or the garrison that comes out upon it by a way out of its
## besieged town (`way_out_of`). `at` is the nearest road point, PACK px, and `run` how far along the road it is.
class OnRoad:
	extends RefCounted
	var unit := ""
	var way_out_of := ""
	var at := Vector2.ZERO
	var run := 0.0


## Every foe that cuts `route` (`_cut_point` names the first it finds), from the town outward.
static func on_road(repo: DataRepository, route: PackedVector2Array, foes: Foes) -> Array[OnRoad]:
	var out: Array[OnRoad] = []
	var px_m := float(MapCoords.metres_per_pack_px(repo))
	var near := MapGeometry.bounds(route).grow(float(repo.bal("supply_cut_reach_m")) / px_m + 1.0)
	for h: Array in foes.regiments:
		if not near.has_point(h[0]):
			continue
		var stands := __beside(route, h[0], float(repo.bal("supply_cut_reach_m")) / px_m)
		if stands != null:
			stands.unit = h[2]
			out.append(stands)
	for h: Array in foes.ways_out:
		var comes := __beside(route, h[0], float(repo.bal("siege_entry_reach_m")) / px_m)
		if comes != null:
			comes.way_out_of = h[2]
			out.append(comes)
	out.sort_custom(func(a: OnRoad, b: OnRoad) -> bool:
		return a.run < b.run if a.run != b.run else a.unit + a.way_out_of < b.unit + b.way_out_of)
	return out


## Where `route` first comes within `reach` of `p`, null when it never does.
static func __beside(route: PackedVector2Array, p: Vector2, reach: float) -> OnRoad:
	var run := 0.0
	for i in range(1, route.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, route[i - 1], route[i])
		if q.distance_to(p) <= reach:
			var out := OnRoad.new()
			out.at = q
			out.run = run + route[i - 1].distance_to(q)
			return out
		run += route[i - 1].distance_to(route[i])
	return null


## The first of `places` ([[px, kingdom, …]]) within `reach` of `route`, null when none is.
static func __first_within(route: PackedVector2Array, places: Array, reach: float) -> Cut:
	for h: Array in places:
		var found := __beside(route, h[0], reach)
		if found != null:
			return Cut.of(found.at, h[1])
	return null


static func _new_record(town: String, rate: int, order_id: int) -> SupplyLine:
	var out := SupplyLine.new()
	out.town = town
	out.rate = rate
	out.state = ORDERED
	out.order_id = order_id
	return out


const __MONTH_KEYS := ["m_drawn", "m_arrived", "m_claimed", "m_skim", "m_fee", "m_buy"]


## A line is dropped (cleared, cancelled, purged): its month's
## counters are folded into the regiment's month (Regiment.Month), so the
## marshal's report still tells of its cartage and its skim is still banked.
static func _retire(state: GameState, code: String) -> void:
	var ln := line(state, code)
	if ln != null and state.force.regiments.has(code):
		__fold_month(Regiment.edit_of(state, code).provisions.month, ln)
	state.march.drop_line(code)


## The month figures (__MONTH_KEYS and m_bought, house -> units) of `rec`, a line or a month,
## added into `month`; a figure at 0 leaves the month's at rest.
static func __fold_month(month: Regiment.Month, rec: StateRecord) -> void:
	for k: String in __MONTH_KEYS:
		month.set(k, int(month.get(k)) + int(rec.get(k)))
	add_houses(month.m_bought, rec.get("m_bought"))


## Adds what was `bought` of each house to `into`, both house -> units.
static func add_houses(into: Dictionary, bought: Dictionary) -> void:
	for house: String in bought:
		into[house] = int(into.get(house, 0)) + int(bought[house])


## The record for a `pending` point replacing `old`: ORDERED, the month's
## counters of the line it follows carried over so the marshal's report keeps them.
static func __renewed(old: SupplyLine, pending: SupplyLine.Point) -> SupplyLine:
	var rec := _new_record(pending.town, pending.rate, pending.order_id)
	for k: String in ["m_drawn", "m_arrived", "m_claimed", "m_skim", "m_fee", "m_buy", "fee_milli", "buy_milli",
			"arrive_milli", "claim_milli", "skim_milli"]:
		rec.set(k, old.get(k))
	rec.m_bought = old.m_bought.duplicate(true)
	return rec


## ActionSystem's SUPPLY_POINT_SET: a new line waits ORDERED; a line already
## running keeps running and holds the new point as `pending`.
static func order_set(state: GameState, code: String, town: String, rate: int, order_id: int) -> void:
	if line(state, code) == null:
		state.march.set_line(code, _new_record(town, rate, order_id))
	else:
		var point := SupplyLine.Point.new()
		point.town = town
		point.rate = rate
		point.order_id = order_id
		state.march.line_to_write(code).pending = point


## Courier `c` brings the order to draw on a town (SupplyErrand): the pending point of his number, or the line's own. An
## older order than the line's newest is set aside; one for the town a flowing or cut line already draws on changes only
## its rate; one for another town that is no longer the realm's lapses, and the line it was to replace stays as it is.
## What the Marshal tells the king of it is `supply`: `set_out` when the wagons start from the town, `order_void` when the
## order came to nothing and rode `to_town` (one that rode with the column's courier says so in the regiment's receipt).
static func take_set(repo: DataRepository, state: GameState, c: Courier, to_town: bool) -> Delivery:
	var code := c.target
	var done := Delivery.new()
	var ln := line(state, code)
	var p: SupplyLine.Point = ln.pending if ln != null else null
	if p != null and p.order_id == c.id and p.town == ln.town and ln.state in [FLOWING, CUT]:
		# a new rate from the same town: the wagons already roll
		ln = state.march.line_to_write(code)
		ln.rate = p.rate
		ln.order_id = c.id
		ln.pending = null
		return done
	if p != null and p.order_id == c.id and not TownStores.is_realm_town(repo, state, p.town):
		state.march.line_to_write(code).pending = null
		done.type = Delivery.LAPSED
		done.said = Msg.make("courier.said.supply_town_lost", {"town": p.town, "town_from": ln.town})
		if to_town:
			var lost: RegimentNews.Void = RegimentNews.of_supply(RegimentNews.ORDER_VOID, code, p.town)
			lost.from = ln.town
			done.supply = lost
		return done
	if p != null and p.order_id == c.id:
		ln = __renewed(ln, p)
		state.march.set_line(code, ln)
	elif ln == null or ln.order_id != c.id:
		done.type = Delivery.STALE
		return done
	else:
		ln = state.march.line_to_write(code)
	ln.state = RIDING
	var days := wagon_days(repo, road_km(repo, road_px(repo, state, code, ln.town)))
	ln.ready_day = state.absolute_day() + days
	var news: RegimentNews.Lasts = RegimentNews.of_supply(RegimentNews.SET_OUT, code, ln.town)
	news.days = days
	done.supply = news
	return done


## Courier `c` brings the order to draw on no town any more; stale when the line has a newer order.
static func take_clear(state: GameState, c: Courier) -> Delivery:
	var ln := line(state, c.target)
	if ln == null or ln.order_id > c.id:
		return Delivery.new(Delivery.STALE)
	var held := ln.pending
	if held != null and held.order_id > c.id:
		# a newer SET is still riding: the wagons stop, the new point waits
		state.march.set_line(c.target, __renewed(ln, held))
	else:
		_retire(state, c.target)
	return Delivery.new()


## What a town gave: units in all, those bought of its house, and the gold paid for them.
class __Drawn:
	var got := 0
	var house := 0
	var house_gold := 0


## Draws up to `units` from `town`: crown, lord, then the house's stock
## BOUGHT at its worth, at the posted price of strategic goods in the town's
## province, and supply_buy_markup_permille on top, while the treasury can pay.
## It moves no market: these goods lie in the house's own store. The price is
## accrued in milligold on `acc["buy_milli"]` (owed, not yet charged) and whole
## gold taken as it crosses — never past what the treasury holds. `acc` is a line, or a regiment's
## provisions.
static func _draw_from_town(repo: DataRepository, state: GameState, town: String, units: int, acc: StateRecord) -> __Drawn:
	var got := TownStores.take(state, town, "crown", units)
	got += TownStores.take(state, town, "lord", units - got)
	var want := units - got
	var bought := 0
	var paid := 0
	if want > 0:
		var province := state.land.province_of_town(town)
		@warning_ignore("integer_division")  # whole milligold a unit, the products first
		var milli_each := int(repo.bal("army_supply_gold_permille")) \
			* ProvinceMarkets.posted_price(state, province, "strategic") \
			* (1000 + int(repo.bal("supply_buy_markup_permille"))) / 1_000_000
		var owed := int(acc.get("buy_milli"))
		var purse := maxi(int(state.realm.treasury) * 1000 - owed, 0)
		@warning_ignore("integer_division")  # whole units the purse covers
		var afford := purse / maxi(milli_each, 1)
		bought = TownStores.take(state, town, "house", mini(want, afford))
		var milli := owed + bought * milli_each
		@warning_ignore("integer_division")  # whole gold, the rest carried
		paid = milli / 1000
		acc.set("buy_milli", milli % 1000)
		if paid > 0:
			Purses.move(state, "treasury", -float(paid), Msg.make("world.month.stock_bought"))
			HouseContract.pay_in(repo, state, MapManors.controller_of(repo, state, province), paid)
	var out := __Drawn.new()
	out.got = got + bought
	out.house = bought
	out.house_gold = paid
	return out


## The units a regiment may still take today: up to `target`, never past
## army_supply_max_days after today's meal.
static func __room(repo: DataRepository, supplies: int, use: int, day: int, target: int) -> int:
	var bite := ArmyStores.day_bite(use, day)
	return maxi(mini(target, ArmyStores.max_units(repo, use) + bite) - supplies, 0)


## The realm town a land unit camps by (ArmySeats.camped_by), which tops it
## up each day; "" on the march, in the field or afloat.
static func home_town(repo: DataRepository, state: GameState, code: String) -> String:
	var held := ArmySeats.camped_by(repo, state, code)
	return held if held != "" and TownStores.is_realm_town(repo, state, held) else ""


## Where a regiment's daily top-up comes from, for the cards.
class __Refill:
	var town := ""   ## its home town, "" in the field
	## That town; while its stores are dry (the regiment's `supply_dry` mark) the depot, or "" when the
	## realm's other towns fed it too (`supply_fed`).
	var from := ""

	func _init(p_town: String, p_from: String) -> void:
		town = p_town
		from = p_from


static func _refill_of(repo: DataRepository, state: GameState, code: String) -> __Refill:
	var town := home_town(repo, state, code)
	var entry: Regiment = state.force.regiments.get(code) if state != null else null
	var eats: Regiment.Provisions = entry.provisions if entry != null else Regiment.Provisions.new()
	if town == "" or eats.supply_dry != town:
		return __Refill.new(town, town)
	return __Refill.new(town, eats.supply_fed if eats.supply_fed != Regiment.Provisions.UNFED else TownStores.depot(repo, state))


## The cards' words for _refill_of: "" in the field, "<town> tops it up", or
## "<town>'s stores are empty: it is fed from <depot | the realm's stores>".
static func refill_words(repo: DataRepository, state: GameState, code: String) -> Variant:
	var r := _refill_of(repo, state, code)
	if r.town == "":
		return ""
	if r.from == r.town:
		return Msg.make("supply.refill.tops_up", {"town": r.town})
	return Msg.make("supply.refill.fed_from", {"town": r.town, "from": fed_from_words(repo, r.from)})


## A dry town's feeder in words: the depot's name, or a message for the
## realm's stores ("").
static func fed_from_words(repo: DataRepository, from: String) -> Variant:
	if from == "":
		return Msg.make("supply.refill.realm_stores")
	return repo.burg_label(from)


## A land regiment standing in a realm town is topped up to its carried load each day, free of
## cartage and road, from: its own town (crown, lord, the houses' stock bought); then the depot
## (crown, lord); then the CROWN's stock of the other realm towns, nearest first — but a
## town under siege (SiegeGround.besieged) feeds its garrison from its own stores alone. Nothing
## past its own town is bought. The first day its town falls short returns a `town_dry` event
## {depot, realm: the other towns were drawn}, said once until its town fills it again
## (`supply_dry`);
## `supply_fed` keeps where it was fed from last (the depot, "" the realm's).
## A house's regiment not serving eats its house's stock in a town of its
## house's provinces first, free (ECONOMY_SYSTEM.md §5.2), then draws as every
## regiment does; in another house's town or the crown's (its march home cut
## short: HouseLevies.step_day) that stock is not its house's, and it draws as
## every regiment does there too.
static func __refill_in_town(repo: DataRepository, state: GameState, code: String, reg: Unit, today: SupplyToday) -> RegimentNews.Dry:
	var entry: Regiment = state.force.regiments[code]
	var held := home_town(repo, state, code)
	if held == "":
		__wet(state, code)
		return null
	var use := ArmyStores.use_today(repo, state, reg, today)
	@warning_ignore("integer_division")  # whole units, rounded UP so the days in hand read the load (not one short)
	var target := (use * ArmyStores.carry_of(repo, entry) + Calendar.DAYS_PER_TICK - 1) / Calendar.DAYS_PER_TICK \
		+ ArmyStores.day_bite(use, state.day)
	var room := __room(repo, entry.supplies, use, state.day, target)
	if room <= 0:
		return null
	entry = Regiment.edit_of(state, code)
	var family := HouseMen.house_of(repo, state, code)
	if ServiceTerms.of(repo, state, code).eats_its_houses_stores() \
			and MapManors.controller_of(repo, state, state.land.province_of_town(held)) == family:
		var own := TownStores.take(state, held, "house", room)
		ArmyStores.add_supplies(entry, own)
		room -= own
		if room <= 0:
			__wet(state, code)
			return null
	var d := _draw_from_town(repo, state, held, room, entry.provisions)
	ArmyStores.add_supplies(entry, d.got)
	_count_buy(repo, state, entry.provisions.month, held, d)
	var rest := room - d.got
	if rest <= 0:
		__wet(state, code)
		return null
	if SiegeGround.besieged(repo, state, held):
		return null   # the besiegers let nothing in: the garrison eats what it carries
	var dep := TownStores.depot(repo, state)
	var got := 0
	if dep != held:
		got = TownStores.take(state, dep, "crown", rest)
		got += TownStores.take(state, dep, "lord", rest - got)
	var realm := 0
	if got < rest:   # only now: the other towns' order is read
		for t: String in TownStores.nearest_first(repo, state, held):
			if t != dep:
				realm += TownStores.take(state, t, "crown", rest - got - realm)
			if got + realm >= rest:
				break
	if got + realm <= 0:
		return null
	ArmyStores.add_supplies(entry, got + realm)
	entry.provisions.supply_fed = "" if realm > 0 else dep
	if entry.provisions.supply_dry == held:
		return null
	entry.provisions.supply_dry = held
	var news: RegimentNews.Dry = RegimentNews.of_supply(RegimentNews.TOWN_DRY, code, held)
	news.depot = dep
	news.realm = realm > 0
	return news


## Its own town feeds it again (or it has left town): the dry marks go.
static func __wet(state: GameState, code: String) -> void:
	var eats := state.force.regiments[code].provisions
	if eats == null or not (eats.supply_dry != "" or eats.supply_fed != Regiment.Provisions.UNFED):
		return
	var marks := Regiment.edit_of(state, code).provisions
	marks.unset("supply_dry")
	marks.unset("supply_fed")


## The month's purchases from the houses on `rec` (a line, or the regiment's month for a
## refill in town) for the marshal's report: m_buy (gold paid), m_bought (house -> units).
static func _count_buy(repo: DataRepository, state: GameState, rec: StateRecord, town: String, d: __Drawn) -> void:
	rec.set("m_buy", int(rec.get("m_buy")) + d.house_gold)
	if d.house <= 0:
		return
	var house := MapManors.controller_of(repo, state, state.land.province_of_town(town))
	add_houses(rec.get("m_bought"), {house: d.house})


## Adds `thou` thousandths of a unit to the remainder `key` carried on `ln`
## and returns the whole units now due (the rest stays carried).
static func __carry(ln: SupplyLine, key: String, thou: int) -> int:
	var t := int(ln.get(key)) + thou
	ln.set(key, t % 1000)
	@warning_ignore("integer_division")  # whole units, the rest carried
	return t / 1000


## A flowing line's day: the day's share of what the town sends in a month
## (`month_sent`), no more than the regiment can take once it has come
## through, drawn, thinned by the road (`loss`, per mille: its length's and
## its robbers', RoadLoss.whole) and the marshal, its cartage charged. True when it brings the
## regiment its whole ration: read off the load, for the whole units come a day early or late.
static func __deliver_line(repo: DataRepository, state: GameState, code: String, reg: Unit,
		ln: SupplyLine, km: int, loss: int, today: SupplyToday) -> bool:
	var entry: Regiment = state.force.regiments[code]
	var use := ArmyStores.use_today(repo, state, reg, today)
	var g := Governance.factors(repo, state, "supply_line")
	var eff := g.efficiency
	var keep := 1000 - loss
	var through := maxi(1, keep * eff)
	var quota := ArmyStores.day_bite(__to_send(use, ln.rate, through), state.day)
	var room := __room(repo, entry.supplies, use, state.day,
		ArmyStores.max_units(repo, use) + ArmyStores.day_bite(use, state.day))
	@warning_ignore("integer_division")  # whole units, rounded down: never more than there is room for
	var send := mini(quota, room * 1_000_000 / through)
	var whole := ln.rate * (1000 - g.skim) >= 1_000_000
	if send <= 0:
		return whole and quota <= 0
	var d := _draw_from_town(repo, state, ln.town, send, ln)
	var got := d.got
	# In thousandths of a unit, each remainder carried on the line, so a
	# month's small daily draws come to what SupplyRoad.months projects: the
	# skim off the draw, then the road and the marshal on the rest.
	var skim_thou := got * g.skim
	@warning_ignore("integer_division")  # thousandths, floored once a day
	var arrive_thou := (got * 1000 - skim_thou) * keep * eff / 1_000_000
	@warning_ignore("integer_division")  # his word: as if nothing were skimmed
	var claim_thou := got * keep * eff / 1000
	var skimmed := __carry(ln, "skim_milli", skim_thou)
	var arrived := __carry(ln, "arrive_milli", arrive_thou)
	var claimed := __carry(ln, "claim_milli", claim_thou)
	ArmyStores.add_supplies(Regiment.edit_of(state, code), arrived)
	var milli := ln.fee_milli + got * km * int(repo.bal("supply_cart_milligold_per_unit_km"))
	@warning_ignore("integer_division")  # whole gold, the rest carried
	var fee := milli / 1000
	ln.fee_milli = milli % 1000
	if fee > 0:
		Purses.move(state, "treasury", -float(fee), Msg.make("world.month.carters"))
	ln.m_drawn += got
	ln.m_arrived += arrived
	ln.m_claimed += claimed
	ln.m_skim += skimmed
	ln.m_fee += fee
	_count_buy(repo, state, ln, ln.town, d)
	return whole and got >= quota


## An ORDERED line whose own courier no longer rides (lost on the road): a
## `pending` point whose courier still rides becomes the order waited on; a
## SET courier still riding for this line's town (a CLEAR that overwrote its
## id was lost) is waited on again; else null — nothing is coming.
static func __still_ordered(state: GameState, code: String, ln: SupplyLine, riding: Dictionary[int, Courier]) -> SupplyLine:
	if riding.has(ln.order_id):
		return ln
	var p := ln.pending
	if p != null and riding.has(p.order_id):
		var rec := __renewed(ln, p)
		state.march.set_line(code, rec)
		return rec
	var newest := 0
	for id in riding:
		if riding[id].target == code and id > newest and __points_to(riding[id]) == ln.town:
			newest = id
	if newest > 0:
		ln = state.march.line_to_write(code)
		ln.order_id = newest
		return ln
	return null


## The town of the line `ln` is no longer the realm's: the line ends. A point ordered for another town, whose
## courier still rides, does not end with it: it becomes the order waited on, unless that town is gone as well.
## Returns the day's events, a `cancelled` for each town that can no longer feed the regiment.
static func __town_gone(repo: DataRepository, state: GameState, code: String, ln: SupplyLine, riding: Dictionary[int, Courier]) -> Array[RegimentNews]:
	var events: Array[RegimentNews] = [RegimentNews.of_supply(RegimentNews.CANCELLED, code, ln.town)]
	var p := ln.pending
	if p != null and p.town != ln.town and riding.has(p.order_id):
		if TownStores.is_realm_town(repo, state, p.town):
			state.march.set_line(code, __renewed(ln, p))
			return events
		events.append(RegimentNews.of_supply(RegimentNews.CANCELLED, code, p.town))
	_retire(state, code)
	return events


## The town `c` tells a regiment to draw on, by the last such order he carries; "" for none.
static func __points_to(c: Courier) -> String:
	for i in range(c.orders.size() - 1, -1, -1):
		if c.orders[i].action_code == "SUPPLY_POINT_SET":
			return (c.orders[i] as CourierOrder.Supply).town
	return ""


## The day's supply for every regiment of the realm, in code order
## (TickEngine, after the couriers ride, before the host eats):
## the town refills (a dry town's rest from the depot and the realm), what the towns give the columns
## that pass them (TownsOnTheWay), then each line's
## state, interception and delivery. An ORDERED line, or a `pending` point,
## whose courier no longer rides (lost on the road) is dropped
## (__still_ordered). A line whose town is no longer the realm's ends, and an
## order for another town outlives it (__town_gone). A line whose town lies AHEAD of its column (`__front_of`)
## is FRONT: it draws and pays nothing that day, said once as `front`, and
## once as `front_cleared` when it flows again; a CUT road wins over it (its
## foe and place are the news), and a cut that clears on a line still ahead
## turns FRONT, never `restored`. `couriers` are those on
## the road; `today` takes what the rest of the day reads of it. Returns the day's news
## for the dispatches; the low / empty /
## town_low warnings are warn_day's, once the host has eaten.
static func day_step(repo: DataRepository, state: GameState, couriers: Array[Courier], today := SupplyToday.new()) -> Array[RegimentNews]:
	today.day = state.absolute_day()
	today.men_moved()   # a day of its own begins
	var events: Array[RegimentNews] = []
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for c in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null or reg.is_naval:
			continue
		var held := state.force.regiments[code].supplies
		var dry := __refill_in_town(repo, state, code, reg, today)
		var got := state.force.regiments[code].supplies - held
		if got > 0 and got >= ArmyStores.day_bite(ArmyStores.use_today(repo, state, reg, today), state.day):
			today.fed[code] = true
		if dry != null:
			events.append(dry)
	TownsOnTheWay._day_step(repo, state, today)
	var riding: Dictionary[int, Courier] = {}   # by the number of the orders he carries
	for c in couriers:
		riding[c.id] = c
	var lines: Array = state.march.supply_lines.keys()
	lines.sort()
	var foes: Foes = null
	for c in lines:
		var code := String(c)
		var ln: SupplyLine = state.march.supply_lines[code]
		var reg := Units.row(repo, code, state)
		if reg == null or not state.force.regiments.has(code):
			_retire(state, code)
			continue
		var town := ln.town
		if ln.state == ORDERED and TownStores.is_realm_town(repo, state, town):
			ln = __still_ordered(state, code, ln, riding)
			if ln == null:   # its courier was lost: the town never heard of it
				_retire(state, code)
				events.append(RegimentNews.of_supply(RegimentNews.ORDER_LOST, code, town))
				continue
		if not TownStores.is_realm_town(repo, state, ln.town):
			events.append_array(__town_gone(repo, state, code, ln, riding))
			continue
		town = ln.town
		if ln.pending != null and not riding.has(ln.pending.order_id):
			ln = state.march.line_to_write(code)
			ln.pending = null
		if ln.state == ORDERED:
			continue
		if ln.state == RIDING and state.absolute_day() < ln.ready_day:
			continue
		# from here the day writes the line: its state, its cut, its wagons
		ln = state.march.line_to_write(code)
		if ln.state == RIDING:
			ln.state = FLOWING
			# its first wagons arrive at a column that has passed behind the
			# town: only the break is said (below), never an opening
			if not __front_of(repo, state, code, town, false):
				events.append(RegimentNews.of_supply(RegimentNews.OPENED, code, town))
		var route := road_px(repo, state, code, town)
		var cut := siege_cut(repo, state, code, route)
		if cut == null:
			if foes == null:
				foes = Foes.of(repo, state)   # nobody moves while the wagons roll
			cut = _cut_point(repo, state, route, foes)
		if cut != null:
			if ln.state != CUT:
				var at := MapCoords.pack_to_metres(repo, cut.at)
				ln.cut_x_m = at.x
				ln.cut_y_m = at.y
				ln.cut_by = cut.by
				var news: RegimentNews.Cut = RegimentNews.of_supply(RegimentNews.CUT, code, town)
				news.by = cut.by
				news.place_x_m = at.x
				news.place_y_m = at.y
				news.host = cut.host
				events.append(news)
			ln.state = CUT
			continue
		if __front_of(repo, state, code, town, ln.state == FRONT):
			if ln.state != FRONT:
				ln.state = FRONT
				ln._clear_cut()
				events.append(RegimentNews.of_supply(RegimentNews.FRONT, code, town))
			continue   # broken: no stores, no cartage, as a cut line
		if ln.state == FRONT:
			ln.state = FLOWING
			events.append(RegimentNews.of_supply(RegimentNews.FRONT_CLEARED, code, town))
		if ln.state == CUT:
			ln.state = FLOWING
			ln._clear_cut()
			events.append(RegimentNews.of_supply(RegimentNews.RESTORED, code, town))
		# the road's length and its robbers (the marks and the hazards) read
		# once a line a day
		var km := road_km(repo, route)
		var loss := CampSystem._reduced_supply_loss(repo, state, code, RoadLoss.of(repo, state, code, route).whole(repo, km))
		today.losses[code] = loss
		if __deliver_line(repo, state, code, reg, ln, km, loss, today):
			today.fed[code] = true
	TownStores.sync_metrics(repo, state, Msg.make("world.month.army_supply"))
	MarshalNews.tell(repo, state, events)
	return events


## Low and empty regiments, and supply towns running short, each said when its
## state gets worse and not again until it has recovered (the `supply_warn` mark on
## the regiment, `warned` on the line): it holds `supply_recovered_days` more than
## the days it was warned at. One that lives from hand to mouth, a day's bread one day
## and none the next, is told of once. TickEngine runs it after the host has eaten the day.
## `today` holds what `day_step` found on the roads: nobody has moved since, and a road is dear
## to work out. The road of a line it does not name is worked out here.
static func warn_day(repo: DataRepository, state: GameState, today := SupplyToday.new()) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	var low := int(repo.bal("army_supply_low_days"))
	var margin := int(repo.bal("supply_recovered_days"))
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for c in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null or reg.is_naval:
			continue
		var entry: Regiment = state.force.regiments[code]
		var use := ArmyStores.supply_use(repo, reg, state)
		if use <= 0:
			continue   # it eats nothing: never low, never empty
		var days := ArmyStores.days_in_hand(entry.supplies, use)
		var now := "empty" if entry.supplies <= 0 else ("low" if days < low else "")
		var warned := entry.provisions.supply_warn
		if now == "" and days >= low + margin:
			Regiment.edit_of(state, code).provisions.supply_warn = ""
		elif now != "" and now != warned and warned != "empty":
			Regiment.edit_of(state, code).provisions.supply_warn = now
			out.append(RegimentNews.of_supply(now, code, town_of(state, code)))
	var warn_days := int(repo.bal("supply_warn_town_days"))
	var draw: Dictionary = {}
	var keys: Array = state.march.supply_lines.keys()
	keys.sort()
	for code: String in keys:
		var ln: SupplyLine = state.march.supply_lines[code]
		if ln.state != FLOWING:
			continue
		var loss := today.losses[code] if today.losses.has(code) else SupplyRoad.of(repo, state, code).loss_permille
		draw[ln.town] = int(draw.get(ln.town, 0)) + month_sent(repo, state, code, ln.rate, loss)
	var towns: Array = draw.keys()
	towns.sort()
	for t: String in towns:
		var holds := TownStores.days_of_stock(state, t, int(draw[t]))
		for code: String in keys:
			var ln: SupplyLine = state.march.supply_lines[code]
			if ln.town != t:
				continue
			var short := holds < warn_days
			if short and ln.warned != "town_low":
				var news: RegimentNews.Lasts = RegimentNews.of_supply(RegimentNews.TOWN_LOW, code, t)
				news.days = holds
				out.append(news)
			var now := "town_low" if short else ("" if holds >= warn_days + margin else ln.warned)
			if now != ln.warned:
				state.march.line_to_write(code).warned = now
	MarshalNews.tell(repo, state, out)
	return out


## A regiment's month, as the marshal writes it down.
class Month:
	var code := ""
	var town := ""             ## the one its line comes from, "" with none
	var rate := 0
	var days := 0              ## of food in hand (ArmyStores.days_in_hand)
	var carry := 0             ## days it can carry
	var km := 0                ## the length of its road
	var loss_permille := 0     ## lost on that road
	var robbers: Array = []    ## who robs it, messages
	var claimed := 0           ## what the marshal says came, units
	var fee := 0               ## cartage, gold
	var buy := 0               ## paid to houses, gold
	var bought := {}           ## house -> units
	var governor := ""
	var skimmed := 0           ## into the governor's own purse, gold


## The month's close (TickEngine.advance): a row per land regiment for the
## marshal's report, the skims banked (Governance.add_skims), the month's
## counters reset. The in-town refills of a regiment's own entry count with
## its line's purchases. The carried remainders (*_milli) are fractions still
## owed, and cross the month.
static func settle_month(repo: DataRepository, state: GameState) -> Array[Month]:
	var rows: Array[Month] = []
	var gov := Governance.governor_of(repo, state, "supply_line")
	var upg := TownStores.units_per_gold(repo)
	var codes: Array = ArmySystem.ordered(repo, state, state.force.regiments.keys())
	for c in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null or reg.is_naval:
			continue
		var entry: Regiment = state.force.regiments[code]
		var ln := line(state, code)
		var use := ArmyStores.supply_use(repo, reg, state)
		# The month's figures: the line's own plus those folded onto the regiment
		# (its refills in town, a line retired mid-month).
		var sum := Regiment.Month.new()
		if ln != null:
			__fold_month(sum, ln)
		var folded := entry.provisions.month
		if folded != null:
			__fold_month(sum, folded)
		var skimmed := TownStores.gold_of_units(repo, sum.m_skim)
		var route := PackedVector2Array() if ln == null else road_px(repo, state, code, ln.town)
		var km := road_km(repo, route)
		var robbed := RoadLoss.of(repo, state, code, route)
		var row := Month.new()
		row.code = code
		row.town = town_of(state, code)
		row.rate = ln.rate if ln != null else 0
		row.days = ArmyStores.days_in_hand(entry.supplies, use)
		row.carry = ArmyStores.carry_of(repo, entry)
		row.km = km
		row.loss_permille = robbed.whole(repo, km)
		row.robbers = robbed.names()
		row.claimed = sum.m_claimed
		row.fee = sum.m_fee
		row.buy = sum.m_buy
		row.bought = sum.m_bought
		row.skimmed = skimmed
		row.governor = gov
		rows.append(row)
		if ln != null:
			ln = state.march.line_to_write(code)
			for k: String in __MONTH_KEYS:
				ln.set(k, 0)
			ln.m_bought = {}
		var month := Regiment.edit_of(state, code).provisions.month
		month.m_drawn = 0
		month.m_arrived = 0
		month.m_claimed = 0
		month.m_fee = 0
		month.m_buy = 0
		# the fraction of a gold not yet banked is still owed, and stays
		month.m_skim = sum.m_skim % upg
		month.m_bought = {}
	Governance.add_skims(state, rows, "supply_line")
	return rows
