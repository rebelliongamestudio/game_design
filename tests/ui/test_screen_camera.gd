extends "res://tests/ui/battle_window_test.gd"
## The map looks where the player left it when a talk opens over it and when the talk is over.


func test_the_camera_stays_over_a_change_of_screen() -> void:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root.set_process(false)
	root.force_map3d_scene(true)
	root._switch_to(GameShell.State.COURT)
	await wait_process_frames(2)
	var view := root.reign_screen().map3d_view()
	assert_not_null(view.context(), "the map is built")
	var home := view.context().cam.target
	view.look_at_pack(view.context().to_pack(home + Vector2(3000.0, 1500.0)), 4000.0)
	var target := view.context().cam.target
	var distance := view.context().cam.distance
	assert_gt(target.distance_to(home), 100.0)
	for state: GameShell.State in [GameShell.State.CONVERSATION, GameShell.State.COURT]:
		root._switch_to(state)
		await wait_process_frames(1)
		var now := root.reign_screen().map3d_view()
		assert_ne(now, view, "another screen's map")
		assert_almost_eq(now.context().cam.target, target, Vector2.ONE)
		assert_almost_eq(now.context().cam.distance, distance, 1.0)
		view = now
