extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const K := 6.0


## A map of `side` square metres, one pack px a metre, its ground as `height` says and nothing built on it, whose
## regiment "u" has its camp at (1000, 1000).
class Field:
	## A camp from its saved row, the regiment fighting when the row says `under_attack`.
	static func camp_of(row: Dictionary) -> Map3DSnapshot.Camp:
		var stands := Regiment.Camp.new()
		stands.read(row)
		return Map3DSnapshot.Camp.new(stands, bool(row.get("under_attack", false)))


	static func day(row: Dictionary, committed := false) -> Map3DSnapshot:
		var snapshot := Map3DSnapshot.new(10)
		snapshot.camps["u"] = camp_of(row)
		snapshot.day_committed = committed
		return snapshot

	var ctx: Map3DContext
	var layer: Node3D
	var camps := Map3DUnitCamps.new()
	var walk := Map3DUnitWalk.new()
	var pieces: Dictionary = {}
	var state: GameState
	var share := 0.0
	var site: Vector2i

	func _init(height: Callable, side := 2000.0) -> void:
		var repo := SuiteData.repo()
		repo.cells = {0: {"water": "", "vertex_ids": PackedInt32Array([0, 1, 2, 3])}}
		repo.vertices = {0: Vector2.ZERO, 1: Vector2(side, 0), 2: Vector2(side, side), 3: Vector2(0, side)}
		ctx = Map3DContext.new(repo, {"m_per_px": 1.0, "pack_origin": [0, 0], "pack_px": [side, side]})
		ctx.height_fn = height
		site = MapCoords.pack_to_metres(repo, Vector2(1000, 1000))
		state = GameState.new()
		var unit := Unit.new()
		unit.regiment_code = "u"
		unit.kingdom_code = repo.resolve_realm("player_realm")
		state.army_roster["u"] = unit
		ctx.game.state_fn = func() -> GameState: return state
		ctx.game.day_fn = func() -> float: return share
		var piece := Map3DPiece.new()
		piece.build.node = Node3D.new()
		pieces["u"] = piece
		walk._stands.__ground = Map3DCampGround.new()

	func shows(snapshot: Map3DSnapshot) -> void:
		camps.apply_snapshot(snapshot)
		camps.step(layer, ctx, ctx.game, walk, pieces, K, 0.0)

	func lived(phase := "camped", built := 1000) -> Map3DSnapshot:
		return day({"phase": phase, "build_progress": built, "site": {"x_m": site.x, "y_m": site.y}})

	func left() -> Map3DSnapshot:
		var out := Map3DSnapshot.new(10)
		out.abandoned_camps = [site]
		return out


func _field(height := func(_p: Vector2) -> float: return 5.0) -> Field:
	var out := Field.new(height)
	out.layer = add_child_autofree(Node3D.new())
	autofree((out.pieces["u"] as Map3DPiece).build.node)
	return out


func test_a_camp_comes_down_from_the_days_start_and_an_attack_does_not_stop_it() -> void:
	var camp := {"phase": "packing", "build_progress": 1000, "last_updated_day": 10}
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 10, 0.9, 0.5), 1.0, "a late order waits until tomorrow")
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 11, 0.25, 0.5), 0.5)
	camp["under_attack"] = true
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 11, 0.375, 0.5), 0.25)
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 11, 0.75, 0.5), 0.0)


func test_a_camp_goes_up_from_what_stands_and_nobody_builds_while_he_fights() -> void:
	var camp := {"phase": "building", "build_progress": 250}
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 10, 0.125, 0.5), 0.5)
	camp["under_attack"] = true
	assert_eq(Map3DUnitCamps.progress(Field.camp_of(camp), 10, 0.125, 0.5), 0.25)


func test_the_size_goes_by_the_men() -> void:
	var repo := SuiteData.repo()
	var sizes := {1: "small", 400: "small", 401: "medium", 700: "medium", 701: "large", 1000: "large"}
	for men: int in sizes:
		assert_eq(Map3DUnitCamps.size_for(repo, men), sizes[men], str(men))


func test_snapshot_is_forwarded_by_units() -> void:
	var layer: Map3DLayerUnits = autofree(Map3DLayerUnits.new())
	layer.apply_snapshot(Field.day({"phase": "camped", "site": {"x_m": 1000, "y_m": 2000}}))
	assert_eq(layer._camps.snapshot().camps["u"].stands.phase, "camped")


## The installed models: each size has its men, 3 to 6, its hearth and its marks, and the bigger is the wider.
func test_the_three_camps_are_installed() -> void:
	var men := {"small": 3, "medium": 4, "large": 6}
	var wide := 0.0
	for size: String in men:
		var camp := Map3DCamp.of(size)
		assert_not_null(camp, size)
		if camp == null:
			continue
		add_child_autofree(camp)
		camp.lay(Vector2.ZERO, K, func(_p: Vector2) -> float: return 0.0)
		camp.stand(1.0)
		camp.settle(Color.RED, true)
		assert_eq(camp.men(), men[size], size)
		assert_gt(camp.reach(), wide)
		wide = camp.reach()
		assert_lt(Vector2(camp.hearth().x, camp.hearth().z).length(), camp.reach() * 0.5, "the hearth is in the middle")
		for phase: String in ["building", "packing", ""]:
			camp.mark(phase)
			assert_eq([(camp.get_node("Building") as Node3D).visible, (camp.get_node("Packing") as Node3D).visible],
				[phase == "building", phase == "packing"], phase)
		camp.settle(Color.TRANSPARENT, false)
		assert_eq(camp.men(), 0)


func test_a_regiment_in_its_camp_is_drawn_as_the_camp() -> void:
	var f := _field()
	f.shows(f.lived())
	var camp := f.camps.home_of("u")
	assert_not_null(camp)
	assert_eq(camp.at(), Vector2(1000, 1000), "on its site")
	assert_eq(camp.size, "small")
	assert_eq(camp.standing(), 1.0)
	assert_gt(camp.men(), 0)


## Marching out, coming in and marching by change who lives there and not the camp.
func test_a_camp_left_standing_stays_where_it_is_with_nobody_in_it() -> void:
	var f := _field()
	f.shows(f.lived())
	var camp := f.camps.home_of("u")
	f.shows(f.left())
	assert_null(f.camps.home_of("u"))
	assert_eq(f.camps.camps[f.site], camp, "the same camp")
	assert_eq([camp.men(), camp.standing()], [0, 1.0])
	f.shows(f.lived())
	assert_eq(f.camps.home_of("u"), camp)
	assert_gt(camp.men(), 0)
	f.shows(Map3DSnapshot.new(11))
	assert_eq(f.camps.camps.size(), 0, "one that has fallen down is gone")


func test_a_camp_stays_where_it_is_when_another_regiment_comes_to_live_in_it() -> void:
	var f := _field()
	f.shows(f.left())
	var camp: Map3DCamp = f.camps.camps[f.site]
	var stood := camp.at()
	f.site += Vector2i(40, 0)  # the kernel gives a camp the place of whoever moves in
	f.shows(f.lived())
	f.shows(f.lived())
	assert_eq(f.camps.camps.size(), 1)
	assert_eq(f.camps.home_of("u").at(), stood)
	assert_gt(f.camps.home_of("u").men(), 0)


func test_the_mark_shows_what_is_being_done() -> void:
	var f := _field()
	for phase: String in ["building", "packing", "camped"]:
		f.shows(f.lived(phase, 500))
		var camp := f.camps.home_of("u")
		assert_eq((camp.get_node("Building") as Node3D).visible, phase == "building", phase)
		assert_eq((camp.get_node("Packing") as Node3D).visible, phase == "packing", phase)


## A resolved day's save, loaded with a fresh clock, does not put up again what was taken down.
func test_a_camp_taken_down_today_does_not_come_back() -> void:
	var f := _field()
	var gone := f.lived("packing", 500)
	gone.day_committed = true
	f.shows(gone)
	assert_null(f.camps.home_of("u"))


## No two camps overlap, however near their sites are.
func test_camps_do_not_overlap() -> void:
	var f := _field()
	var near := Map3DSnapshot.new(10)
	for x: int in [1000, 1010, 1040]:
		near.abandoned_camps.append(MapCoords.pack_to_metres(f.ctx.repo, Vector2(x, 1000)))
	for i in 3:
		f.shows(near)
	var all := f.camps.camps.values()
	assert_eq(all.size(), 3)
	for i in 3:
		for j in i:
			assert_gte((all[i] as Map3DCamp).at().distance_to((all[j] as Map3DCamp).at()), (all[i] as Map3DCamp).reach() + (all[j] as Map3DCamp).reach() - 0.01)


## On steep and on rough ground the camp stands, and each of its men and its hearth on the land under him.
func test_a_camp_lies_on_the_land() -> void:
	var steep := func(p: Vector2) -> float: return 50.0 + p.x * 0.45 - p.y * 0.2
	var rough := func(p: Vector2) -> float: return 50.0 + p.x * 0.2 + sin(p.x * 0.05) * 4.0 + sin(p.y * 0.04) * 5.0
	for height: Callable in [steep, rough]:
		var f := _field(height)
		f.shows(f.lived())
		var camp := f.camps.home_of("u")
		assert_not_null(camp)
		for spot: Node3D in camp.find_children("Man_*", "Node3D", true, false):
			var at := spot.global_position
			assert_almost_eq(at.y, float(height.call(Vector2(at.x, at.z))), 0.05, "%s of the small camp stands on the ground" % spot.name)
		assert_almost_eq(camp.hearth().y, float(height.call(Vector2(camp.hearth().x, camp.hearth().z))), 0.05)


## In a battle its regiment is a block again, and the camp stands clear behind it with nobody in it.
func test_in_a_battle_the_camp_stands_behind_the_line() -> void:
	var f := _field()
	f.shows(f.lived())
	f.shows(f.lived())
	var camp: Map3DCamp = f.camps.camps[f.site]
	var home := camp.at()
	var piece: Map3DPiece = f.pieces["u"]
	piece.battle = Map3DPiece.InBattle.new()
	piece.battle.lay_deg = 90
	var foe := MapCoords.facing_vector(90)
	var line := func(middle: Vector2) -> void:
		piece.battle.groups.clear()
		for i in 3:
			var group := Map3DPiece.Group.new()
			var at := MapCoords.pack_to_metres(f.ctx.repo, f.ctx.to_pack(middle + foe.orthogonal() * i * 20.0))
			group.x_m = at.x
			group.y_m = at.y
			group.figure = Map3DPiece.new()
			group.figure.build.node = autofree(Node3D.new())
			group.figure.build.extent = Vector2(1, 1)
			piece.battle.groups.append(group)
	line.call(home)
	f.shows(f.lived())
	assert_null(f.camps.home_of("u"), "its men are the block")
	assert_eq(camp.men(), 0)
	var behind := camp.at()
	assert_almost_eq((home - behind).dot(foe), camp.reach() + Vector2(1, 1).length(), 1.0, "clear behind the line")
	line.call(home + foe * 5.0)
	f.shows(f.lived())
	assert_eq(camp.at(), behind, "it stays while the line does not come into it")
	line.call(behind)
	f.shows(f.lived())
	assert_gt((behind - camp.at()).dot(foe), camp.reach(), "the line fell back into it")
	piece.battle = null
	f.shows(f.lived())
	assert_eq(camp.at(), home, "after the battle")


## The wood and the grass give way for as long as a camp stands.
func test_the_wood_and_the_grass_give_way_to_a_camp() -> void:
	var f := _field()
	assert_false(f.camps.take_moved())
	f.shows(f.left())
	assert_true(f.camps.take_moved())
	assert_false(f.camps.take_moved(), "said once")
	assert_eq(f.camps.clearings(0.75).size(), 1)
	var camp: Map3DCamp = f.camps.camps[f.site]
	assert_eq(f.camps.clearings(0.75)[0].at, camp.at())
	var bare := Map3DSwardBare.drawn({}, camp.at() - Vector2.ONE * Map3DSwardBare.SIDE * 0.5, f.camps.trodden())
	@warning_ignore("integer_division")
	var middle := Map3DSwardBare.PX / 2
	for way: Vector2 in [Vector2.ZERO, Vector2(0.9, 0.0), Vector2(0.0, -0.9), Vector2(0.6, 0.6)]:
		var texel := Vector2i((way * camp.reach() / Map3DSwardBare.M_PER_PX).round()) + Vector2i.ONE * middle
		assert_gt(bare.get_pixelv(texel).r, 0.5, "no grass at %s of the camp" % way)
	assert_eq(bare.get_pixelv(Vector2i.ONE * middle + Vector2i(ceili(camp.reach() * 1.3 / Map3DSwardBare.M_PER_PX), 0)).r, 0.0, "and grass round it")
	f.shows(Map3DSnapshot.new(11))
	assert_true(f.camps.take_moved())
	assert_eq(f.camps.clearings(0.75).size(), 0)
	assert_eq(f.camps.trodden().size(), 0)


func test_the_mark_s_stroke_is_raised_slowly_and_falls_quickly() -> void:
	assert_eq(Map3DCamp.swing(0.0), 1.0, "it begins on the blow before")
	assert_eq(Map3DCamp.swing(0.55), 0.0, "raised")
	assert_almost_eq(Map3DCamp.swing(0.75), 1.0, 0.001, "struck")
	assert_eq(Map3DCamp.swing(0.99), 1.0, "it rests there")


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
		if i % 2 == 1:   # a slanted one with a hollow side, whose box's middle may lie outside it
			var o: PackedVector2Array = obstacles[-1]
			var side := o[2] - o[0]
			obstacles[-1] = PackedVector2Array([o[0], o[0] + side * Vector2(1.0, 0.2), o[0] + side * Vector2(0.25, 0.3), o[0] + side * Vector2(0.1, 1.0)])
		ground.keep_off(obstacles[-1])
	var blocked := 0
	for i in 300:
		var spot: PackedVector2Array = square.call(30.0)
		var hit := obstacles.any(func(o: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(spot, o).is_empty())
		assert_eq(ground.clear(spot), not hit, str(spot))
		assert_eq(ground.clear_square((spot[0] + spot[2]) * 0.5, 15.0), not hit, str(spot))
		blocked += int(hit)
	assert_between(blocked, 30, 270, "the squares try both answers")
