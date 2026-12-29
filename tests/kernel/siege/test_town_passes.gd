extends GutTest
## A town held for town_passes_days changes realm with its country, by the same rule for either side (TownPasses).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var ours: String
var raider: String
var term: int


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	s.ai_hosts.clear()
	s.foes.clear()
	ours = repo.resolve_realm("player_realm")
	raider = repo.resolve_realm("raider_realm")
	term = int(repo.bal("town_passes_days"))


## `town` in the hands of `occupier` for `days` that count, its manors his house's.
func __take(town: String, occupier: String, days: int) -> void:
	var house := MapManors.crown(s) if occupier == ours else MapManors.house_name_of(repo, repo.province_of_burg(repo.capital_of(raider).code))
	var from := MapOwnership.town_holder(repo, s, town)
	var cells := {}
	for cell: int in SiegeSystem.taken_cells(repo, s, town):
		cells[str(cell)] = MapManors.owner_of(repo, s, cell)
		MapManors.set_owner(repo, s, cell, house, "test")
	s.occupations[town] = Occupation.make(town, occupier, from, house, "", "a test", s.absolute_day(), cells)
	for i in days:
		s.occupations[town].count_day()


## The first town of `realm` in code order whose land touches `other`'s (`touches`), or does not.
func __town(realm: String, other: String, touches := true) -> String:
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		var province := TownLand.province_of(repo, s, code)
		if MapOwnership.owner_of(repo, s, province) == realm and TownLand.towns_in(repo, s, province).size() > 1 \
				and code != repo.capital_of(realm).code \
				and Annexation.provinces_beside(repo, s, TownPasses.land_of(repo, s, code), other).is_empty() != touches:
			return code
	return ""


func __people(realm: String) -> int:
	var sum := 0
	for province: String in MapOwnership.provinces_of(repo, s, realm):
		sum += RealmEconomy.people_of(repo, s, province)
	return sum


func __day() -> Array[WarNews]:
	var events: Array[WarNews] = []
	TownPasses.settle_day(repo, s, events)
	return events


func test_a_full_town_and_its_country_are_the_takers() -> void:
	for side: Array in [[ours, raider], [raider, ours]]:
		before_each()
		var town := __town(side[0], side[1])
		var home := TownLand.province_of(repo, s, town)
		var others := TownLand.towns_in(repo, s, home).filter(func(t: String) -> bool: return t != town)
		__take(town, side[1], term)
		var land := TownPasses.land_of(repo, s, town)
		var lost := __people(side[0])
		var all := lost + __people(side[1])
		var events := __day()
		assert_eq(events.map(func(e: SiegeNews) -> String: return e.kind), [SiegeNews.PASSED])
		assert_eq(TownLand.realm_of(repo, s, town), side[1])
		assert_eq(MapOwnership.town_holder(repo, s, town), side[1])
		assert_false(s.occupations.has(town), "it is held by arms no longer")
		for cell in land:
			assert_eq(MapOwnership.owner_of(repo, s, MapManors.province_of(repo, cell, s)), side[1])
		for other: String in others:
			assert_eq(TownLand.realm_of(repo, s, other), side[0], "nobody took " + other)
		assert_lt(__people(side[0]), lost, "the people go with their land")
		assert_eq(__people(side[0]) + __people(side[1]), all, "and nobody is lost on the way")


func test_the_last_day_counts_and_a_day_under_siege_does_not() -> void:
	var town := __town(ours, raider)
	__take(town, raider, term - 1)
	var unit: String = Play.land_regiments(repo, 200)[0]
	Play.place(repo, s, unit, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var siege := Siege.new()
	siege.town = town
	siege.attacker = ours
	siege.units.assign([unit])
	s.sieges["s"] = siege
	assert_true(TownPasses.is_besieged(repo, s, town))
	__day()
	assert_eq(TownPasses.days_left(repo, s, town), 1, "a day under siege")
	s.sieges.clear()
	__day()
	assert_true(s.occupations.has(town), "the day is over first")
	__day()
	assert_false(s.occupations.has(town))


func test_land_that_borders_none_of_his_waits_until_some_does() -> void:
	var town := __town(ours, raider, false)
	__take(town, raider, term)
	assert_eq(__day(), [])
	assert_eq(TownLand.realm_of(repo, s, town), ours)
	assert_eq(HeldLand.share_of(repo, s, town), 300, "he has what the months give him, as before")
	for province: String in MapOwnership.provinces_of(repo, s, ours):
		if province != TownLand.province_of(repo, s, town):
			s.province_owner[province] = raider
	__day()
	assert_eq(TownLand.realm_of(repo, s, town), raider)


func test_a_province_goes_whole_with_its_last_town() -> void:
	for province: String in MapOwnership.provinces_of(repo, s, raider):
		var towns := TownLand.towns_in(repo, s, province)
		if towns.size() == 1 and towns[0] != repo.capital_of(raider).code:
			for beside: String in MapManors.province_neighbours(repo)[province]:
				s.province_owner[beside] = ours
			__take(towns[0], ours, term)
			var event: SiegeNews.Passed = __day()[0]
			assert_true(event.whole)
			assert_eq(MapOwnership.owner_of(repo, s, province), ours)
			assert_eq(TownLand.province_of(repo, s, towns[0]), province, "it keeps its name and its bounds")
			return
	fail_test("the pack has no province of one town")


func test_the_rebels_towns_have_their_own_rules() -> void:
	var town := __town(ours, raider)
	__take(town, raider, term)
	s.revolt = Revolt.of("", raider, 1, [] as Array[String], town)
	assert_eq(__day(), [])


func test_a_town_won_back_goes_home() -> void:
	var town := __town(ours, raider)
	var home := TownLand.province_of(repo, s, town)
	__take(town, raider, term)
	__day()
	__take(town, ours, term)
	assert_eq(TownPasses.goes_to(repo, s, town), home)
	__day()
	assert_eq(TownLand.province_of(repo, s, town), home)
	for cell in TownStores.country_of(repo, town):
		assert_eq(MapManors.province_of(repo, cell, s), home, "its whole country is home again")


func test_a_save_from_the_middle_of_the_count_goes_on() -> void:
	__take(__town(ours, raider), raider, 100)
	var town: String = s.occupations.keys()[0]
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(TownPasses.days_left(repo, back, town), term - 100)
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(s))
	for i in term - 100 + 1:
		TownPasses.settle_day(repo, back, [])
		__day()
	assert_eq(TownLand.realm_of(repo, back, town), raider)
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(s), "and plays on alike")


func test_the_king_is_warned_while_there_is_time() -> void:
	__take(__town(ours, raider), raider, term - int(repo.bal("town_passes_warning_days")) - 1)
	assert_eq(__day().map(func(e: SiegeNews) -> String: return e.kind), [SiegeNews.NEAR])
	assert_eq(__day(), [])


func test_a_regiment_whose_home_is_gone_goes_home_to_the_seat() -> void:
	for code: String in s.regiments:
		var row := Units.row(repo, code, s)
		var town := row.camp_town
		if town == "" or TownLand.province_of(repo, s, town) != row.province_code or town == TownLand.seat_of(repo, s, row.province_code):
			continue
		assert_eq(HouseLevies.home_town(repo, s, code), town)
		Annexation.join(repo, s, TownStores.country_of(repo, town), MapOwnership.provinces_of(repo, s, raider)[0], "a test")
		assert_eq(HouseLevies.home_town(repo, s, code), TownLand.seat_of(repo, s, row.province_code))
		return
	fail_test("no regiment has its camp in a town that is not its province's seat")
