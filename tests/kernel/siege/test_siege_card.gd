extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
## What a besieged town's card says of its siege (MapCards._burg_card).

const SAID: Array[String] = ["besieged_by", "siege_days", "siege_ways", "siege_walls", "siege_ladders"]

var siege: CrownSiege


func before_each() -> void:
	siege = CrownSiege.new("walls")


func _said() -> Array:
	var card := MapCards._burg_card(siege.repo, siege.state, siege.town)
	return SAID.filter(func(code: String) -> bool: return card.fact(code) != null)


func test_a_town_at_peace_says_nothing_of_a_siege() -> void:
	assert_eq(_said(), [])


func test_the_town_the_king_besieges_says_how_it_stands() -> void:
	siege.besiege([siege.near])
	siege.until_open()
	assert_eq(_said(), SAID.slice(0, 4), "no ladders begun")
	var id := Siege.of_town(siege.state, siege.town)
	siege.state.siege.siege_to_write(id)._set_ladders(750)
	var card := MapCards._burg_card(siege.repo, siege.state, siege.town)
	assert_eq(card.fact("besieged_by").text, Msg.make("siege.royal_army"))
	assert_eq(card.fact("siege_walls").text, Msg.make("siege.walls.whole"))
	assert_eq(card.fact("siege_ladders").text, Msg.make("card.siege.ladders", {"percent": 50}))
	siege.state.siege.siege_to_write(id)._set_ladders(1500)
	assert_eq(MapCards._burg_card(siege.repo, siege.state, siege.town).fact("siege_ladders").text, Msg.make("card.siege.ladders_ready"))


func test_a_siege_between_other_realms_is_not_told() -> void:
	siege.besiege([siege.near])
	siege.until_open()
	var others := siege.repo.kingdoms.keys().filter(func(realm: String) -> bool:
		return realm != siege.repo.resolve_realm("player_realm") and realm != siege.repo.resolve_realm("raider_realm"))
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town)).attacker = others[0]
	assert_eq(_said(), [])


func _way() -> String:
	var said := MapCards._burg_card(siege.repo, siege.state, siege.town).fact("to_besiege")
	return Msg.key_of(said.text) if said != null else ""


## An enemy's town says what a siege of it wants next: a spy, his report, then the army.
func test_an_enemys_town_says_what_it_takes_to_besiege_it() -> void:
	assert_eq(_way(), "card.siege.march_there", "the crown has its report")
	siege.state.post.missives.clear()
	assert_eq(_way(), "card.siege.spy_first")
	CourierSystem.dispatch_spy(siege.repo, siege.state, siege.repo.burgs[siege.town].at)
	assert_eq(_way(), "card.siege.spy_rides")
	assert_eq(Msg.key_of(ArmySieges.unknown_refusal(siege.repo, siege.state, siege.town)), "order.refused.task_siege_spy_rides")
	siege.report(siege.town)
	siege.besiege([siege.near])
	siege.until_open()
	assert_eq(_way(), "", "the siege itself is told")


## A realm whose town we besiege is an enemy on the town's card, whatever a spy wrote before the war.
func test_the_besieged_town_is_an_enemys() -> void:
	var at := MapManors.town_point_m(siege.repo, siege.town)
	var spy := SpySystem._report(siege.repo, siege.state, MapCoords.metres_to_pack(siege.repo, at), 900, 0)
	MissiveLog.add(siege.repo, siege.state, spy)
	var stance := func() -> String:
		var card := MapCards._burg_card(siege.repo, siege.state, siege.town)
		return Msg.key_of(card.estimates.filter(func(e: FactCard.Estimate) -> bool: return e.code == "stance")[0].text)
	assert_eq(stance.call(), "diplomacy.stance.neutral")
	siege.besiege([siege.near])
	siege.until_open()
	siege.day()
	assert_eq(stance.call(), "diplomacy.stance.enemy")


## The map marks the siege with the ways into the town and those shut.
func test_the_map_is_told_of_the_siege() -> void:
	var realm := siege.repo.resolve_realm("player_realm")
	assert_eq(BattlePresentation._map_snapshot(siege.repo, siege.state, realm).sieges.size(), 0)
	siege.besiege([siege.near])
	siege.until_open()
	var rings := BattlePresentation._map_snapshot(siege.repo, siege.state, realm).sieges
	assert_eq(rings.size(), 1)
	assert_eq([rings[0].town, rings[0].ways, rings[0].closed], [siege.town, siege.record().entries.size(), siege.record().closed_ways()])


## The map's ring says how many engines stand there, and by whom of those the crown sees.
func test_the_map_is_told_of_the_engines_and_the_besiegers_it_may_see() -> void:
	siege.besiege([siege.near])
	siege.until_open()
	var realm := siege.repo.resolve_realm("player_realm")
	var rings := BattlePresentation._map_snapshot(siege.repo, siege.state, realm).sieges
	assert_eq([rings.size(), rings[0].town, rings[0].engines], [1, siege.town, 0])
	assert_eq(rings[0].besiegers, [siege.near] as Array[String])
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town)).engines_built = 3
	assert_eq(BattlePresentation._map_snapshot(siege.repo, siege.state, realm).sieges[0].engines, 3)
