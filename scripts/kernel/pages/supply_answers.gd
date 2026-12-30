class_name SupplyAnswers
extends KernelAnswers
## What the kernel answers about the supply lines (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.supply`. A
## view asks by a unit's code and gets a value. Rules inside the kernel go on asking SupplyLines, SupplyRoad and
## the others, which these answers come from.
##
## Which lines flow, are cut or broken is asked for every frame and worked out once a step. A road is searched
## when it is asked for, which is dear: ask when `lines_in` says that the line has changed, or the day has.

## The way from a town to where it is to supply, and what it takes.
class Quote:
	extends RefCounted
	var town := ""
	var route := PackedVector2Array()  ## pack px, the town first
	var km := 0
	var loss_permille := 0  ## what is lost on it: its length's, and its robbers' share
	var wagon_days := 0


# --- The lines as they stand -----------------------------------------------------

## The town that feeds the unit; "" when it has no line.
func town_of(code: String) -> String:
	return SupplyLines.town_of(_state(), code)

## The rate its line runs at; for a unit with none, the one a new line begins with.
func rate_of(code: String) -> int:
	var line := SupplyLines.line(_state(), code)
	return line.rate if line != null else int(_repo.bal("supply_rate_default"))

## The units whose line is in `line_state` (SupplyLines.FLOWING, CUT, FRONT …) in code order, each with its line's
## change key: another number when anything of the line has changed.
func lines_in(line_state: String) -> Dictionary[String, int]:
	return _once(StringName(line_state), func() -> Dictionary[String, int]:
		var out: Dictionary[String, int] = {}
		var state := _state()
		if state == null:
			return out
		var codes := state.march.supply_lines.keys()
		codes.sort()
		for code: String in codes:
			if state.march.supply_lines[code].state == line_state:
				out[code] = state.march.supply_lines[code].fingerprint()
		return out)

## The road a unit is fed along, pack px, its town first; empty when it has no line.
func route_of(code: String) -> PackedVector2Array:
	return SupplyRoad.route_px(_repo, _state(), code)

## Every cut line's road from its town to where its wagons stop, pack px, by its unit (RoadCut.roads).
func cut_roads() -> Dictionary[String, PackedVector2Array]:
	return RoadCut.roads(_repo, _state())


# --- A town to be chosen ---------------------------------------------------------

## Every town of the realm -> Msg.ok() when it may supply the unit where it stands, else why not, a message.
func towns_for(code: String) -> Dictionary[String, Dictionary]:
	return __typed(SupplyLines.mark_ahead(_repo, _state(), code, SupplyLines.eligibility(_repo, _state(), code)))

## The same for units that march together to `dest`, pack px: a town must serve every one of them, now and at the
## march's end; else the first reason met.
func towns_for_march(codes: Array, dest: Vector2) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	for code: String in codes:
		var why := SupplyLines.march_eligibility(_repo, _state(), code, dest)
		for town: String in why:
			if not out.has(town) or (Msg.is_ok(out[town]) and not Msg.is_ok(why[town])):
				out[town] = why[town]
	return out

## Msg.ok() when `town` lies ahead of none of the units, else why it can feed them no longer, a message.
func may_keep(codes: Array, town: String) -> Dictionary:
	for code: String in codes:
		var why: Dictionary = SupplyLines.mark_ahead(_repo, _state(), code, {town: Msg.ok()})[town]
		if not Msg.is_ok(why):
			return why
	return Msg.ok()

## The towns of `why` (towns_for_march) in the order a list shows them: those that may supply first, the nearest
## to the unit by road before the others.
func nearest_first(code: String, why: Dictionary[String, Dictionary]) -> Array[String]:
	var out: Array[String] = []
	out.assign(SupplyLines.rear_order(_repo, _state(), code, why))
	return out


# --- What it would cost -----------------------------------------------------------

## The way from `town` to the unit where it stands.
func quote(code: String, town: String) -> Quote:
	return __quote(code, town, SupplyLines.road_px(_repo, _state(), code, town))

## The way from `town` to `to`, pack px, where the unit is to march; "" for no unit: then nobody robs it.
func quote_to(code: String, town: String, to: Vector2) -> Quote:
	return __quote(code, town, SupplyLines.road_between_px(_repo, town, to))

## About what supplying the unit at `rate` by that way costs a day, in thousandths of a gold.
func day_fee_milli(code: String, rate: int, way: Quote) -> int:
	return SupplyLines.day_fee_milli(_repo, _state(), code, rate, way.km, way.loss_permille)

## The days the town's stores last while it supplies the unit so.
func stock_days(code: String, rate: int, way: Quote) -> int:
	return TownStores.days_of_stock(_state(), way.town,
		SupplyLines.month_sent(_repo, _state(), code, rate, way.loss_permille))


func __quote(code: String, town: String, route: PackedVector2Array) -> Quote:
	var out := Quote.new()
	out.town = town
	out.route = route
	out.km = SupplyLines.road_km(_repo, route)
	var robbed := RoadLoss.of(_repo, _state(), code, route) if code != "" else RoadLoss.new()
	out.loss_permille = robbed.whole(_repo, out.km)
	out.wagon_days = SupplyLines.wagon_days(_repo, out.km)
	return out


static func __typed(why: Dictionary) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	out.assign(why)
	return out
