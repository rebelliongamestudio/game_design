extends GutTest
## What a siege leaves of a town's walls, and how they are mended (WallMending, GAME_RULES.md "Mending the walls").

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var town: String  ## a walled town of the realm
var days: int
var open_days: int


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 12345)
	town = TownStores.realm_towns(repo, s).filter(func(t: String) -> bool: return TownWalls.works_of(repo, s, t) == "walls")[0]
	days = int(repo.bal("wall_mend_days"))
	@warning_ignore("integer_division")
	open_days = days * int(repo.bal("wall_breach_closes_permille")) / 1000


## A siege that ends with the walls at `integrity`.
func _siege(integrity: int, breached: bool) -> void:
	var id := SiegeOpening._open(repo, s, town, "raiders", false)
	s.siege.siege_to_write(id)._bombarded(0, 0, 0, integrity, breached)
	_end(id)


func _end(id: String) -> void:
	var siege := Siege.by_id(s, id)
	WallDamage.leave(s, siege.town, siege.integrity, siege.breach)
	s.siege.end(id)


func _work(count: int) -> void:
	for i in count:
		WallMending.work_day(repo, s, Siege.towns(s))


func _damage() -> WallDamage:
	return s.land.town(town).damage


func _met() -> Siege:
	return s.siege.sieges[SiegeOpening._open(repo, s, town, "raiders", false)]


func _card() -> Dictionary:
	return MapCards._burg_card(repo, s, town).fact("wall").text


func test_a_breach_stands_open_half_the_days_and_is_mended_in_all() -> void:
	_siege(200, true)
	assert_eq([_damage().integrity, _damage().breach], [0, true])
	assert_eq([WallMending.days_open(repo, _damage()), WallMending.days_left(repo, _damage())], [open_days, days])
	_work(open_days - 1)
	assert_true(_damage().breach)
	assert_eq(WallMending.breached(s, Siege.towns(s)), [town] as Array[String])
	assert_eq([WallMending.days_open(repo, _damage()), WallMending.days_left(repo, _damage())], [1, days - open_days + 1])
	_work(1)
	assert_false(_damage().breach)
	assert_eq(WallMending.breached(s, Siege.towns(s)), [] as Array[String])
	assert_eq(_damage().integrity, int(repo.bal("wall_breach_closes_permille")))
	_work(days - open_days - 1)
	assert_not_null(_damage())
	_work(1)
	assert_null(_damage())


func test_a_battered_wall_is_mended_from_where_it_stands() -> void:
	_siege(750, false)
	assert_eq([_damage().integrity, _damage().breach], [750, false])
	var left := WallMending.days_left(repo, _damage())
	assert_eq(left, ceili(days / 4.0))
	_work(left - 1)
	assert_not_null(_damage())
	_work(1)
	assert_null(_damage())


func test_a_whole_wall_and_an_open_town_keep_nothing() -> void:
	_siege(1000, false)
	assert_eq(s.land.battered.size(), 0)
	town = TownStores.realm_towns(repo, s).filter(func(t: String) -> bool: return TownWalls.works_of(repo, s, t) == "town")[0]
	_end(SiegeOpening._open(repo, s, town, "raiders", false))
	assert_eq(s.land.battered.size(), 0)


func test_a_new_siege_meets_the_walls_as_they_stand() -> void:
	_siege(200, true)
	_work(10)
	var before := _damage().integrity
	var rec := _met()
	assert_eq([rec.integrity, rec.breach, rec.standing_integrity()], [before, true, 0])
	assert_true(SiegeStorm.possible(repo, s, rec), "through the breach, with no ladders")
	_work(5)
	assert_eq(_damage().mended, 10, "no work under siege")
	_end(Siege.of_town(s, town))
	assert_eq([_damage().mended, _damage().breach], [10, true], "the work done is kept")
	_work(open_days - 10)
	rec = _met()
	assert_false(SiegeStorm.possible(repo, s, rec), "the breach is closed")
	assert_eq(rec.standing_integrity(), _damage().integrity)


func test_a_wall_battered_again_is_mended_anew() -> void:
	_siege(200, true)
	_work(10)
	_siege(0, true)
	assert_eq([_damage().mended, _damage().integrity], [0, 0])
	assert_eq(s.land.battered.size(), 1)


## A host's siege leaves its damage by the host's own way out (EnemyHost.set_mode).
func test_a_host_that_leaves_and_the_day_that_mends() -> void:
	var host := Play.host(repo, "main")
	var record := s.force.host_to_write(host)
	HostIntent.turn(repo, s, host, EnemyHost.MODE_SIEGE, "test")
	record.target_kind = EnemyHost.KIND_TOWN
	record.target_id = town
	SiegeOpening.ensure_for(repo, s, host)._bombarded(0, 0, 0, 100, true)
	HostIntent.turn(repo, s, host, EnemyHost.MODE_WITHDRAW, "test")
	assert_true(_damage().breach)
	Siege.drop(s, host)
	assert_eq(s.siege.sieges.size(), 0)
	var view := BattlePresentation._map_snapshot(repo, s, repo.resolve_realm("player_realm"))
	assert_eq(view.breached, {town: repo.burgs[town].at} as Dictionary[String, Vector2])
	assert_eq(view.sieges.size(), 0)


func test_the_card_says_when_it_is_mended() -> void:
	_siege(200, true)
	assert_eq(_card(), Msg.make("card.wall.breached", {"days": days, "open": open_days}))
	_work(open_days)
	assert_eq(String(_card()["key"]), "card.wall.damaged")
	_met()
	assert_null(MapCards._burg_card(repo, s, town).fact("wall"), "the siege's own lines say it")


func test_a_save_keeps_it() -> void:
	_siege(200, true)
	_work(3)
	var back := SuiteData.reloaded(s)
	assert_eq(back.to_dict(), s.to_dict())
	assert_eq(back.land.town(town).damage.to_dict(), _damage().to_dict())
