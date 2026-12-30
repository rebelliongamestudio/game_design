extends "res://tests/war_room/war_room_view_test.gd"
## What the room's first lay would wait for is begun while it is shut (WarRoomView.make_ready): the wall's two
## pictures and the home sheet's relief. Laid from it, the room is what it is laid without.


func after_each() -> void:
	LookTables.numbers["frame_share_ms"] = 0.0


func _shared() -> FrameShare:
	LookTables.numbers["frame_share_ms"] = 6.0
	var share: FrameShare = add_child_autofree(FrameShare.new())
	share.set_process(false)
	share.steps_a_frame = 100
	return share


## A room nobody has opened, in the tree and shut.
func _shut() -> WarRoomView:
	var out: WarRoomView = load("res://scenes/war_room/war_room.tscn").instantiate()
	out.set_anchors_preset(Control.PRESET_TOP_LEFT)
	out.size = Vector2(1000, 600)
	out.visible = false
	add_child_autofree(out)
	return out


func _open(room: WarRoomView, share: FrameShare, index: int) -> void:
	room.bind(repo, func() -> GameState: return state, func() -> bool: return true, Callable(), share)
	room.set_active(true)
	room.lay_sheet(index)


func _wall(room: WarRoomView) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for node: MeshInstance3D in [room._chart, room.get_node("%WallMap")]:
		out.append((node.material_override as StandardMaterial3D).albedo_texture)
	return out


func _settle(share: FrameShare) -> void:
	for i in 2000:
		share.share_out()
		if share.__works.all(func(work: FrameWork) -> bool: return not work.pending):
			return
		OS.delay_msec(2)


func test_the_first_lay_finds_all_that_it_waits_for() -> void:
	var share := _shared()
	var home := _town_sheet()
	repo.forget_derived()   # so that no other test has had them painted
	var room := _shut()
	room.make_ready(repo, share, home)
	_settle(share)
	assert_false(null in _wall(room), "the pictures hang before anybody opens the room")
	if WarBake.of(repo) != null:
		assert_null(room._relief, "the bitmap they were painted from is let go")
		assert_eq(room.__pictures.__jobs.size(), 0)
	var hung := _wall(room)
	var draft := room.__relief_work.__draft
	assert_not_null(draft)
	assert_false(room.__relief_work.__job.pending, "the relief is worked out")
	room.make_ready(repo, share, home)
	assert_same(room.__relief_work.__draft, draft, "asked again, it begins nothing")
	_open(room, share, home)
	assert_eq(_wall(room), hung, "none is painted again")
	view.lay_sheet(home)
	assert_eq(room._heights, view._heights)
	assert_eq(room._table.mesh.surface_get_arrays(0), view._table.mesh.surface_get_arrays(0), "the table laid without")


## Only what the woods' bitmap says is kept of it: the canopy and the conifers, to the byte.
func test_the_woods_keep_their_two_channels() -> void:
	var bake := WarBake.of(repo)
	if bake == null or not FileAccess.file_exists(repo.map3d_dir() + "/bake/woods.png"):
		pass_test("no bake in this checkout")
		return
	var file := Image.load_from_file(repo.map3d_dir() + "/bake/woods.png")
	var kept := bake.load_woods()
	assert_eq(kept.get_format(), Image.FORMAT_RG8)
	assert_eq(kept.get_size(), file.get_size())
	var differ := 0
	for y in range(0, file.get_height(), 7):
		for x in range(0, file.get_width(), 5):
			var a := file.get_pixel(x, y)
			var b := kept.get_pixel(x, y)
			differ += int(a.r != b.r or a.g != b.g)
	assert_eq(differ, 0)


## Another reign may have another home, or the player asks for another sheet: that one is laid.
func test_another_home_is_laid_whatever_was_made_ready() -> void:
	var share := _shared()
	var home := _town_sheet()
	var other := 0 if home != 0 else 1
	var room := _shut()
	room.make_ready(repo, share, other)
	room.make_ready(repo, share, home)   # while the first is still being worked out
	_open(room, share, home)
	view.lay_sheet(home)
	assert_eq(room._heights, view._heights)
	var third := _shut()
	third.make_ready(repo, share, other)
	_open(third, share, home)
	assert_eq(third._heights, view._heights)


## A save may bring another map pack: what was made of the old one is not hung, nor kept for anybody.
func test_another_pack_has_its_own_pictures() -> void:
	var share := _shared()
	var room := _shut()
	room.make_ready(repo, share, 0)
	repo.forget_derived()   # as the pack's loader does, here with the threads still at work
	room.make_ready(repo, share, 0)
	_settle(share)
	var again := _shut()
	again.make_ready(repo, share, 0)
	assert_eq(_wall(again), _wall(room), "the new pack's, shared")
	repo.forget_derived()
	_open(again, share, 0)
	for i in 2:
		assert_ne(_wall(again)[i], _wall(room)[i], "painted for the pack that is there as the room opens")
	var last := _shut()
	last.make_ready(repo, share, 0)
	assert_eq(_wall(last), _wall(again), "and kept for the next")


## What the ink reads of the pack is worked out once: after its works, a sheet's strokes add nothing to it.
func test_the_inks_works_are_all_that_it_works_out_once() -> void:
	repo.forget_derived()
	for work: Callable in WarSheetInk.pack_works(repo):
		work.call()
	var kept := [RoadGraph.of_pack(repo), WarEconomy.trade_flows(repo), Elevation.landmarks(repo), TownOutput.works(repo)]
	WarSheetInk.strokes(repo, view.st.land, WarSheets.union(repo, [_town_sheet()]), 512)
	var after := [RoadGraph.of_pack(repo), WarEconomy.trade_flows(repo), Elevation.landmarks(repo), TownOutput.works(repo)]
	for i in kept.size():
		assert_true(is_same(kept[i], after[i]), "kept, %d" % i)
