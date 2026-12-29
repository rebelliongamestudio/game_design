extends GutTest
## Where a town lies now (TownLand): it goes where its own manor goes, and everything that asks whose it is follows.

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
	abroad = MapOwnership.provinces_of(repo, s, theirs)[0]
	for province: String in MapOwnership.provinces_of(repo, s, ours):
		var seat := TownLand.seat_of(repo, s, province)
		if TownLand.towns_in(repo, s, province).size() > 1 and seat != repo.capital_of(ours).code:
			home = province
			town = seat
			break


func __go() -> void:
	assert_true(Annexation.join(repo, s, [MapManors.target_cell(repo, HostMind.KIND_TOWN, town)], abroad, "a test"))


func test_a_reign_starts_with_the_packs_towns() -> void:
	for code: String in repo.burgs:
		assert_eq(TownLand.province_of(repo, s, code), repo.burgs[code].province_code, code)
	for code: String in repo.provinces:
		assert_eq(TownLand.seat_of(repo, s, code), repo.provinces[code].capital_burg, code)
	assert_eq(TownLand.province_of(repo, s, "no such town"), "")
	assert_eq(TownLand.realm_of(repo, s, "no such town"), "")


func test_a_town_goes_where_its_manor_goes() -> void:
	__go()
	assert_eq(TownLand.province_of(repo, s, town), abroad)
	assert_eq(TownLand.realm_of(repo, s, town), theirs)
	assert_true(town in TownLand.towns_in(repo, s, abroad))
	assert_false(town in TownLand.towns_in(repo, s, home))
	assert_eq(TownLand.province_of(repo, null, town), home, "with no state, the pack's")


func test_the_largest_town_left_is_the_seat() -> void:
	__go()
	var left := TownLand.towns_in(repo, s, home)
	assert_eq(TownLand.seat_of(repo, s, home), left[0])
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
