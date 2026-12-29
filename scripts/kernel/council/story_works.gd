class_name StoryWorks
extends RefCounted
## The works that the story of the first month is told about (docs/design/PROLOGUE_ACTS.md §7.1): the
## mill or the granary on the crown's own grain land. Read from the state each time, never kept.

const BUILDINGS: Array[String] = ["granary", "mill"]


## A manor of the crown's and what the story sees there.
class Site extends RefCounted:
	var cell := -1        ## -1 where the crown has no grain land
	var building := ""    ## the mill or granary that stands there or is under way, "" for none
	var stands := false


## The works: one that stands before one under way, then the one begun first, then the grain manor
## with the most people; with nothing begun, that manor alone.
static func site(repo: DataRepository, state: GameState) -> Site:
	var out := Site.new()
	var fields := ManorBuildings.grain_manors(repo, state)
	if fields.is_empty():
		return out
	out.cell = fields[0]
	for cell: int in fields:
		for code in BUILDINGS:
			if ManorBuildings.has_building(state, cell, code):
				return __at(cell, code, true)
	var first := -1
	for cell: int in fields:
		for work in ManorBuildings.works_of(state, cell):
			if work.building in BUILDINGS and (first < 0 or work.start < first):
				first = work.start
				out = __at(cell, work.building, false)
	return out


static func __at(cell: int, building: String, stands: bool) -> Site:
	var out := Site.new()
	out.cell = cell
	out.building = building
	out.stands = stands
	return out


## The land regiments that take the king's orders and stand halted by the works, in code order: within
## `works_men_km` of it. With `arm`, those of that arm alone.
static func men_there(repo: DataRepository, state: GameState, arm := "") -> Array[String]:
	var out: Array[String] = []
	var works := site(repo, state)
	if works.cell < 0:
		return out
	var at := __point(repo, works.cell)
	var reach := int(repo.bal("works_men_km") * 1000.0)
	for code in __men(repo, state, arm):
		if state.regiments[code].order != ArmySystem.ORDER_MARCH and MapCoords.within_m(state.regiments[code].at(), at, reach):
			out.append(code)
	return out


## The regiment the king is shown when he is to send men there: of those of `arm` that take his orders
## the nearest to the works, "" for none.
static func nearest(repo: DataRepository, state: GameState, arm: String) -> String:
	var works := site(repo, state)
	if works.cell < 0:
		return ""
	var at := __point(repo, works.cell)
	var best := ""
	var least := -1
	for code in __men(repo, state, arm):
		var far := (state.regiments[code].at() - at).length_squared()
		if least < 0 or far < least:
			least = far
			best = code
	return best


## What a scene may call the works by: {works_manor} and {works_building}, the params Words reads as a
## manor and a building.
static func words(repo: DataRepository, state: GameState) -> Dictionary:
	var works := site(repo, state)
	if works.cell < 0:
		return {}
	var out := {"works_manor": works.cell}
	if works.building != "":
		out["works_building"] = works.building
	return out


static func __point(repo: DataRepository, cell: int) -> Vector2i:
	return MapManors.target_point_m(repo, HostMind.KIND_MANOR, str(cell))


static func __men(repo: DataRepository, state: GameState, arm: String) -> Array[String]:
	var out: Array[String] = []
	for code: String in state.regiments:
		if HouseMen.is_kings(repo, state, code) and Units.can_fight(repo, state, code) \
				and (arm == "" or Units.arm_of(repo, Units.row(repo, code, state)) == arm):
			out.append(code)
	out.sort()
	return out
