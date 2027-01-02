class_name LandMap
extends RefCounted
## What the map says of the land, worked out once as it is loaded and the same for every reign: the number of each
## place, the tree a reign begins with, and which town's country a manor is. Kept in the repository's cache, so another
## map has another.

var realm_ids: Dictionary[String, int] = {}
var province_ids: Dictionary[String, int] = {}
var town_ids: Dictionary[String, int] = {}
var manor_ids: Dictionary[int, int] = {}     ## by cell
var cells: Array[int] = []                   ## manor -> its cell, from 0
var homes: Array[int] = []                   ## manor -> the town whose country it is, NONE for no town's, from 0
var own_manors: Dictionary[int, int] = {}    ## town -> the manor it stands in
var lay_in: Dictionary[int, int] = {}       ## by cell -> the province a manor lies in on the map; none for the wildlands
var wild: Array[int] = []                    ## the cells of the manors that lie in no province
var rank: Dictionary[int, int] = {}          ## town -> its place among all towns, the largest first, a tie to the earlier code
var seats: Dictionary[int, int] = {}         ## province -> its chief town on the map
## Every place as a reign finds it, by its number. Never written: a reign takes a copy.
var realms: Array[Realm] = []
var provinces: Array[Province] = []
var towns: Array[Town] = []
var manors: Array[Manor] = []


static func of(repo: DataRepository) -> LandMap:
	return __kept(repo)["map"]


## The land as every reign finds it. Never written. It holds the map and the map does not hold it: two that hold each
## other are never freed.
static func begins(repo: DataRepository) -> Land:
	return __kept(repo)["begins"]


static func __kept(repo: DataRepository) -> Dictionary:
	var kept := repo.derived_cache.bucket(&"land_map")
	if not kept.has("map"):
		var made := LandMap.new()
		made.__build(repo)
		kept["map"] = made
		kept["begins"] = made.__land()
	return kept


## The land of `state`, or the map's where there is no reign yet (a preview, a pack tool).
static func land(repo: DataRepository, state: GameState) -> Land:
	return state.land if state != null else begins(repo)


## The number of the realm `code`; a kingdom that only a province names has one too.
func __realm(code: String) -> int:
	if code == "":
		return Place.NONE
	if not realm_ids.has(code):
		realm_ids[code] = Place.REALM + realms.size()
		realms.append(__named(Realm.new(), realm_ids[code], code))
	return realm_ids[code]


static func __named(place: Place, id: int, code: String) -> Place:
	place.id = id
	place.code = code
	return place


func __build(repo: DataRepository) -> void:
	for code: String in repo.kingdoms:
		__realm(code)
	for code: String in repo.provinces:
		var province := __named(Province.new(), Place.PROVINCE + provinces.size(), code) as Province
		province_ids[code] = province.id
		province.rural = repo.provinces[code].rural_population
		province.urban = repo.provinces[code].urban_population
		province.parent = __realm(repo.provinces[code].kingdom_code)
		if province.parent != Place.NONE:
			realms[province.parent - Place.REALM].children.append(province.id)
		provinces.append(province)
	for code: String in repo.burgs:
		var town := __named(Town.new(), Place.TOWN + towns.size(), code) as Town
		town_ids[code] = town.id
		town.parent = province_ids.get(repo.province_of_burg(code), Place.NONE)
		if town.parent != Place.NONE:
			provinces[town.parent - Place.PROVINCE].children.append(town.id)
		towns.append(town)
	var ids: Array = repo.manors.keys()
	ids.sort()
	cells.assign(ids)
	for i in cells.size():
		var manor := __named(Manor.new(), Place.MANOR + i, str(cells[i])) as Manor
		manor_ids[cells[i]] = manor.id
		manors.append(manor)
	__rank(repo)
	__give_homes(repo)
	__find_near(repo)
	for list: Array in [realms, provinces, towns, manors]:
		StateRecord.hand_out(list)
		for place: Place in list:
			place.children.make_read_only()   # every reign has them until it writes the place: a write past Land is an error
		list.make_read_only()
	for province in provinces:
		province.manors.make_read_only()
	for town in towns:
		town.near.make_read_only()
	for manor in manors:
		manor.buildings.make_read_only()
		manor.works.make_read_only()
		manor.idle.make_read_only()


func __land() -> Land:
	var land := Land.new()
	land.map = self
	land.realms = realms
	land.provinces = provinces
	land.towns = towns
	land.manors = manors
	land.rest_is_shared = true
	return land


func __rank(repo: DataRepository) -> void:
	var codes: Array = repo.burgs.keys()
	codes.sort_custom(func(a: String, b: String) -> bool:
		var more := repo.burgs[a].population - repo.burgs[b].population
		return more > 0 or (more == 0 and a < b))
	for i in codes.size():
		rank[town_ids[codes[i]]] = i
	for code: String in repo.provinces:
		var seat := repo.provinces[code].capital_burg
		if town_ids.has(seat):
			seats[province_ids[code]] = town_ids[seat]


## Every manor under the town whose country it is: its own town's, else the nearest of its province's (a tie to the earlier
## code). One of a province without a town hangs under the province, one of the wildlands under nothing.
func __give_homes(repo: DataRepository) -> void:
	for i in cells.size():
		var code := repo.manor(cells[i]).province_code
		var home := Place.NONE
		if province_ids.has(code):
			var province := provinces[province_ids[code] - Place.PROVINCE]
			var own: int = town_ids.get(repo.manor(cells[i]).burg_code, Place.NONE)
			if own != Place.NONE and not own_manors.has(own):
				own_manors[own] = Place.MANOR + i
			home = own if own in province.children else __nearest(repo, province, cells[i])
			var above: Place = province if home == Place.NONE else towns[home - Place.TOWN]
			manors[i].parent = above.id
			above.children.append(Place.MANOR + i)
			province.manors.append(cells[i])
			lay_in[cells[i]] = province.id
		else:
			wild.append(cells[i])
		homes.append(home)


func __nearest(repo: DataRepository, province: Province, cell: int) -> int:
	var at := MapCoords.cell_center(repo, repo.cells[cell])
	var best := Place.NONE
	var least := INF
	for id in province.children:
		if id < Place.TOWN or id >= Place.MANOR:
			continue
		var town := towns[id - Place.TOWN]
		var away := repo.burgs[town.code].at.distance_squared_to(at)
		if away < least or (away == least and town.code < towns[best - Place.TOWN].code):
			least = away
			best = id
	return best


## The manors near each town (Town.near), by squares of the map as wide as the radius, so that a town looks at nine of them
## and not at every manor.
func __find_near(repo: DataRepository) -> void:
	var radius := int(round(float(repo.balance.get("siege_capture_radius_km", 0.0)) * 1000.0))
	if radius <= 0:
		return
	var places: Array[Vector2i] = []
	var squares: Dictionary[Vector2i, Array] = {}
	for i in cells.size():
		var at := MapCoords.pack_to_metres(repo, MapCoords.cell_center(repo, repo.cells[cells[i]]))
		places.append(at)
		squares.get_or_add(Vector2i(floori(at.x / float(radius)), floori(at.y / float(radius))), []).append(i)
	var towns_own: Dictionary[int, bool] = {}
	for id in own_manors.values():
		towns_own[id] = true
	for town in towns:
		var at := MapCoords.pack_to_metres(repo, repo.burgs[town.code].at)
		var own: int = own_manors.get(town.id, Place.NONE)
		var square := Vector2i(floori(at.x / float(radius)), floori(at.y / float(radius)))
		for x in range(-1, 2):
			for y in range(-1, 2):
				for i: int in squares.get(square + Vector2i(x, y), []):
					var id := Place.MANOR + i
					if id != own and not towns_own.has(id) and (places[i] - at).length_squared() <= radius * radius:
						town.near.append(id)
		if own != Place.NONE:
			town.near.append(own)
		town.near.sort()
