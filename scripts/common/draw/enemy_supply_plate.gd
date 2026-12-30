class_name EnemySupplyPlate
extends Resource
## How the enemy's supply is written over a map, the 3D map (Map3DHudEnemyCamps) and the WAR ROOM's table (WarHud) alike:
## a tent in a red frame on each camp over the border that the crown knows of, with its name beside it, and a slip of
## paper by each known road with the age of the news. All places are screen px. The look is these exports, edited in
## scenes/hud/enemy_supply_plate.tres, which both views wear.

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


## A known road's label: where it stands on the road, in the px of whoever holds it, and how many days old the news is.
class RoadLabel:
	extends RefCounted
	var at := Vector2.ZERO
	var age := 0

	func _init(p_at: Vector2, p_age: int) -> void:
		at = p_at
		age = p_age


## The camps' plates that touch `frame`: host -> the frame's box and its name's together, for the host -> place of
## `camps`. Two hosts that camp at one place have one plate, the earlier one's.
func boxes(camps: Dictionary[String, Vector2], frame: Rect2) -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for host in camps:
		var box := Rect2(camps[host] - plate_px / 2.0, plate_px)
		box = box.merge(__slip(box, __name()))
		if frame.intersects(box) and not out.values().any(func(other: Rect2) -> bool: return other.intersects(box)):
			out[host] = box
	return out


## The slip of `road`'s label beside the plates of `shown`, no area where they leave it no room.
func slip_of(road: RoadLabel, shown: Dictionary[String, Rect2]) -> Rect2:
	var slip := __slip(Rect2(road.at, Vector2.ZERO), words_of(road.age))
	slip.position.y += slip.size.y   # beside the line, which it would hide
	if __free(slip, shown):
		return slip
	slip.position.y -= slip.size.y * 2.0
	# from far out the camp's name says it all, but not how old the news is
	return slip if road.age > 0 and __free(slip, shown) else Rect2()


## Whether `pos` is on the label of one of `roads`.
func is_on_label(pos: Vector2, shown: Dictionary[String, Rect2], roads: Array[RoadLabel]) -> bool:
	return roads.any(func(road: RoadLabel) -> bool: return slip_of(road, shown).has_point(pos))


## The plates of `shown` (boxes) and the labels of `roads`, drawn on `ci`.
func draw(ci: CanvasItem, shown: Dictionary[String, Rect2], roads: Array[RoadLabel]) -> void:
	for road in roads:
		var slip := slip_of(road, shown)
		if slip.has_area():
			__write(ci, slip, words_of(road.age))
	for host in shown:
		var box := Rect2(shown[host].position + Vector2(0.0, (shown[host].size.y - plate_px.y) / 2.0), plate_px)
		ci.draw_rect(box, paper)
		ci.draw_rect(box.grow(-frame_px / 2.0), frame_ink, false, frame_px)
		for line in TENT:
			ci.draw_polyline(Transform2D(0.0, Vector2.ONE * plate_px.y, 0.0, box.get_center()) * PackedVector2Array(line), ink, tent_px, true)
		__write(ci, __slip(box, __name()), __name())


## What a road's label says for news `age` days old.
static func words_of(age: int) -> String:
	return Words.say(null, "ui.map.enemy_road") if age <= 0 \
		else Words.say(null, "ui.map.enemy_road_news", {"ago": Msg.make("sighting.ago", {"n": age})})


static func __free(slip: Rect2, shown: Dictionary[String, Rect2]) -> bool:
	return not shown.values().any(func(plate: Rect2) -> bool: return plate.intersects(slip))


func __name() -> String:
	return Words.say(null, "ui.map.enemy_camp")


## The slip of paper for `words` to the right of `box`.
func __slip(box: Rect2, words: String) -> Rect2:
	var room := UiPalette.body_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px) + pad_px * 2.0
	return Rect2(Vector2(box.end.x + gap_px, box.get_center().y - room.y / 2.0), room)


func __write(ci: CanvasItem, slip: Rect2, words: String) -> void:
	var font := UiPalette.body_font()
	ci.draw_rect(slip, paper)
	DrawText.line(ci, font, slip.position + pad_px + Vector2(0.0, font.get_ascent(font_px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)
