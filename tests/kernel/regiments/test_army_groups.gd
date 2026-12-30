extends GutTest
## Armies as selection groups: forming,
## names from data, one group per regiment, dissolving, who leaves as a day ends
## and the save round-trip.
const SuiteData := preload("res://tests/suite_data.gd")
const People := preload("res://tests/fixtures/military_people.gd")
var repo: DataRepository
var state: GameState
var land: Array = []


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	land = []
	var codes := state.regiments.keys()
	codes.sort()
	for c: String in codes:
		if ArmyGroups.eligible(repo, state, c):
			land.append(c)
	assert_gt(land.size(), 4, "the campaign has enough land regiments")


func test_form_names_and_summary() -> void:
	var out := ArmyGroups.form(repo, state, [land[0], land[1]], "test")
	assert_true(out.is_ok(), str(out.error))
	var g := ArmyGroup.find(state, out.id)
	assert_eq(g.name, repo.army_group_names[0])
	assert_eq(g.name, "1st Army")
	assert_eq(g.members, [land[0], land[1]] as Array[String])
	var second := ArmyGroups.form(repo, state, [land[2], land[3]], "test")
	assert_eq(ArmyGroup.find(state, second.id).name, "2nd Army")
	var s := ArmyGroups.summary(repo, state, out.id)
	assert_eq(s.men, ArmySystem.living_count(repo, state, land[0]) + ArmySystem.living_count(repo, state, land[1]))
	assert_eq(s.slowest_km, minf(ArmyRoute.speed_km_per_day(repo, state, land[0]),
		ArmyRoute.speed_km_per_day(repo, state, land[1])))
	assert_eq(String(state.army.army_group_log[0].reason), "test")


func test_too_few_and_ineligible_refused() -> void:
	var refused := ArmyGroups.form(repo, state, [land[0]], "test")
	assert_false(refused.is_ok())
	assert_eq(refused.error, Msg.make("order.refused.army_too_small", {"need": int(repo.bal("army_group_min_members"))}))
	assert_false(ArmyGroups.form(repo, state, [land[0], "no_such_unit", land[0]], "test").is_ok())
	assert_true(state.army.army_groups.is_empty())


func test_joining_leaves_old_group_which_dissolves() -> void:
	var first := ArmyGroups.form(repo, state, [land[0], land[1]], "test").id
	var second := ArmyGroups.form(repo, state, [land[1], land[2]], "test").id
	assert_false(ArmyGroup.find(state, first) != null, "1st Army fell below two and dissolved")
	assert_eq(ArmyGroups.group_of(state, land[1]), second)
	assert_eq(ArmyGroups.group_of(state, land[0]), "")
	var tail := state.army.army_group_log.slice(state.army.army_group_log.size() - 3)
	assert_eq(tail.map(func(e: Change.Entry) -> Variant: return e.reason), [
		Msg.make("army.group.reason.joined", {"army": "2nd Army"}), Msg.make("army.group.reason.too_few"), "test"],
		"the kernel's own reasons are messages; a caller's are kept as given")
	# the freed name is used again
	var third := ArmyGroups.form(repo, state, [land[3], land[4]], "test").id
	assert_eq(ArmyGroup.find(state, third).name, "1st Army")


func test_disband() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	assert_true(ArmyGroups.disband(repo, state, id, "test"))
	assert_true(state.army.army_groups.is_empty())
	assert_false(ArmyGroups.disband(repo, state, id, "test"))


## A unit that is emptied leaves its group when the day is over (ArmyGroups.let_go), and a group left with one dissolves.
func test_an_emptied_member_leaves_at_the_days_end() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	_kill(land[2], MilitaryRoster.living(state, land[2]) - 1)
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members.size(), 3, "one man is left")
	_kill(land[2], 1)
	assert_eq(ArmyGroup.find(state, id).members.size(), 3, "not before the day is over")
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members, [land[0], land[1]] as Array[String])
	assert_does_not_have(state.to_dict(), "news_box", "read, and gone")
	_kill(land[1], MilitaryRoster.living(state, land[1]))
	ArmyGroups.let_go(repo, state)
	assert_true(state.army.army_groups.is_empty(), "a group left with one dissolves")


func test_a_regiment_its_house_calls_home_leaves() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	_give_to_a_house(land[2])
	Regiment.edit_of(state, land[2]).house_service.service = Regiment.Service.new(state.absolute_day())
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members.size(), 3, "it serves")
	assert_eq(HouseLevies.send_home(repo, state, Regiment.of(state, land[2]).house_service.house, [land[2]], false), [land[2]])
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members, [land[0], land[1]] as Array[String])


## News of a unit is of what has happened: it is looked at again when it is read.
func test_one_that_serves_the_king_again_by_then_stays() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1]], "test").id
	NewsBus.post(repo, state, UnitLeftService.of(land[0]))
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members.size(), 2)


## An earlier save has no news of a member lost since the day began: it is looked for as the save is loaded.
func test_reconcile_finds_them_without_news() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	state.regiments.erase(land[2])
	ArmyGroups.let_go(repo, state)
	assert_eq(ArmyGroup.find(state, id).members.size(), 3)
	ArmyGroups.reconcile(repo, state)
	assert_eq(ArmyGroup.find(state, id).members, [land[0], land[1]] as Array[String])


## A save made right after a regiment was sent home reads back as it was: it leaves its group in its turn, not at loading.
func test_a_save_made_before_the_news_is_read_keeps_the_member_till_then() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	_kill(land[2], MilitaryRoster.living(state, land[2]))
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	ArmyGroups.reconcile(repo, back)
	assert_eq(StateRecord.save_list(back.army.army_groups), StateRecord.save_list(state.army.army_groups))
	assert_eq(SaveLoad.state_hash(back), SaveLoad.state_hash(state))
	for one: GameState in [state, back]:
		ArmyGroups.let_go(repo, one)
		assert_eq(ArmyGroup.find(one, id).members, [land[0], land[1]] as Array[String])


func _kill(code: String, men: int) -> void:
	for from: String in ["fit", "wounded"]:
		var some := mini(men, People.count(state, code, from))
		assert_true(People.move(repo, state, code, from, "dead", some, "killed:%s:%s:%d" % [code, from, men]).is_ok())
		men -= some


func _give_to_a_house(code: String) -> void:
	Regiment.edit_of(state, code).house_service.house = HouseContract.houses(repo, state)[0]


func test_split_leaves() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1], land[2]], "test").id
	ArmyGroups.leave(repo, state, land[0], "split")
	assert_eq(ArmyGroup.find(state, id).members, [land[1], land[2]] as Array[String])


func test_save_round_trip() -> void:
	var id := ArmyGroups.form(repo, state, [land[0], land[1]], "test").id
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(StateRecord.save_list(back.army.army_groups), StateRecord.save_list(state.army.army_groups))
	assert_eq(back.army.army_group_next_id, 1)
	assert_eq(StateRecord.save_list(back.army.army_group_log), StateRecord.save_list(state.army.army_group_log))
	assert_eq(ArmyGroups.group_of(back, land[1]), id)
