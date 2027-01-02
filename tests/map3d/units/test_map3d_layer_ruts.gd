extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The ruts a marching column leaves (Map3DLayerRuts): a band laid by the metres walked, deep in
## mud and thin on dry ground, none in a yard or on water, held by a paused clock, gone when its
## days are over, and cleared by another game but not by days that pass at once.

const WORLD := {"m_per_px": 50.0, "pack_origin": [-64000.0, -23220.0], "pack_px": [2560, 929], "sea_y": 5.0}


@warning_ignore("missing_tool")
class FakeUnits extends Map3DLayerUnits:
	var pos: Dictionary = {}

	func drawn_positions() -> Dictionary: return pos
	func built_piece(_code: String) -> Map3DPiece: return null


## A weather whose look the test sets: (wet, mud, snow, overcast).
class FakeWeather extends Map3DLayerWeather:
	var now := Color(0, 1, 0, 0)

	func look_at(_xz: Vector2) -> Color: return now


var _s: GameState
var _clock := 1
var _share := 0.0
var _ctx: Map3DContext
var _ruts: Map3DLayerRuts
var _units: FakeUnits
var _weather: FakeWeather
var _ground_y := 50.0
var _told: Array[PackedVector3Array] = []


func before_each() -> void:
	var repo := SuiteData.repo()
	_s = SuiteData.campaign(repo, 42)
	_clock = 1
	_share = 0.0
	_ground_y = 50.0
	_told.clear()
	_ctx = Map3DContext.new(repo, WORLD)
	_ctx.game.reign = ReignAnswers.of(_ctx.game.repo, _s)
	_ctx.cam.distance = 500.0
	_ctx.game.clock_fn = func() -> int: return _clock
	_ctx.game.day_fn = func() -> float: return _share
	_ctx.height_fn = func(_xz: Vector2) -> float: return _ground_y
	repo.routes = {}  # open country: no road, no water
	repo.rivers = {}
	_units = FakeUnits.new()
	add_child_autofree(_units)
	_weather = FakeWeather.new()
	_ruts = Map3DLayerRuts.new()
	add_child_autofree(_ruts)
	var ground := Map3DDustGround.new()
	ground.bind(_ctx, _weather)
	_ruts.bind(_ctx, _ctx.cam, _ctx.game, _units, _weather, ground)
	_ruts.trodden.connect(func(spots: PackedVector3Array) -> void: _told.append(spots))


## The column walks `metres` east from where it is, a tick of the day with each step.
func _march(metres: float) -> void:
	if not _units.pos.has("r"):
		_units.pos["r"] = Vector2.ZERO
		_ruts.step()
	for i in int(metres / 20.0):
		_units.pos["r"] += Vector2(20.0, 0.0)
		_share += 0.01
		_ruts.step()


func test_a_march_lays_its_band_by_the_metres_walked() -> void:
	_march(600.0)
	assert_almost_eq(float(_ruts.stretch_count()), 600.0 / _ruts.step_m, 2.0)
	var n := _ruts.stretch_count()
	_share += 0.1
	_ruts.step()
	assert_eq(_ruts.stretch_count(), n, "a column that stands lays no more")


func test_a_paused_clock_lays_nothing() -> void:
	_clock = 0
	_march(400.0)
	assert_eq(_ruts.stretch_count(), 0)


func test_mud_takes_a_deep_tread_dry_ground_a_thin_one_and_snow_none() -> void:
	_march(300.0)
	assert_almost_eq(_ruts.depth_of("r").y, 1.0, 0.01, "soaked")
	_weather.now = Color(0, 0, 0, 0)
	_march(100.0)
	assert_almost_eq(_ruts.depth_of("r").y, _ruts.dry_depth, 0.01, "dry")
	_weather.now = Color(0, 0, 1, 0)
	_march(100.0)
	assert_almost_eq(_ruts.depth_of("r").y, 0.0, 0.01, "under snow")


func test_no_band_lies_on_water() -> void:
	_ground_y = 0.0
	_march(400.0)
	assert_eq(_ruts.stretch_count(), 0)


func test_the_band_keeps_out_of_the_yards() -> void:
	var houses := _ctx.houses()
	if houses.is_empty():
		pending("no houses baked in this build")
		return
	var house: Map3DHouse = houses.values()[0][0]
	assert_eq(_ruts.clear_of_houses(house.at), 0.0, "none under a house")
	assert_eq(_ruts.clear_of_houses(Vector2(1.0e7, 1.0e7)), 1.0, "whole in open country")


func test_a_leap_is_not_bridged() -> void:
	_march(300.0)
	var n := _ruts.stretch_count()
	_units.pos["r"] += Vector2(_ruts.jump_m * 3.0, 0.0)
	_share += 0.01
	_ruts.step()
	assert_eq(_ruts.stretch_count(), n)


func test_the_band_goes_when_its_days_are_over_and_not_before() -> void:
	_march(300.0)
	var n := _ruts.stretch_count()
	_s.day += int(_ruts.lasts_days) - 2
	_ruts.step()
	assert_eq(_ruts.stretch_count(), n, "days that pass at once wipe nothing")
	_s.day += 4
	_ruts.step()
	assert_eq(_ruts.stretch_count(), 0)


func test_another_game_has_untrodden_land() -> void:
	_march(300.0)
	_ctx.game.reign = ReignAnswers.of(_ctx.game.repo, SuiteData.campaign(_ctx.repo, 43))
	_ruts.step()
	assert_eq(_ruts.stretch_count(), 0)


func test_the_corn_lies_under_a_march_and_rises_again() -> void:
	_march(600.0)
	assert_gt(_told[-1].size(), 20, "the corn lies")
	var fresh := _told[-1][0].z
	_s.day += int(_ruts.lasts_days / 2.0)
	_ruts.step()
	assert_lt(_told[-1][0].z, fresh, "half risen, in smaller spots")
	_s.day += int(_ruts.lasts_days)
	_ruts.step()
	assert_eq(_told[-1].size(), 0, "and all of it stands")
