class_name WarHud
extends Control
## The war room's 2D overlay, in screen px: a selected intel hint's ring (a
## selected piece glows on the table instead, WarPieces.show_selected),
## Shift-drag's chalk marquee, every intel hint as a red ring of MARCHING ANTS
## (its dashes walk round as `phase` turns — redrawn each frame, never baked into
## a sheet's ink), the pending route's waypoint rings (the marches themselves are
## crayon arrows in WarPlanHud), the plates of the enemy's camps and the labels of
## his roads (EnemySupplyPlate), the towns that may supply a pending march (lit,
## or faint) and the BOLD DASHED GOLD road from the chosen one to the march's
## end. Draws only what WarRoomPointer hands it.

const PLATE: EnemySupplyPlate = preload("res://scenes/hud/enemy_supply_plate.tres")

var _repo: DataRepository
var _rings: Array = []          # [{at, r, colour}]: the selected intel hints
var _marquee := Rect2()
var _hints: Array = []          # screen px of each intel hint
var _hint_c := Color.RED
var _chalk_c := Color.WHITE
var _phase := 0.0               # the ants' march, design px along the ring
var _handles := PackedVector2Array()  # the pending route's waypoints' rings
var _handle_c := Color.BLUE
var _towns: Array = []                # [{at, lit}]: the towns that may supply the pending march
var _gold := Color.GOLD
# the enemy's camps the crown knows of, by the host each feeds, and his roads' labels, screen px
var __camps: Dictionary[String, Vector2] = {}
var __roads: Array[EnemySupplyPlate.RoadLabel] = []


func setup(repo: DataRepository) -> void:
	_repo = repo


func draw_state(rings: Array, marquee: Rect2, hints: Array, hint_c: Color, chalk_c: Color) -> void:
	_rings = rings
	_marquee = marquee
	_hints = hints
	_hint_c = hint_c
	_chalk_c = chalk_c
	queue_redraw()


## The pending route's waypoints' rings.
func set_route(handles: PackedVector2Array, colour: Color) -> void:
	_handles = handles
	_handle_c = colour
	queue_redraw()


## The towns lit for the pending march.
func set_supply(towns: Array, gold: Color) -> void:
	_towns = towns
	_gold = gold
	queue_redraw()


## The enemy's camps and his roads' labels.
func set_enemy(camps: Dictionary[String, Vector2], roads: Array[EnemySupplyPlate.RoadLabel]) -> void:
	__camps = camps
	__roads = roads
	queue_redraw()


## The ants' march: redrawn only while a hint shows.
func set_phase(t: float) -> void:
	_phase = t * LookTables.number("war_intel_hint_speed_px") if _repo != null else 0.0
	if not _hints.is_empty():
		queue_redraw()


## The marks drawn now (tests read them).
func marks() -> Dictionary:
	return {"rings": _rings, "marquee": _marquee, "hints": _hints, "towns": _towns, "enemy_camps": __camps, "enemy_roads": __roads}


## True when anything is drawn.
func drawing() -> bool:
	return not _rings.is_empty() or not _hints.is_empty() \
		or not _towns.is_empty() or _marquee.has_area() or not __camps.is_empty() or not __roads.is_empty()


## A ring of dashes `dash` long (the gap as long), walked round by `phase`.
func _ants(c: Vector2, r: float, colour: Color, width: float, dash: float, phase: float) -> void:
	var step := dash / maxf(r, 1.0)   # radians a dash spans
	var a := fposmod(phase / maxf(r, 1.0), step * 2.0)
	while a < TAU + step * 2.0:
		draw_arc(c, r, a - step * 2.0, a - step, 6, colour, width, true)
		a += step * 2.0


## Whether the label of an enemy road is at `pos`.
func is_on_road_label(pos: Vector2) -> bool:
	return PLATE.is_on_label(pos, PLATE.boxes(__camps, Rect2(Vector2.ZERO, size)), __roads)


func _draw() -> void:
	if _repo == null:
		return
	PLATE.draw(self, PLATE.boxes(__camps, Rect2(Vector2.ZERO, size)), __roads)
	for t: Dictionary in _towns:
		var lit := bool(t["lit"])
		var r := LookTables.number("war_supply_lit_px")
		draw_arc(t["at"], r, 0.0, TAU, 28, Color(_gold, 1.0 if lit else 0.35), 3.0 if lit else 1.5, true)
	for h in _handles:
		draw_circle(h, LookTables.number("war_route_handle_px"), Color(_chalk_c, 0.85))
		draw_arc(h, LookTables.number("war_route_handle_px"), 0.0, TAU, 20, _handle_c, 2.0, true)
	var hr := LookTables.number("war_intel_hint_px")
	for h: Vector2 in _hints:
		_ants(h, hr, _hint_c.darkened(0.15), LookTables.number("war_intel_hint_line_px"), LookTables.number("war_intel_hint_dash_px"), _phase)
		draw_circle(h, 2.5, _hint_c)
	for ring: Dictionary in _rings:
		draw_arc(ring["at"], float(ring["r"]), 0.0, TAU, 48, Color(_chalk_c, 0.85), LookTables.number("war_select_ring_px") + 2.0, true)
		draw_arc(ring["at"], float(ring["r"]), 0.0, TAU, 48, ring["colour"], LookTables.number("war_select_ring_px"), true)
	if _marquee.has_area():
		var m := _marquee
		var corners := PackedVector2Array([m.position, Vector2(m.end.x, m.position.y), m.end, Vector2(m.position.x, m.end.y), m.position])
		draw_rect(m, Color(_chalk_c, 0.08))
		draw_multiline(MapRuler.dash_pieces(corners, LookTables.number("war_select_box_dash_px")), _chalk_c, 1.5, true)


## A polyline cut into dashes `dash` long with `gap` between.
static func _dash_runs(path: PackedVector2Array, dash: float, gap: float) -> Array:
	return WarPlanGeometry.dashes(path, dash, gap)
