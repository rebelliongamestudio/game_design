class_name SupplyRoad
extends RefCounted
## A regiment's supply line as it stands, read only: what the cards, the WAR ROOM and the LEDGER say
## of it. The line itself is state (`SupplyLines.line`).

## The month a line will run at today's rate, read by the LEDGER, the audit and the town's card.
class Month:
	extends RefCounted
	## The regiment.
	var code := ""
	## Its line as it stands, never `null`.
	var road: SupplyRoad = null
	## The supplies its town sends in the month (`SupplyLines.month_sent`), and their worth in gold.
	var need := 0
	var paid := 0
	## What reaches the ranks, after the road and the marshal's efficiency and skim.
	var delivered := 0
	## What the marshal says does: the same with nothing skimmed.
	var claimed := 0


## The town that feeds it.
var town := ""
## The line's state: `SupplyLines.ORDERED`, `RIDING`, `FLOWING`, `FRONT`, `CUT`.
var state := ""
var rate := 0
var length_km := 0
## Who robs it on the way.
var robbed: RoadLoss = null
## All that is lost on the way: its length's, its robbers', less what a camp saves.
var loss_permille := 0


## The regiment's line, `null` when it has none.
static func of(repo: DataRepository, p_state: GameState, code: String) -> SupplyRoad:
	var ln := SupplyLines.line(p_state, code)
	if ln == null:
		return null
	var out := along(repo, p_state, code, ln.town, SupplyLines.road_px(repo, p_state, code, ln.town))
	out.state = ln.state
	out.rate = ln.rate
	return out


## The road `route` from `town` to the regiment (SupplyLines.road_px) and what is lost on it, whether or
## not its line runs there.
static func along(repo: DataRepository, p_state: GameState, code: String, p_town: String, route: PackedVector2Array) -> SupplyRoad:
	var out := SupplyRoad.new()
	out.town = p_town
	out.length_km = SupplyLines.road_km(repo, route)
	out.robbed = RoadLoss.of(repo, p_state, code, route)
	out.loss_permille = CampSystem._reduced_supply_loss(repo, p_state, code, out.robbed.whole(repo, out.length_km))
	return out


## One a line, in code order. Memoised by `LedgerResolvers.supply_plan`.
static func months(repo: DataRepository, p_state: GameState) -> Array[Month]:
	var out: Array[Month] = []
	var g := Governance.factors(repo, p_state, "supply_line")
	var eff := int(g["efficiency"])
	var skim := int(g["skim"])
	var codes: Array = p_state.march.supply_lines.keys()
	codes.sort()
	for unit: String in codes:
		if Units.row(repo, unit, p_state) == null:
			continue
		var month := Month.new()
		month.code = unit
		month.road = of(repo, p_state, unit)
		var keep := 1000 - month.road.loss_permille
		month.need = SupplyLines.month_sent(repo, p_state, unit, month.road.rate, month.road.loss_permille)
		month.paid = TownStores.gold_of_units(repo, month.need)
		@warning_ignore("integer_division")
		var skimmed := month.need * skim / 1000
		@warning_ignore("integer_division")
		month.delivered = (month.need - skimmed) * keep / 1000 * eff / 1000
		@warning_ignore("integer_division")
		month.claimed = month.need * keep / 1000 * eff / 1000
		out.append(month)
	return out


## The supply road a regiment is fed along, pack px from its supply town to
## where it stands (the WAR ROOM's ink, the 3D map's line); empty with none.
static func route_px(repo: DataRepository, p_state: GameState, code: String) -> PackedVector2Array:
	var ln := SupplyLines.line(p_state, code)
	if ln == null:
		return PackedVector2Array()
	return SupplyLines.road_px(repo, p_state, code, ln.town)
