extends GutTest
## `kernel.land` (LandAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers by code who
## holds what, where a realm's name stands, and what the king knows of a manor.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel
var mine: String


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [44])
	k.step()
	mine = k.data.resolve_realm("player_realm")


func __edit(edit: Callable) -> void:
	k.post(&"fixture", [edit])
	k.step()


func __foreign_province() -> String:
	for province: String in k.data.provinces:
		var realm := k.land.realm_of(province)
		if realm != "" and realm != mine and not LandMap.of(k.data).begins.manors_of(province).is_empty():
			return province
	return ""


func test_the_answers_are_the_rules_own() -> void:
	var wrong: Array[String] = []
	for town: String in k.data.burgs:
		if k.land.province_of_town(town) != k.state.land.province_of_town(town) \
				or k.land.realm_of_town(town) != k.state.land.realm_of_town(town):
			wrong.append(town)
	var seen := 0
	for held in k.land.holdings():
		seen += held.cells.size()
		for cell in held.cells:
			if held.province != k.state.land.province_of(cell) or held.house != MapManors.owner_of(k.data, k.state, cell):
				wrong.append(str(cell))
	assert_eq(seen, k.data.manors.size(), "each manor once")
	assert_eq(seen, k.data.cells.values().filter(func(c: Dictionary) -> bool: return not MapTerrain.is_water(c)).size(), "all the land")
	assert_eq(wrong, [] as Array[String])
	assert_eq(k.land.crown(), MapManors.crown(k.state))
	assert_eq(k.land.home_province(), MapManors.home_province(k.data, k.state))


## Sold, given back to the house of its province, and annexed into another province: it is in one holding each time.
func test_a_manor_that_was_moved_is_in_its_new_holding() -> void:
	var cell: int = k.data.manors.keys().filter(func(id: int) -> bool: return k.data.manor(id).province_code != "")[0]
	var home := k.data.manor(cell).province_code
	var house := MapManors.province_house(k.data, k.state, home)
	var other := __foreign_province() if __foreign_province() != home else k.land.home_province()
	assert_ne(other, home)
	for row: Array in [["Buyer", home], [house, home], ["Buyer", other]]:
		__edit(func(s: GameState) -> void:
			s.land.give(cell, row[0])
			s.land.join([cell], row[1]))
		var holding := k.land.holdings().filter(func(h: MapManors.Holding) -> bool: return cell in h.cells)
		assert_eq(holding.map(func(h: MapManors.Holding) -> Array: return [h.house, h.province]), [row])


func test_a_province_that_changes_hands_changes_the_answers() -> void:
	var taken := __foreign_province()
	var seat := k.data.provinces[taken].capital_burg
	var key := k.land.border_key()
	assert_ne(k.land.realm_of_town(seat), mine)
	__edit(func(s: GameState) -> void: MapOwnership.set_owner(k.data, s, taken, mine, Msg.make("test")))
	assert_eq(k.land.realm_of(taken), mine)
	assert_eq(k.land.realm_of_town(seat), mine)
	assert_eq(k.land.realm_at(MapTarget.province(taken)), mine)
	assert_true(taken in k.land.provinces_of(mine))
	assert_ne(k.land.border_key(), key)


func test_a_realms_name_stands_on_its_largest_piece() -> void:
	var grounds := k.land.name_grounds()
	assert_true(grounds.has(mine))
	for realm in grounds:
		assert_eq(grounds[realm].centre, MapOwnership.label_anchor(k.data, k.state, realm), realm)
		assert_gt(grounds[realm].px2, 0.0, realm)


## The crown's house bears its own name, and the pack knows it by the one it had.
func test_a_renamed_crown_is_known_to_the_pack_by_its_old_name() -> void:
	var old := k.land.crown()
	assert_eq(k.land.pack_name_of(old), old)
	__edit(func(s: GameState) -> void:
		s.house_was = old
		s.family_name = "Aurel"
		(s.characters["you"] as Character).family_name = "Aurel")
	assert_eq(k.land.crown(), "Aurel")
	assert_eq(k.land.pack_name_of("Aurel"), old)
	assert_eq(k.land.pack_name_of("Nobody"), "Nobody")


func test_the_crowns_people_are_its_provinces_figures() -> void:
	var people := k.land.crown_people()
	assert_eq(people.keys(), MapManors.controlled_provinces(k.data, k.state))
	for province in people:
		assert_eq(people[province].rural, WorldFigures.whole(k.data, k.state, WorldField.people_path(province, "rural_population")))
		assert_gt(people[province].all(), 0, province)


## The king sees the books of the provinces he controls. Of the others, his lords' and foreign, the true people,
## tax and value stay in the kernel.
func test_the_list_of_manors_tells_only_what_the_king_knows() -> void:
	var cell: int = LandMap.of(k.data).begins.manors_of(__foreign_province())[0]
	var realms := k.land.manors()
	var controlled := MapManors.controlled_provinces(k.data, k.state)
	var wrong := realms.rows.filter(func(r: LandAnswers.ManorRow) -> bool:
		return r.full != (r.province in controlled) or r.full != (r.people is int))
	assert_eq(wrong.size(), 0)
	assert_true(realms.rows.any(func(r: LandAnswers.ManorRow) -> bool: return r.full))
	assert_true(realms.rows.any(func(r: LandAnswers.ManorRow) -> bool: return not r.full), "his lords' own")
	assert_gt(realms.crown_tax, 0)
	var all := k.land.manors(true)
	assert_eq(all.rows.size(), k.data.manors.size())
	assert_eq(all.count, all.rows.size())
	var one := k.land.manors(true, k.land.crown())
	assert_eq(one.rows.size(), all.houses[k.land.crown()], "one house's alone")
	assert_eq([one.count, one.houses, one.crown_tax], [all.count, all.houses, all.crown_tax], "counted among them all")
	var found := all.rows.filter(func(r: LandAnswers.ManorRow) -> bool: return r.cell == cell)
	var row: LandAnswers.ManorRow = found[0]
	assert_false(row.full)
	assert_false(row.people is int, "in words")
	assert_eq(row.tax, "")
	assert_eq(row.value, 0.0)
	assert_eq([row.buildings, row.focus], [0, ""], "nor its buildings and work")
	assert_true(all.rows.filter(func(r: LandAnswers.ManorRow) -> bool: return not r.full).all(
		func(r: LandAnswers.ManorRow) -> bool: return r.buildings == 0 and r.focus == ""))


func test_a_road_offer_has_its_price_and_its_gain() -> void:
	var offers := k.land.road_offers()
	assert_eq(offers.map(func(o: LandAnswers.RoadOffer) -> String: return o.province), ProvinceRoads.sites(k.data, k.state) as Array)
	for offer in offers:
		assert_eq(offer.gain, ProvinceRoads.gain_of(k.data, k.state, offer.province))
		assert_eq(offer.price, ProvinceRoads.price_of(k.data, k.state, offer.province))


func test_without_a_reign_the_land_is_the_packs() -> void:
	var land := LandAnswers.new(k.data, func() -> GameState: return null)
	assert_eq(land.crown(), "")
	assert_eq(land.border_key(), 0)
	var town := k.data.capital_of(mine).code
	assert_eq(land.realm_of_town(town), mine)
	assert_true(land.name_grounds().has(mine))
	assert_eq(land.weather_of(k.data.capital_of(mine).province_code, 1), Weather.CLEAR)


## What a sheet of the map is inked from: the works of every town, each manor's province, bare land, the borders.
func test_what_a_map_of_the_land_shows() -> void:
	var town := ""
	for code: String in k.data.burgs:
		assert_eq([k.land.has_walls(code), k.land.works_of(code)],
			[TownWalls.has_walls(k.data, k.state, code), TownWalls.works_of(k.data, k.state, code)], code)
		if town == "" and k.land.works_of(code) == "town":
			town = code
	assert_eq(k.land.new_walls(), [] as Array[String])
	var province: String = k.data.provinces.keys()[0]
	__edit(func(s: GameState) -> void:
		var wall := TownWall.new(town, 1, 100)
		wall.built = wall.days
		s.land.begin_wall(wall)
		s.forage_stripped[province] = 1000000)
	assert_eq(k.land.new_walls(), TownWalls.standing(k.state))
	assert_eq(k.land.has_walls(town), TownWalls.has_walls(k.data, k.state, town))
	assert_eq(k.land.stripped_bare(), [province] as Array[String])
	var cell: int = k.data.manors.keys()[0]
	assert_eq(k.land.province_of_manor(cell), k.state.land.province_of(cell))
	assert_eq(k.land.weather_now(province), Weather.of(k.data, k.state, province, k.state.absolute_day()))
	assert_same(k.land.borders_drawn(), k.land.borders_drawn(), "kept until one moves")
	assert_eq(k.land.borders_drawn().realms(), k.land.borders().realms())


func test_what_is_being_built() -> void:
	assert_eq(k.land.paid_walls(), [] as Array[TownWall])
	var town: String = k.data.burgs.keys()[0]
	__edit(func(s: GameState) -> void:
		s.land.begin_wall(TownWall.new(town, 3, 90))
		s.land.begin_work(ManorWork.new(k.data.manors.keys()[0], "mill")))
	var walls := k.land.paid_walls()
	assert_eq([walls.size(), walls[0].town, walls[0].days], [1, town, 90])
	walls[0].done = 50
	assert_eq(k.state.land.walls()[0].done, 0, "a copy")
	var works := k.land.works_under_way()
	assert_eq(works.size(), k.state.land.works_under_way().size())
	assert_eq(works[-1].to_dict(), k.state.land.works_under_way()[-1].to_dict())
	assert_not_same(works[-1], k.state.land.works_under_way()[-1])
