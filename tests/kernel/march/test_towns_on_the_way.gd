extends GutTest
## A column on the march draws on the realm's towns it passes (TownsOnTheWay).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var code := ""  ## a regiment of the crown's on the march, beside `town`
var other := ""  ## another, still in its camp
var town := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.summoned(repo, SuiteData.campaign(repo, 42))
	s.march.supply_lines.clear()
	var codes: Array = s.force.regiments.keys().filter(func(c: String) -> bool:
		return not Units.is_naval(repo, c, s) and ArmyStores.supply_use(repo, Units.row(repo, c, s), s) >= Calendar.DAYS_PER_TICK)
	codes.sort()
	code = codes[0]
	other = codes[1]
	# a town with nobody camped by it, and no other within reach of the place beside it
	var kept := TownsOnTheWay._kept_of(repo, s)
	var towns := TownStores.realm_towns(repo, s)
	town = towns.filter(func(t: String) -> bool:
		return not kept.has(t) and _dry_beside(t) != Vector2.ZERO \
			and TownsOnTheWay._in_reach(repo, towns, _dry_beside(t)).size() == 1)[0]
	_stock(1000)
	_on_the_march(code)


## Dry ground of the crown's 3 km from `t`, ZERO for none.
func _dry_beside(t: String) -> Vector2:
	for step: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var at := repo.burgs[t].at + step * 3000.0 / float(MapCoords.metres_per_pack_px(repo))
		if MapEconomy.cell_at(repo, at) >= 0 and not MapTerrain.is_water(repo.cells[MapEconomy.cell_at(repo, at)]) \
				and TownsOnTheWay._on_home_land(repo, s, at):
			return at
	return Vector2.ZERO


## `c` stands beside `town` on the march, with `days` of food.
func _on_the_march(c: String, days := 2) -> void:
	var entry := Regiment.edit_of(s, c)
	var at := MapCoords.pack_to_metres(repo, _dry_beside(town))
	entry.x_m = at.x
	entry.y_m = at.y
	entry.dest_x_m = at.x + 50000
	entry.dest_y_m = at.y
	entry.order = ArmySystem.ORDER_MARCH
	entry.camp_town = ""
	@warning_ignore("integer_division")
	entry.supplies = _use(c) * days / Calendar.DAYS_PER_TICK


func _use(c: String) -> int:
	return ArmyStores.supply_use(repo, Units.row(repo, c, s), s)


## `units` of the crown's in `town`.
func _stock(units: int) -> void:
	SuiteData.store_in(s, town, units, 0, 0)
	TownStores.sync_metrics(repo, s)


func _held(c := "") -> int:
	return s.force.regiments[c if c != "" else code].supplies


## A day's draws, as [regiment, town, units].
func _draw(today := SupplyToday.new()) -> Array:
	today.day = s.absolute_day()
	TownsOnTheWay._day_step(repo, s, today)
	return _fed()


func _fed() -> Array:
	return OutsideListener._of_the_day(s).of_supply.filter(func(news: News) -> bool: return news is FedOnTheWay).map(
		func(news: FedOnTheWay) -> Array: return [news.regiment, news.town, news.units])


func test_a_column_fills_its_load_from_the_town_it_passes() -> void:
	var held := _held()
	var need := Forage.need_of(repo, s, code)
	var today := SupplyToday.new()
	var ev := _draw(today)
	assert_eq(ev, [[code, town, need]])
	assert_eq(_held(), held + need)
	assert_eq(Forage.need_of(repo, s, code), 0, "its load is full")
	assert_eq(TownStores.stock_of(s, town).total(), 1000 - need)
	assert_true(today.brought_ration(s, code), "it has eaten its fill today")


func test_the_day_of_the_supply_lines_runs_it_and_no_letter_tells_it() -> void:
	SupplyLines.day_step(repo, s, s.post.couriers)
	assert_eq(_fed().size(), 1)
	assert_eq(LettersListener._of_the_day(s).of_regiments.filter(func(e: RegimentNews) -> bool: return e.regiment == code), [] as Array[RegimentNews])


func test_a_load_that_lacks_little_sends_for_nothing() -> void:
	Regiment.edit_of(s, code).supplies += Forage.need_of(repo, s, code)
	@warning_ignore("integer_division")
	Regiment.edit_of(s, code).supplies -= _use(code) * 2 / Calendar.DAYS_PER_TICK
	assert_eq(_draw(), [])


func test_only_a_column_on_the_march_draws() -> void:
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_GARRISON
	assert_eq(_draw(), [])


func test_a_town_out_of_reach_gives_nothing() -> void:
	repo.balance["way_feed_reach_km"] = 2.0
	assert_eq(_draw(), [])


func test_a_town_a_foe_holds_gives_nothing() -> void:
	MapOwnership.set_owner(repo, s, repo.burgs[town].province_code, repo.resolve_realm("raider_realm"), "a test conquest")
	assert_eq(_draw(), [])


func test_a_town_under_siege_gives_nothing() -> void:
	var nobody_near := SupplyLines.Foes.new()
	var at := _dry_beside(town)
	assert_true(TownsOnTheWay._gives(repo, s, nobody_near, town, at))
	var host := Play.host(repo, "main")
	for c: String in EnemyHost.regiments_of(s, host):
		Play.place(repo, s, c, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var record: EnemyHost = s.force.hosts[host]
	HostIntent.turn(repo, s, host, EnemyHost.MODE_SIEGE, "test")
	record.aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch._ensure_deployments(repo, s)
	assert_true(SiegeGround.besieged(repo, s, town), "the host besieges the town")
	assert_false(TownsOnTheWay._gives(repo, s, nobody_near, town, at))


func test_an_enemy_by_the_way_stops_the_carts() -> void:
	var foes := SupplyLines.Foes.new()
	var at := _dry_beside(town)
	foes.regiments = [[at, repo.resolve_realm("raider_realm"), "a foe"]]
	assert_false(TownsOnTheWay._gives(repo, s, foes, town, at))


func test_a_town_keeps_what_its_garrison_needs() -> void:
	Regiment.edit_of(s, other).order = ArmySystem.ORDER_GARRISON
	Regiment.edit_of(s, other).camp_town = town
	var keeps := _use(other)  # thirty days of it
	_stock(keeps + 5)
	var ev := _draw()
	assert_eq(ev.size(), 1)
	assert_eq(ev[0][2], 5, "what it has beyond that")
	assert_eq(_draw(), [], "and then no more")


func test_several_columns_share_what_a_town_can_spare() -> void:
	_on_the_march(other)
	var needs := {code: Forage.need_of(repo, s, code), other: Forage.need_of(repo, s, other)}
	@warning_ignore("integer_division")
	var has: int = (needs[code] + needs[other]) / 2
	_stock(has)
	var got := {}
	for fed: Array in _draw():
		got[fed[0]] = fed[2]
	assert_eq(got[code] + got[other], has)
	for c: String in got:
		assert_almost_eq(float(got[c]) / needs[c], 0.5, 0.1, "each its share of what it asked for")


## The plan reckons with what the towns give: the same day's march, as the kernel would feed it.
func test_a_planned_march_is_not_short_where_a_town_feeds_it() -> void:
	var here := s.force.regiments[code].at()
	var way: Array[Vector2i] = []
	for n in 12:
		way.append(here if n == 1 else here + Vector2i(0, 900000))   # past the town on its second day, else out of the realm
	var use := _use(code)
	@warning_ignore("integer_division")
	var load := use * 10 / Calendar.DAYS_PER_TICK
	@warning_ignore("integer_division")
	var held := use * 2 / Calendar.DAYS_PER_TICK
	var alone := TownsOnTheWay.Ahead.of(repo, s, way, held, load, use, use)
	assert_eq(alone.towns, [town] as Array[String])
	assert_between(alone.short, 1, 2, "a load of ten days, filled after one: the last day of twelve is hungry")
	_stock(0)
	var none := TownsOnTheWay.Ahead.of(repo, s, way, held, load, use, use)
	assert_eq(none.towns, [] as Array[String])
	assert_between(none.short, 10, 11)
