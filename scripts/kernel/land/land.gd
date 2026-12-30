class_name Land
extends SubjectData
## The land of one reign: its realms, provinces, towns and manors, a tree (Place). `state.land`.
##
## It answers what follows from the tree alone and writes it; what a rule works out from the map's tables (areas, harvests,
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
## The `revision` at which a manor last changed its province: a change key for what goes by the manors of each province and
## not by whose it is, a harvest or a province's people. A conquest leaves it.
var manors_revision := 0
## The places this reign has written since it began, by id.
var changed: Dictionary[int, bool] = {}
## What a save says of the land, until the map is there to read it by: owners_saved, joined_saved.
var waiting_owners: Dictionary = {}
var waiting_joined: Dictionary = {}


# --- As a reign begins ---------------------------------------------------------------

## Puts the map's land under this reign, and on it what its save says has moved. No write: nothing of the reign changes.
func lay(under: LandMap) -> void:
	if map == under:
		return
	var owners := owners_saved()
	var manors_moved := joined_saved()
	var was := revision
	var was_of_manors := manors_revision
	map = under
	realms = under.begins.realms.duplicate()
	provinces = under.begins.provinces.duplicate()
	towns = under.begins.towns.duplicate()
	manors = under.begins.manors.duplicate()
	moved = {}
	changed = {}
	written = []
	rest_is_shared = true
	waiting_owners = {}
	waiting_joined = {}
	var into: Dictionary[int, Array] = {}
	for cell: String in manors_moved:
		if under.manor_ids.has(int(cell)) and under.province_ids.has(manors_moved[cell]):
			into.get_or_add(under.province_ids[manors_moved[cell]], []).append(under.manor_ids[int(cell)])
	for id in into:
		__bring(into[id], id)
	for code: String in owners:
		if under.province_ids.has(code) and (owners[code] == "" or under.realm_ids.has(owners[code])):
			move_province(code, owners[code])
	revision = was
	manors_revision = was_of_manors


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
	var id := __id(map.province_ids if map != null else {}, code)
	return provinces[id - Place.PROVINCE] if id > 0 else null


func town(code: String) -> Town:
	var id := __id(map.town_ids if map != null else {}, code)
	return towns[id - Place.TOWN] if id > 0 else null


func manor(cell: int) -> Manor:
	var id := __id(map.manor_ids if map != null else {}, cell)
	return manors[id - Place.MANOR] if id > 0 else null


## The realm that has the province `code`, "" for none.
func realm_of(code: String) -> String:
	var here := province(code)
	return realms[here.parent - Place.REALM].code if here != null and here.parent != Place.NONE else ""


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
	var here := manor(cell)
	var id := __province_id(here) if here != null else Place.NONE
	return provinces[id - Place.PROVINCE].code if id != Place.NONE else ""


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
	for id in changed:
		if id >= Place.PROVINCE and id < Place.TOWN:   # a manor may have come with its town, and not been written itself
			var here := at(id) as Province
			for cell in here.manors:
				if map.begins.province_of(cell) != here.code:
					out[cell] = here.code
	out.sort()
	return out


## The province the town `code` lies in, "" for no such town.
func province_of_town(code: String) -> String:
	var here := town(code)
	return provinces[here.parent - Place.PROVINCE].code if here != null and here.parent != Place.NONE else ""


## The realm whose land the town stands on, whoever has taken it by arms (MapOwnership.town_holder).
func realm_of_town(code: String) -> String:
	return realm_of(province_of_town(code))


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
	moved[here.id] = true
	if here.parent == to:   # it came back, before this save was written
		return
	__hang(here.id, to)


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
	place.touch()
	changed[id] = true
	return place


# --- Saved, copied, compared -------------------------------------------------------------

## The provinces that changed realm, by code -> the realm's, as a save has them.
func owners_saved() -> Dictionary:
	if map == null:
		return waiting_owners
	var out := {}
	for id in moved:
		out[at(id).code] = realms[at(id).parent - Place.REALM].code if at(id).parent != Place.NONE else ""
	return out


## The manors that joined another province, by cell -> its code, as a save has them.
func joined_saved() -> Dictionary:
	if map == null:
		return waiting_joined
	var out := {}
	var there := joined()
	for cell in there:
		out[str(cell)] = there[cell]
	return out


func save_into(saved: Dictionary) -> void:
	saved["province_owner"] = owners_saved().duplicate()
	saved["manor_province"] = joined_saved().duplicate()


## Kept as the save has it until the map is laid under it.
func load_from(saved: Dictionary) -> void:
	waiting_owners = saved.get("province_owner", {}).duplicate()
	waiting_joined = saved.get("manor_province", {}).duplicate()
	touch()
	manors_revision = revision


func copy() -> SubjectData:
	var out := super() as Land
	out.map = map
	out.realms = realms.duplicate()
	out.provinces = provinces.duplicate()
	out.towns = towns.duplicate()
	out.manors = manors.duplicate()
	out.moved = moved.duplicate()
	out.changed = changed.duplicate()
	out.manors_revision = manors_revision
	out.waiting_owners = waiting_owners
	out.waiting_joined = waiting_joined
	return out


## The places this reign has written: the others are the map's.
func held_records() -> Array:
	return changed.keys().map(at)


func fingerprints(_known := false, _remember := true) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	out["province_owner"] = owners_saved().hash()
	out["manor_province"] = joined_saved().hash()
	return out
