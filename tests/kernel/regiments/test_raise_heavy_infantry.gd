extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## Raising a heavy-infantry regiment through the same order the recruitment panel sends
## (ARMY_RECRUIT), with the shipped recruitment row (build_days 8, equipment 3 gold an element).
var repo: DataRepository
var state: GameState
var request: Dictionary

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
	var officers := RecruitmentSystem.available_commanders(repo, state, "heavy_infantry")
	assert_gt(officers.size(), 0, "a commander may lead heavy infantry")
	request = {"request_id": "raise-heavy", "mode": "new", "arm": "heavy_infantry", "total": 300,
		"source_province": province, "source_population_field": "rural_population", "assembly_town": town,
		"noble_permille": 0, "commander_id": officers[0] if not officers.is_empty() else ""}

func test_raise_a_heavy_regiment() -> void:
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
	assert_eq(quote.build_days, 8, "plate takes eight days")
	var result := actions.execute(req, state)
	assert_true(result.ok, str(result.to_dict()))
	var code := RecruitmentProject.find(state, "raise-heavy").quote.unit_code
	var engine := TickEngine.new(repo)
	for day: int in 7:
		assert_eq(engine.resolve_day(state).status, "complete")
		assert_eq(MilitaryRoster.fit(state, code), 0, "still assembling after day %d" % (day + 1))
	assert_eq(engine.resolve_day(state).status, "complete")
	assert_eq(MilitaryRoster.fit(state, code), 300)
	var reg := Units.row(repo, code, state)
	assert_eq(Units.arm_of(repo, reg), "heavy_infantry")
	assert_gt(reg.heavy_infantry, 0)
