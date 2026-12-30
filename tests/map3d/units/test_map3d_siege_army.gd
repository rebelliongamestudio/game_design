extends GutTest
## The army drawn up before a besieged town: the regiments' posts (Map3DSiegePosts), their ranks (Map3DFormation.ranks)
## and the tents behind them (Map3DSiegeTents).

const SuiteData := preload("res://tests/suite_data.gd")
const WORLD := {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [6000, 6000]}
const TOWN := Vector2(3000, 3000)
const WALL := 200.0
const ROOM := 80.0

var ctx: Map3DContext
var walk: Map3DUnitWalk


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


func _ring(codes: Array) -> Array[BattleMapView.Ring]:
	var ring := BattleMapView.Ring.new()
	ring.town = "t"
	ring.at_pack = ctx.to_pack(TOWN)
	ring.besiegers.assign(codes)
	return [ring]


func _stand(code: String, here: Vector2) -> Vector2:
	return walk.posts.stand(ctx, walk._stands, code, here, here, ROOM, 0.0, 0.0)


func test_each_stands_beyond_the_wall_and_faces_the_town() -> void:
	assert_eq(walk.apply_rings(ctx, _ring(["a"])), ["a"] as Array[String])
	assert_null(walk.posts.post_of("a"), "no post is chosen yet")
	var at := _stand("a", TOWN + Vector2(700, 0))
	assert_gt(at.distance_to(TOWN), WALL + ROOM, "clear of the wall")
	assert_lt(at.distance_to(TOWN), 700.0, "but near it")
	assert_almost_eq((at - TOWN).angle(), 0.0, 0.01, "on the side it came to")
	assert_gt(walk.posts.post_of("a").facing.dot((TOWN - at).normalized()), 0.98)


func test_the_more_come_from_one_side_the_fuller_is_the_ring() -> void:
	var codes: Array = ["a", "b", "c", "d", "e", "f"]
	walk.apply_rings(ctx, _ring(codes))
	var bearings: Array[float] = []
	var far: Array[float] = []
	for i in codes.size():
		var at := _stand(codes[i], TOWN + Vector2(700, 40 * i))
		for other in bearings:
			assert_gt(absf(angle_difference(other, (at - TOWN).angle())), Map3DSiegePosts.ROOM_ROUND * 0.49)
		bearings.append((at - TOWN).angle())
		far.append(at.distance_to(TOWN))
	assert_lt(cos(bearings.reduce(func(m: float, b: float) -> float: return b if cos(b) < cos(m) else m)), -0.7, "one stands on the far side")
	assert_gt(float(far.max()) - float(far.min()), ROOM * 0.2, "not all equally far out")


func test_a_post_is_kept_while_others_come_and_go() -> void:
	walk.apply_rings(ctx, _ring(["a", "b"]))
	var at := _stand("a", TOWN + Vector2(700, 0))
	_stand("b", TOWN + Vector2(700, 0))
	assert_eq(walk.apply_rings(ctx, _ring(["a", "c"])), ["c", "b"] as Array[String])
	assert_eq(_stand("a", TOWN + Vector2(700, 0)), at)
	assert_eq(walk.apply_rings(ctx, []), ["a", "c"] as Array[String], "the siege is over")
	assert_false(walk.posts.besieges("a"))


func test_nobody_stands_in_the_sea() -> void:
	ctx.meta = ctx.meta.merged({"sea_y": 10.0}, true)
	ctx.height_fn = func(xz: Vector2) -> float: return 40.0 if xz.x < TOWN.x else 5.0
	walk.apply_rings(ctx, _ring(["a", "b", "c"]))
	for code: String in ["a", "b", "c"]:
		assert_lt(_stand(code, TOWN + Vector2(700, 0)).x, TOWN.x - ROOM * 0.9, "on the land side")


func test_the_ranks_are_loose_and_everyone_has_his_room() -> void:
	for count: int in [1, 5, 10]:
		var places := Map3DFormation.ranks("a", count, Vector2.ONE)
		assert_eq(places.size(), count)
		assert_eq(places, Map3DFormation.ranks("a", count, Vector2.ONE), "a unit always stands alike")
		for i in count:
			for j in i:
				assert_gt(places[i].distance_to(places[j]), 0.55)
	assert_gt(Map3DFormation.half_extent(Map3DFormation.ranks("a", 10, Vector2.ONE), Vector2.ZERO).x, 1.2, "wider than one file")


func _tents(pieces: Dictionary) -> Map3DSiegeTents:
	var tents := Map3DSiegeTents.new()
	var layer: Node3D = add_child_autofree(Node3D.new())
	for i in 12:
		tents.step(layer, ctx, walk, pieces, 10.0, func(_code: String) -> Color: return Color.RED)
	return tents


func test_three_to_five_tents_stand_behind_a_regiment_and_go_with_it() -> void:
	walk.apply_rings(ctx, _ring(["a:1"]))
	var at := _stand("a:1", TOWN + Vector2(700, 0))
	var tents := _tents({"a:1": Map3DPiece.new()})
	assert_between(tents.tents.size(), Map3DSiegeTents.LEAST, Map3DSiegeTents.MOST)
	for tent: Map3DSiegeTent in tents.tents.values():
		assert_gt(tent.at().distance_to(TOWN), at.distance_to(TOWN) + ROOM * 0.9, "behind the men")
	assert_eq(tents.clearings(1.5).size(), tents.tents.size())
	assert_true(tents.take_moved())
	walk.apply_rings(ctx, [])
	tents.step(null, ctx, walk, {"a:1": Map3DPiece.new()}, 10.0, Callable())
	assert_eq(tents.tents.size(), 0)
	assert_true(tents.take_moved())


func test_no_tent_stands_across_a_river() -> void:
	walk.apply_rings(ctx, _ring(["a"]))
	var at := _stand("a", TOWN + Vector2(700, 0))
	walk._stands.__ground.keep_off(PackedVector2Array([Vector2(at.x + ROOM + 1, 0), Vector2(at.x + ROOM + 9, 0), Vector2(at.x + ROOM + 9, 6000), Vector2(at.x + ROOM + 1, 6000)]))
	assert_eq(_tents({"a": Map3DPiece.new()}).tents.size(), 0)
