class_name TownLand
extends RefCounted
## Where a town lies NOW: its province and its realm, which towns a province has and which of them is its seat.
## A town goes where its own manor goes (Annexation, GameState.manor_province), so nothing outside this class
## reads a town's province from the pack, but for what never moves: the start of a reign, the ground, a house's name.
## Read only; no RNG.


## The province `town` lies in, "" for no such town. A null state reads the pack alone.
static func province_of(repo: DataRepository, state: GameState, town: String) -> String:
	if state == null or state.manor_province.is_empty():
		return repo.province_of_burg(town)
	return String(state.manor_province.get(str(MapManors.target_cell(repo, HostMind.KIND_TOWN, town)), repo.province_of_burg(town)))


## The realm whose land `town` stands on, whoever has taken it by arms (that is MapOwnership.town_holder); "" for no
## such town.
static func realm_of(repo: DataRepository, state: GameState, town: String) -> String:
	return MapOwnership.owner_of(repo, state, province_of(repo, state, town)) if repo.burgs.has(town) else ""


## The towns of `province`, the largest first, a tie to the earlier code.
static func towns_in(repo: DataRepository, state: GameState, province: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(repo.burgs.keys().filter(func(town: String) -> bool: return province_of(repo, state, town) == province))
	out.sort_custom(func(a: String, b: String) -> bool:
		var more := repo.burgs[a].population - repo.burgs[b].population
		return more > 0 or (more == 0 and a < b))
	return out


## The country of `town`, its own manor included: what of its province on the map lies nearer to it than to the other
## towns there, and is no other town's own manor. It never changes, so whoever wins the town for good (TownPasses) gets
## the same land. In cell order.
static func country_of(repo: DataRepository, town: String) -> Array[int]:
	var kept := repo.derived_cache.bucket(&"town_land")   # town -> its manors
	if not kept.has(town):
		var towns := towns_in(repo, null, repo.province_of_burg(town))
		for other in towns:
			var none: Array[int] = []
			kept[other] = none
		for cell: int in MapManors.manors_of_province(repo, repo.province_of_burg(town)):
			var own := MapManors.burg_of(repo, cell)
			kept[own if own in towns else TownStores.nearest(repo, MapTerrain.cell_center(repo, repo.cells[cell]), towns)].append(cell)
	return kept[town]


## The chief town of `province`: the pack's while it lies there, else the largest it has left; "" for none.
static func seat_of(repo: DataRepository, state: GameState, province: String) -> String:
	if not repo.provinces.has(province):
		return ""
	var seat := repo.provinces[province].capital_burg
	if repo.burgs.has(seat) and province_of(repo, state, seat) == province:
		return seat
	var left := towns_in(repo, state, province)
	return left[0] if not left.is_empty() else ""
