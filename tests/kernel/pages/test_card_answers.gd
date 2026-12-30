extends GutTest
## `kernel.cards` (CardAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the card of a thing is the one its
## own rule makes, to the last fact: what it gives and what it keeps back of foreign land, foreign units and
## the houses, with DEV MODE off and on.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel
var mine: String


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	__run(&"adopt_state", [SuiteData.campaign(k.data, 42)])
	mine = k.data.resolve_realm("player_realm")


func after_each() -> void:
	DevMode.on = false


func __run(kind: StringName, args: Array = []) -> void:
	k.post(kind, args)
	k.step()


## Everything a card holds, the cards and facts within it too, to compare two of them.
static func __held(value: Variant) -> Variant:
	if value is Array:
		return (value as Array).map(__held)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = __held(value[key])
		return out
	if value is Object:
		var out := {}
		for field: Dictionary in (value as Object).get_property_list():
			if int(field["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out[field["name"]] = __held((value as Object).get(field["name"]))
		return out
	return value


func __same(target: MapTarget, by_rule: Variant, what: String) -> void:
	assert_eq(__held(k.cards.card_of(target)), __held(by_rule), what)


## One of the crown's and one of another realm's among `codes`, by `realm_of`.
func __one_of_each(codes: Array, realm_of: Callable) -> Array:
	var ours: Array = codes.filter(func(code: Variant) -> bool: return realm_of.call(code) == mine)
	var theirs: Array = codes.filter(func(code: Variant) -> bool: return realm_of.call(code) not in [mine, ""])
	assert_gt(ours.size(), 0)
	assert_gt(theirs.size(), 0)
	return [ours[0], theirs[0]]


func test_every_card_is_its_rules_own() -> void:
	var data := k.data
	for dev: bool in [false, true]:
		DevMode.on = dev
		var said := "DEV MODE" if dev else "as the king"
		for town: String in __one_of_each(data.burgs.keys(), k.land.realm_of_town):
			__same(MapTarget.burg(town), MapCards.burg_card(data, k.state, town), "%s, %s" % [town, said])
		for province: String in __one_of_each(data.provinces.keys(), k.land.realm_of):
			__same(MapTarget.province(province), MapCards.province_card(data, k.state, province), "%s, %s" % [province, said])
		for cell: int in __one_of_each(data.manors.keys(), func(c: int) -> String: return k.land.realm_of(k.land.province_of_manor(c))):
			__same(MapTarget.manor(cell), MapCards.manor_card(data, k.state, cell), "manor %d, %s" % [cell, said])
		for unit: String in __one_of_each(ArmySystem.roster(data, k.state).keys(), func(c: String) -> String: return Units.realm_of(data, c, k.state)):
			__same(MapTarget.regiment(unit), MapRegiments.army_card(data, unit, k.state), "%s, %s" % [unit, said])
		for realm: String in data.kingdoms:
			__same(MapTarget.realm(realm), RealmCards.card(data, k.state, realm), "%s, %s" % [realm, said])
			assert_eq(__held(k.cards.country(realm)), __held(MapObjects.kingdom_card(data, realm, k.state)), "%s, %s" % [realm, said])
		for house: String in k.state.realm.houses.keys().slice(0, 4):
			__same(MapTarget.house(house), MapCards.house_card(data, k.state, house), "%s, %s" % [house, said])
	assert_null(k.cards.card_of(null))
	assert_null(k.cards.card_of(MapTarget.burg("nowhere")))


## A faction he was never told of, and a camp he does not know of, have no card.
func test_what_the_king_does_not_know_has_no_card() -> void:
	__run(&"fixture", [func(s: GameState) -> void: FactionSystem.found(k.data, s, "half_brother", "conspiracy", 45, ["char_player_ansel_harrow"])])
	assert_null(k.cards.card_of(MapTarget.faction("half_brother")))
	assert_eq(k.people.factions_of("char_player_ansel_harrow"), [] as Array[String])
	assert_eq(k.people.truth_of("char_steward").size(), 0)
	__run(&"fixture", [func(s: GameState) -> void: Faction.edit_of(s, "half_brother").told = "conspiracy"])
	__same(MapTarget.faction("half_brother"), FactionCards.card(k.data, k.state, "half_brother"), "told of")
	assert_not_null(k.cards.card_of(MapTarget.faction("half_brother")))
	assert_eq(k.people.factions_of("char_player_ansel_harrow"), FactionCards.shown_of(k.data, k.state, "char_player_ansel_harrow"))
	for host: String in k.state.force.hosts:
		__same(MapTarget.camp(host), CampCards.card(k.data, k.state, host), host)
	DevMode.on = true
	assert_eq(k.people.truth_of("char_steward"), DevTruth.of_person(k.state, "char_steward"))


func test_a_rider_and_a_landmark() -> void:
	var town: Burg = k.data.burgs.values()[0]
	__run(&"fixture", [func(s: GameState) -> void: CourierSystem.dispatch_spy(k.data, s, town.at)])
	var id: int = k.state.post.couriers[0].id
	__same(MapTarget.courier(id), CourierCard.card(k.data, k.state, id), "the spy")
	assert_null(k.cards.card_of(MapTarget.courier(9999)))
	var cell: int = k.data.manors.keys()[0]
	var card := k.cards.card_of(MapTarget.landmark(cell)) as LineCard
	assert_eq(card.lines, MapObjects.landmark_lines(k.data, k.state, cell))
	assert_eq(k.land.landmark_lines(cell), card.lines)


## The small questions that stand with their subjects.
func test_the_stories_the_companies_and_the_law() -> void:
	assert_eq(k.court.stories().size(), Chronicle.stories(k.data, k.state).size())
	for company: String in k.data.companies:
		assert_eq(k.muster.hire_refusal(company), k.orders.refusal_of(ActionRequest.make(Companies.HIRE, {"company": company})), company)
	var value := str(int(k.laws.decreed("tax_rate")) + 1)
	assert_eq(__held(k.laws.ahead("tax_rate", value)), __held(LawAhead.of(k.data, k.state, "tax_rate", value)))


## The page of a letter is whole at once; one about supplies is read in parts (test_supply_relief.gd).
func test_a_letters_page() -> void:
	__run(&"fixture", [func(s: GameState) -> void:
		var facts: Array[Missive.Fact] = [Missive.Span.new("troops_foreign", "Foreign men", 800, 1200)]
		MissiveLog.add(k.data, s, Missive.new("spy", "credible", 1, MapTarget.point(Vector2(400, 300)), "Spy report", facts))])
	var letter: Missive = k.state.post.missives.back()
	var page := k.letters.page_of(letter)
	assert_true(page.whole)
	assert_eq(__held(page.facts), __held(MissiveBoard.facts_of(k.data, k.state, letter)))
	assert_eq(__held(page.orders), __held(MissiveBoard.orders_of(k.data, k.state, letter)))
