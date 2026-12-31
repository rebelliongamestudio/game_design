class_name Land
extends SubjectData
## The land of one reign: its realms, provinces, towns and manors, a tree (Place). `state.land`.
##
## It answers what follows from the tree and the places' own data, and writes them; what a rule works out from the map's tables (areas, harvests,
## distances) stays with the rules. A place no reign has written is the map's own, shared by all (LandMap.begins): a copy
## of the state copies four lists, and a write takes a clone.
##
## `lay` puts the map under it, as a campaign begins or is loaded. Asked before that it is an error, never "nobody's".

@export_group(SAVED_BY_HAND)
var map: LandMap
var realms: Array[Realm] = []
var provinces: Array[Province] = []
var towns: Array[Town] = []
var manors: Array[Manor] = []
## Each province that ever changed realm: a save says so of one that came back too.
var moved: Dictionary[int, bool] = {}
# Change keys, each the `revision` at which something of its kind was last written; `revision` itself moves with every day
# of a work, so nothing dear to work out goes by it.
var tree_revision := 0        ## a province changed its realm, or a manor its province
var manors_revision := 0      ## a manor changed its province: what goes by the manors of each and not by whose it is; a conquest leaves it
var houses_revision := 0      ## a manor changed its house
var yields_revision := 0      ## a building, a focus or an idle mark moved: what the manors bring
var roads_revision := 0       ## a province's road was built
var forage_revision := 0      ## a province's land was stripped, or grew again
var held_revision := 0        ## a town was taken by arms or is free again, or its occupation was written
var people_revision := 0      ## the people of a province moved
## The manors that lie in another province than the map's, by cell -> the province's id.
var strayed: Dictionary[int, int] = {}
## The provinces with a road, by id, the first built first.
var roads: Array[int] = []
## The towns taken by arms, by id, the first taken first. Two may have taken the same manor.
var occupied: Array[int] = []
## The towns whose walls a siege left damaged, by id, the first battered first.
var battered: Array[int] = []
# What a day asks hundreds of times of all towns at once, kept as the towns are written: the towns with stores, by id, and
# each town with a regiment in the seat -> the regiment, by code (Town.stock and Town.seat say the same).
var stocked: Array[int] = []
var seated: Dictionary[String, String] = {}
## The places this reign has written since it began, by id.
var changed: Dictionary[int, bool] = {}
## What a save says of the land (KEYS), until the map is there to read it by.
var waiting: Dictionary[String, Dictionary] = {}

## What a save has of the land, each a table by name: the provinces that ever changed realm -> their realm's code; and of
## the manors, by cell, those that joined another province -> its code, those given to a house -> its name, the buildings
## that stand -> their codes, the works, the focus set -> {focus, since}, a workshop's rate where it is not in full, the
## idle buildings -> their codes; and of the towns, by code, the regiment in the seat, the stores, the crown's wall, the
## occupation; and of the provinces, by code, the tick the road was built, how bare the land is, the wealth tier.
const KEYS: Array[String] = ["province_owner", "manor_province", "manor_owner", "manor_buildings", "manor_works", "manor_focus",
	"workshop_rate", "idle_buildings", "town_seat", "town_stock", "town_walls", "wall_damage", "occupations",
	"province_rural", "province_urban", "province_road", "forage_stripped", "wealth_tiers"]
## Which figure of a province each of these tables has, by the name the world ledger has for it.
const OF_PEOPLE: Dictionary[String, String] = {"province_rural": "rural_population", "province_urban": "urban_population"}
const OF_PROVINCES: Array[String] = ["province_road", "forage_stripped", "wealth_tiers"]
const OF_TOWNS: Array[String] = ["town_seat", "town_stock", "town_walls", "wall_damage", "occupations"]
const LISTS: Array[String] = ["town_walls", "wall_damage"]   ## a list in the save: each row names its town
const ENCODED: Array[String] = ["manor_works", "workshop_rate", "town_stock", "town_walls", "wall_damage", "occupations",
	"province_rural", "province_urban", "forage_stripped", "wealth_tiers"]   ## a whole number of these is a word in the save
const REVISIONS: Array[StringName] = [&"revision", &"tree_revision", &"manors_revision", &"houses_revision", &"yields_revision",
	&"held_revision", &"people_revision", &"roads_revision", &"forage_revision"]


# --- As a reign begins ---------------------------------------------------------------

## Puts the map's land under this reign, and on it what its save says has moved. No write: nothing of the reign changes.
func lay(under: LandMap) -> void:
	if map == under:
		return
	var said := tables()
	var was := REVISIONS.map(func(key: StringName) -> int: return get(key))
	map = under
	realms = under.begins.realms.duplicate()
	provinces = under.begins.provinces.duplicate()
	towns = under.begins.towns.duplicate()
	manors = under.begins.manors.duplicate()
	strayed = {}
	moved = {}
	changed = {}
	written = []
	rest_is_shared = true
	waiting = {}
	var into: Dictionary[int, Array] = {}
	var joins: Dictionary = said["manor_province"]
	for cell: String in joins:
		if under.manor_ids.has(int(cell)) and under.province_ids.has(joins[cell]):
			into.get_or_add(under.province_ids[joins[cell]], []).append(under.manor_ids[int(cell)])
	for id in into:
		__bring(into[id], id)
	var owners: Dictionary = said["province_owner"]
	for code: String in owners:
		if under.province_ids.has(code) and (owners[code] == "" or under.realm_ids.has(owners[code])):
			move_province(code, owners[code])
	roads = []
	occupied = []
	battered = []
	stocked = []
	seated = {}
	for key in KEYS.slice(2):
		for code: String in said[key]:
			if key in OF_PEOPLE:
				if under.province_ids.has(code):
					set_people(code, OF_PEOPLE[key], int(said[key][code]))
			elif key in OF_PROVINCES:
				if under.province_ids.has(code):
					__take_in_province(code, key, int(said[key][code]))
			elif key in OF_TOWNS:
				if under.town_ids.has(code):
					__take_in_town(code, key, said[key][code])
			elif under.manor_ids.has(int(code)):
				__take_in(__manor(int(code)), key, said[key][code])
	for i in REVISIONS.size():
		set(REVISIONS[i], was[i])


## What the table `key` of a save says of `here`.
func __take_in(here: Manor, key: String, what: Variant) -> void:
	match key:
		"manor_owner":
			here.house = what
		"manor_buildings":
			here.buildings.assign(what)
		"manor_works":
			for row: Dictionary in what:
				var work := ManorWork.new(int(here.code))
				work.read(row)
				here.works.append(work)
		"manor_focus":
			here.focus = what["focus"]
			here.focus_since = int(what["since"])
		"workshop_rate":
			here.rate = int(what)
		"idle_buildings":
			here.idle.assign(what)


func __take_in_province(code: String, key: String, what: int) -> void:
	match key:
		"province_road":
			build_road(code, what)
		"forage_stripped":
			strip_to(code, what)
		"wealth_tiers":
			__province(code).wealth = what


func __take_in_town(code: String, key: String, what: Variant) -> void:
	match key:
		"town_seat":
			seat_unit(code, what)
		"town_stock":
			stock_to_fill(code).read(what)
		"town_walls":
			var wall := TownWall.new()
			wall.read(what)
			begin_wall(wall)
		"wall_damage":
			var damage := WallDamage.new()
			damage.read(what)
			batter(damage)
		"occupations":
			occupy(Occupation.from_dict(what))


## Whether the map is under it.
func is_laid() -> bool:
	return map != null


func __id(ids: Dictionary, what: Variant) -> int:
	if map == null:
		var why := "the land was asked about %s before the map was laid under it (Land.lay)" % [what]
		push_error(why)
		assert(false, why)
	return ids.get(what, Place.NONE)


# --- What lies where ------------------------------------------------------------------

func province(code: String) -> Province:
	var id: int = map.province_ids.get(code, Place.NONE) if map != null else __id({}, code)
	return provinces[id - Place.PROVINCE] if id > 0 else null


func town(code: String) -> Town:
	var id: int = map.town_ids.get(code, Place.NONE) if map != null else __id({}, code)
	return towns[id - Place.TOWN] if id > 0 else null


func manor(cell: int) -> Manor:
	var id: int = map.manor_ids.get(cell, Place.NONE) if map != null else __id({}, cell)
	return manors[id - Place.MANOR] if id > 0 else null


## The realm that has the province `code`, "" for none.
func realm_of(code: String) -> String:
	var id: int = map.province_ids.get(code, Place.NONE) if map != null else __id({}, code)
	var realm := provinces[id - Place.PROVINCE].parent if id > 0 else Place.NONE
	return realms[realm - Place.REALM].code if realm > 0 else ""


## The provinces of `realm`, in the map's order.
func provinces_of(realm: String) -> Array[String]:
	var out: Array[String] = []
	var id := __id(map.realm_ids if map != null else {}, realm)
	if id != Place.NONE:
		for at in realms[id - Place.REALM].children:
			out.append(provinces[at - Place.PROVINCE].code)
	return out


## The realms that have a province, in the map's order.
func realms_with_land() -> Array[String]:
	var out: Array[String] = []
	for realm in realms:
		if not realm.children.is_empty():
			out.append(realm.code)
	return out


## The province the manor `cell` lies in, "" for the wildlands and for a cell that is no manor.
func province_of(cell: int) -> String:
	var id: int = map.manor_ids.get(cell, Place.NONE) if map != null else __id({}, cell)
	if id <= 0:
		return ""
	var above := manors[id - Place.MANOR].parent
	if above >= Place.TOWN:
		above = towns[above - Place.TOWN].parent
	return provinces[above - Place.PROVINCE].code if above > 0 else ""


## The manors of the province `code`, by cell; of "" those of the wildlands. Read it, never write it.
func manors_of(code: String) -> Array[int]:
	if code == "" and map != null:
		return map.wild.filter(func(cell: int) -> bool: return manor(cell).parent == Place.NONE)
	var here := province(code)
	return here.manors if here != null else [] as Array[int]


## The provinces that ever changed realm, the first to go first, one that came back among them.
func provinces_moved() -> Array[String]:
	var out: Array[String] = []
	for id in moved:
		out.append(at(id).code)
	return out


## The manors that lie in another province than the map's, by cell -> the province they joined.
func joined() -> Dictionary[int, String]:
	var out: Dictionary[int, String] = {}
	for cell in strayed:
		out[cell] = provinces[strayed[cell] - Place.PROVINCE].code
	out.sort()
	return out


## The province the town `code` lies in, "" for no such town.
func province_of_town(code: String) -> String:
	var here := town(code)
	return provinces[here.parent - Place.PROVINCE].code if here != null and here.parent != Place.NONE else ""


## The realm whose land the town stands on, whoever has taken it by arms (MapOwnership.town_holder).
func realm_of_town(code: String) -> String:   # the question a day asks most, a thousand times: one walk up, no call a step
	var id: int = map.town_ids.get(code, Place.NONE) if map != null else __id({}, code)
	var above := towns[id - Place.TOWN].parent if id > 0 else Place.NONE
	var realm := provinces[above - Place.PROVINCE].parent if above > 0 else Place.NONE
	return realms[realm - Place.REALM].code if realm > 0 else ""


## The towns of the province `code`, the largest first, a tie to the earlier code.
func towns_of(code: String) -> Array[String]:
	var out: Array[String] = []
	for id in __towns_in(province(code)):
		out.append(towns[id - Place.TOWN].code)
	return out


## The chief town of the province: the map's while it lies there, else the largest it has left; "" for none.
func seat_of(code: String) -> String:
	var here := province(code)
	if here == null:
		return ""
	var seat: int = map.seats.get(here.id, Place.NONE)
	if seat != Place.NONE and towns[seat - Place.TOWN].parent == here.id:
		return towns[seat - Place.TOWN].code
	var left := __towns_in(here)
	return towns[left[0] - Place.TOWN].code if not left.is_empty() else ""


func __towns_in(here: Province) -> Array[int]:
	var out: Array[int] = []
	if here != null:
		out.assign(here.children.filter(func(id: int) -> bool: return id < Place.MANOR))
		out.sort_custom(func(a: int, b: int) -> bool: return map.rank[a] < map.rank[b])
	return out


func __province_id(here: Manor) -> int:
	return towns[here.parent - Place.TOWN].parent if here.parent >= Place.TOWN else here.parent


# --- What moves ------------------------------------------------------------------------

## Gives the province `code` to `realm`, "" for nobody, with all that lies in it.
func move_province(code: String, realm: String) -> void:
	var here := province(code)
	var to := __id(map.realm_ids, realm)
	assert(to != Place.NONE or realm == "", "no realm %s" % realm)
	if here.parent == to and moved.has(here.id):
		return
	touch()
	tree_revision = revision
	moved[here.id] = true
	if here.parent == to:   # it came back, before this save was written
		return
	__hang(here.id, to)


## The people of the province `code` from now on; `field` is "rural_population" or "urban_population".
func set_people(code: String, field: String, people: int) -> void:
	var here := __province(code)
	if field == "rural_population":
		here.rural = people
	else:
		here.urban = people
	people_revision = revision


## The same figure as it stands, -1 where nothing says.
func people_of(code: String, field: String) -> int:
	var here := province(code)
	if here == null:
		return -1
	return here.rural if field == "rural_population" else here.urban


func __province(code: String) -> Province:
	return __write(__id(map.province_ids, code)) as Province


## The province `code` has a road, built at `tick`.
func build_road(code: String, tick: int) -> void:
	var here := __province(code)
	here.road = tick
	if not here.id in roads:
		roads.append(here.id)
	roads_revision = revision


## The land of the province `code` is stripped to `permille` from now on, 0 for not at all.
func strip_to(code: String, permille: int) -> void:
	var bare := clampi(permille, 0, 1000)
	if province(code).stripped != bare:
		__province(code).stripped = bare
		forage_revision = revision


## The provinces whose land is stripped, in the map's order.
func stripped_provinces() -> Array[String]:
	var out: Array[String] = []
	for here in provinces:
		if here.stripped > 0:
			out.append(here.code)
	return out


## The month's tiers, by province: one that is not among them has none.
func set_wealth(tiers: Dictionary) -> void:
	for here in provinces:
		var tier: int = tiers.get(here.code, Place.NONE)
		if here.wealth != tier:
			__province(here.code).wealth = tier


## Brings the manors `cells` into the province `code`. A town goes with the manor it stands in; a manor hangs under the
## town whose country it is while the two lie in one province, else under its province.
func join(cells: Array, code: String) -> void:
	__bring(cells.map(func(cell: int) -> int: return map.manor_ids[cell]), map.province_ids[code])


func __bring(ids: Array, into: int) -> void:
	var lies: Dictionary[int, int] = {}   # manor -> the province it lies in from now on
	var going: Array[int] = []            # the towns that go with the manor they stand in
	for id: int in ids:
		lies[id] = into
		var home := map.homes[id - Place.MANOR]
		if home != Place.NONE and map.own_manors.get(home, Place.NONE) == id:
			going.append(home)
	for home in going:   # its country is hung anew: what stays behind, and what came here before it
		for id in map.begins.towns[home - Place.TOWN].children:
			if not lies.has(id):
				lies[id] = __province_id(manors[id - Place.MANOR])
	var lay_in: Dictionary[int, int] = {}
	for id in lies:
		lay_in[id] = __province_id(manors[id - Place.MANOR])
	for home in going:
		__hang(home, into)
	touch()
	tree_revision = revision
	manors_revision = revision
	for id in lies:
		var home := map.homes[id - Place.MANOR]
		var here := lies[id]
		__hang(id, home if home != Place.NONE and towns[home - Place.TOWN].parent == here else here)
		if here != lay_in[id]:
			var cell := map.cells[id - Place.MANOR]
			if lay_in[id] != Place.NONE:
				(__write(lay_in[id]) as Province).manors.erase(cell)
			var there := (__write(here) as Province).manors
			there.insert(there.bsearch(cell), cell)
			if map.lay_in.get(cell, Place.NONE) == here:
				strayed.erase(cell)
			else:
				strayed[cell] = here


# --- The manors' own ------------------------------------------------------------------------
# By cell. The rules of who may, what it costs and why stand in MapManors, ManorBuildings, ManorFocus and
# WorkshopSystem, which call these and write the reason down.

func __manor(cell: int) -> Manor:
	return __write(__id(map.manor_ids, cell)) as Manor


## Gives the manor `cell` to `house`.
func give(cell: int, house: String) -> void:
	__manor(cell).house = house
	houses_revision = revision


func raise_building(cell: int, building: String) -> void:
	__manor(cell).buildings.append(building)
	yields_revision = revision


## Takes a building away, and the mark that it stood idle: a new one works from its first day.
func pull_down(cell: int, building: String) -> void:
	var here := __manor(cell)
	here.buildings.erase(building)
	here.idle.erase(building)
	yields_revision = revision


func begin_work(work: ManorWork) -> void:
	__manor(work.cell).works.append(work)


## The work on `building` at `cell`, to write; null for none.
func work_to_write(cell: int, building: String) -> ManorWork:
	if manor(cell).work_at(building) < 0:
		return null
	var here := __manor(cell)
	var work := here.works[here.work_at(building)]
	work.touch()
	return work


func end_work(cell: int, building: String) -> void:
	var here := __manor(cell)
	here.works.remove_at(here.work_at(building))


func set_focus(cell: int, focus: String, tick: int) -> void:
	var here := __manor(cell)
	here.focus = focus
	here.focus_since = tick
	yields_revision = revision


func set_rate(cell: int, rate: int) -> void:
	if manor(cell).rate != rate:
		__manor(cell).rate = rate


## The buildings that stand idle this month, by cell; every other works.
func set_idle(idle: Dictionary[int, Array]) -> void:
	for cell in cells_where(func(here: Manor) -> bool: return not here.idle.is_empty()) + idle.keys():
		if manor(cell).idle != idle.get(cell, [] as Array[String]):
			__manor(cell).idle.assign(idle.get(cell, []))
			yields_revision = revision


## The manors this reign has written for which `is_so` holds, by cell: for what a manor of the map never has, a house of its
## own, a building, a work.
func cells_where(is_so: Callable) -> Array[int]:
	var out: Array[int] = []
	for id in changed:
		if id >= Place.MANOR and is_so.call(manors[id - Place.MANOR]):
			out.append(map.cells[id - Place.MANOR])
	out.sort()
	return out


## The manors with a building on them, by cell.
func built() -> Array[int]:
	return cells_where(func(here: Manor) -> bool: return not here.buildings.is_empty())


## Every work that goes up, by cell, those of a manor in the order begun. Read them, never write them (work_to_write).
func works_under_way() -> Array[ManorWork]:
	var out: Array[ManorWork] = []
	for cell in cells_where(func(here: Manor) -> bool: return not here.works.is_empty()):
		out.append_array(manor(cell).works)
	return out


# --- The towns' own --------------------------------------------------------------------------
# By code. The rules stand in ArmyGround, TownStores, TownWalls and SiegeSystem.

func __town(code: String) -> Town:
	return __write(__id(map.town_ids, code)) as Town


## The towns this reign has written for which `is_so` holds, in the map's order.
func towns_where(is_so: Callable) -> Array[String]:
	var ids: Array[int] = []
	for id in changed:
		if id >= Place.TOWN and id < Place.MANOR and is_so.call(towns[id - Place.TOWN]):
			ids.append(id)
	ids.sort()
	var out: Array[String] = []
	for id in ids:
		out.append(towns[id - Place.TOWN].code)
	return out


## Puts the regiment `unit` in the seat of the town, "" to empty it.
func seat_unit(code: String, unit: String) -> void:
	if town(code).seat == unit:
		return
	__town(code).seat = unit
	if unit == "":
		seated.erase(code)
	else:
		seated[code] = unit


## The towns with stores, in the map's order.
func stocked_towns() -> Array[String]:
	var out: Array[String] = []
	for id in stocked:
		out.append(towns[id - Place.TOWN].code)
	return out


## What all towns together hold of `pool` (TownStock.POOLS).
func stores_of(pool: StringName) -> int:
	var sum := 0
	for id in stocked:
		sum += towns[id - Place.TOWN].stock.get(pool)
	return sum


## The stores of the town, to write, begun empty when it has none.
func stock_to_fill(code: String) -> TownStock:
	var here := __town(code)
	if here.stock == null:
		here.stock = TownStock.new()
		stocked.insert(stocked.bsearch(here.id), here.id)
	here.stock.touch()
	return here.stock


func drop_stock(code: String) -> void:
	if town(code).stock != null:
		var here := __town(code)
		here.stock = null
		stocked.erase(here.id)


func begin_wall(wall: TownWall) -> void:
	__town(wall.town).wall = wall


## The crown's wall round the town, to write; null for none.
func wall_to_write(code: String) -> TownWall:
	if towns.is_empty() or town(code) == null or town(code).wall == null:
		return null
	var here := __town(code)
	here.wall.touch()
	return here.wall


## The crown's walls, in building or standing, the first begun first, of one day by the towns' codes.
func walls() -> Array[TownWall]:
	var out: Array[TownWall] = []
	for code in towns_where(func(here: Town) -> bool: return here.wall != null):
		out.append(town(code).wall)
	out.sort_custom(func(a: TownWall, b: TownWall) -> bool: return a.begun < b.begun or (a.begun == b.begun and a.town < b.town))
	return out


## A siege left `damage` of the town's walls, in place of what was there.
func batter(damage: WallDamage) -> void:
	mend(damage.town)
	var here := __town(damage.town)
	here.damage = damage
	battered.append(here.id)


## The damage to the town's walls, to write; null for none.
func damage_to_write(code: String) -> WallDamage:
	if towns.is_empty() or town(code) == null or town(code).damage == null:
		return null
	var here := __town(code)
	here.damage.touch()
	return here.damage


## The town's walls are whole again.
func mend(code: String) -> void:
	if town(code).damage != null:
		var here := __town(code)
		here.damage = null
		battered.erase(here.id)


## The towns whose walls are damaged, the first battered first.
func battered_towns() -> Array[String]:
	var out: Array[String] = []
	for id in battered:
		out.append(towns[id - Place.TOWN].code)
	return out


## The towns taken by arms, the first taken first.
func occupied_towns() -> Array[String]:
	var out: Array[String] = []
	for id in occupied:
		out.append(towns[id - Place.TOWN].code)
	return out


## Who took the town by arms and holds it now; null while its realm has it, and for no such town. Read it.
func occupation_of(code: String) -> Occupation:
	var here := town(code) if not occupied.is_empty() else null
	return here.occupation if here != null else null


## The occupation `held` begins, in place of one that stands in its town.
func occupy(held: Occupation) -> void:
	var here := __town(held.town)
	here.occupation = held
	if not here.id in occupied:
		occupied.append(here.id)
	held_revision = revision


## The occupation of the town, to write; null for none.
func occupation_to_write(code: String) -> Occupation:
	if occupation_of(code) == null:
		return null
	var here := __town(code)
	here.occupation.touch()
	held_revision = revision
	return here.occupation


func end_occupation(code: String) -> void:
	if occupation_of(code) == null:
		return
	var here := __town(code)
	here.occupation = null
	occupied.erase(here.id)
	held_revision = revision


## The one function that changes who lies in whom: both ways at once.
func __hang(id: int, to: int) -> void:
	var was := at(id).parent
	if was == to:
		return
	if was != Place.NONE:
		__write(was).children.erase(id)
	__write(id).parent = to
	if to != Place.NONE:
		var there := __write(to).children
		there.insert(there.bsearch(id), id)   # by its number, whenever it came: a reign and its save go through them alike


## The place `id`, whatever its kind.
func at(id: int) -> Place:
	return __list(id)[__index(id)]


func __list(id: int) -> Array:
	return manors if id >= Place.MANOR else towns if id >= Place.TOWN else provinces if id >= Place.PROVINCE else realms


@warning_ignore("integer_division")  # a kind is a whole million
static func __index(id: int) -> int:
	return id % Place.REALM


## The place `id` to be written: its own from now on, no longer the map's.
func __write(id: int) -> Place:
	var place := _edit_at(__list(id), __index(id)) as Place
	changed[id] = true
	return place


# --- Saved, copied, compared -------------------------------------------------------------

## What a save says of the land, by KEYS: names, and of the manors only what is not as the map has it. By cell.
func tables() -> Dictionary[String, Dictionary]:
	var out := __of_the_manors()
	if map == null:
		return out
	out["town_seat"].assign(seated)
	for code in stocked_towns():
		out["town_stock"][code] = town(code).stock.to_dict()
	for wall in walls():
		out["town_walls"][wall.town] = wall.to_dict()
	for code in battered_towns():
		out["wall_damage"][code] = town(code).damage.to_dict()
	for code in occupied_towns():
		out["occupations"][code] = town(code).occupation.to_dict()
	return out


## The same but for what the towns have.
func __of_the_manors() -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	for key in KEYS:
		out[key] = waiting.get(key, {})
	if map == null:
		return out
	for id in moved:
		out["province_owner"][at(id).code] = realms[at(id).parent - Place.REALM].code if at(id).parent != Place.NONE else ""
	var there := joined()
	for cell in there:
		out["manor_province"][str(cell)] = there[cell]
	var written_provinces: Array[int] = []
	written_provinces.assign(changed.keys().filter(func(id: int) -> bool: return id >= Place.PROVINCE and id < Place.TOWN))
	written_provinces.sort()
	for id in written_provinces:
		var here := provinces[id - Place.PROVINCE]
		var begun := map.begins.provinces[id - Place.PROVINCE]
		if here.rural != begun.rural:
			out["province_rural"][here.code] = here.rural
		if here.urban != begun.urban:
			out["province_urban"][here.code] = here.urban
	for id in roads:
		out["province_road"][at(id).code] = provinces[id - Place.PROVINCE].road
	for here in provinces:
		if here.stripped > 0:
			out["forage_stripped"][here.code] = here.stripped
		if here.wealth != Place.NONE:
			out["wealth_tiers"][here.code] = here.wealth
	var ids: Array[int] = []
	ids.assign(changed.keys().filter(func(id: int) -> bool: return id >= Place.MANOR))
	ids.sort()
	for id in ids:
		var here := manors[id - Place.MANOR]
		if here.house != "":
			out["manor_owner"][here.code] = here.house
		if not here.buildings.is_empty():
			out["manor_buildings"][here.code] = here.buildings
		if not here.works.is_empty():
			out["manor_works"][here.code] = here.works.map(func(work: ManorWork) -> Dictionary: return work.saved_on_its_manor())
		if here.focus != "":
			out["manor_focus"][here.code] = {"focus": here.focus, "since": here.focus_since}
		if here.rate != Manor.IN_FULL:
			out["workshop_rate"][here.code] = here.rate
		if not here.idle.is_empty():
			out["idle_buildings"][here.code] = here.idle
	return out


func save_into(saved: Dictionary) -> void:
	var said := tables()
	for key in KEYS:
		saved[key] = SavedValues.encode_values(said[key].duplicate(true)) if key in ENCODED else said[key].duplicate(true)
	for key in LISTS:
		saved[key] = (saved[key] as Dictionary).values()


## Kept as the save has it until the map is laid under it.
func load_from(saved: Dictionary) -> void:
	for key in KEYS:
		if key in LISTS:
			waiting[key] = {}
			for row: Dictionary in SavedValues.decode_values(saved.get(key, [])):
				waiting[key][row["town"]] = row
			continue
		var said: Dictionary = saved.get(key, {})
		waiting[key] = SavedValues.decode_values(said) if key in ENCODED else SavedValues.whole(said)
	touch()
	for key in REVISIONS:
		set(key, revision)


func copy() -> SubjectData:
	var out := super() as Land
	out.map = map
	out.realms = realms.duplicate()
	out.provinces = provinces.duplicate()
	out.towns = towns.duplicate()
	out.manors = manors.duplicate()
	out.moved = moved.duplicate()
	out.changed = changed.duplicate()
	out.strayed = strayed.duplicate()
	out.roads = roads.duplicate()
	out.occupied = occupied.duplicate()
	out.battered = battered.duplicate()
	out.stocked = stocked.duplicate()
	out.seated = seated.duplicate()
	out.waiting = waiting
	for key in REVISIONS:
		out.set(key, get(key))
	return out


## The places this reign has written: the others are the map's.
func held_records() -> Array:
	return changed.keys().map(at)


func fingerprints(_known := false, _remember := true) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	var said := __of_the_manors()
	for key in KEYS:
		out[key] = said[key].hash()
	if map == null:   # the records it will be read into, so that laying the map changes no hash
		out["town_stock"] = __hash_of(said["town_stock"].keys(), said["town_stock"].values().map(__read_into.bind(TownStock)))
		out["town_walls"] = __hash_of(said["town_walls"].keys(), said["town_walls"].values().map(__read_into.bind(TownWall)))
		out["wall_damage"] = __hash_of(said["wall_damage"].keys(), said["wall_damage"].values().map(__read_into.bind(WallDamage)))
		out["occupations"] = __hash_of(said["occupations"].keys(), said["occupations"].values().map(__read_into.bind(Occupation)))
		return out
	out["town_seat"] = seated.hash()
	var of := func(id: int) -> Town: return towns[id - Place.TOWN]
	out["town_stock"] = __hash_of(stocked_towns(), stocked.map(func(id: int) -> StateRecord: return of.call(id).stock))
	var up := walls()
	out["town_walls"] = __hash_of(up.map(func(wall: TownWall) -> String: return wall.town), up)
	out["wall_damage"] = __hash_of(battered_towns(), battered.map(func(id: int) -> StateRecord: return of.call(id).damage))
	out["occupations"] = __hash_of(occupied_towns(), occupied.map(func(id: int) -> StateRecord: return of.call(id).occupation))
	return out


static func __read_into(row: Dictionary, record: Script) -> StateRecord:
	var out: StateRecord = record.new()
	out.read(row)
	return out


static func __hash_of(codes: Array, records: Array) -> int:
	return hash([codes, records.map(func(record: StateRecord) -> int: return record.fingerprint())])
