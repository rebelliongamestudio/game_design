extends GutTest
## The land's tree (Land, LandMap): what lies where, how it moves, and that a reign pays only for what it moved.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var land: Land


func before_each() -> void:
	repo = SuiteData.repo()
	land = Land.new()
	land.lay(LandMap.of(repo))


## On the real map every place is where the map's tables put it.
func test_it_begins_as_the_map_has_it() -> void:
	for code: String in repo.provinces:
		assert_eq(land.realm_of(code), repo.provinces[code].kingdom_code, code)
	for town: String in repo.burgs:
		assert_eq(land.province_of_town(town), repo.province_of_burg(town), town)
	var by_province: Dictionary[String, Array] = {}
	var cells := repo.manors.keys()
	cells.sort()
	for cell: int in cells:
		assert_eq(land.province_of(cell), repo.manor(cell).province_code, str(cell))
		by_province.get_or_add(repo.manor(cell).province_code, []).append(cell)
	for code: String in repo.provinces:
		assert_eq(Array(land.manors_of(code)), by_province.get(code, []), code)
	for realm: String in repo.kingdoms:
		assert_eq(Array(land.provinces_of(realm)), repo.provinces.keys().filter(func(code: String) -> bool: return repo.provinces[code].kingdom_code == realm), realm)


func test_every_place_names_the_one_above_it_and_is_named_by_it() -> void:
	__check_both_ways()
	seed(7)
	for i in 60:
		__move_something()
	__check_both_ways()


## A town's country is the manors nearer to it than to its province's other towns; what falls with it is what is near.
func test_a_towns_country_and_what_is_near_it() -> void:
	var strangers := 0
	var reign := SuiteData.blank(repo)
	for town in LandMap.begins(repo).towns:
		var country := Array(town.children).map(func(id: int) -> int: return LandMap.of(repo).cells[id - Place.MANOR])
		assert_eq(country, Array(TownStores.country_of(repo, town.code)), town.code)
		strangers += town.near.filter(func(id: int) -> bool:
			return not id in town.children and land.province_of(land.map.cells[id - Place.MANOR]) == land.province_of_town(town.code)).size()
		assert_eq(__falls(town), SiegeSystem._taken_cells(repo, reign, town.code), "what falls with %s" % town.code)
	assert_eq(strangers, 100, "of today's map: near one town, another's country")


func test_a_town_goes_with_its_manor_and_its_country_is_hung_anew() -> void:
	var town := __a_town_with_country()
	var from := land.province_of_town(town.code)
	var to: String = repo.provinces.keys().filter(func(code: String) -> bool: return code != from)[0]
	var own: int = land.map.cells[land.map.own_manors[town.id] - Place.MANOR]
	land.join([own], to)
	assert_eq(land.province_of_town(town.code), to)
	for id in land.map.towns[town.id - Place.TOWN].children:
		var cell: int = land.map.cells[id - Place.MANOR]
		if cell != own:
			assert_eq(land.province_of(cell), from, "what stays behind lies where it lay")
			assert_eq(land.manor(cell).parent, land.province(from).id, "under its province, for its town is gone")
	land.join([own], from)
	for id in land.map.towns[town.id - Place.TOWN].children:
		assert_eq(land.at(id).parent, town.id, "the town is back, and has its country again")
	__check_both_ways()


func test_a_copy_goes_its_own_way() -> void:
	var other := land.copy() as Land
	var province: String = repo.provinces.keys()[0]
	var realm: String = repo.kingdoms.keys().filter(func(code: String) -> bool: return code != land.realm_of(province))[0]
	var was := land.realm_of(province)
	other.move_province(province, realm)
	assert_eq(other.realm_of(province), realm)
	assert_eq(land.realm_of(province), was)
	assert_eq(LandMap.begins(repo).realm_of(province), was, "nor is the map written")
	assert_lt(other.changed.size(), 5, "three places were written, and no more are its own")


## Two copies of one land, each written its own way, then the one taken over as a commit does, then a copy of that: nothing
## one of them moves is seen in another, in a tree's list or in a province's.
func test_two_copies_share_nothing_they_write() -> void:
	seed(5)
	for i in 10:
		__move_something()
	var of_all := func(lands: Array) -> Array: return lands.map(func(one: Land) -> int: return __whole(one))
	var one := land.copy() as Land
	var two := land.copy() as Land
	var kept := land
	var was := __whole(kept)
	assert_eq(of_all.call([one, two]), [was, was])
	var ends: Array[int] = []
	for other: Land in [one, two]:
		land = other
		for i in 15:
			__move_something()
		ends.append(__whole(other))
	land = kept
	assert_eq(of_all.call([kept, one, two]), [was] + ends)
	assert_ne(ends[0], ends[1])
	kept.take_over(one)
	var next := kept.copy() as Land
	land = next
	for i in 15:
		__move_something()
	land = kept
	assert_eq(of_all.call([kept, two]), ends, "a copy of what was committed goes its own way too")
	var again := Land.new()
	var saved := {}
	next.save_into(saved)
	again.load_from(JSON.parse_string(JSON.stringify(saved)))
	again.lay(LandMap.of(repo))
	assert_eq(again.tables(), next.tables())
	for code: String in repo.provinces:
		assert_eq([again.realm_of(code), again.manors_of(code), again.towns_of(code)], [next.realm_of(code), next.manors_of(code), next.towns_of(code)], code)


## A hash of every place, field by field.
static func __whole(one: Land) -> int:
	return hash([one.realms, one.provinces, one.towns, one.manors].map(func(list: Array) -> Array:
		return list.map(func(place: Place) -> Array: return [place.fingerprint(), (place as Province).manors.duplicate() if place is Province else []])))


## What a call of the land hands out: a place, or the list of a province's manors.
const HANDED := "\\.land\\.(?:province|town|manor|at|manors_of|works_under_way)\\((?:[^()\\n]|\\([^()\\n]*\\))*\\)"
const WRITTEN := "(?:\\.\\w+|\\[[^\\]\\n]*\\])+\\s*(?:[-+*/|]?=)(?!=)"
const CHANGED := "(?:\\.\\w+)*\\.(?:append|append_array|push_back|push_front|insert|erase|remove_at|clear|assign|sort|sort_custom|pop_\\w+|resize|fill|reverse|shuffle)\\("


## Land alone writes a place. The seal of a step sees a write past it only where it changes what a save says, and a place no
## reign has written is every reign's.
func test_nobody_writes_what_the_land_hands_out() -> void:
	for path: String in SourceCode.scripts():
		if not path.begins_with("res://scripts/kernel/land/land"):
			assert_eq(__written(SourceCode.of(path)), [] as Array[String], "%s: Land.move_province and Land.join write the land" % path)
	for line: String in ["state.land.province(p).parent = 3", "s.land.manors_of(f(q)).pop_back()", "s.land.town(t).near[0] = 1", "s.land.at(id).children.append(4)", "s.land.works_under_way()[0].done = 3", "s.land.manor(c).buildings.erase(b)", "s.land.town(t).stock.crown = 3",
			"func f() -> void:\n\tvar here := state.land.manor(c)\n\there.parent = 1\n", "func f() -> void:\n\tvar all := s.land.manors_of(p)\n\tall.sort()\n"]:
		assert_eq(__written(line).size(), 1, line)
	for line: String in ["if s.land.province(p).parent == 3:", "s.land.manors_of(p).size()", "var n := s.land.manors_of(p).duplicate()",
			"func f() -> void:\n\tvar all := s.land.manors_of(p)\n\tif all.is_empty():\n\t\treturn\n"]:
		assert_eq(__written(line).size(), 0, line)


static func __written(code: String) -> Array[String]:
	var out: Array[String] = []
	for kind: String in [WRITTEN, CHANGED]:
		for m in RegEx.create_from_string(HANDED + kind).search_all(code):
			out.append(m.get_string())
	for body in code.replace("\nstatic func ", "\nfunc ").split("\nfunc "):
		for held in RegEx.create_from_string("\\bvar (\\w+)[^=\\n]*=[^\\n]*%s[ \\t]*(?=\\n|$)" % HANDED).search_all(body):
			for kind: String in [WRITTEN, CHANGED]:
				for m in RegEx.create_from_string("(?<![\\w.])%s%s" % [held.get_string(1), kind]).search_all(body.substr(held.get_end())):
					out.append(m.get_string())
	return out


## A map and the land it begins with are gone once the repository has let them go: two that held each other would stay for good.
func test_a_map_nobody_has_is_freed() -> void:
	var other := SuiteData.repo()
	other.balance["test_variant"] = 1   # a map of its own, not the one the suite shares
	var map: WeakRef = weakref(LandMap.of(other))
	var begins: WeakRef = weakref(LandMap.begins(other))
	assert_eq(LandMap.begins(other).map, map.get_ref())
	other.derived_cache.drop(&"land_map")
	assert_null(begins.get_ref())
	assert_null(map.get_ref())


## The map's own lists refuse a write, and a reign that has written a place has lists of its own.
func test_what_the_map_says_cannot_be_written() -> void:
	var map := LandMap.of(repo)
	for list: Array in [map.realms, map.provinces, map.towns, map.manors]:
		assert_true(list.is_read_only())
		assert_true(list.all(func(place: Place) -> bool: return place.children.is_read_only()))
	assert_true(map.provinces.all(func(province: Province) -> bool: return province.manors.is_read_only()))
	assert_true(map.towns.all(func(town: Town) -> bool: return town.near.is_read_only()))
	assert_true(map.manors.all(func(manor: Manor) -> bool:
		return manor.buildings.is_read_only() and manor.works.is_read_only() and manor.idle.is_read_only()))
	for i in 5:
		__move_something()
	assert_true(land._held_records().all(func(place: Place) -> bool: return not place.children.is_read_only()))


## A save has the names of what moved, and gives the same land back, laid at once or after it was saved again.
func test_a_save_gives_it_back() -> void:
	seed(11)
	for i in 40:
		__move_something()
	var saved := {}
	land.save_into(saved)
	assert_eq(saved.keys(), Land.KEYS)
	var loaded := Land.new()
	loaded.load_from(saved)
	var again := {}
	loaded.save_into(again)
	assert_eq(again, saved, "before the map is there")
	assert_eq(loaded.fingerprints(), land.fingerprints())
	loaded.lay(LandMap.of(repo))
	assert_eq(loaded.fingerprints(), land.fingerprints(), "and after")
	for i in land.manors.size():
		assert_eq(loaded.manors[i].parent, land.manors[i].parent, land.manors[i].code)
	for list: Array in [land.realms, land.provinces, land.towns]:
		for place: Place in list:
			assert_eq(loaded.at(place.id).children, place.children, "%s: in one order, whatever came when" % place.code)
	for code: String in repo.provinces:
		assert_eq(loaded.realm_of(code), land.realm_of(code))
		assert_eq(loaded.manors_of(code), land.manors_of(code))


## What falls with `town` the day it is taken: the near manors that lie in its province, and its own.
func __falls(town: Town) -> Array:
	return town.near.map(func(id: int) -> int: return land.map.cells[id - Place.MANOR]).filter(func(cell: int) -> bool:
		return land.province_of(cell) == land.province_of_town(town.code) or land.map.own_manors[town.id] == land.map.manor_ids[cell])


func __a_town_with_country() -> Town:
	for town in land.towns:
		if town.children.size() > 3 and land.map.own_manors.has(town.id):
			return town
	return null


func __move_something() -> void:
	var codes := repo.provinces.keys()
	__work_a_manor(repo.manors.keys().pick_random())
	__work_a_town(repo.burgs.keys().pick_random())
	if randi() % 2 == 0:
		land.set_people(codes.pick_random(), WorldField.PEOPLE.pick_random(), randi() % 9000)
	__work_a_province(codes.pick_random())
	if randi() % 3 == 0:
		land.move_province(codes.pick_random(), repo.kingdoms.keys().pick_random())
	else:
		var from: String = codes.filter(func(code: String) -> bool: return not land.manors_of(code).is_empty()).pick_random()
		land.join(Array(land.manors_of(from)).slice(0, 1 + randi() % 4), codes.pick_random())


func test_a_save_names_the_people_that_are_not_as_the_map_has_them() -> void:
	var code: String = repo.provinces.keys()[0]
	var begun := land.people_of(code, "rural_population")
	assert_eq(begun, repo.provinces[code].rural_population)
	land.set_people(code, "rural_population", begun + 5)
	assert_eq(land.tables()["province_rural"], {code: begun + 5})
	assert_eq(land.tables()["province_urban"], {})
	assert_eq(LandMap.begins(repo).province(code).rural, begun, "the map stays")
	land.set_people(code, "rural_population", begun)
	assert_eq(land.tables()["province_rural"], {}, "back as it began, nothing to save")


## The same to a town; what it was given goes again a third of the time.
func __work_a_town(town: String) -> void:
	if randi() % 2 == 0:
		land.seat_unit(town, "u%d" % (randi() % 9))
		land.stock_to_fill(town).put("lord", randi() % 500)
	if randi() % 2 == 0:
		land.begin_wall(TownWall.new(town, randi() % 9, 90))
		land.wall_to_write(town).work(4)
		land.batter(WallDamage.new(town, randi() % 900))
		land.damage_to_write(town).work(30, 500)
	if randi() % 2 == 0:
		land.occupy(Occupation.make(town, "a", "b", "Harrow", "", "", randi() % 9, {"1": "Rex"}))
		land.occupation_to_write(town).count_day()
	if randi() % 3 == 0:
		land.seat_unit(town, "")
		land.drop_stock(town)
		land.mend(town)
		land.end_occupation(town)


## The same to a province. A road stays; stripped land may grow again.
func __work_a_province(code: String) -> void:
	if randi() % 2 == 0:
		land.build_road(code, randi() % 40)
	land.strip_to(code, [0, 1 + randi() % 1000].pick_random())
	if randi() % 3 == 0:
		land.set_wealth({code: randi() % 3, repo.provinces.keys().pick_random(): 0})


## One write of each kind to a manor, each half the time.
func __work_a_manor(cell: int) -> void:
	if randi() % 2 == 0:
		land.give(cell, "Harrow")
	if randi() % 2 == 0:
		land.raise_building(cell, "mill")
		land.set_idle({cell: ["mill"]})
	if randi() % 2 == 0:
		land.begin_work(ManorWork.new(cell, "market", randi() % 50, 30))
		land.work_to_write(cell, "market").done = randi() % 9000
	if randi() % 2 == 0:
		land.set_focus(cell, "fish", randi() % 40)
		land.set_rate(cell, 500)


func __check_both_ways() -> void:
	for town in land.towns:   # what is kept of all towns at once says what each says
		assert_eq([land.seated.get(town.code, ""), town.id in land.stocked, town.id in land.occupied, town.id in land.battered],
			[town.seat, town.stock != null, town.occupation != null, town.damage != null], town.code)
	for list: Array in [land.realms, land.provinces, land.towns, land.manors]:
		for place: Place in list:
			assert_same(land.at(place.id), place)
			if place.parent != Place.NONE:
				assert_eq(land.at(place.parent).children.count(place.id), 1, "%s in the one above it" % place.code)
			for id in place.children:
				assert_eq(land.at(id).parent, place.id, "%s in %s" % [land.at(id).code, place.code])
	var strayed: Dictionary[int, int] = {}
	for here in land.provinces:
		assert_eq(here.id in land.roads, here.road != Place.NONE, here.code)
		for cell in here.manors:
			if land.map.lay_in.get(cell, Place.NONE) != here.id:
				strayed[cell] = here.id
	land.strayed.sort()
	strayed.sort()
	assert_eq(land.strayed, strayed, "the manors that lie elsewhere than on the map")
	for province in land.provinces:
		var cells: Array[int] = []
		for cell: int in repo.manors:
			if land.province_of(cell) == province.code:
				cells.append(cell)
		cells.sort()
		assert_eq(province.manors, cells, province.code)
