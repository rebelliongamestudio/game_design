extends GutTest
## Map3DPauseCompass: when the compass comes, turns, rests and goes.

const SuiteData := preload("res://tests/suite_data.gd")
const FRAME := 1.0 / 60.0

var _speed := 1
var _held := false
var _compass: Map3DPauseCompass


func before_each() -> void:
	_speed = 1
	_held = false
	var ctx := Map3DContext.new(SuiteData.repo(), {})
	ctx.game.clock_fn = func() -> int: return _speed
	ctx.game.held_fn = func() -> bool: return _held
	var view := (load("res://scenes/map3d/world_map_3d.tscn") as PackedScene).instantiate()
	add_child_autofree(view)
	_compass = view.get_node("PauseCompass")
	_compass.bind(ctx.game, ctx.cam)
	_compass.set_process(false)


func _play(seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		_compass.step(FRAME)


func test_it_turns_ever_slower_and_pales_to_its_rest() -> void:
	_play(1.0)
	assert_eq(_compass.strength(), 0.0, "nothing lies over a map that moves")
	_speed = 0
	_play(_compass.waits_s + _compass.comes_s)
	var strong := _compass.strength()
	var before := _compass.to_turn_deg()
	_play(0.3)
	var first := before - _compass.to_turn_deg()
	before = _compass.to_turn_deg()
	_play(0.3)
	assert_between(before - _compass.to_turn_deg(), 0.001, first - 0.001, "ever slower")
	_play(_compass.settles_s)
	assert_eq(_compass.to_turn_deg(), 0.0, "north is the map's north again")
	assert_almost_eq(_compass.strength(), _compass.resting_alpha, 0.0001)
	assert_lt(_compass.strength(), strong)


func test_a_very_short_stop_shows_nothing() -> void:
	_play(1.0)
	_speed = 0
	_play(_compass.waits_s * 0.7)
	_speed = 1
	_play(0.5)
	assert_eq(_compass.strength(), 0.0)


func test_it_goes_as_time_runs() -> void:
	_speed = 0
	_play(4.0)
	_speed = 1
	_play(_compass.leaves_s + FRAME)
	assert_eq(_compass.strength(), 0.0)


func test_stops_close_together_do_not_turn_it_each_time() -> void:
	_speed = 0
	_play(4.0)
	_speed = 1
	_play(_compass.again_s * 0.5)
	_speed = 0
	_play(_compass.waits_s + FRAME * 2.0)
	assert_eq(_compass.to_turn_deg(), 0.0, "it comes back at rest")
	_speed = 1
	_play(_compass.again_s + 1.0)
	_speed = 0
	_play(_compass.waits_s + FRAME * 2.0)
	assert_gt(_compass.to_turn_deg(), 0.0, "a stop of its own is seen again")


func test_it_is_away_under_a_page_and_back_at_rest_after_it() -> void:
	_speed = 0
	_play(4.0)
	_held = true
	_play(1.0)
	assert_eq(_compass.strength(), 0.0)
	_held = false
	_play(1.0)
	assert_eq(_compass.to_turn_deg(), 0.0)
	assert_almost_eq(_compass.strength(), _compass.resting_alpha, 0.0001)


func test_it_takes_no_click() -> void:
	assert_eq(_compass.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_lt(_compass.get_index(), _compass.get_node("../Hud").get_index(), "the map's marks stand over it")
