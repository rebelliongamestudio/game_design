extends SessionTest
## The map's one time (Map3DMotion): while the clock stands nothing on the map moves, the camera
## and the HUD go on, and what stood goes on from where it was.

const SuiteData := preload("res://tests/suite_data.gd")
const FixtureWorld := preload("res://tests/map3d/fixture_world.gd")
const SourceCode := preload("res://tests/source_code.gd")
const FRAME := 1.0 / 60.0

var _speed := 1
var _held := false


func before_each() -> void:
	super.before_each()
	_speed = 1
	_held = false


func _view() -> Map3DView:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	var view := Map3DView.create(repo, FixtureWorld.empty()).feed(func() -> GameState: return state,
		func() -> int: return _speed, Callable(), Callable(), Callable(), null, func() -> bool: return _held)
	view.size = Vector2(1280, 720)
	add_child_autofree(view)
	view.activate()
	view.set_process(false)  # the test steps its frames
	return view


func _run(motion: Map3DMotion, seconds: float, clock: int, held := false, acts := false) -> void:
	for i in roundi(seconds / FRAME):
		motion.step(FRAME, clock, held, acts)


func test_a_stopped_clock_stops_the_map_and_it_goes_on_from_there() -> void:
	var motion := Map3DMotion.new()
	_run(motion, 3.0, 2)
	assert_false(motion.still)
	assert_almost_eq(motion.seconds, 3.0, 0.001)
	_run(motion, 5.0, 0)
	assert_true(motion.still)
	assert_almost_eq(motion.seconds, 3.0, 0.001, "no time passes on the map")
	assert_eq(motion.of(FRAME), 0.0)
	assert_eq(motion.speed, 2, "what stands was drawn at the speed it had")
	motion.step(FRAME, 1, false, false)
	assert_almost_eq(motion.seconds, 3.0 + FRAME, 0.0001, "it goes on without a jump")


func test_a_new_map_comes_alive_before_it_stands() -> void:
	var motion := Map3DMotion.new()
	_run(motion, LookTables.number("map3d_still_after_s") * 0.5, 0)
	assert_false(motion.still)
	_run(motion, LookTables.number("map3d_still_after_s"), 0)
	assert_true(motion.still)


func test_a_scene_plays_out_in_held_time_but_the_players_own_pause_stops_it() -> void:
	var motion := Map3DMotion.new()
	_run(motion, 3.0, 1)
	motion.step(FRAME, 0, true, true)
	assert_false(motion.still, "the champions ride while the battle waits")
	motion.step(FRAME, 0, true, false)
	assert_true(motion.still, "and the map stands once they have ridden")
	motion.step(FRAME, 0, false, true)
	assert_true(motion.still, "a pause in the middle of a march stops everybody")


func test_the_view_holds_every_moving_part_and_lets_it_go() -> void:
	var view := _view()
	var world := view._world
	var wind := world.get_node("Wind") as Map3DLayerWind
	for i in 120:
		view._process(FRAME)
		wind._process(FRAME)
	_speed = 0
	view._process(FRAME)
	var blown := wind.live_time()
	var clouds := view._clouds._field.clouds.map(func(c: Map3DCloudField.Cloud) -> Vector2: return c.pos)
	var hour := Map3DDaylight.hour()
	for i in 60:
		view._process(FRAME)
		wind._process(FRAME)
	assert_eq(wind.live_time(), blown)
	assert_eq(view._clouds._field.clouds.map(func(c: Map3DCloudField.Cloud) -> Vector2: return c.pos), clouds)
	assert_eq(Map3DDaylight.hour(), hour)
	for layer in Map3DWorld.SELF_MOVING:
		assert_false(world.get_node(layer).can_process(), "%s: its clips and particles stand" % layer)
	assert_eq(view._ctx.game.clock_speed(), 1, "a man stopped in his stride keeps it")
	assert_eq(view._ctx.game.running_speed(), 0)
	_speed = 1
	view._process(FRAME)
	for layer in Map3DWorld.SELF_MOVING:
		assert_true(world.get_node(layer).can_process(), layer)


func test_the_camera_still_moves_over_a_still_map() -> void:
	var view := _view()
	for i in 120:
		view._process(FRAME)
	_speed = 0
	view._process(FRAME)
	assert_true(view._ctx.game.motion.still)
	var was := view._ctx.cam.camera.global_position
	view._rig.pan_by(Vector2(80.0, 0.0))
	view._process(FRAME)
	assert_ne(view._ctx.cam.camera.global_position, was)


## A shader that moves by the engine's TIME would go on while the map stands.
func test_no_shader_of_the_map_moves_by_the_engines_time() -> void:
	var own := RegEx.create_from_string("\\bTIME\\b")
	var at: Array[String] = ["res://scripts/map3d", "res://scenes/map3d"]
	var seen := 0
	while not at.is_empty():
		var dir: String = at.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			at.append(dir + "/" + sub)
		for file in DirAccess.get_files_at(dir):
			var path := dir + "/" + file
			if not file.get_extension() in ["gdshader", "gdshaderinc", "gd"] or file == "map_time.gdshaderinc":
				continue
			seen += 1
			assert_null(own.search(SourceCode.of(path)), "%s reads TIME: MAP_TIME is the map's (map_time.gdshaderinc)" % path)
	assert_gt(seen, 100)
