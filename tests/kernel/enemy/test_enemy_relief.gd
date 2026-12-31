extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
const Play := preload("res://tests/invasion_play.gd")
## A host relieves a town of its realm that the king besieges (EnemyRelief): when it is worth it, from a
## raid but not from a siege, and by falling on the besiegers.

var siege: CrownSiege
var host := ""


## The king's two regiments besiege the town; the main host stands 30 km from it, raiding.
func before_each() -> void:
	siege = CrownSiege.new()
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	host = Play.host(siege.repo, RaidHost.ROLE_MAIN)
	for row: RaidHost in siege.repo.raid_hosts:
		if row.host_code == host:
			EnemyAi.spawn(siege.repo, siege.state, row)
	var i := 0
	for code: String in EnemyHost.regiments_of(siege.state, host):
		Play.place(siege.repo, siege.state, code, _town_m() + Vector2i(-30000, 1500 * i), ArmySystem.ORDER_GARRISON)
		i += 1
	var record := siege.state.force.host_to_write(host)
	HostIntent.turn(siege.repo, siege.state, host, EnemyHost.MODE_RAID, "test")
	record.aim(EnemyHost.KIND_MANOR, "-1")


func _town_m() -> Vector2i:
	return Play.town_m(siege.repo, siege.town)


func _mind() -> EnemyHost:
	return EnemyHost.of(siege.state, host)


func test_a_besieged_town_of_its_realm_is_a_target() -> void:
	var reliefs := EnemyTargets._candidates(siege.repo, siege.state, host).filter(func(c: EnemyTargets.Target) -> bool:
		return c.kind == EnemyHost.KIND_RELIEF)
	assert_eq(reliefs.map(func(c: EnemyTargets.Target) -> String: return c.id), [siege.town])
	assert_gt(reliefs[0].value, siege.repo.ai_doctrines[RaidHost.ROLE_MAIN].relief_bonus)
	siege.repo.balance["ai_sight_km"] = 200.0
	var row := EnemyRelief._candidates(siege.repo, siege.state, host, _town_m(), 1000, [siege.near])[0]
	assert_eq(row.defence, ArmyPower.power(siege.repo, siege.state, siege.near, "defend"), "the besiegers it sees")


func test_a_raiding_host_leaves_its_raid_and_falls_on_the_besiegers() -> void:
	siege.repo.ai_doctrines[RaidHost.ROLE_MAIN].relief_bonus = 100000
	var events := Play.hosts_tell(siege.state, EnemyAi._think.bind(siege.repo, siege.state, host))
	assert_eq(events.map(func(e: HostNews.Turn) -> String: return e.mode), [EnemyHost.MODE_ADVANCE])
	assert_eq([_mind().target_kind, _mind().target_id], [EnemyHost.KIND_RELIEF, siege.town])
	var first: String = EnemyHost.regiments_of(siege.state, host)[0]
	assert_eq(siege.state.force.foes[first].order, ArmySystem.ORDER_MARCH)
	for _i: int in 6:
		if not siege.state.battle.battles.is_empty():
			break
		siege.day()
	assert_eq(siege.state.battle.battles.size(), 1, "it meets them in the field")
	assert_eq(siege.state.battle.battles[0].town, "", "no storm")


func test_a_town_of_another_realm_is_none_of_its_business() -> void:
	siege.state.siege.siege_to_write(Siege.of_town(siege.state, siege.town)).defender = "nobody"
	assert_eq(EnemyRelief._besieged(siege.repo, siege.state, host), [])


func test_it_stays_where_the_town_is_not_worth_it() -> void:
	siege.repo.ai_doctrines[RaidHost.ROLE_MAIN].relief_bonus = -100000
	assert_eq(Play.hosts_tell(siege.state, EnemyAi._think.bind(siege.repo, siege.state, host)), [])
	assert_eq(_mind().mode, EnemyHost.MODE_RAID)


func test_a_host_in_a_siege_of_its_own_stays() -> void:
	siege.repo.ai_doctrines[RaidHost.ROLE_MAIN].relief_bonus = 100000
	HostIntent.turn(siege.repo, siege.state, host, EnemyHost.MODE_SIEGE, "test")
	assert_eq(Play.hosts_tell(siege.state, EnemyAi._think.bind(siege.repo, siege.state, host)), [])


func test_it_chooses_again_once_the_siege_is_over() -> void:
	siege.repo.ai_doctrines[RaidHost.ROLE_MAIN].relief_bonus = 100000
	EnemyAi._think(siege.repo, siege.state, host)
	assert_eq(EnemyAi._arrival_mode(siege.repo, siege.state, host), "", "on its way")
	siege.state.siege.sieges.clear()
	assert_eq(EnemyAi._arrival_mode(siege.repo, siege.state, host), EnemyAi._ARRIVAL_LOST)
