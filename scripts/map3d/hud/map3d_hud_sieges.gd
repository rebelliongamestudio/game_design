class_name Map3DHudSieges
extends Map3DHudPiece
## One mark for each siege the crown lays or suffers (BattlePresentation.map_snapshot, `sieges`), far
## out, where units are symbols: a tower in ink within a ring of as many pieces as there are ways into
## the town, a shut way's piece in ink and an open one's pale. It stands beside the town, clear of the symbols and
## the battles' marks there. A click on it opens the town's card. The look is these exports, edited on the Hud's Sieges
## node in world_map_3d.tscn.

## The ring's box, the clear ground between it and the symbols under it, and the ring's line, design px.
@export var size_px := 34.0
@export var gap_px := 5.0
@export var ring_px := 3.0
## The clear part of each way's piece of the ring, of the piece.
@export_range(0.0, 0.9) var ring_gap := 0.3
## The ink, and the pale line round it that keeps it readable on dark ground.
@export var ink := Color("1d1712")
@export var halo := Color("f3eedf")
@export var halo_px := 1.8

## The tower, in a box one unit wide round its middle: the battlement with its two gaps, the wall, the foot.
const TOWER: Array[Vector2] = [Vector2(-0.24, -0.3), Vector2(-0.12, -0.3), Vector2(-0.12, -0.2), Vector2(-0.06, -0.2),
	Vector2(-0.06, -0.3), Vector2(0.06, -0.3), Vector2(0.06, -0.2), Vector2(0.12, -0.2), Vector2(0.12, -0.3), Vector2(0.24, -0.3),
	Vector2(0.24, -0.08), Vector2(0.17, -0.02), Vector2(0.17, 0.27), Vector2(-0.17, 0.27), Vector2(-0.17, -0.02), Vector2(-0.24, -0.08)]

## How many steps out from the town a clear place for its mark is looked for.
const STEPS := 6

var __rings: Array[BattleMapView.Ring] = []


## The sieges the crown knows (the snapshot's `sieges`).
func set_rings(rings: Array[BattleMapView.Ring]) -> void:
	if not BattleMapView.same_rings(rings, __rings):
		__rings = rings
		queue_redraw()


## The marks on the screen now: town -> its box.
func marks() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	if not bound() or not src.mode.military or not src.mode.symbols or __rings.is_empty():
		return out
	var taken: Array[Rect2] = []
	for symbol: Map3DSymbolMarker in hud().armies().markers():
		taken.append(symbol.rect)
	for mark in hud().battles().marks():
		taken.append(mark.rect)
	var frame := Rect2(Vector2.ZERO, cam.view_size)
	for ring in __rings:
		var place: Variant = on_ground(ctx.to_world(ring.at_pack))
		if place == null:
			continue
		var box := __beside(place as Vector2, taken)
		if frame.intersects(box):
			out[ring.town] = box
			taken.append(box)
	return out


## The clear box nearest the town: over it, else to its left, right or foot, a step further out each
## time round; over the town where none is clear.
func __beside(town: Vector2, taken: Array[Rect2]) -> Rect2:
	var off := size_px / 2.0 + gap_px
	for step: int in STEPS:
		for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			var at := town + way * (off + step * (size_px + gap_px) / 2.0)
			var box := Rect2(at - Vector2.ONE * size_px / 2.0, Vector2.ONE * size_px)
			if not taken.any(func(other: Rect2) -> bool: return other.intersects(box)):
				return box
	return Rect2(town + Vector2.UP * off - Vector2.ONE * size_px / 2.0, Vector2.ONE * size_px)


## The besieged town whose mark is at `pos`, "" for none.
func town_at(pos: Vector2) -> String:
	var shown := marks()
	for town in shown:
		if shown[town].has_point(pos):
			return town
	return ""


func _draw() -> void:
	var shown := marks()
	for ring in __rings:
		if not shown.has(ring.town):
			continue
		var at := shown[ring.town].get_center()
		var pieces := maxi(ring.ways, 1)
		var step := TAU / pieces
		var tower := Transform2D(0.0, at).scaled_local(Vector2.ONE * size_px) * PackedVector2Array(TOWER)
		draw_polyline(tower + PackedVector2Array([tower[0]]), halo, halo_px * 2.0, true)
		for i: int in pieces:
			var from := -PI / 2.0 + step * (i + ring_gap / 2.0)
			var to := -PI / 2.0 + step * (i + 1.0 - ring_gap / 2.0)
			draw_arc(at, (size_px - ring_px) / 2.0, from, to, 16, halo, ring_px + halo_px * 2.0, true)
			if i < ring.closed:
				draw_arc(at, (size_px - ring_px) / 2.0, from, to, 16, ink, ring_px, true)
		draw_colored_polygon(tower, ink)
