class_name Map3DHudEnemyCamps
extends Map3DHudPiece
## The plates of the enemy's supply on the 3D map's HUD, while it shows the armies: a tent in a red frame on each camp
## over the border that the crown knows of, with its name beside it, and a label on each known road with the age of the
## news (Map3DEnemyRoads tells it of both). A click on a camp's plate opens the camp's card. The look is these exports,
## edited on the Hud's EnemyCamps node in world_map_3d.tscn.

## The frame with the tent, and the gap to its name, design px.
@export var plate_px := Vector2(38.0, 30.0)
@export var gap_px := 6.0
@export var frame_px := 3.0
@export var tent_px := 2.0
## The words on their slip of paper, and the paper round them.
@export var font_px := 15
@export var pad_px := Vector2(8.0, 4.0)
@export var frame_ink := Color("8f2a20")
@export var ink := Color("1d1712")
@export var paper := Color("eadfc4")

## The tent, in a box one unit wide round its middle: its two slopes, its foot and the pole.
const TENT: Array[Array] = [
	[Vector2(-0.3, 0.26), Vector2(0.0, -0.28), Vector2(0.3, 0.26), Vector2(-0.3, 0.26)],
	[Vector2(0.0, -0.28), Vector2(0.0, 0.26)]]


## A known road's label: where it stands on the road, world XZ, and how many days old the news is.
class RoadLabel:
	extends RefCounted
	var at := Vector2.ZERO
	var age := 0

	func _init(p_at: Vector2, p_age: int) -> void:
		at = p_at
		age = p_age


## The host each camp feeds -> its place, world XZ.
var __camps: Dictionary[String, Vector2] = {}
var __roads: Array[RoadLabel] = []


func set_known(camps: Dictionary[String, Vector2], roads: Array[RoadLabel]) -> void:
	__camps = camps
	__roads = roads
	queue_redraw()


## The camps' plates on the screen now: host -> the frame's box and its name's together. Two hosts that camp at one
## place have one plate, the earlier code's.
func plates() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	if not bound() or not src.mode.military:
		return out
	var frame := Rect2(Vector2.ZERO, cam.view_size)
	for host in __camps:
		var place: Variant = on_ground(__camps[host])
		if place == null:
			continue
		var box := Rect2((place as Vector2) - plate_px / 2.0, plate_px)
		box = box.merge(__slip(box, __name()))
		if frame.intersects(box) and not out.values().any(func(other: Rect2) -> bool: return other.intersects(box)):
			out[host] = box
	return out


## The host whose camp's plate is at `pos`, "" for none.
func host_at(pos: Vector2) -> String:
	var shown := plates()
	for host in shown:
		if shown[host].has_point(pos):
			return host
	return ""


func _draw() -> void:
	if not bound() or not src.mode.military:
		return
	var shown := plates()
	for road in __roads:
		var at: Variant = on_ground(road.at)
		if at != null:
			var words := Words.say(null, null, "ui.map.enemy_road") if road.age <= 0 \
				else Words.say(null, null, "ui.map.enemy_road_news", {"ago": Msg.make("sighting.ago", {"n": road.age})})
			var slip := __slip(Rect2(at as Vector2, Vector2.ZERO), words)
			slip.position += Vector2(0.0, slip.size.y)   # beside the line, which it would hide
			if not shown.values().any(func(plate: Rect2) -> bool: return plate.intersects(slip)):   # from far out the camp's name says it all
				__write(slip, words)
	for host in shown:
		var box := Rect2(shown[host].position + Vector2(0.0, (shown[host].size.y - plate_px.y) / 2.0), plate_px)
		draw_rect(box, paper)
		draw_rect(box.grow(-frame_px / 2.0), frame_ink, false, frame_px)
		for line in TENT:
			draw_polyline(Transform2D(0.0, Vector2.ONE * plate_px.y, 0.0, box.get_center()) * PackedVector2Array(line), ink, tent_px, true)
		__write(__slip(box, __name()), __name())


func __name() -> String:
	return Words.say(null, null, "ui.map.enemy_camp")


## The slip of paper for `words` to the right of `box`.
func __slip(box: Rect2, words: String) -> Rect2:
	var room := UiPalette.body_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px) + pad_px * 2.0
	return Rect2(Vector2(box.end.x + gap_px, box.get_center().y - room.y / 2.0), room)


func __write(slip: Rect2, words: String) -> void:
	var font := UiPalette.body_font()
	draw_rect(slip, paper)
	DrawText.line(self, font, slip.position + pad_px + Vector2(0.0, font.get_ascent(font_px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)
