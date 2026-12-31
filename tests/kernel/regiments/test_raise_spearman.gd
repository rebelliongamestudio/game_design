extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## Raising a regiment of spearmen through the same order the recruitment panel sends (ARMY_RECRUIT), with
## the shipped spearman recruitment row (build_days 6, equipment 2 gold an element).
var repo: DataRepository
var state: GameState
var request: Dictionary
var arm := "spearman"  ## the suites of the other arms raised this way set these two (test_raise_halberdier.gd)
var build_days := 6

func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	SuiteData.open_country(repo)
	var realm := repo.resolve_realm("player_realm")
	var town := ""
	var towns := repo.burgs.keys()
	towns.sort()
	for code: String in towns:
		if repo.burgs[code].kingdom_code == realm:
			town = code
			break
	var province := repo.burgs[town].province_code
	state.army.recruitment_projects.clear()
	SuiteData.clear_hosts(state)
	state.realm.treasury = 5000
	repo.balance["recruitment_eligible_permille"] = 1000
	state.land.set_people(province, "rural_population", 1000)
	var officers := RecruitmentSystem.available_commanders(repo, state, arm)
	assert_gt(officers.size(), 0, "a commander may lead them")
	request = {"request_id": "raise-them", "mode": "new", "arm": arm, "total": 300,
		"source_province": province, "source_population_field": "rural_population", "assembly_town": town,
		"noble_permille": 0, "commander_id": officers[0] if not officers.is_empty() else ""}

func test_raise_a_regiment() -> void:
	# The opening's own cohorts draw on the same origins: start from an empty muster, as test_recruitment.
	for table: Dictionary in [state.force.army_roster, state.force.regiments, state.force.foes, state.land.seated, state.force.military_rosters,
			state.force.military_cohorts, state.force.military_events]:
		table.clear()
	Battle.take_off(state, Battle.ids(state))
	var actions := ActionSystem.new(repo)
	var req := ActionRequest.make("ARMY_RECRUIT", request)
	assert_eq(actions.validate(req, state), Msg.ok())
	var quote := RecruitmentSystem.quote(repo, state, RecruitmentProject.Request.of(request))
	assert_eq(quote.error, Msg.ok())
	assert_eq(quote.build_days, build_days)
	var result := actions.execute(req, state)
	assert_true(result.ok, str(result.to_dict()))
	var code := RecruitmentProject.find(state, "raise-them").quote.unit_code
	var engine := TickEngine.new(repo)
	for day: int in build_days - 1:
		assert_eq(engine.resolve_day(state).status, "complete")
		assert_eq(MilitaryRoster.fit(state, code), 0, "still assembling after day %d" % (day + 1))
	assert_eq(engine.resolve_day(state).status, "complete")
	assert_eq(MilitaryRoster.fit(state, code), 300)
	var reg := Units.row(repo, code, state)
	assert_eq(Units.arm_of(repo, reg), arm)
	assert_gt(int(reg.get(arm)), 0)
