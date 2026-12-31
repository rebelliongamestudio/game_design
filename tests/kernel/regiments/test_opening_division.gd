extends GutTest
## The regiments a campaign opens with, divided at the living cap (OpeningDivision). What the enlistment makes of the
## parts: test_military_bootstrap.
const SuiteData := preload("res://tests/suite_data.gd")
const Commanders := preload("res://scripts/kernel/force/military_commanders.gd")

const CODE := "u"
const SECOND := "u:living:v2:1"

var repo: DataRepository
var state: GameState
var province := ""
var officer := ""
var spare := ""   ## another free officer who may lead the same arm


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	state.force.military_cohorts.clear()
	state.force.military_rosters.clear()
	state.force.regiments.clear()
	var realm := repo.resolve_realm("player_realm")
	province = state.land.provinces_of(realm)[0]
	officer = Commanders.pick(repo, state, realm, "cavalry", {})
	spare = Commanders.pick(repo, state, realm, "cavalry", {officer: true})
	_pool([officer, spare])


func _pool(ids: Array[String]) -> void:
	var all := SuiteData.repo().commissions
	repo.commissions = {}
	for id in ids:
		repo.commissions[id] = all[id]


## One regiment of cavalry: its officer, `nobles` and `commoners`.
func _host(nobles: int, commoners: int) -> OpeningDivision.Host:
	var men := 1 + nobles + commoners
	var row := Unit.from_row({"regiment_code": CODE, "label": "1st Horse", "kingdom_code": repo.resolve_realm("player_realm"),
		"province_code": province, "cavalry": men, "is_royal": true,
		"source_parts": [{"regiment_code": "a", "province_code": province, "arm": "cavalry", "equipment_count": 700, "crew_per_element": 1},
			{"regiment_code": "b", "province_code": province, "arm": "cavalry", "equipment_count": men - 700, "crew_per_element": 1}]})
	row.put_px(repo.capital_of(repo.resolve_realm("player_realm")).at)
	state.force.army_roster = {CODE: row}
	var host := OpeningDivision.Host.new()
	host.officers = {CODE: officer}
	for cohort: MilitaryCohort in [
			MilitaryCohort.of("officer", CODE, province, "rural_population", "noble", 1, "active", "F", officer),
			MilitaryCohort.of("nobles", CODE, province, "rural_population", "noble", nobles, "active", "F"),
			MilitaryCohort.of("commoners", CODE, province, "rural_population", "commoner", commoners)]:
		if cohort.initial > 0:
			host.people[cohort.id] = cohort
	return host


## Unit -> how many of its people each cohort is.
func _shares(host: OpeningDivision.Host) -> Dictionary:
	var out := {}
	for cohort: MilitaryCohort in host.people.values():
		(out.get_or_add(cohort.unit_code, {}) as Dictionary)[cohort.id] = cohort.initial
	return out


## 1,201 halve to 601 and 600. By their ids the commoners are shared out first: 600 beside the officer, 596 to the
## second part, whose 4 nobles give it an officer.
func test_a_part_takes_its_officer_from_its_own_nobles() -> void:
	var host := _host(4, 1196)
	assert_true(OpeningDivision.divide(repo, state, host).is_ok())
	assert_eq(state.force.army_roster.keys(), [CODE, SECOND])
	var his := "living:v2:commander:" + SECOND
	assert_eq(_shares(host), {CODE: {"officer": 1, "nobles": 0, "commoners": 600},
		SECOND: {"nobles:living:v2:1": 3, "commoners:living:v2:1": 596, his: 1}})
	assert_eq(host.officers, {CODE: officer, SECOND: spare})
	assert_eq([host.people[his].person_id, host.people[his].identity, host.people[his].family_name],
		[spare, "noble", (state.people.characters[spare] as Character).family_name])


func test_a_part_without_nobles_makes_a_commoners_place_his() -> void:
	var host := _host(0, 1200)
	assert_true(OpeningDivision.divide(repo, state, host).is_ok())
	assert_eq(_shares(host)[SECOND], {"commoners:living:v2:1": 599, "living:v2:commander:" + SECOND: 1})
	assert_eq(host.people["living:v2:commander:" + SECOND].identity, "noble")


func test_with_no_officer_free_the_part_has_none() -> void:
	for free: String in ["nobody", "of another arm"]:
		_pool([officer])
		if free == "of another arm":
			_pool([officer, spare])
			SuiteData.own(repo.commissions, spare)
			repo.commissions[spare].arms = ["infantry"]
		var host := _host(4, 1196)
		assert_true(OpeningDivision.divide(repo, state, host).is_ok())
		assert_eq(host.officers, {CODE: officer}, free)
		assert_eq(_shares(host)[SECOND], {"nobles:living:v2:1": 4, "commoners:living:v2:1": 596}, free)


## The first keeps the regiment's ground and its name; every horse, and where it came from, is in one of the parts.
func test_the_equipment_and_the_ground_are_shared_out() -> void:
	var host := _host(4, 1196)
	var at := state.force.army_roster[CODE].at_px()
	assert_true(OpeningDivision.divide(repo, state, host).is_ok())
	var first := state.force.army_roster[CODE]
	var second := state.force.army_roster[SECOND]
	assert_eq([first.cavalry, second.cavalry], [601, 600])
	assert_eq([first.label, second.label], ["1st Horse I", "1st Horse II"])
	assert_eq([first.is_royal, second.is_royal], [true, false])
	assert_eq(first.at_px(), at)
	assert_ne(second.at_px(), at, "it camps beside it")
	assert_eq(first.source_parts.map(func(p: Unit.Part) -> Array: return [p.regiment_code, p.equipment_count]), [["a", 601]])
	assert_eq(second.source_parts.map(func(p: Unit.Part) -> Array: return [p.regiment_code, p.equipment_count]), [["a", 99], ["b", 501]])


func test_as_many_as_the_cap_are_one_regiment() -> void:
	var host := _host(4, 1195)
	assert_true(OpeningDivision.divide(repo, state, host).is_ok())
	assert_eq(state.force.army_roster.keys(), [CODE])
	assert_eq(_shares(host), {CODE: {"officer": 1, "nobles": 4, "commoners": 1195}})


## 2,401 are 601, 600 and 1,200: the smaller half fits as it is.
func test_halves_that_are_still_too_many_are_halved_again() -> void:
	var host := _host(0, 2400)
	assert_true(OpeningDivision.divide(repo, state, host).is_ok())
	var men := {}
	for cohort: MilitaryCohort in host.people.values():
		men[cohort.unit_code] = men.get(cohort.unit_code, 0) + cohort.initial
	assert_eq(men, {CODE: 601, "u:living:v2:01": 600, "u:living:v2:1": 1200})


func test_a_new_campaign_has_no_two_regiments_of_one_name_in_a_realm() -> void:
	var seen := {}
	for row: Unit in SuiteData.campaign(SuiteData.repo(), 42).force.army_roster.values():
		var name := "%s|%s" % [row.kingdom_code, row.label]
		assert_false(seen.has(name), name)
		seen[name] = true
