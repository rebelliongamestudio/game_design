extends GutTest
## `kernel.muster` (MusterAnswers, docs/architecture/KERNEL_INTERFACE.md §6) and the answers about a unit's army,
## its drill and an enemy camp it could burn, checked against the rules they come from.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var k: Kernel
var land: Array = []


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [11])
	k.step()
	land = Play.land_regiments(k.data)


func test_the_towns_to_assemble_in_and_who_commands() -> void:
	var realm := k.data.resolve_realm("player_realm")
	var held: Array = k.data.burgs.keys().filter(func(town: String) -> bool: return ArmySeats.holds(k.data, k.state, realm, town))
	held.sort()
	assert_eq(Array(k.muster.towns()), held)
	assert_gt(held.size(), 0)
	for arm: String in k.data.arm_rules:
		assert_eq(k.muster.commanders(arm), RecruitmentSystem.available_commanders(k.data, k.state, arm), arm)


func test_an_id_is_free_until_a_levy_or_a_unit_has_it() -> void:
	assert_true(k.muster.is_free("ui:1"))
	k.post(&"fixture", [func(s: GameState) -> void:
		var levy := RecruitmentProject.new()
		levy.request.request_id = "ui:1"
		s.army.add_project(levy)
		s.force.put_unit("recruited:ui:2", s.force.army_roster[land[0]])])
	k.step()
	assert_false(k.muster.is_free("ui:1"), "a levy was paid for by it")
	assert_false(k.muster.is_free("ui:2"), "a unit came of it")
	assert_true(k.muster.is_free("ui:3"))


func test_a_quote_is_the_rules_own() -> void:
	var form := RecruitmentProject.Request.new()
	var told := k.muster.quote(form)
	assert_false(Msg.is_ok(told.error), "an empty form is refused")
	assert_eq(told.error, RecruitmentSystem.quote(k.data, k.state, form).error)


func test_a_units_army_its_drill_and_the_camp_it_could_burn() -> void:
	assert_eq(k.units.members_of("nobody's"), [] as Array[String])
	for group in k.state.army.army_groups:
		assert_eq(Array(k.units.members_of(group.id)), Array(group.members), group.id)
	assert_eq(k.units.drill_price(land[0]), CampDrillOrder.price_of(k.data, k.state, land[0]))
	var host: String = k.state.force.foes[k.state.force.foes.keys()[0]].host
	var off := k.state.force.regiments[land[0]].at() - EnemyHost.home_m(k.data, k.state, host)
	assert_eq(k.units.km_to_camp(land[0], host), roundi(Vector2(off).length() / 1000.0))
	assert_eq(__said(k.units.burn_terms(land[0], host)), __said(CampBurning.terms(k.data, k.state, land[0], host)))


func __said(card: FactCard) -> Array:
	return [card.title, card.facts.map(func(fact: FactCard.Fact) -> Array: return [fact.code, fact.text])]


func test_the_levies_that_were_paid_for() -> void:
	assert_eq(k.muster.projects(), [] as Array[RecruitmentProject])
	var filled: String = k.state.force.army_roster.keys()[0]
	k.post(&"fixture", [func(s: GameState) -> void:
		for code: String in [filled, "recruited:x"]:
			var project := RecruitmentProject.new()
			project.quote = RecruitmentProject.Quote.new()
			project.quote.unit_code = code
			s.army.add_project(project)])
	k.step()
	var projects := k.muster.projects()
	assert_eq(projects.map(func(p: RecruitmentProject) -> String: return p.quote.unit_code), [filled, "recruited:x"], "the oldest first")
	assert_not_same(projects[0], k.state.army.recruitment_projects[0], "copies")
	assert_eq(k.muster.unit_filled_by(projects[0]), k.state.force.army_roster[filled].label)
	assert_eq(k.muster.unit_filled_by(projects[1]), "", "still to be raised")
