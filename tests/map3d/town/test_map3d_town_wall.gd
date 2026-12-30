extends GutTest
## A settlement's walls: the line planned from the bake's rows (Map3DTownWall), the masonry built
## on it (Map3DWallMasonry) and the layer that shows it (Map3DLayerWalls).

const SuiteData := preload("res://tests/suite_data.gd")
const WORLD := {"m_per_px": 50.0, "pack_origin": [-64000.0, -23220.0],
	"pack_px": [2560, 929], "sea_y": 5.0}
const MODULE_M := 24.0
const SIDES := 24


## A round town of SIDES steps with gates at `gates`, each step's front to the field.
func __ring(gates: Array) -> Array:
	var rows := []
	var r := MODULE_M * 0.5 / tan(PI / SIDES)
	for i in SIDES:
		var a := TAU * i / SIDES
		rows.append(Map3DHouse.new("wall_gate" if gates.has(i) else "wall", Vector2(cos(a), sin(a)) * r, 1.0, rad_to_deg(PI / 2.0 - a)))
	return rows


func __hill(p: Vector2) -> float: return 100.0 + p.x * 0.1


func test_the_wall_runs_from_gate_to_gate() -> void:
	assert_eq(Map3DTownWall.runs_of(__ring([0]), MODULE_M, __hill).size(), 1)
	var two := Map3DTownWall.runs_of(__ring([0, 12]), MODULE_M, __hill)
	assert_eq(two.size(), 2)
	for run in two:
		assert_false(run.closed)
		assert_almost_eq(run.length(), 11.0 * MODULE_M + 2.0 * Map3DTownWall.INTO_GATE_M, 4.0)
	assert_eq(Map3DTownWall.runs_of(__ring([4, 5]), MODULE_M, __hill).size(), 1, "nothing between two gates side by side")
	assert_eq(Map3DTownWall.runs_of([], MODULE_M, __hill).size(), 0, "an open village has no wall")


func test_the_wall_stops_at_the_water() -> void:
	var ring := __ring([0])
	ring.remove_at(12)
	ring.remove_at(12)
	var runs := Map3DTownWall.runs_of(ring, MODULE_M, __hill)
	assert_eq(runs.size(), 2, "no wall across the gap the bake left")
	var bank: Vector3 = runs[0].at[runs[0].at.size() - 1]
	assert_almost_eq(Vector2(bank.x, bank.z).distance_to(ring[11].at), MODULE_M * 0.5, 0.1, "it ends with its last step")


## A square town, two steps a side.
func test_a_corner_is_sharp_and_its_faces_meet() -> void:
	var square := []
	for side in 4:
		var out := Vector2.RIGHT.rotated(side * PI / 2.0)
		for along: float in [-12.0, 12.0]:
			square.append(Map3DHouse.new("wall", out * 24.0 + out.orthogonal() * -along, 1.0, rad_to_deg(atan2(out.x, out.y))))
	var run := Map3DTownWall.runs_of(square, MODULE_M, func(_p: Vector2) -> float: return 0.0)[0]
	assert_eq(run.corners.size(), 5, "four sides")
	var far := 0.0
	for i in run.at.size():
		var p := Vector2(run.at[i].x, run.at[i].z)
		assert_true(is_equal_approx(maxf(absf(p.x), absf(p.y)), 24.0), "the line keeps to the square")
		var face := p + run.lean[i] * Map3DWallMasonry.HALF_M
		assert_almost_eq(maxf(absf(face.x), absf(face.y)), 24.0 + Map3DWallMasonry.HALF_M, 0.01, "as thick at the corner as along the side")
		far = maxf(far, face.length())
	assert_almost_eq(far, (24.0 + Map3DWallMasonry.HALF_M) * sqrt(2.0), 0.01, "its outer corner is whole")


func test_a_ring_without_a_gate_closes() -> void:
	var runs := Map3DTownWall.runs_of(__ring([]), MODULE_M, __hill)
	assert_eq(runs.size(), 1)
	assert_true(runs[0].closed)
	assert_almost_eq(runs[0].at[0], runs[0].at[runs[0].at.size() - 1], Vector3.ONE * 0.01)


func test_it_follows_the_ground_and_faces_the_field() -> void:
	for run in Map3DTownWall.runs_of(__ring([0, 9]), MODULE_M, __hill):
		for i in run.at.size():
			var p := run.at[i]
			assert_almost_eq(p.y, __hill(Vector2(p.x, p.z)), 0.3)
			assert_gt(run.out[i].dot(Vector2(p.x, p.z).normalized()), 0.9)


## The ring with a tower on the field side of its step `tower`, built.
func __built(hill: Callable) -> Map3DWallMasonry.Built:
	var rows := __ring([0])
	rows.append(Map3DHouse.new("wall_tower", rows[7].at, 1.0, rows[7].yaw_deg))
	return Map3DWallMasonry.build(Map3DTownWall.works(rows, MODULE_M, hill), true)


func test_every_triangle_is_drawn_from_the_side_its_normal_faces() -> void:
	var triangles := 0
	var wrong := 0
	for arrays: Array in __built(__hill).surfaces:
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		triangles += ids.size() / 3
		for i in range(0, ids.size(), 3):
			if (v[ids[i + 2]] - v[ids[i]]).cross(v[ids[i + 1]] - v[ids[i]]).dot(n[ids[i]]) <= 0.0:
				wrong += 1
	assert_eq(wrong, 0)
	assert_lt(triangles, 40000, "a whole ring stays light")


## On a slope the walk and the battlements step; only the foot leans with the hill.
func test_the_walk_is_level_on_a_slope() -> void:
	var arrays: Array = __built(__hill).surfaces[Map3DWallMasonry.STONE]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var heights := {}
	var tilted := 0
	for i in range(0, ids.size(), 3):
		if n[ids[i]].y < 0.999:
			continue
		heights[snappedf(v[ids[i]].y, 0.01)] = true
		if absf(v[ids[i]].y - v[ids[i + 1]].y) > 0.06 or absf(v[ids[i]].y - v[ids[i + 2]].y) > 0.06:
			tilted += 1
	assert_eq(tilted, 0)
	assert_gt(heights.size(), 8, "the hill is climbed in steps")


func test_the_layer_shows_a_settlements_wall_with_its_houses() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, WORLD)
	ctx.height_fn = __hill
	var layer := Map3DLayerWalls.new()
	layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
	layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
	layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
	add_child_autofree(layer)
	layer.bind(ctx, null, null)
	var houses := {"A": __ring([0]), "B": []}
	layer.show_burgs(["A", "B"], ["A"], houses, Vector2.ZERO)
	layer.finish()
	var wall := layer.node_of("A")
	assert_not_null(wall)
	assert_null(layer.node_of("B"), "no rows, no wall")
	assert_true(wall.visible)
	assert_eq(wall.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	layer.set_lod_shown(false)
	assert_false(wall.visible, "gone with the houses' zoom")
	layer.set_lod_shown(true)
	layer.show_burgs(["B"], [], houses, Vector2.ZERO)
	assert_false(layer.node_of("A").visible, "gone with its settlement")
	var far := Vector2(9000, 0)
	layer.show_burgs(["A"], [], houses, far)
	assert_true(layer.node_of("A") != wall, "its carving is dropped far off")
	wall = layer.node_of("A")
	assert_true(wall.visible)
	assert_eq(wall.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _layer(ctx: Map3DContext) -> Map3DLayerWalls:
	var layer := Map3DLayerWalls.new()
	layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
	layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
	layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
	add_child_autofree(layer)
	layer.bind(ctx, null, null)
	return layer


func test_a_breach_opens_on_the_besiegers_side_clear_of_the_gates() -> void:
	var works := Map3DTownWall.works(__ring([0, 6]), MODULE_M, __hill)
	works.breach = Map3DWallBreach.find(works, Vector2.DOWN, __hill)
	var at := works.breach.ground_taken()
	assert_gt(Vector2(at.x, at.y).normalized().dot(Vector2.DOWN), 0.6, "on their side")
	for post in works.posts:
		assert_gt(Vector2(at.x, at.y).distance_to(Vector2(post.at.x, post.at.z)), Map3DWallBreach.WIDE_M * 0.5, "not in a gate")
	assert_null(Map3DWallBreach.find(Map3DTownWall.Works.new(), Vector2.DOWN, __hill), "no wall, no breach")
	var middle := works.breach.run.point((works.breach.from + works.breach.to) * 0.5)[0] as Vector3
	var highest := func(built: Map3DWallMasonry.Built) -> float:
		var top := -INF
		for surface: Array in built.surfaces:
			for v: Vector3 in surface[Mesh.ARRAY_VERTEX]:
				var p := v + works.origin
				if Vector2(p.x - middle.x, p.z - middle.z).length() < 5.0:
					top = maxf(top, p.y - middle.y)
		return top
	var open: float = highest.call(Map3DWallMasonry.build(works, true))
	works.breach = null
	assert_gt(highest.call(Map3DWallMasonry.build(works, true)), Map3DWallMasonry.WALK_M)
	assert_between(open, 2.0, Map3DWallMasonry.WALK_M * 0.85, "rubble in the gap, and no wall over it")


func test_a_wall_is_breached_stormed_and_whole_again() -> void:
	var ctx := Map3DContext.new(SuiteData.repo(), WORLD)
	ctx.height_fn = __hill
	var layer := _layer(ctx)
	layer.show_burgs(["A"], ["A"], {"A": __ring([0])}, Vector2.ZERO)
	layer.finish()
	watch_signals(layer)
	var whole := layer.node_of("A").mesh.get_aabb()
	var towns: Dictionary[String, Map3DTownAssault] = {"A": Map3DTownAssault.new(Vector2.DOWN, false, true)}
	layer.assault(towns)
	layer.finish()
	var ladders := layer.ladders_of("A")
	assert_not_null(ladders)
	assert_true(ladders.visible)
	assert_gt(ladders.places.size(), 4)
	assert_gt((get_signal_parameters(layer, "ground_worn")[0] as PackedVector3Array).size(), 4, "they stand on trodden ground")
	for place: Transform3D in ladders.places.slice(0, -1):  # the last lies on the ground
		var head: Vector3 = place * Vector3(0, 0, -Map3DWallLadders.LONG_M)
		assert_almost_eq(place.origin.y, __hill(Vector2(place.origin.x, place.origin.z)), 0.01, "its foot on the ground")
		assert_gt(head.y - place.origin.y, Map3DWallMasonry.WALK_M, "it reaches the battlements")
		assert_lt(Vector2(head.x, head.z).length(), Vector2(place.origin.x, place.origin.z).length(), "and leans at the town")
	towns = {"A": Map3DTownAssault.new(Vector2.DOWN, true, false)}
	layer.assault(towns)
	layer.finish()
	assert_null(layer.ladders_of("A"), "through the breach they need none")
	assert_eq((get_signal_parameters(layer, "ground_worn")[0] as PackedVector3Array).size(), 1)
	assert_gt(layer.node_of("A").mesh.get_aabb().size.z, whole.size.z, "the rubble lies before the wall")
	layer.assault({} as Dictionary[String, Map3DTownAssault])
	layer.finish()
	assert_eq(layer.node_of("A").mesh.get_aabb(), whole)
	assert_eq((get_signal_parameters(layer, "ground_worn")[0] as PackedVector3Array).size(), 0, "and the grass comes back")


func test_a_wall_lands_a_surface_a_frame_and_then_nothing_is_sought() -> void:
	var ctx := Map3DContext.new(SuiteData.repo(), WORLD)
	ctx.height_fn = __hill
	var layer := Map3DLayerWalls.new()
	layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
	layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
	layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
	add_child_autofree(layer)
	layer.set_process(false)
	layer.bind(ctx, null, null)
	LookTables.numbers["frame_share_ms"] = 6.0
	ctx.share = add_child_autofree(FrameShare.new())
	ctx.share.set_process(false)
	ctx.share.steps_a_frame = 5
	layer.show_burgs(["A"], ["A"], {"A": __ring([0])}, Vector2.ZERO)
	var waited := Time.get_ticks_msec()
	var laid := 0
	while not layer.__settled or not layer.__landings.is_empty() or not layer.__jobs.is_empty():
		var landing := layer.__landings[0] if not layer.__landings.is_empty() else null
		var was := landing.laid if landing != null else 0
		layer._process(0.0)
		ctx.share.share_out()
		if landing != null:
			laid = maxi(laid, landing.laid)
			assert_lte(landing.laid - was, 2, "a surface a frame (an empty one is passed over)")
		if Time.get_ticks_msec() - waited > 20000:
			fail_test("the wall never settles")
			return
	LookTables.numbers["frame_share_ms"] = 0.0
	assert_gt(laid, 0)
	assert_not_null(layer.__walls["A"].plain)
	assert_not_null(layer.__walls["A"].carved)


## No more than WORKERS walls are built at once, and a layer that goes calls its threads back.
func test_only_so_many_walls_are_built_at_once() -> void:
	var ctx := Map3DContext.new(SuiteData.repo(), WORLD)
	ctx.height_fn = __hill
	LookTables.numbers["frame_share_ms"] = 6.0
	ctx.share = add_child_autofree(FrameShare.new())
	ctx.share.set_process(false)
	ctx.share.steps_a_frame = Map3DLayerWalls.WORKERS
	var uploads := LookTables.number("frame_uploads")
	var layer := Map3DLayerWalls.new()
	add_child(layer)
	layer.set_process(false)
	layer.bind(ctx, null, null)
	var houses := {}
	for code: String in ["A", "B", "C", "D", "E"]:
		houses[code] = __ring([0])
	layer.show_burgs(houses.keys(), [], houses, Vector2.ZERO)
	layer._process(0.0)
	assert_eq(layer.__jobs.size(), 0, "nothing is read off the ground before the share's turn")
	# the threads may be done at any time: what they made is not taken here
	LookTables.numbers["frame_uploads"] = 0.0
	for i in Map3DLayerWalls.WORKERS + 1:
		layer._process(0.0)
		ctx.share.share_out()
		assert_eq(layer.__jobs.size() + layer.__landings.size(), i, "one a frame, from the one after they were asked for")
	if layer.__jobs.size() == Map3DLayerWalls.WORKERS:
		layer._process(0.0)
		assert_false(layer.__starting.pending, "no more at once")
	var held := layer.__jobs.duplicate()
	layer.free()
	for job: Map3DLayerWalls.Job in held:
		assert_null(job.building)
	LookTables.numbers["frame_uploads"] = uploads
	LookTables.numbers["frame_share_ms"] = 0.0


func test_a_layer_not_yet_bound_does_nothing() -> void:
	var layer := Map3DLayerWalls.new()
	add_child_autofree(layer)
	layer._process(0.0)
	assert_false(layer.__starting.pending)


## A wall in building stands from its first gate on; the gates and towers come with the last of it.
func test_a_wall_goes_up_in_stages() -> void:
	assert_eq([0, 22, 23, 45, 68, 89, 90].map(func(done: int) -> int: return Map3DTownWall.stage_of(done, 90)), [0, 0, 1, 2, 3, 3, 4])
	var rows := __ring([0, 12])
	rows.append(Map3DHouse.new("wall_tower", (rows[5] as Map3DHouse).at, 1.0, 0.0))
	var whole := Map3DTownWall.works(rows, MODULE_M, __hill)
	assert_eq(Map3DTownWall.in_building(whole, 0).runs.size(), 0)
	for stage: int in [1, 2, 3]:
		var part := Map3DTownWall.in_building(whole, stage)
		assert_almost_eq(part.length(), whole.length() * stage / 3.0, 0.5)
		assert_eq(part.posts.size(), 0)
		for run in part.runs:
			assert_almost_eq(run.corners[run.corners.size() - 1], run.length(), 0.01, "its last side ends where it does")
	assert_same(Map3DTownWall.in_building(whole, Map3DTownWall.STAGES), whole)


func test_the_layer_follows_the_crowns_masons() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, WORLD)
	ctx.height_fn = func(_p: Vector2) -> float: return 20.0
	var town := "redckingin"
	assert_false(ctx.wall_line(town).is_empty(), "the bake planned its line")
	var state := SuiteData.blank(repo)
	var game := Map3DGameView.new(repo)
	game.state_fn = func() -> GameState: return state
	var layer := Map3DLayerWalls.new()
	layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
	layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
	layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
	add_child_autofree(layer)
	layer.set_process(false)
	layer.bind(ctx, game, null)
	var house := Map3DHouse.new("house", (ctx.wall_line(town)[0] as Map3DHouse).at, 1.0, 0.0)
	layer.show_burgs([town], [town], {town: [house]}, house.at)
	layer.finish()
	assert_null(layer.node_of(town), "an open town")
	var size := 0.0
	for done: int in [0, 25, 50, 75, 90]:
		var wall := TownWall.new(town, 1, 90)
		wall.done = done
		state.land.begin_wall(wall)
		layer.finish()
		var node := layer.node_of(town)
		if done == 0:
			assert_null(node)
			continue
		var faces := (node.mesh as ArrayMesh).surface_get_array_len(0)
		assert_gt(faces, size, "more of it after %d days" % done)
		size = faces
	assert_false(layer.fires_of(town).is_empty(), "its torches burn")
	state.land.take_over(SuiteData.blank(repo).land)
	layer.finish()
	assert_null(layer.node_of(town), "another campaign's town is open")


## A layer over `ctx`, showing `codes` of `houses`, all built.
func __layer_of(ctx: Map3DContext, codes: Array, houses: Dictionary, game: Map3DGameView = null) -> Map3DLayerWalls:
	var layer := Map3DLayerWalls.new()
	layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
	layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
	layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
	add_child_autofree(layer)
	layer.set_process(false)
	layer.bind(ctx, game, null)
	layer.show_burgs(codes, [], houses, Vector2(INF, INF))   # far from all: nothing carved
	layer.finish()
	return layer


func __walled(houses: Dictionary, count: int) -> Array:
	return houses.keys().filter(func(code: String) -> bool:
		return houses[code].any(func(h: Map3DHouse) -> bool: return h.type == Map3DTownWall.CURTAIN)).slice(0, count)


## The next map finds the walls the last one built: the same meshes, read by both, each wearing its own view's
## materials, for the weather lies on those.
func test_the_next_view_finds_the_walls_built() -> void:
	Map3DAssetCache.clear()
	var ctx := Map3DContext.new(SuiteData.repo(), WORLD)
	var codes := __walled(ctx.houses(), 2)
	assert_eq(codes.size(), 2)
	var first := __layer_of(ctx, codes, ctx.houses())
	var next := Map3DContext.new(SuiteData.repo(), WORLD)
	var second := __layer_of(next, codes, next.houses())
	for code: String in codes:
		var a := first.node_of(code)
		var b := second.node_of(code)
		assert_same(a.mesh, b.mesh, "built once")
		assert_eq(a.position, b.position)
		assert_same(first.fires_of(code)[0], second.fires_of(code)[0], "its torches with it")
		assert_gt(a.mesh.get_surface_count(), 0)
		for i in a.mesh.get_surface_count():
			assert_null(a.mesh.surface_get_material(i), "a shared mesh wears nothing of one view's")
			assert_not_null(b.get_surface_override_material(i))
			assert_ne(a.get_surface_override_material(i), b.get_surface_override_material(i), "each view its own")
			assert_eq((a.get_surface_override_material(i) as ShaderMaterial).shader, (b.get_surface_override_material(i) as ShaderMaterial).shader)
	Map3DAssetCache.clear()


## What is not the same in every view is not kept: other ground under it, or masons still at work.
func test_only_a_wall_that_is_the_same_everywhere_is_kept() -> void:
	Map3DAssetCache.clear()
	var ctx := Map3DContext.new(SuiteData.repo(), WORLD)
	var code: String = __walled(ctx.houses(), 1)[0]
	ctx.height_fn = __hill
	__layer_of(ctx, [code], ctx.houses())
	assert_null(Map3DAssetCache.wall(ctx.houses(), code, false), "a test's own ground")
	ctx.height_fn = Callable()
	var mesh := __layer_of(ctx, [code], ctx.houses()).node_of(code).mesh
	assert_same(Map3DAssetCache.wall(ctx.houses(), code, false).mesh, mesh)
	assert_null(Map3DAssetCache.wall(ctx.houses(), code, true), "carved, it is another")
	assert_null(Map3DAssetCache.wall({code: []}, code, false), "of other houses")
	var elsewhere := Map3DContext.new(SuiteData.repo(), WORLD, autofree(Node3D.new()))
	assert_null(Map3DAssetCache.wall(elsewhere.houses(), code, false), "another world's ground")
	var town := "redckingin"
	var state := SuiteData.blank(SuiteData.repo())
	var work := TownWall.new(town, 1, 90)
	work.done = 50
	state.land.begin_wall(work)
	var game := Map3DGameView.new(SuiteData.repo())
	game.state_fn = func() -> GameState: return state
	assert_not_null(__layer_of(elsewhere, [town], elsewhere.houses(), game).node_of(town), "half a wall")
	assert_null(Map3DAssetCache.wall(elsewhere.houses(), town, false), "which goes on growing")
	Map3DAssetCache.clear()


## Another reign may come while a finished wall is being built, and there the town is open: the wall is neither
## stood nor kept for the maps that follow. The other way about, the crown's own wall is built.
func test_a_wall_that_lands_in_another_reign() -> void:
	Map3DAssetCache.clear()
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, WORLD)
	LookTables.numbers["frame_share_ms"] = 6.0
	ctx.share = add_child_autofree(FrameShare.new())
	ctx.share.set_process(false)
	var town := "redckingin"
	var work := TownWall.new(town, 1, 90)
	work.done = 90
	var walled: Array[TownWall] = [work]
	var open: Array[TownWall] = []
	for finds: Array[TownWall] in [open, walled]:
		var state := SuiteData.blank(repo)
		state.land.begin_wall(work)
		var game := Map3DGameView.new(repo)
		game.state_fn = func() -> GameState: return state
		var layer: Map3DLayerWalls = autofree(Map3DLayerWalls.new())
		layer.stone = load("res://scenes/map3d/materials/town_wall.tres")
		layer.slate = load("res://scenes/map3d/materials/town_wall_slate.tres")
		layer.ashlar = load("res://scenes/map3d/materials/town_wall_ashlar.tres")
		add_child(layer)
		layer.set_process(false)
		layer.bind(ctx, game, null)
		layer.show_burgs([town], [], ctx.houses(), Vector2(INF, INF))
		layer._process(0.0)
		layer.call("__next")
		assert_eq(layer.__jobs.size() + layer.__landings.size(), 1, "the finished wall is being built")
		state.land.take_over(SuiteData.blank(repo).land)
		layer.call("__follow")
		layer.call("__next")
		if finds == walled:   # and back again, before anything has landed
			state.land.begin_wall(work)
			layer.call("__follow")
		layer.finish()
		assert_eq(layer.node_of(town) != null, finds == walled, "as the reign it lands in has it")
		assert_null(Map3DAssetCache.wall(ctx.houses(), town, false), "the crown's is not kept")
	LookTables.numbers["frame_share_ms"] = 0.0
	Map3DAssetCache.clear()


## No more is kept than a reign's first view shows; the one longest unasked goes first.
func test_only_so_many_walls_are_kept() -> void:
	Map3DAssetCache.clear()
	var houses := Map3DContext.new(SuiteData.repo(), WORLD).houses()
	var most: int = Map3DAssetCache.WALLS_KEPT[false]
	for i in most:
		Map3DAssetCache.keep_wall(houses, "town_%d" % i, false, Map3DAssetCache.KeptWall.new())
	assert_not_null(Map3DAssetCache.wall(houses, "town_0", false), "asked for again")
	Map3DAssetCache.keep_wall(houses, "one_more", false, Map3DAssetCache.KeptWall.new())
	assert_not_null(Map3DAssetCache.wall(houses, "town_0", false))
	assert_null(Map3DAssetCache.wall(houses, "town_1", false), "the longest unasked is gone")
	assert_not_null(Map3DAssetCache.wall(houses, "one_more", false))
	Map3DAssetCache.clear()
