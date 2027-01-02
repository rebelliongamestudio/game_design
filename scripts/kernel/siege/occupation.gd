class_name Occupation
extends StateRecord
## One occupied town, either side's: Town.occupation (SiegeSystem: a capture). A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read its fields, write it only
## through its methods, on the record Land.occupation_to_write hands out. It ends with
## Land.end_occupation.
##
## `town`; `occupier` and `from` (kingdom codes: who holds it now, who held it before); `house`
## (the house the manors went to); `host` (the capturing host, "" for the crown); `by` (the
## taker in words, a message); `day` (absolute, the capture's); `cells` (manor cell string ->
## the house before); `stores` (the supply units in the town that a foe who occupies it may
## eat: TownStores; 0 for the crown's); `days_held` (the days that count towards the town being its
## holder's for good: TownPasses).

var town := ""
var occupier := ""
var from := ""
var house := ""
var host := ""
var by: Variant = ""
var day := 0
## Manor cell (as a string) -> the house that held it before. Several towns may have taken the same manor: each has here
## the house of the one before it, the first of them the house of old (SiegeSystem.__let_go). Null once the manor was given
## to somebody else, or is another's for good: it goes nowhere as the occupation ends.
var cells: Dictionary = {}
@export_group(_UNLESS_AT_REST)
var stores := 0
var days_held := 0


static func make(town_code: String, side: String, before: String, to_house: String, by_host: String,
		taker: Variant, today: int, houses_before: Dictionary) -> Occupation:
	var o := Occupation.new()
	o.town = town_code
	o.occupier = side
	o.from = before
	o.house = to_house
	o.host = by_host
	o.by = taker
	o.day = today
	o.cells = houses_before.duplicate()
	return o


## The kingdom that occupies manor `cell` (took it with a town and holds it; the first of two),
## "" for none.
static func occupier_of(state: GameState, cell: int) -> String:
	var key := str(cell)
	for id in state.land.occupied:   # by id: it is asked manor by manor
		var occ := state.land.towns[id - Place.TOWN].occupation
		if occ.cells.has(key):
			return occ.occupier
	return ""


## The town `host` holds; else, for a host that has gone on, the one it or a garrison it left took last (a tie to the
## earlier code). null for none.
static func behind(state: GameState, host: String) -> Occupation:
	var best: Occupation = null
	var towns: Array = state.land.occupied_towns()
	towns.sort()
	for town: String in towns:
		var occ: Occupation = state.land.occupation_of(town)
		if occ.host == host:
			return occ
		if occ.host != "" and EnemyHost.parent_of(state, occ.host) == host and (best == null or occ.day > best.day):
			best = occ
	return best


## Who holds which town and manor by occupation, as part of a cache's key.
static func key_of(state: GameState) -> int:
	var held: Array = []
	for town: String in state.land.occupied_towns():
		var occ: Occupation = state.land.occupation_of(town)
		held.append([town, occ.occupier, occ.house, occ.cells.keys()])
	return hash(held)


## The host that holds the town now: a garrison left behind (EnemyGarrison._move_on).
func hand_to(holder: String) -> void:
	touch()
	host = holder


func put_stores(units: int) -> void:
	touch()
	stores = units


## Another day that counts (TownPasses).
func count_day() -> void:
	touch()
	days_held += 1


## The house that held manor `cell` before is `house` from now on: who took it in between is gone.
func now_before(cell: int, house: String) -> void:
	touch()
	cells[str(cell)] = house


## Manor `cell` was given away since: the occupation's end does nothing to it.
func let_go_of(cell: int) -> void:
	touch()
	cells[str(cell)] = null


## The occupations that hold manor `cell` one over the other, as towns, the first to take it first. The last has it.
static func over(state: GameState, cell: int) -> Array[String]:
	var out: Array[String] = []
	for id in state.land.occupied:
		var occ := state.land.towns[id - Place.TOWN].occupation
		if occ.cells.get(str(cell), null) != null:
			out.append(occ.town)
	return out


## Whether the occupation took manor `cell`.
func took_cell(cell: int) -> bool:
	return cells.has(str(cell))


static func from_dict(d: Dictionary) -> Occupation:
	var o := Occupation.new()
	o.read(d)
	return o


func clone() -> Occupation:
	return super() as Occupation
