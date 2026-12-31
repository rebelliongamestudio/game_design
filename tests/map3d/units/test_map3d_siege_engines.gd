extends GutTest
## The siege engines the map sets before a besieged town (Map3DSiegeEngines, Map3DSiegeEngine).

const SuiteData := preload("res://tests/suite_data.gd")
const WORLD := {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [4000, 4000]}
const TOWN := Vector2(2000, 2000)
const WALL := 200.0  ## how far the walls stand from the middle
const K := 5.0

var ctx: Map3DContext
var walk: Map3DUnitWalk
var layer: Node3D
var engines: Map3DSiegeEngines


func before_each() -> void:
	ctx = Map3DContext.new(SuiteData.repo(), WORLD)
	ctx.height_fn = func(_xz: Vector2) -> float: return 40.0
	ctx._houses_loaded = true
	var walls: Array[Map3DHouse] = []
	for i in 40:
		walls.append(Map3DHouse.new("town_wall", TOWN + Vector2.from_angle(TAU * i / 40.0) * WALL))
	ctx._houses = {"t": walls}
	walk = Map3DUnitWalk.new()
	walk._stands.__ground = Map3DCampGround.new()
	walk._stands.__ground.keep_off(PackedVector2Array([TOWN - Vector2(180, 180), TOWN + Vector2(180, -180), TOWN + Vector2(180, 180), TOWN + Vector2(-180, 180)]))
	layer = add_child_autofree(Node3D.new())
	engines = Map3DSiegeEngines.new()


func _besieged(built: int, besiegers: Dictionary) -> void:
	var ring := BattleMapView.Ring.new()
	ring.town = "t"
	ring.at_pack = ctx.to_pack(TOWN)
	ring.engines = built
	ring.besiegers.assign(besiegers.keys())
	var rings: Array[BattleMapView.Ring] = [ring]
	engines.apply_rings(rings)
	walk.apply_rings(ctx, rings)
	for code: String in besiegers:
		walk.posts.stand(ctx, walk._stands, code, besiegers[code], besiegers[code], 60.0, 0.0, 0.0)


func _steps(count := 4) -> void:
	for i in count:
		engines.step(layer, ctx, walk, {}, K)


func test_no_engine_stands_before_one_is_built_or_a_besieger_has_his_post() -> void:
	_besieged(0, {"a": TOWN + Vector2(500, 0)})
	_steps()
	assert_eq(engines.engines.size(), 0, "none is built")
	_besieged(2, {})
	_steps()
	assert_eq(engines.engines.size(), 0, "nobody is seen there")


func test_an_engine_stands_beyond_the_walls_by_a_besieger_and_throws_at_the_town() -> void:
	_besieged(1, {"a": TOWN + Vector2(500, 0)})
	_steps()
	assert_eq(engines.engines.size(), 1)
	var engine: Map3DSiegeEngine = engines.engines.values()[0]
	assert_gt(engine.at().distance_to(TOWN), WALL + engine.reach(), "clear of the walls")
	assert_almost_eq((engine.at() - TOWN).angle(), 0.0, 0.9, "on the besieger's side")
	var ahead := -engine.global_transform.basis.z.normalized()
	assert_gt(Vector2(ahead.x, ahead.z).dot((TOWN - engine.at()).normalized()), 0.999)


func test_they_are_signs_and_not_a_count_and_go_with_the_siege() -> void:
	_besieged(7, {"a": TOWN + Vector2(500, 0), "b": TOWN + Vector2(-500, 0)})
	_steps()
	assert_eq(engines.engines.size(), int(LookTables.number("map3d_siege_engines_most")))
	var stood: Array = engines.engines.values().map(func(e: Map3DSiegeEngine) -> Vector2: return e.at())
	assert_lt((stood[0] as Vector2 - TOWN).dot(stood[1] as Vector2 - TOWN), 0.0, "one by each besieger")
	assert_true(engines.take_moved())
	assert_gt(engines.trodden().size(), 0)
	assert_eq(engines.clearings(1.5).size(), 2)
	_steps()
	assert_eq(engines.engines.values().map(func(e: Map3DSiegeEngine) -> Vector2: return e.at()), stood, "they stay where they were set")
	engines.apply_rings([] as Array[BattleMapView.Ring])
	_steps(1)
	assert_eq(engines.engines.size(), 0)
	assert_true(engines.take_moved(), "the wood comes back")


func test_none_is_set_on_steep_or_built_ground() -> void:
	ctx.height_fn = func(xz: Vector2) -> float: return 40.0 + xz.x * 0.5
	_besieged(1, {"a": TOWN + Vector2(500, 0)})
	_steps()
	assert_eq(engines.engines.size(), 0, "too steep")
	ctx.height_fn = func(_xz: Vector2) -> float: return 40.0
	walk._stands.__ground.keep_off(PackedVector2Array([Vector2.ZERO, Vector2(4000, 0), Vector2(4000, 4000), Vector2(0, 4000)]))
	_besieged(1, {"b": TOWN + Vector2(0, 500)})
	_steps()
	assert_eq(engines.engines.size(), 0, "houses and roads")


func test_an_engine_leans_with_the_land() -> void:
	var land := func(xz: Vector2) -> float: return 40.0 + xz.x * 0.1
	var engine := Map3DSiegeEngine.make()
	add_child_autofree(engine)
	engine.lay(Vector2(100, 50), Vector2(1, 0), K, land)
	var nose := engine.global_transform * Vector3(0, 0, -6)
	assert_almost_eq(nose.y, float(land.call(Vector2(nose.x, nose.z))), 0.1, "its foremost sill lies on the ground")
	assert_almost_eq(engine.global_transform.basis.determinant(), pow(K, 3), 0.1, "neither turned about nor squeezed")


func test_a_mine_has_its_mouth_on_the_southern_side_and_opens_away_from_the_town() -> void:
	_besieged(1, {"north": TOWN + Vector2(0, -500), "south": TOWN + Vector2(0, 500)})
	_steps()
	assert_false(engines.engines.has("mine:t:0"), "nobody digs")
	_dig(true)
	_steps()
	var mouth: Map3DSiegeEngine = engines.engines.get("mine:t:0")
	assert_not_null(mouth)
	if mouth == null:
		return
	assert_eq(mouth.kind, "mine_mouth")
	assert_gt(mouth.at().y, TOWN.y + WALL, "before the besieger to the south")
	var inwards := -mouth.global_transform.basis.z.normalized()
	assert_gt(Vector2(inwards.x, inwards.z).dot((TOWN - mouth.at()).normalized()), 0.999, "the way in runs towards the town")
	_dig(false)
	_steps()
	assert_false(engines.engines.has("mine:t:0"), "it fell in, or they gave it up")


func test_an_engine_is_seen_from_the_side_where_it_may() -> void:
	_besieged(1, {"north": TOWN + Vector2(0, -500), "south": TOWN + Vector2(0, 500), "west": TOWN + Vector2(-500, 0)})
	_steps()
	var engine: Map3DSiegeEngine = engines.engines["engine:t:0"]
	assert_lt(engine.at().x, TOWN.x - WALL, "it stands to the west of the town")


func test_a_path_is_trodden_to_it_from_behind_the_regiment() -> void:
	_besieged(1, {"a": TOWN + Vector2(500, 0)})
	_steps()
	var engine: Map3DSiegeEngine = engines.engines["engine:t:0"]
	var post := walk.posts.post_of("a")
	assert_gt(engine.trod.distance_to(TOWN), post.at.distance_to(TOWN), "from behind his men")
	assert_gt(engine.path_trodden().size(), 5)
	assert_eq(engines.trodden().size(), Map3DSiegeSign.trodden_by(engines.__signs(), 0.9).size() + engine.path_trodden().size())


func test_the_ground_before_a_mine_is_kept_open() -> void:
	_besieged(0, {"a": TOWN + Vector2(0, 500)})
	_dig(true)
	_steps()
	var mouth: Map3DSiegeEngine = engines.engines["mine:t:0"]
	var before := mouth.at() - mouth.towards * mouth.reach() * Map3DSiegeEngines.BEFORE
	assert_false(walk.claim_stand(ctx, "tent", before, 5.0), "no tent is pitched there")


func _dig(mined: bool) -> void:
	engines.__rings[0].mined = mined
