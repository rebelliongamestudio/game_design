extends GutTest
## The enemy's roads and camps on the 3D map (Map3DEnemyRoads, Map3DHudEnemyCamps): drawn from what the crown knows
## alone, in two parts at a cut, and a click on the camp's plate picks the camp.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const WORLD := {"m_per_px": 50.0, "pack_origin": [-64000.0, -23220.0],
	"pack_px": [2560, 929], "sea_y": 5.0}


## The ribbon host, noting what it is asked to draw.
@warning_ignore("missing_tool")
class NotedLines extends Map3DLayerLines:
	var drawn: Dictionary[String, Array] = {}

	func set_lines(line_name: String, pts: Array, _look: ShaderMaterial, _priority: int) -> void:
		drawn[line_name] = pts


var repo: DataRepository
var s: GameState
var main := ""
var lines: NotedLines
var mode: Map3DDisplayMode
var roads: Map3DEnemyRoads
var plates: Map3DHudEnemyCamps


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	var ctx := Map3DContext.new(repo, WORLD)
	var here := s
	ctx.game.reign = ReignAnswers.of(ctx.game.repo, here)
	lines = autofree(NotedLines.new())
	mode = Map3DDisplayMode.new()
	mode.military = true
	plates = autofree(Map3DHudEnemyCamps.new())
	roads = Map3DEnemyRoads.new()
	roads.bind(ctx, ctx.game, lines, null, mode, plates)


func __drawn(line: String) -> int:
	return (lines.drawn.get(line, []) as Array).size()


func __tell() -> void:
	var town: String = TownStores.realm_towns(repo, s)[0]
	var at := Play.town_m(repo, town)
	s.sight.enemy_food_news.append(EnemyFoodNews._make(main, s.absolute_day(), Sighting.SEEN, EnemyFood._AMPLE, at, ""))


func test_a_road_nobody_told_of_is_not_drawn_and_a_cut_one_has_two_parts() -> void:
	for code: String in s.force.regiments.keys():
		Regiment.edit_of(s, code).tie.captured = true
	roads.step(1.0)
	assert_eq([__drawn("EnemyRoad"), __drawn("EnemyRoadBeyond")], [0, 0])
	__tell()
	roads.step(1.0)
	assert_eq([__drawn("EnemyRoad"), __drawn("EnemyRoadEdge"), __drawn("EnemyRoadBeyond")], [1, 1, 0])
	var ours: String = Play.land_regiments(repo)[0]
	var way := EnemyFood.roads(repo, s)[0].open[0]
	Regiment.edit_of(s, ours).tie.captured = false
	@warning_ignore("integer_division")
	Play.place(repo, s, ours, MapCoords.pack_to_metres(repo, way[way.size() / 2]), ArmySystem.ORDER_STANDBY)
	s.day += 1
	roads.step(1.0)
	assert_eq([__drawn("EnemyRoad"), __drawn("EnemyRoadBeyond")], [1, 1])
	mode.military = false
	roads.step(1.0)
	assert_eq([__drawn("EnemyRoad"), __drawn("EnemyRoadBeyond")], [0, 0], "none where the armies are not shown")
