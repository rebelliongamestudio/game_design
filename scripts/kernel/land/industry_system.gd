class_name IndustrySystem
extends RefCounted
## Buildings eat: every standing input building
## (data/economy/building_inputs.csv) is fed from its own manor's units first —
## ManorEconomy.line_of nets them, still the only rounding in the economy — and
## the rest it buys from the LORD's pool of each good (goods_economy.csv `pool`,
## at its `price_gold`) at the month's end; a building whose purchase the pool
## cannot pay stands IDLE the next month (Manor.idle), making and
## eating nothing. plan() is the one function the tick, the card and the LEDGER
## read.

## The reason of a workshop's bought inputs (world.reason.workshop_inputs).
const _REASON := "world.reason.workshop_inputs"

## Every standing building of the LORD's as [cell, code]: only manors the
## crown's own house holds, like WorkshopSystem.cells (a building on another house's manor neither buys nor idles through the
## lord — it works as the pack's economy counts it, eating its own manor's
## units, the holder's affair). Cells ascending, codes sorted — the one
## order the plan and the settlement walk.
static func _buildings(repo: DataRepository, state: GameState) -> Array:
	var out: Array = []
	for cell in state.land.built():
		if not MapManors.is_crowns(repo, state, cell):
			continue
		var codes := state.land.manor(cell).buildings.duplicate()
		codes.sort()
		for code in codes:
			out.append([cell, code])
	return out

## The lord's metric a good's pool is bought from.
static func __pool_metric(pool: String) -> String:
	return "lord_strategic" if pool == "strategic" else "lord_civil"

## What an input building of the lord's needs of a good this month.
class Need:
	extends RefCounted
	var cell := -1
	var code := ""
	var good := ""
	var need := 0
	var own := 0     ## what the manor's own units feed it (own_supply), so a waking building is billed only its shortfall
	var buy := 0     ## the rest
	var gold := 0    ## its price
	var pool := ""   ## the good's: civil or strategic


## What a building's goods of the month cost, by the lord's metric that pays (__pool_metric).
class __Bill:
	extends RefCounted
	var cell := -1
	var code := ""
	var gold: Dictionary[String, int] = {}

	func _init(p_cell: int, p_code: String) -> void:
		cell = p_cell
		code = p_code


## One row per input of every standing input building of the lord's, cell
## then code then the input's file order. Pure.
static func plan(repo: DataRepository, state: GameState) -> Array[Need]:
	var rows: Array[Need] = []
	var own_of: Dictionary = {}  # cell -> own_supply, one line per cell
	for pair: Array in _buildings(repo, state):
		var cell := int(pair[0])
		var code := String(pair[1])
		if not _eats(repo, code):
			continue
		if not own_of.has(cell):
			own_of[cell] = __own_supply(repo, state, cell)
		var fed: Dictionary = (own_of[cell] as Dictionary).get(code, {})
		for inp in repo.manor_buildings[code].inputs:
			var row := Need.new()
			row.cell = cell
			row.code = code
			row.good = inp.good
			row.need = inp.units
			row.own = int(fed.get(inp.good, 0))
			row.buy = row.need - row.own
			row.gold = repo.goods_economy_of(inp.good).worth_of(row.buy)
			row.pool = repo.goods_economy_of(inp.good).pool
			rows.append(row)
	return rows

## Whether a building needs goods to work.
static func _eats(repo: DataRepository, code: String) -> bool:
	return repo.manor_buildings.has(code) and not repo.manor_buildings[code].inputs.is_empty()

## What each input building of a manor is fed from the manor's own units:
## code -> {good: units}. A working building's is its line's `fed`; an idle
## one ate nothing, so its estimate is what the idle line's units could
## give it, min(units, need), taken in the same sorted code order line_of
## eats in — the figure the plan bills against and _missing_of reads.
static func __own_supply(repo: DataRepository, state: GameState, cell: int) -> Dictionary:
	var line := ManorEconomy.line_of(repo, state, cell, state.tick)
	var fed := line.fed
	var left := line.units.duplicate()
	var out: Dictionary = {}
	var standing: Array = ManorBuildings.buildings_of(state, cell)
	standing.sort()
	for code: String in standing:
		if not _eats(repo, code):
			continue
		if fed.has(code):
			out[code] = (fed[code] as Dictionary).duplicate()
			continue
		var eaten: Dictionary = {}
		for inp in repo.manor_buildings[code].inputs:
			var good := inp.good
			var own := mini(int(left.get(good, 0)), inp.units)
			left[good] = int(left.get(good, 0)) - own
			eaten[good] = own
		out[code] = eaten
	return out

## The month's purchase: building by building in the plan's order, each
## pays its whole bill out of the lord's pools, `strategic` and `civil`, or none of it; a building
## its pools cannot pay for idles next month. Says anew
## which stand idle (Land.set_idle), tells of those that worked until now
## (BuildingIdles) and returns the tick's lines, one per pool spent from: [{metric, delta, reason}], whole gold.
static func settle_month(repo: DataRepository, state: GameState, strategic: int, civil: int) -> Array[Change.OfMetric]:
	var left: Dictionary[String, int] = {"lord_strategic": maxi(strategic, 0), "lord_civil": maxi(civil, 0)}
	var spent: Dictionary[String, int] = {"lord_strategic": 0, "lord_civil": 0}
	# Building bills in plan order (a Dictionary keeps insertion order).
	var bills: Dictionary[String, __Bill] = {}
	for row in plan(repo, state):
		var key := "%d|%s" % [row.cell, row.code]
		if not bills.has(key):
			bills[key] = __Bill.new(row.cell, row.code)
		var metric := __pool_metric(row.pool)
		bills[key].gold[metric] = bills[key].gold.get(metric, 0) + row.gold
	var idle: Dictionary[int, Array] = {}
	for key: String in bills:
		var b := bills[key]
		if b.gold.keys().all(func(metric: String) -> bool: return b.gold[metric] <= left[metric]):
			for metric in b.gold:
				left[metric] -= b.gold[metric]
				spent[metric] += b.gold[metric]
		else:
			(idle.get_or_add(b.cell, []) as Array).append(b.code)
	var before := __idle(state)
	state.land.set_idle(idle)
	__tell_newly_idle(repo, state, before)
	var lines: Array[Change.OfMetric] = []
	for metric: String in ["lord_strategic", "lord_civil"]:
		if spent[metric] > 0:
			lines.append(Change.OfMetric.new(metric, -spent[metric], Msg.make(_REASON), true))
	return lines

## Tells of the buildings that stand idle and did not `before`, in cell then code order.
static func __tell_newly_idle(repo: DataRepository, state: GameState, before: Dictionary[int, Array]) -> void:
	var now := __idle(state)
	for cell in now:
		var codes := now[cell]
		codes.sort()
		for code: String in codes:
			if not code in (before.get(cell, []) as Array):
				NewsBus.post(repo, state, BuildingIdles._of(cell, code, _missing_of(repo, state, cell, code)))


## The buildings that stand idle, by cell.
static func __idle(state: GameState) -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	for cell in state.land.cells_where(func(here: Manor) -> bool: return not here.idle.is_empty()):
		out[cell] = state.land.manor(cell).idle.duplicate()
	return out


## The goods a building's own manor cannot feed it, in input order — what
## it must buy, and so what an idle one lacks ("idle: no iron"); the same
## __own_supply figures the plan bills against.
static func _missing_of(repo: DataRepository, state: GameState, cell: int, code: String) -> Array:
	var out: Array = []
	if not _eats(repo, code):
		return out
	var fed: Dictionary = __own_supply(repo, state, cell).get(code, {})
	for inp in repo.manor_buildings[code].inputs:
		if int(fed.get(inp.good, 0)) < inp.units:
			out.append(inp.good)
	return out

## The words for a list of missing goods, a message: "idle: no iron", "idle:
## no tools, iron"; "idle" alone for none (a pool that could not pay for a need
## its manor could partly give).
static func idle_words(missing: Array) -> Dictionary:
	return Msg.make("manor.idle") if missing.is_empty() else Msg.make("manor.idle_missing", {"items": missing})

## The words an idle building wears on its card.
static func idle_text(repo: DataRepository, state: GameState, cell: int, code: String) -> Dictionary:
	return idle_words(_missing_of(repo, state, cell, code))
