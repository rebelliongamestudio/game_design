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


## The order menu greys a siege with the refusal, or gives the order as it is handed out.
func test_a_siege_to_be_ordered() -> void:
	var player := siege.repo.resolve_realm("player_realm")
	var wrong: Array[String] = []
	for town: String in siege.repo.burgs:
		if sieges.can_besiege(town) != ArmySieges.can_besiege(siege.repo, siege.state, player, town):
			wrong.append(town)
		elif sieges.can_besiege(town) and not ArmyTasks._known_town(siege.repo, siege.state, town) \
				and sieges.refusal([siege.near], town) != ArmySieges.unknown_refusal(siege.repo, siege.state, town):
			wrong.append(town)
	assert_eq(wrong, [] as Array[String])
	assert_true(sieges.can_besiege(siege.town))
	assert_eq(sieges.refusal([siege.near], siege.town), Msg.ok())
	var order := sieges.order_for([siege.near, siege.far], siege.town)
	assert_eq(order.params, ArmySieges.order_for(siege.repo, siege.state, [siege.near, siege.far], siege.town).params)


func test_without_a_reign_there_is_no_siege() -> void:
	var none := SiegeAnswers.new(siege.repo, func() -> GameState: return null)
	assert_false(none.is_ours(siege.town))
	assert_eq(none.commander_of(siege.town), "")
	assert_eq(none.town_on_card("burg", siege.town), "")
