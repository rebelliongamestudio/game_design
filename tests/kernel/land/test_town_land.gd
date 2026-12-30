extends GutTest
## Where a town lies now (Land): it goes where its own manor goes, and everything that asks whose it is follows.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var ours: String
var theirs: String
## A town of the realm's that is its province's seat and leaves others behind, and the foreign province its land goes to.
var town := ""
var home := ""
var abroad := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	ours = repo.resolve_realm("player_realm")
	theirs = repo.resolve_realm("raider_realm")
	abroad = s.land.provinces_of(theirs)[0]
	for province: String in s.land.provinces_of(ours):
		var seat := s.land.seat_of(province)
		if s.land.towns_of(province).size() > 1 and seat != repo.capital_of(ours).code:
			home = province
			town = seat
			break


func __go() -> void:
	assert_true(Annexation.join(repo, s, [MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)], abroad, "a test", MilitaryCohort.held_by_field(s, s.land.province_of(MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)))))


func test_a_reign_starts_with_the_packs_towns() -> void:
	for code: String in repo.burgs:
		assert_eq(s.land.province_of_town(code), repo.burgs[code].province_code, code)
	for code: String in repo.provinces:
		assert_eq(s.land.seat_of(code), repo.provinces[code].capital_burg, code)
	assert_eq(s.land.province_of_town("no such town"), "")
	assert_eq(s.land.realm_of_town("no such town"), "")


func test_a_town_goes_where_its_manor_goes() -> void:
	__go()
	assert_eq(s.land.province_of_town(town), abroad)
	assert_eq(s.land.realm_of_town(town), theirs)
	assert_true(town in s.land.towns_of(abroad))
	assert_false(town in s.land.towns_of(home))
	assert_eq(LandMap.of(repo).begins.province_of_town(town), home, "with no state, the pack's")


func test_the_largest_town_left_is_the_seat() -> void:
	__go()
	var left := s.land.towns_of(home)
	assert_eq(s.land.seat_of(home), left[0])
	for other in left:
		assert_gte(repo.burgs[left[0]].population, repo.burgs[other].population)


func test_who_holds_the_town_and_feeds_from_it_follows() -> void:
	assert_eq(MapOwnership.town_holder(repo, s, town), ours)
	assert_true(town in TownStores.realm_towns(repo, s))
	__go()
	assert_eq(MapOwnership.town_holder(repo, s, town), theirs)
	assert_false(town in TownStores.realm_towns(repo, s), "it is no supply town of the realm's, the kept list too")
	assert_eq(MarketSystem.kingdom_of_party(repo, s, "burg", town), theirs)
	assert_eq(MapCards.burg_card(repo, s, town).kingdom_code, theirs)
