class_name Map3DEnemyRoads
extends RefCounted
## The enemy's supply roads on the 3D map, as far as the crown knows them (EnemyFood.roads): a dark red line on a pale
## edge from the camp to where the host was last seen, and beyond the king's regiment that cuts it the same in faint
## dashes. Its looks are lines/enemy_road*.tres. Shown while the map shows the armies. The roads are asked for once a day,
## in a share of a frame, and those known before stand until then; the HUD's plates are told of them
## (Map3DHudEnemyCamps). Never the session.

var ctx: Map3DContext
## The game this part draws (Map3DGameView), given at bind.
var game: Map3DGameView
var lines: Map3DLayerLines
## The graphics tier the roads are resampled at (Map3DQualityView).
var qual: Map3DQualityView
var __mode: Map3DDisplayMode = null
var __plates: Map3DHudEnemyCamps = null
## The day and the news the roads below were asked for.
var __sig := 0
var __shown := true
var __open: Array[PackedVector2Array] = []
var __beyond: Array[PackedVector2Array] = []
var __search := FrameWork.new(FrameWork.For.DAY, __search_step)


func bind(p_ctx: Map3DContext, p_game: Map3DGameView, p_lines: Map3DLayerLines, p_qual: Map3DQualityView = null,
		p_mode: Map3DDisplayMode = null, plates: Map3DHudEnemyCamps = null) -> void:
	ctx = p_ctx
	game = p_game
	lines = p_lines
	qual = p_qual if p_qual != null else Map3DQualityView.new(p_ctx.repo)
	__mode = p_mode
	__plates = plates
	__sig = 0


## Per frame: a new day or new word of a host has its roads asked for; showing or hiding the armies, at once.
func step(_delta: float) -> void:
	var st := game.state() if ctx != null else null
	if st == null or lines == null:
		return
	var on := __mode == null or __mode.military
	if on != __shown:
		__shown = on
		__lay()
	var sig := __sig_of(st)
	if sig != __sig:
		__sig = sig
		FrameShare.soon(ctx.share, __search)


static func __sig_of(st: GameState) -> int:
	return hash([st.absolute_day(), StateRecord.revision_of(st.ai_hosts), st.enemy_food_news.size(), st.sightings.size()])


## While the kernel is part-way through a day nothing is read: the frame after it asks again.
func __search_step() -> bool:
	var st := game.state()
	if st == null or game.settling():
		__sig = -1
		return true
	__open.clear()
	__beyond.clear()
	var labels: Array[Map3DHudEnemyCamps.RoadLabel] = []
	for road in EnemyFood.roads(ctx.repo, st):
		for way in road.open:
			__open.append(Map3DSupplyLines.world(ctx, way, qual.line_step()))
		for way in road.beyond:
			__beyond.append(Map3DSupplyLines.world(ctx, way, qual.line_step()))
		var drawn := __open if not road.open.is_empty() else __beyond
		if not drawn.is_empty() and drawn[-1].size() >= 2:
			@warning_ignore("integer_division")  # a point half way along it
			labels.append(Map3DHudEnemyCamps.RoadLabel.new(drawn[-1][drawn[-1].size() / 2], road.age))
	__lay()
	if __plates != null:
		var camps: Dictionary[String, Vector2] = {}
		for host in EnemyFood.known_camps(ctx.repo, st):
			camps[host] = ctx.to_world(EnemyFood.camp_px(ctx.repo, st, host))
		__plates.set_known(camps, labels)
	return true


func __lay() -> void:
	var open: Array = __drawn(__open)
	var beyond: Array = __drawn(__beyond)
	lines.set_lines("EnemyRoadEdge", open, Map3DLayerLines.ENEMY_ROAD_EDGE, Map3DPriority.SUPPLY_LINES)
	lines.set_lines("EnemyRoad", open, Map3DLayerLines.ENEMY_ROAD, Map3DPriority.SUPPLY_BROKEN)
	lines.set_lines("EnemyRoadBeyond", beyond, Map3DLayerLines.ENEMY_ROAD_BEYOND, Map3DPriority.SUPPLY_BROKEN)


func __drawn(ways: Array[PackedVector2Array]) -> Array:
	return ways.filter(func(way: PackedVector2Array) -> bool: return way.size() >= 2) if __shown else []
