class_name Occupation
extends StateRecord
## One occupied town, either side's: GameState.occupations[town] (SiegeSystem: a capture). A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read its fields, write it only
## through its methods, on the record Occupation.edit_of hands out. The occupation ends by
## leaving the table.
##
## `town`; `occupier` and `from` (kingdom codes: who holds it now, who held it before); `house`
## (the house the manors went to); `host` (the capturing host, "" for the crown); `by` (the
## taker in words, a message); `day` (absolute, the capture's); `cells` (manor cell string ->
## the house before); `stores` (the supply units in the town that a foe who occupies it may
## eat: TownStores; 0 for the crown's); `days_held` (the days that count towards the town being its
## holder's for good: TownPasses).

const ALWAYS: Array[String] = ["town", "occupier", "from", "house", "host", "by", "day", "cells"]
const SOMETIMES: Array[String] = ["stores", "days_held"]

var town := ""
var occupier := ""
var from := ""
var house := ""
var host := ""
var by: Variant = ""
var day := 0
## Manor cell (as a string) -> the house that held it before.
var cells: Dictionary = {}
var stores := 0
var days_held := 0


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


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


## Occupation of `town_code`, to be written (StateRecord.edit).
static func edit_of(state: GameState, town_code: String) -> Occupation:
	return edit(state.occupations, town_code) as Occupation


## The kingdom that occupies manor `cell` (took it with a town and holds it, GameState.occupations),
## "" for none.
static func occupier_of(state: GameState, cell: int) -> String:
	var key := str(cell)
	for town: String in state.occupations:
		if state.occupations[town].cells.has(key):
			return state.occupations[town].occupier
	return ""


## The town `host` holds; else, for a host that has gone on, the one it or a garrison it left took last (a tie to the
## earlier code). null for none.
static func behind(state: GameState, host: String) -> Occupation:
	var best: Occupation = null
	var towns: Array = state.occupations.keys()
	towns.sort()
	for town: String in towns:
		var occ: Occupation = state.occupations[town]
		if occ.host == host:
			return occ
		if occ.host != "" and HostMind.parent_of(state, occ.host) == host and (best == null or occ.day > best.day):
			best = occ
	return best


## Who holds which town and manor by occupation, as part of a cache's key.
static func key_of(state: GameState) -> int:
	var held: Array = []
	for town: String in state.occupations:
		var occ: Occupation = state.occupations[town]
		held.append([town, occ.occupier, occ.house, occ.cells.keys()])
	return hash(held)


## The host that holds the town now: a garrison left behind (EnemyGarrison.move_on).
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


## Whether the occupation took manor `cell`.
func took_cell(cell: int) -> bool:
	return cells.has(str(cell))


static func from_dict(d: Dictionary) -> Occupation:
	var o := Occupation.new()
	o.read(d)
	return o


func clone() -> Occupation:
	return super() as Occupation
