extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")


## A camp from its saved row, the regiment fighting when the row says `under_attack`.
static func _camp(row: Dictionary) -> Map3DSnapshot.Camp:
	var stands := Regiment.Camp.new()
	stands.read(row)
	return Map3DSnapshot.Camp.new(stands, bool(row.get("under_attack", false)))


static func _day(row: Dictionary, committed := false) -> Map3DSnapshot:
	var snapshot := Map3DSnapshot.new(10)
	snapshot.camps["u"] = _camp(row)
	snapshot.day_committed = committed
	return snapshot


func test_phase_selects_its_asset_key() -> void:
	for phase: String in ["building", "camped", "packing"]:
		assert_eq(Map3DUnitCamps.asset_key(phase), phase)
	assert_eq(Map3DUnitCamps.asset_key("none"), "")


func test_a_camp_comes_down_from_the_days_start_and_an_attack_does_not_stop_it() -> void:
	var camp := {"phase": "packing", "build_progress": 1000, "last_updated_day": 10}
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 10, 0.9, 0.5), 1.0, "a late order waits until tomorrow")
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 11, 0.25, 0.5), 0.5)
	camp["under_attack"] = true
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 11, 0.375, 0.5), 0.25)
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 11, 0.75, 0.5), 0.0)


func test_building_pitches_progressively_and_partial_camps_pack_from_their_actual_stage() -> void:
	var camp := {"phase": "building", "build_progress": 250}
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 10, 0.125, 0.5), 0.5)
	camp["under_attack"] = true
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 10, 0.125, 0.5), 0.25, "nobody builds while he fights")
	camp["phase"] = "packing"
	assert_eq(Map3DUnitCamps.progress(_camp(camp), 10, 0.0625, 0.5), 0.125)
	assert_eq(Map3DUnitCamps.facility_share(0.25, 0, 6), 1.0)
	assert_eq(Map3DUnitCamps.facility_share(0.25, 1, 6), 0.5)
	assert_eq(Map3DUnitCamps.facility_share(0.25, 2, 6), 0.0)


func test_snapshot_is_forwarded_by_units() -> void:
	var snapshot := _day({"phase": "camped",
		"site": {"x_m": 1000, "y_m": 2000}})
	var layer := Map3DLayerUnits.new()
	layer.apply_snapshot(snapshot)
	assert_eq(layer._camps._snapshot.camps["u"].stands.phase, "camped")
	layer.free()


func test_candidate_search_is_bounded_and_never_uses_a_blocked_fallback() -> void:
	var visited: Array = []
	var at: Variant = Map3DUnitCamps.clear_site(Vector2(10, 20), 5.0,
		func(p: Vector2) -> bool:
			visited.append(p)
			return false)
	assert_null(at)
	assert_eq(visited.size(), 25, "two steps every way")
	assert_eq(visited[0], Vector2(10, 20))
	assert_true(visited.slice(1, 9).all(func(p: Vector2) -> bool: return p.distance_to(Vector2(10, 20)) < 8.0), "the nearest first")
	var good := Vector2(15, 20)
	assert_eq(Map3DUnitCamps.clear_site(Vector2(10, 20), 5.0,
		func(p: Vector2) -> bool: return p == good), good)


func test_saved_site_stays_put_and_facilities_stand_plumb_on_their_own_slope() -> void:
	var repo := SuiteData.repo()
	repo.cells = {0: {"water": "", "vertex_ids": PackedInt32Array([0, 1, 2, 3])}}
	repo.vertices = {0: Vector2.ZERO, 1: Vector2(500, 0), 2: Vector2(500, 500), 3: Vector2(0, 500)}
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [500, 500]})
	ctx.height_fn = func(p: Vector2) -> float: return 5.0 + p.x * 0.1 + p.y * 0.05
	var share := [0.0]
	ctx.game.day_fn = func() -> float: return share[0]
	var presenter := Map3DUnitCamps.new()
	# Keep this fixture independent of the built world's art and geometry.
	presenter._ground = Map3DCampGround.new()
	var layer := Node3D.new()
	add_child_autofree(layer)
	var root := Node3D.new()
	layer.add_child(root)
	for label: String in ["CommandTent", "TentA"]:
		var facility := Node3D.new()
		facility.name = label
		facility.position.x = -4.0 if label == "CommandTent" else 4.0
		root.add_child(facility)
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		(mesh.mesh as BoxMesh).size = Vector3(2, 2, 2)
		mesh.position.y = 1.0
		facility.add_child(mesh)
	presenter.camps["u"] = root
	var site := MapCoords.pack_to_metres(repo, Vector2(100, 100))
	var camp := {"phase": "camped", "build_progress": 1000, "site": {"x_m": site.x, "y_m": site.y}}
	presenter.apply_snapshot(_day(camp))
	presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
	var a := root.get_node("CommandTent") as Node3D
	var b := root.get_node("TentA") as Node3D
	assert_eq(a.global_basis.y, Vector3.UP)
	assert_almost_eq(a.global_basis.x, Vector3(1.0, 0.1, 0.0), Vector3.ONE * 0.001, "it lies along the slope")
	assert_almost_eq(a.global_basis.z, Vector3(0.0, 0.05, 1.0), Vector3.ONE * 0.001)
	assert_almost_eq(a.global_position.y, 5.0 + 96.0 * 0.1 + 100.0 * 0.05 + repo.bal("map3d_house_seat_clear_m"), 0.001)
	assert_gt(b.global_position.y, a.global_position.y, "each facility samples its own footprint")
	var anchored := root.global_position
	camp["phase"] = "packing"
	presenter.apply_snapshot(_day(camp))
	share[0] = 0.375
	presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2(300, 300), PI, 1.0, 0.0)
	assert_eq(root.global_position, anchored, "the regiment's movement and turn cannot drag its saved camp")
	assert_almost_eq(a.scale.y, 0.5, 0.001)
	assert_false(b.visible)
	camp["under_attack"] = true
	presenter.apply_snapshot(_day(camp))
	share[0] = 0.4375
	presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
	assert_almost_eq(a.scale.y, 0.25, 0.001, "attack cannot rebuild dismantled facilities")
	# A suspended day's save can be loaded with a fresh UI clock fraction.
	presenter.apply_snapshot(_day(camp, true))
	share[0] = 0.0
	presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
	assert_false(a.visible, "the resolved packing day cannot rebuild on a blocked encounter")


func test_rigid_facilities_are_removed_without_squashing_people_or_carts() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [500, 500]})
	var layer := Node3D.new()
	add_child_autofree(layer)
	var root := Node3D.new()
	layer.add_child(root)
	var facilities: Array = []
	for label: String in ["CommandTent", "SupplyCart", "Watch", "Stores"]:
		var facility := Node3D.new()
		facility.name = label
		root.add_child(facility)
		facilities.append({"node": facility, "placed": true, "basis": Basis.IDENTITY})
	root.set_meta("facilities", facilities)
	root.set_meta("layout_key", [Vector2(100, 100), 1.0])
	var presenter := Map3DUnitCamps.new()
	presenter.camps["u"] = root
	var site := MapCoords.pack_to_metres(repo, Vector2(100, 100))
	for built: int in [375, 625, 875]:
		presenter.apply_snapshot(_day({"phase": "building", "build_progress": built,
			"site": {"x_m": site.x, "y_m": site.y}}))
		presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
		for label: String in ["SupplyCart", "Watch", "Stores"]:
			assert_eq((root.get_node(NodePath(label)) as Node3D).scale, Vector3.ONE, label + " retains physical proportions")


## A world of `side` square metres of dry land, its ground as `height` says.
static func _land(height: Callable, side := 500.0) -> Map3DContext:
	var repo := SuiteData.repo()
	repo.cells = {0: {"water": "", "vertex_ids": PackedInt32Array([0, 1, 2, 3])}}
	repo.vertices = {0: Vector2.ZERO, 1: Vector2(side, 0), 2: Vector2(side, side), 3: Vector2(0, side)}
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [side, side]})
	ctx.height_fn = height
	return ctx


## The camp a regiment lives in at world XZ `at`, or, `empty`, one it has left there: the model's root.
func _pitched(ctx: Map3DContext, presenter: Map3DUnitCamps, at: Vector2, empty: bool, k := 1.0) -> Node3D:
	var layer: Node3D = add_child_autofree(Node3D.new())
	var site := MapCoords.pack_to_metres(ctx.repo, ctx.to_pack(at))
	var step := Map3DQualityView.new(ctx.repo).road_step()
	if empty:
		var left := Map3DSnapshot.new(10)
		left.abandoned_camps = [site]
		presenter.apply_snapshot(left)
		presenter.sync_empty(layer, ctx, step, k, 0.0)
		return presenter.empty[site]
	presenter.apply_snapshot(_day({"phase": "camped", "build_progress": 1000, "site": {"x_m": site.x, "y_m": site.y}}))
	presenter.sync(layer, ctx, ctx.game, step, "u", null, Vector2.ZERO, 0.0, k, 0.0)
	return presenter.camps["u"]


## The facilities of a pitched camp that are seen.
static func _seen(camp: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for label: String in Map3DUnitCamps.FACILITIES:
		var facility := camp.get_node(NodePath(label)) as Node3D
		if facility.visible:
			out.append(facility)
	return out


## What the kernel lets stand is seen, on ground no house would be built on, and each piece lies on the land:
## no foot of it hangs over the ground or goes under it by more than the ground is uneven there.
func test_a_camp_on_uneven_ground_is_seen_and_lies_on_the_land() -> void:
	var steep := func(p: Vector2) -> float: return 50.0 + p.x * 0.45 - p.y * 0.2
	var rough := func(p: Vector2) -> float: return 50.0 + p.x * 0.2 + sin(p.x * 0.05) * 4.0 + sin(p.y * 0.04) * 5.0
	for height: Callable in [steep, rough]:
		for empty: bool in [false, true]:
			var ctx := _land(height)
			var presenter := Map3DUnitCamps.new()
			presenter._ground = Map3DCampGround.new()
			var camp := _pitched(ctx, presenter, Vector2(250, 250), empty, 11.9)
			var seen := _seen(camp)
			assert_eq(seen.size(), Map3DUnitCamps.FACILITIES.size(), "every facility, left empty: %s" % empty)
			for facility in seen:
				assert_true(facility.global_basis.y.normalized().is_equal_approx(Vector3.UP), "%s stands plumb" % facility.name)
				var box := Map3DUnitCamps.authored_box(facility)
				for corner in 4:
					var foot := facility.global_transform * Vector3(box.position.x + box.size.x * (corner % 2), box.position.y,
						box.position.z + box.size.z * floorf(corner / 2.0))
					var over: float = foot.y - height.call(Vector2(foot.x, foot.z))
					assert_between(over, 0.0 if height == steep else -box.size.y * 11.9 * 0.25,
						ctx.repo.bal("map3d_house_seat_clear_m") + 0.01, "%s at its corner %d" % [facility.name, corner])


## The men fell the trees where they camp: a camp in a wood of the real map is seen, and its ground is handed
## to whoever draws the wood, for as long as it stands.
func test_a_camp_in_a_wood_is_seen_and_the_wood_gives_way() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, Map3DWorldLoader.scene_meta(repo.map3d_scene()))
	ctx.height_fn = func(_p: Vector2) -> float: return 5.0
	var ground := Map3DCampGround.of(repo, ctx.meta, {}, func(_p: Vector2) -> bool: return false, 40.0)
	var woods := Image.load_from_file(repo.map3d_dir().path_join("bake/woods.png"))
	var at := _deep_in(woods, ctx, ground)
	assert_ne(at, Vector2.INF, "the pack has a wood with no road through it")
	for empty: bool in [false, true]:
		var presenter := Map3DUnitCamps.new()
		presenter._ground = ground
		assert_false(presenter.take_changed())
		var camp := _pitched(ctx, presenter, at, empty, 11.9)
		assert_eq(_seen(camp).size(), Map3DUnitCamps.FACILITIES.size(), "every facility, left empty: %s" % empty)
		assert_true(presenter.take_changed(), "the woods are told")
		var cleared := presenter.clearings(0.75)
		assert_eq(cleared.size(), 1)
		var open := Rect2(cleared[0].at - cleared[0].half, cleared[0].half * 2.0)
		for facility in _seen(camp):
			var box := facility.global_transform * Map3DUnitCamps.authored_box(facility)
			assert_true(open.grow(0.01).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "no tree in " + facility.name)
		assert_gt(cleared[0].pad, 0.0)
		presenter.apply_snapshot(Map3DSnapshot.new(11))
		presenter.sync_empty(null, ctx, 40.0, 1.0, 0.0)
		presenter.prune({})
		assert_true(presenter.take_changed())
		assert_eq(presenter.clearings(0.75), [] as Array[Map3DUnitGround.Box], "the trees stand again when it is gone")


## The middle of the first stretch of wood, 300 m each way, with nothing in it a camp keeps off; INF with none.
static func _deep_in(woods: Image, ctx: Map3DContext, ground: Map3DCampGround) -> Vector2:
	var texel := Map3DLayerThemes.FIELD_MAP_M_PER_TEXEL
	var reach := ceili(150.0 / texel)
	for y in range(reach, woods.get_height() - reach, reach * 4):
		for x in range(reach, woods.get_width() - reach, reach * 4):
			var at := ctx.bounds.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * texel
			var square := Rect2(at - Vector2.ONE * 150.0, Vector2.ONE * 300.0)
			var spots := range(-reach, reach + 1)
			if woods.get_pixel(x, y).r > 0.0 and MapEconomy.contains_land(ctx.repo, ctx.to_pack(at)) \
					and ground.clear(PackedVector2Array([square.position, Vector2(square.end.x, square.position.y), square.end, Vector2(square.position.x, square.end.y)])) \
					and spots.all(func(i: int) -> bool: return woods.get_pixel(x + i, y).r > 0.0 and woods.get_pixel(x, y + i).r > 0.0):
				return at
	return Vector2.INF


func test_a_camp_keeps_off_water_and_what_is_built() -> void:
	var flat := func(_p: Vector2) -> float: return 5.0
	for empty: bool in [false, true]:
		var ctx := _land(flat)
		var wet := Map3DUnitCamps.new()
		wet._ground = Map3DCampGround.new()
		wet._ground.at_sea = func(_p: Vector2) -> bool: return true
		assert_eq(_seen(_pitched(ctx, wet, Vector2(250, 250), empty)).size(), 0, "none on the water")
		var road := PackedVector2Array([Vector2(246, 0), Vector2(254, 0), Vector2(254, 500), Vector2(246, 500)])
		var built := Map3DUnitCamps.new()
		built._ground = Map3DCampGround.new()
		built._ground.keep_off(road)
		var seen := _seen(_pitched(ctx, built, Vector2(250, 250), empty))
		assert_eq(seen.size(), Map3DUnitCamps.FACILITIES.size(), "there is room beside the road")
		for facility in seen:
			var box := facility.global_transform * Map3DUnitCamps.authored_box(facility)
			assert_true(box.position.x >= 254.0 or box.end.x <= 246.0, "%s stands off the road" % facility.name)
	assert_eq(_seen(_pitched(_land(flat, 100.0), _on_open_ground(), Vector2(250, 250), false)).size(), 0, "none past the land's end")


## Beside a bank a camp's pieces take the gentle ground; where all of it is as steep they are seen all the same.
func test_a_facility_takes_a_gentle_spot_before_a_steep_one() -> void:
	var bank := func(p: Vector2) -> float: return 50.0 + maxf(p.x - 250.0, 0.0) * 1.5
	var most := SuiteData.repo().bal("army_camp_max_slope") / 1000.0
	var beside := _seen(_pitched(_land(bank), _on_open_ground(), Vector2(240, 250), false, 4.0))
	assert_eq(beside.size(), Map3DUnitCamps.FACILITIES.size())
	for facility in beside:
		assert_lte(absf(facility.global_basis.x.y / facility.global_basis.x.x), most, facility.name)
	var on_it := _seen(_pitched(_land(bank), _on_open_ground(), Vector2(400, 250), false, 4.0))
	assert_eq(on_it.size(), Map3DUnitCamps.FACILITIES.size(), "seen on the bank too")


static func _on_open_ground() -> Map3DUnitCamps:
	var out := Map3DUnitCamps.new()
	out._ground = Map3DCampGround.new()
	return out


func test_installed_stage_assets_share_the_camp_scene_with_separated_facilities() -> void:
	var path := "res://scenes/models/buildings/field_camp.tscn"
	for phase: String in ["building", "camped", "packing"]:
		assert_eq(GameArt.path(GameArt.CAMP_MODELS, Map3DUnitCamps.asset_key(phase)), path)
	var scene := load(path) as PackedScene
	assert_not_null(scene)
	if scene == null:
		return
	var camp := scene.instantiate() as Node3D
	autofree(camp)
	var footprints: Array = []
	for label: String in Map3DUnitCamps.FACILITIES:
		var node := camp.get_node_or_null(NodePath(label)) as Node3D
		assert_not_null(node, label + " is independently staged and grounded")
		if node == null:
			continue
		var box := node.transform * Map3DUnitCamps.authored_box(node)
		assert_gt(box.size.length(), 0.0, label + " has real model geometry")
		var polygon := Map3DHouseApron.corners(Map3DHouse.new(), box, 0.0)
		for other: Dictionary in footprints:
			assert_true(Geometry2D.intersect_polygons(polygon, other["polygon"]).is_empty(),
				label + " has a separated footprint from " + String(other["name"]))
		footprints.append({"name": label, "polygon": polygon})


func test_recreating_the_view_cannot_move_camp_with_regiment_facing_or_formation() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [500, 500]})
	var site := MapCoords.pack_to_metres(repo, Vector2(100, 100))
	var snapshot := _day({"phase": "camped", "build_progress": 1000, "site": {"x_m": site.x, "y_m": site.y}})
	var transforms: Array = []
	for yaw: float in [0.0, PI]:
		var presenter := Map3DUnitCamps.new()
		presenter._ground = Map3DCampGround.new()
		var layer := Node3D.new()
		add_child_autofree(layer)
		var root := Node3D.new()
		layer.add_child(root)
		presenter.camps["u"] = root
		presenter.apply_snapshot(snapshot)
		presenter.sync(layer, ctx, ctx.game, Map3DQualityView.new(ctx.repo).road_step(), "u", null, Vector2.ZERO, yaw, 1.0, 6.0)
		transforms.append(root.transform)
	assert_eq(transforms[0], transforms[1], "camp belongs to its saved site across screen recreation")


## The grid answers as a comparison with every obstacle would, across its cells' edges too.
func test_the_ground_s_grid_misses_no_obstacle() -> void:
	var ground := Map3DCampGround.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = 3
	var obstacles: Array = []
	var square := func(side: float) -> PackedVector2Array:
		var at := Vector2(chance.randf_range(-400, 400), chance.randf_range(-400, 400))
		return PackedVector2Array([at, at + Vector2(side, 0), at + Vector2(side, side), at + Vector2(0, side)])
	for i in 60:
		obstacles.append(square.call(chance.randf_range(2.0, 150.0)))
		ground.keep_off(obstacles[-1])
	var blocked := 0
	for i in 300:
		var spot: PackedVector2Array = square.call(30.0)
		var hit := obstacles.any(func(o: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(spot, o).is_empty())
		assert_eq(ground.clear(spot), not hit, str(spot))
		blocked += int(hit)
	assert_between(blocked, 30, 270, "the squares try both answers")


## The first camp waits for its ground: nothing is worked out on the frame that asks.
func test_a_camp_is_pitched_once_a_worker_has_found_its_ground() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [500, 500]})
	ctx.height_fn = func(_p: Vector2) -> float: return 5.0
	repo.balance["frame_share_ms"] = 6.0
	ctx.share = add_child_autofree(FrameShare.new(repo))
	ctx.share.set_process(false)
	var layer := Node3D.new()
	add_child_autofree(layer)
	var presenter := Map3DUnitCamps.new()
	var site := MapCoords.pack_to_metres(repo, Vector2(100, 100))
	presenter.apply_snapshot(_day({"phase": "camped", "build_progress": 1000,
		"site": {"x_m": site.x, "y_m": site.y}}))
	var step := Map3DQualityView.new(repo).road_step()
	presenter.sync(layer, ctx, ctx.game, step, "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
	assert_true(presenter.camps.is_empty())
	ctx.clear_ground.finish()
	repo.balance["frame_share_ms"] = 0.0
	presenter.sync(layer, ctx, ctx.game, step, "u", null, Vector2.ZERO, 0.0, 1.0, 0.0)
	assert_true(presenter.camps.has("u"))


## A camp nobody lives in stands whole where it was left, and goes when the snapshot names it no more.
func test_an_abandoned_camp_stands_where_it_was_left() -> void:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [500, 500]})
	ctx.height_fn = func(_p: Vector2) -> float: return 5.0
	var layer := Node3D.new()
	add_child_autofree(layer)
	var presenter := Map3DUnitCamps.new()
	presenter._ground = Map3DCampGround.new()
	var at := MapCoords.pack_to_metres(repo, Vector2(100, 100))
	var snapshot := Map3DSnapshot.new(10)
	snapshot.abandoned_camps = [at]
	presenter.apply_snapshot(snapshot)
	var step := Map3DQualityView.new(repo).road_step()
	presenter.sync_empty(layer, ctx, step, 1.0, 0.0)
	assert_eq(presenter.empty.keys(), [at])
	assert_eq(presenter.empty[at].position, Vector3(100, 0, 100))
	presenter.prune({})
	assert_eq(presenter.empty.size(), 1, "it is no regiment's")
	presenter.apply_snapshot(Map3DSnapshot.new(11))
	presenter.sync_empty(layer, ctx, step, 1.0, 0.0)
	assert_eq(presenter.empty.size(), 0)
