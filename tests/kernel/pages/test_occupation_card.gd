extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## What the card of a town taken by arms says (OccupationCard), whichever side took it.

const OURS: Array[String] = ["taken_since", "taken_from", "taken_garrison", "taken_walls", "taken_stores", "taken_brings", "taken_term", "taken_kept"]

var siege: CrownSiege


## The king's men walk into a walled town that nobody defends.
func __take() -> void:
	siege = CrownSiege.new("walls")
	siege.repo.town_militia.clear()
	Play.place(siege.repo, siege.state, siege.near, Play.town_m(siege.repo, siege.town), ArmySystem.ORDER_GARRISON)
	SiegeOpening.open_units(siege.repo, siege.state, siege.town, siege.repo.resolve_realm("player_realm"), [siege.near], "task_test")
	HostSieges.settle_day(siege.repo, siege.state, [])
	assert_true(siege.state.land.occupation_of(siege.town) != null, "taken")


func __said(repo: DataRepository, state: GameState, card: FactCard) -> Array:
	return card.facts.filter(func(f: FactCard.Fact) -> bool: return f.code.begins_with("taken_")).map(
		func(f: FactCard.Fact) -> String:
			assert_ne(Words.text(NameAnswers.of(repo, state), f.text), "")
			return f.code)


func test_a_town_the_crown_has_taken_reads_as_its_own() -> void:
	__take()
	var repo := siege.repo
	var state := siege.state
	assert_ne(state.land.realm_of(repo.province_of_burg(siege.town)), repo.resolve_realm("player_realm"), "the land is theirs yet")
	var card := MapCards.burg_card(repo, state, siege.town)
	assert_eq(__said(repo, state, card), OURS)
	assert_eq(Msg.key_of(card.subtitle), "map.within_ours")
	assert_true(card.is_full())
	assert_eq(card.estimates.size(), 0, "no stance and no dash")
	assert_eq(card.fact("population").text, Msg.grouped(repo.burgs[siege.town].population))
	assert_null(card.fact("controlled_by"))
	assert_false(card.actions.any(func(o: OrderOffer) -> bool: return o.request.action_code == "SPY_SEND"))
	assert_eq(card.fact("taken_since").text["params"]["day"], state.absolute_day() - state.land.occupation_of(siege.town).day + 1)
	assert_eq(card.fact("taken_garrison").text, Msg.make("card.taken.garrison",
		{"n": 1, "men": Msg.grouped(ArmySystem.fit_count(repo, state, siege.near))}))
	assert_eq(Msg.key_of(card.fact("taken_walls").text), "card.taken.walls.walls")


## What the card says keeps the town is what does: the day the last of them is gone, so is the town.
func test_it_is_lost_when_nobody_holds_it() -> void:
	__take()
	Play.place(siege.repo, siege.state, siege.near, Play.town_m(siege.repo, siege.town) + Vector2i(90000, 0), ArmySystem.ORDER_GARRISON)
	assert_eq(SiegeSystem.holders_of(siege.repo, siege.state, siege.town), [] as Array[String])
	siege.day()
	assert_false(siege.state.land.occupation_of(siege.town) != null)
	assert_eq(__said(siege.repo, siege.state, MapCards.burg_card(siege.repo, siege.state, siege.town)), [])


## The day a war's end gives the land to the crown, the town is no conquest any longer.
func test_a_town_whose_land_is_ours_is_no_occupation() -> void:
	__take()
	MapOwnership.set_owner(siege.repo, siege.state, siege.repo.province_of_burg(siege.town), siege.repo.resolve_realm("player_realm"), "a test")
	var card := MapCards.burg_card(siege.repo, siege.state, siege.town)
	assert_eq(__said(siege.repo, siege.state, card), [])
	assert_eq(Msg.key_of(card.subtitle), "map.within")


## A province's card, and the next town's, know no more than before.
func test_only_the_town_itself_is_known() -> void:
	__take()
	var repo := siege.repo
	var province := repo.province_of_burg(siege.town)
	assert_eq(Intel.known_level(repo, siege.state, MapTargets.on_map(repo, MapTarget.province(province))), "basic")
	for code: String in repo.burgs:
		if code != siege.town and repo.province_of_burg(code) == province:
			assert_eq(Intel.known_level(repo, siege.state, MapTargets.on_map(repo, MapTarget.burg(code))), "basic", code)


func test_a_town_of_ours_that_the_enemy_holds_says_so() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	var town := repo.capital_of(repo.resolve_realm("player_realm")).code
	var by := Msg.make("siege.host_rebels")
	state.land.occupy(Occupation.make(town, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"), "", "main",
		by, state.absolute_day() - 5, {}))
	var card := MapCards.burg_card(repo, state, town)
	assert_eq(__said(repo, state, card), ["taken_since", "taken_by", "taken_brings", "taken_term"])
	assert_eq(Msg.key_of(card.subtitle), "map.within_theirs")
	assert_null(card.fact("controlled_by"), "whose the province is would read as whose the town is")
	assert_eq(card.fact("taken_since").text["params"]["day"], 6)
	assert_eq(card.fact("taken_by").text, by)
	assert_not_null(card.fact("to_besiege"), "and how to have it back")


func test_a_rebel_town_says_what_it_is_worth_in_the_war() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	state.metrics["peasant_contentment"] = 30.0
	FactionSystem.found(repo, state, "half_brother", "conspiracy", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts._open(repo, state, "half_brother"))
	assert_eq(Msg.key_of(RevoltReport.worth_of(repo, state, state.realm.revolt.seat)), "card.taken.wins")
	var others := Revolts._rebel_lands(repo, state).map(func(p: String) -> String: return repo.provinces[p].capital_burg).filter(
		func(t: String) -> bool: return t != state.realm.revolt.seat)
	assert_gt(others.size(), 0)
	assert_eq(Msg.key_of(RevoltReport.worth_of(repo, state, others[0])), "card.taken.wins_with_others")
	assert_eq(RevoltReport.worth_of(repo, state, repo.capital_of(repo.resolve_realm("player_realm")).code), Msg.ok())
