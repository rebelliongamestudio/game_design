extends GutTest
## `kernel.sieges` (SiegeAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers by a town's
## code whether the crown besieges it and who leads the siege.

const CrownSiege := preload("res://tests/crown_siege.gd")

var siege: CrownSiege
var sieges: SiegeAnswers


func before_each() -> void:
	siege = CrownSiege.new("walls")
	sieges = SiegeAnswers.new(siege.repo, func() -> GameState: return siege.state)


func test_a_town_nobody_besieges() -> void:
	assert_false(sieges.is_ours(siege.town))
	assert_eq(sieges.commander_of(siege.town), "")
	assert_eq(sieges.town_on_card("burg", siege.town), "")


func test_the_crowns_siege_its_leader_and_the_cards_it_is_commanded_from() -> void:
	siege.besiege([siege.near])
	siege.until_open()
	assert_true(sieges.is_ours(siege.town))
	assert_eq(sieges.commander_of(siege.town), siege.near)
	assert_eq(sieges.town_on_card("burg", siege.town), siege.town)
	assert_eq(sieges.town_on_card("army", siege.near), siege.town, "a besieger's own card")
	assert_eq(sieges.town_on_card("army", siege.far), "", "another unit's")
	assert_eq(sieges.town_on_card("province", siege.town), "")


func test_without_a_reign_there_is_no_siege() -> void:
	var none := SiegeAnswers.new(siege.repo, func() -> GameState: return null)
	assert_false(none.is_ours(siege.town))
	assert_eq(none.commander_of(siege.town), "")
	assert_eq(none.town_on_card("burg", siege.town), "")
