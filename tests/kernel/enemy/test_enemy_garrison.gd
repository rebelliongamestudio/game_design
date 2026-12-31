extends GutTest
## A host that has held a town for its doctrine's `hold_days` leaves a garrison there and
## goes on (EnemyGarrison): when it sets out, who stays, whose the town is afterwards, and
## that the garrison ends as any holding host does. The town is taken by hand.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const HOLD_DAYS := 40
const GARRISON_PERMILLE := 250

var repo: DataRepository
var main: String
var town: String
var garrison: String


func before_each() -> void:
	repo = SuiteData.open_country(Play.open_on_invasion(SuiteData.repo()))
	repo.balance["ai_target_reach_km"] = 1000.0
	for role: String in repo.ai_doctrines:
		repo.ai_doctrines[role].hold_days = 0
		repo.ai_doctrines[role].garrison_permille = 0
	main = Play.host(repo, "main")
	repo.ai_doctrines["main"].hold_days = HOLD_DAYS
	repo.ai_doctrines["main"].garrison_permille = GARRISON_PERMILLE


## A campaign in which the main host took a town on the day before this one, and every
## regiment of the crown's stands far from it.
func _taken() -> GameState:
	var s := SuiteData.campaign(repo, 7)
	s.tick = 1
	s.day = 20
	var depot := TownStores.depot(repo, s)
	for c: String in Play.land_regiments(repo):
		var seat := ArmySeats.seated_in(repo, s, c)
		if seat != "" and seat != depot:
			town = seat
			break
	assert_ne(town, "", "the pack quarters a regiment in a town that is not the depot")
	garrison = EnemyGarrison._key_of(main, town)
	for c: String in s.force.regiments.keys():
		Play.place(repo, s, c, Play.town_m(repo, depot), ArmySystem.ORDER_STANDBY)
	for c: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, c, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_SIEGE, "test")
	s.force.hosts[main].aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch._ensure_deployments(repo, s)
	HostSieges.settle_day(repo, s, Play.storm_won(repo, s, String(s.force.hosts[main].target_id)))
	assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_HOLD, "the town is taken")
	return s


## The campaign's day moved on by `days`; the hosts' thinking of that day.
func _think_after(s: GameState, days: int) -> Array:
	s.day += days
	while s.day > Calendar.DAYS_PER_TICK:
		s.day -= Calendar.DAYS_PER_TICK
		s.tick += 1
	return Play.hosts_tell(s, EnemyAi._think_day.bind(repo, s))


func _fit(s: GameState, host: String) -> int:
	return ArmySystem.live_regiments(repo, s, host).reduce(func(n: int, c: String) -> int: return n + MilitaryRoster.fit(s, c), 0)


## Too early, too small to divide, or a doctrine without `hold_days`.
func test_it_holds_on() -> void:
	for case: Array in [[HOLD_DAYS - 1, HOLD_DAYS, GARRISON_PERMILLE], [HOLD_DAYS, HOLD_DAYS, 1000], [HOLD_DAYS * 10, 0, GARRISON_PERMILLE]]:
		repo.ai_doctrines["main"].hold_days = case[1]
		repo.ai_doctrines["main"].garrison_permille = case[2]
		var s := _taken()
		assert_eq(_think_after(s, case[0]), [], str(case))
		assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_HOLD, str(case))


func test_it_leaves_a_garrison_and_goes_for_the_next_target() -> void:
	var s := _taken()
	var men := _fit(s, main)
	var events := _think_after(s, HOLD_DAYS)
	assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_ADVANCE)
	assert_ne(s.force.hosts[main].target_id, "", "it has a target the same day")
	assert_ne(s.force.hosts[main].target_id, town)
	assert_eq(s.force.hosts[garrison].mode, EnemyHost.MODE_HOLD)
	assert_eq(s.force.hosts[garrison].target_id, town)
	assert_eq(s.land.occupation_of(town).host, garrison, "the town is the garrison's to hold")
	assert_eq(EnemyHost.role_of(repo, s, garrison), EnemyHost.role_of(repo, s, main))
	assert_true(_fit(s, garrison) * 1000 >= men * GARRISON_PERMILLE, "the garrison is as strong as the doctrine asks")
	assert_gt(_fit(s, main), 0)
	assert_eq(_fit(s, garrison) + _fit(s, main), men, "nobody is made or lost")
	assert_eq(EnemyHost.main_host(repo, s), main, "a reserve follows the host, not its garrison")
	var left := events.filter(func(e: HostNews) -> bool: return e is HostNews.Turn and (e as HostNews.Turn).left != "")
	assert_eq(left.size(), 1)
	assert_eq((left[0] as HostNews.Turn).left, town)


func test_it_goes_on_with_what_it_carries_and_not_hungry() -> void:
	var s := _taken()
	var first: String = EnemyHost.regiments_of(s, main)[0]
	Regiment.edit_of(s, first).supplies = 7
	s.force.host_to_write(main).go_hungry("half")
	_think_after(s, HOLD_DAYS)
	assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_HOLD, "on half rations it goes nowhere")
	s.force.host_to_write(main).go_hungry("")
	_think_after(s, 0)
	assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_ADVANCE)
	assert_eq(s.force.foes[first].supplies, 7, "nobody fills its trains by magic")


func test_the_town_stays_taken_while_the_host_is_away() -> void:
	var s := _taken()
	_think_after(s, HOLD_DAYS)
	assert_eq(HostSieges.settle_day(repo, s, []).filter(func(e: WarNews) -> bool: return e.get("kind") == "siege_liberated"), [])
	assert_true(s.land.occupation_of(town) != null)
	assert_false(SiegeSystem.target_held(repo, s, EnemyHost.KIND_TOWN, town))


func test_a_beaten_garrison_gives_the_town_back_and_the_host_goes_on() -> void:
	var s := _taken()
	_think_after(s, HOLD_DAYS)
	for c: String in EnemyHost.regiments_of(s, garrison):
		Regiment.edit_of(s, c).tie.disengaging = 1
	EnemyAi.step_day(repo, s)
	HostSieges.settle_day(repo, s, [])
	assert_eq(s.force.hosts[garrison].mode, EnemyHost.MODE_RETREAT)
	assert_false(s.land.occupation_of(town) != null, "the crown has its town again")
	assert_eq(s.force.hosts[main].mode, EnemyHost.MODE_ADVANCE)


func test_a_loaded_garrison_is_still_its_hosts() -> void:
	var before := _taken()
	_think_after(before, HOLD_DAYS)
	var s := SuiteData.reloaded(before)
	assert_eq(s.to_dict(), before.to_dict())
	assert_eq(s.force.hosts[garrison].parent, main)
	assert_eq(EnemyHost.role_of(repo, s, garrison), RaidHost.ROLE_MAIN)
	for c: String in EnemyHost.regiments_of(s, garrison):
		Regiment.edit_of(s, c).tie.disengaging = 1
	EnemyAi.step_day(repo, s)
	HostSieges.settle_day(repo, s, [])
	assert_false(s.land.occupation_of(town) != null, "beaten after the load, it gives the town back")


func test_a_garrison_never_sets_out() -> void:
	var s := _taken()
	_think_after(s, HOLD_DAYS)
	_think_after(s, HOLD_DAYS * 3)
	assert_eq(s.force.hosts[garrison].mode, EnemyHost.MODE_HOLD)
	assert_eq(s.force.hosts.keys().filter(func(h: String) -> bool: return EnemyGarrison.is_garrison(s, h)), [garrison])


func test_the_crown_is_told_it_goes_on() -> void:
	var s := _taken()
	var letter := MissiveWriter.host_news(repo, s, _think_after(s, HOLD_DAYS))
	assert_not_null(letter)
	assert_string_contains(JSON.stringify(letter.to_dict()), "host_news_moves_on")
