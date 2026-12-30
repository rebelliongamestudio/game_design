extends GutTest
## The side a besieged town's wall is breached or stormed on (Map3DSiegeWays), and the trestle with the
## besiegers' ladders (Map3DSiegeEngines).

const SuiteData := preload("res://tests/suite_data.gd")
const WORLD := {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [4000, 4000]}
const TOWN := Vector2(2000, 2000)
const K := 5.0

var ctx: Map3DContext
var walk: Map3DUnitWalk
var engines: Map3DSiegeEngines
var ways: Map3DSiegeWays
var ring: BattleMapView.Ring


func before_each() -> void:
	ctx = Map3DContext.new(SuiteData.repo(), WORLD)
	ctx.height_fn = func(_xz: Vector2) -> float: return 40.0
	ctx._houses_loaded = true
	var walls: Array[Map3DHouse] = []
	for i in 40:
		walls.append(Map3DHouse.new("town_wall", TOWN + Vector2.from_angle(TAU * i / 40.0) * 200.0))
	ctx._houses = {"t": walls}
	walk = Map3DUnitWalk.new()
	walk._stands.__ground = Map3DCampGround.new()
	engines = Map3DSiegeEngines.new()
	ways = Map3DSiegeWays.new()
	ring = BattleMapView.Ring.new()
	ring.town = "t"
	ring.at_pack = ctx.to_pack(TOWN)


func _besieged(besiegers: Dictionary) -> void:
	ring.besiegers.assign(besiegers.keys())
	var rings: Array[BattleMapView.Ring] = [ring]
	engines.apply_rings(rings)
	ways.apply_rings(rings)
	walk.apply_rings(ctx, rings)
	for code: String in besiegers:
		walk.posts.stand(ctx, walk._stands, code, besiegers[code], besiegers[code], 60.0, 0.0, 0.0)


func test_a_whole_wall_has_no_such_side() -> void:
	_besieged({"a": TOWN + Vector2(500, 0)})
	assert_false(ways.step(ctx, walk, engines.engines))
	assert_eq(ways.towns.size(), 0)


func test_a_breach_stays_where_it_is_when_the_siege_is_over() -> void:
	ring.breached = true
	_besieged({"a": TOWN + Vector2(0, -500)})
	ways.step(ctx, walk, engines.engines)
	var way := ways.towns["t"].way
	var none: Array[BattleMapView.Ring] = []
	walk.apply_rings(ctx, none)
	ways.apply_rings(none, {"t": ring.at_pack})
	assert_false(ways.step(ctx, walk, engines.engines), "nothing changed")
	assert_eq(ways.towns["t"].way, way)
	var fresh := Map3DSiegeWays.new()
	fresh.apply_rings(none, {"t": ring.at_pack})
	assert_true(fresh.step(ctx, walk, engines.engines))
	assert_eq(fresh.towns["t"].way, Vector2.DOWN, "a save opened after it")
	ways.apply_rings(none)
	assert_true(ways.step(ctx, walk, engines.engines))
	assert_eq(ways.towns.size(), 0, "it is closed")


func test_it_is_beside_a_regiment_and_none_stands_before_it() -> void:
	ring.breached = true
	_besieged({"a": TOWN + Vector2(0, -500)})
	assert_true(ways.step(ctx, walk, engines.engines))
	var way: Vector2 = ways.towns["t"].way
	var off := absf(way.angle_to(walk.posts.post_of("a").at - TOWN))
	assert_between(off, Map3DSiegeWays.CLEAR * 0.95, Map3DSiegeWays.FAR + 0.01)
	assert_true(ways.towns["t"].breached)
	assert_false(ways.step(ctx, walk, engines.engines), "told once")
	_besieged({"a": TOWN + Vector2(500, 0)})
	ways.step(ctx, walk, engines.engines)
	assert_eq(ways.towns["t"].way, way, "it stays when they move")
	ring.breached = false
	assert_true(ways.step(ctx, walk, engines.engines), "the siege is over")
	assert_eq(ways.towns.size(), 0)


func test_it_waits_for_the_besiegers_posts_but_not_for_good() -> void:
	ring.scaled = true
	_besieged({"a": TOWN + Vector2(500, 0)})
	walk.posts.leave("a")
	assert_false(ways.step(ctx, walk, engines.engines))
	for i in Map3DSiegeWays.PATIENCE:
		ways.step(ctx, walk, engines.engines)
	assert_eq(ways.towns["t"].way, Vector2.DOWN)


func test_the_ladders_fill_their_trestle_and_leave_it_for_the_storm() -> void:
	var layer: Node3D = add_child_autofree(Node3D.new())
	ring.ladders = 30
	_besieged({"a": TOWN + Vector2(500, 0)})
	for i in 3:
		engines.step(layer, ctx, walk, {}, K)
	assert_eq(engines.engines.size(), 1)
	var begun: Map3DSiegeEngine = engines.engines.values()[0]
	assert_eq(begun.kind, "ladders_begun")
	var stood := begun.at()
	ring.ladders = 100
	engines.step(layer, ctx, walk, {}, K)
	var ready: Map3DSiegeEngine = engines.engines.values()[0]
	assert_eq(ready.kind, "ladders_ready")
	assert_eq(ready.at(), stood, "where they were made")
	ring.scaled = true
	engines.step(layer, ctx, walk, {}, K)
	assert_eq(engines.engines.size(), 0, "they are at the wall")
