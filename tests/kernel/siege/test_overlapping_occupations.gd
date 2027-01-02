extends GutTest
## A manor near two towns that were both taken by arms (docs/design/MANOR_SYSTEM.md §2): it is the newest occupation's of
## those that stand, and with none left the house's that had it before the first.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var ours := ""
var raider := ""
var neighbour := ""
## Two of the crown's towns, and a manor near both that is neither's own.
var first := ""
var second := ""
var cell := -1
var house := ""   ## whose it is before the war


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	ours = repo.resolve_realm("player_realm")
	raider = repo.resolve_realm("raider_realm")
	neighbour = repo.resolve_realm("neighbor_realm")
	if cell < 0:
		__find_a_pair()
	assert_gt(cell, -1, "the map has such a manor")
	house = MapManors.owner_of(repo, s, cell)


func __find_a_pair() -> void:
	var near: Dictionary[int, String] = {}   # a manor -> the first town it was found near
	for town in TownStores.realm_towns(repo, s):
		for id in s.land.town(town).near:
			var here := s.land.map.cells[id - Place.MANOR]
			if not near.has(here):
				near[here] = town
			elif s.land.province_of_town(near[here]) == s.land.province_of(here) and s.land.province_of_town(town) == s.land.province_of(here):
				first = near[here]
				second = town
				cell = here
				return


func __take(town: String, by: String, from := ours) -> void:
	SiegeSystem._occupy(repo, s, town, by, from, "a test", "")


func __leave(town: String) -> void:
	SiegeSystem._give_back(repo, s, town, Msg.make("order.done"))


func __house_of(realm: String) -> String:
	return MapProvince.house_name_of(repo, repo.capital_of(realm).province_code)


func __owner() -> String:
	return MapManors.owner_of(repo, s, cell)


func test_it_is_the_later_ones_and_the_earlier_ones_again_when_he_leaves() -> void:
	__take(first, raider)
	assert_eq(__owner(), __house_of(raider))
	__take(second, neighbour)
	assert_eq(__owner(), __house_of(neighbour), "the newest that stands")
	__leave(second)
	assert_eq(__owner(), __house_of(raider), "the other stands still")
	__leave(first)
	assert_eq(__owner(), house)


func test_when_the_earlier_one_goes_first_it_comes_home_with_the_later() -> void:
	__take(first, raider)
	__take(second, neighbour)
	var lines := s.country.manor_log.size()
	__leave(first)
	assert_eq(__owner(), __house_of(neighbour))
	assert_false(s.country.manor_log.slice(lines).any(func(line: Change.Entry) -> bool: return int(line.about) == cell), "nothing befell it")
	s = SuiteData.reloaded(s)
	__leave(second)
	assert_eq(__owner(), house, "not to him who was driven out before")


func test_two_towns_of_one_realm_give_it_back_with_the_last() -> void:
	for leaves: Array in [[first, second], [second, first]]:
		before_each()
		__take(first, raider)
		__take(second, raider)
		__leave(leaves[0])
		assert_eq(__owner(), __house_of(raider), "%s stands" % leaves[1])
		__leave(leaves[1])
		assert_eq(__owner(), house)


func test_a_third_side_takes_the_town_from_its_occupier() -> void:
	__take(first, raider)
	__take(first, neighbour, raider)
	assert_eq(s.land.occupied_towns(), [first] as Array[String])
	assert_eq(__owner(), __house_of(neighbour))
	__leave(first)
	assert_eq(__owner(), house, "the raider holds nothing here any more")


## The raider takes a town of the crown's, the neighbour takes it from him, and then he storms it again: it is no town
## of his, and he holds it as he did at first. The crown, whose own it is, wins it back from whoever has it.
func test_only_its_own_realm_wins_a_town_back() -> void:
	__take(first, raider)
	__take(first, neighbour, raider)
	__take(first, raider, neighbour)
	assert_eq(s.land.occupation_of(first).occupier, raider)
	assert_eq(__owner(), __house_of(raider))
	__take(first, ours, raider)
	assert_eq(s.land.occupied_towns(), [] as Array[String])
	assert_eq(__owner(), house)


## The house of the side that takes it had every manor already: none goes over, and the town is his all the same.
func test_a_town_is_occupied_though_no_manor_goes_over() -> void:
	var land := SiegeSystem._taken_cells(repo, s, first)
	for manor: int in land:
		MapManors.set_owner(repo, s, manor, __house_of(raider), "bought", true)
	__take(first, raider)
	assert_eq(s.land.occupation_of(first).occupier, raider)
	assert_eq(MapOwnership.town_holder(repo, s, first), raider)
	__take(first, ours, raider)
	assert_eq(s.land.occupied_towns(), [] as Array[String])
	for manor: int in land:
		assert_eq(MapManors.owner_of(repo, s, manor), __house_of(raider), "they were his before, and stay so")


func test_a_manor_bought_meanwhile_stays_the_buyers() -> void:
	__take(first, raider)
	__take(second, neighbour)
	assert_true(MapManors.set_owner(repo, s, cell, MapManors.crown(s), "bought"))
	__leave(first)
	__leave(second)
	assert_eq(__owner(), MapManors.crown(s))


## The town that is full keeps what it took, whichever of the two it was and whoever leaves the other.
func test_what_passed_for_good_does_not_go_back_with_the_other() -> void:
	for full: String in [first, second]:
		before_each()
		__take(first, raider)
		__take(second, raider)
		var held := s.land.occupation_of(full)
		TownPasses._keep_for_good(s, held)
		s.land.end_occupation(full)
		__leave(second if full == first else first)
		assert_eq(__owner(), __house_of(raider), "%s is his for good" % full)


## The house of old may be a besieger's own: who comes next is told by the order they came in, not by the name.
func test_the_house_of_old_takes_a_town_itself() -> void:
	assert_true(MapManors.set_owner(repo, s, cell, __house_of(raider), "his before the war"))
	__take(first, neighbour)
	__take(second, raider)
	__leave(second)
	assert_eq(__owner(), __house_of(neighbour), "his occupation stands")
	__leave(first)
	assert_eq(__owner(), __house_of(raider))


## Three towns over one manor, two of them one house's. Today's map has such manors, none in the crown's realm, so the third
## town here is given the manor by hand.
func test_three_towns_over_one_manor() -> void:
	var third: String = TownStores.realm_towns(repo, s).filter(func(town: String) -> bool: return not town in [first, second])[0]
	var over := func(by: String) -> void:
		var was := __owner()
		assert_true(MapManors.set_owner(repo, s, cell, __house_of(by), "taken with the third", true))
		s.land.occupy(Occupation.make(third, by, ours, __house_of(by), "", "", s.absolute_day(), {str(cell): was}))
	__take(first, raider)
	__take(second, neighbour)
	over.call(raider)
	__leave(third)
	assert_eq(__owner(), __house_of(neighbour))
	over.call(raider)
	__leave(second)
	assert_eq(__owner(), __house_of(raider))
	__leave(third)
	assert_eq(__owner(), __house_of(raider), "the first stands still")
	__leave(first)
	assert_eq(__owner(), house)


## The first is full while another has the manor: with him gone it is the first's, and stays so when that house leaves a
## town it took in between.
func test_what_passed_while_another_had_it() -> void:
	var third: String = TownStores.realm_towns(repo, s).filter(func(town: String) -> bool: return not town in [first, second])[0]
	s.land.occupy(Occupation.make(third, raider, ours, __house_of(raider), "", "", s.absolute_day(), {str(cell): house}))
	assert_true(MapManors.set_owner(repo, s, cell, __house_of(raider), "taken with the third", true))
	__take(first, raider)
	__take(second, neighbour)
	var held := s.land.occupation_of(first)
	TownPasses._keep_for_good(s, held)
	s.land.end_occupation(first)
	__leave(second)
	assert_eq(__owner(), __house_of(raider))
	__leave(third)
	assert_eq(__owner(), __house_of(raider), "not home again")


## What was bought from the first is none of its any more when it is full: the second gives it back to the buyer.
func test_a_town_that_is_full_keeps_nothing_that_was_bought_from_it() -> void:
	__take(first, raider)
	assert_true(MapManors.set_owner(repo, s, cell, MapManors.crown(s), "bought"))
	__take(second, neighbour)
	TownPasses._keep_for_good(s, s.land.occupation_of(first))
	s.land.end_occupation(first)
	__leave(second)
	assert_eq(__owner(), MapManors.crown(s))


## Forty stories by lot of two towns that three sides take, take from each other and leave: after each step the manor is
## the newest's that stands. The crown, whose own the towns are, frees one that it takes back (SiegeSystem.__wins_back).
func test_any_story_ends_right() -> void:
	seed(5)
	var start := s
	var sides: Array[String] = [raider, neighbour, repo.resolve_realm("empire_realm")]
	for story in 40:
		s = start.copy()
		var standing: Array[Array] = []   # [town, realm], the oldest first
		var told := ""
		for step in 7:
			var town: String = [first, second].pick_random()
			var at := standing.find_custom(func(one: Array) -> bool: return one[0] == town)
			var by: String = ours if at >= 0 and randi() % 4 == 0 else sides.pick_random()
			if at >= 0 and (randi() % 2 == 0 or standing[at][1] == by):
				__leave(town)
				told += " %s is left;" % town
				standing.remove_at(at)
			else:
				__take(town, by, ours if at < 0 else standing[at][1])
				told += " %s takes %s;" % [by, town]
				var frees := by == ours
				if at >= 0:
					standing.remove_at(at)
				if not frees:
					standing.append([town, by])
			if randi() % 4 == 0:
				s = SuiteData.reloaded(s)
			assert_eq(__owner(), house if standing.is_empty() else __house_of(standing.back()[1]), told)
