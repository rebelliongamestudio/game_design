class_name LearningSheet
extends Button
## One thing the king may have his realm learn, a sheet of vellum on the LEARNING page's tree: its picture, its
## name, what it does, and its price or how it stands. The whole sheet is the button; it can be pressed only
## while the choice stands open. Its look is scenes/panels/learning_sheet.tscn; the page says which thing it is
## and how it stands (LearningScreen).

## How a thing stands with the king.
enum Stand {
	SHUT,      ## the score has not come so far
	OPEN,      ## he may choose it
	AT_WORK,   ## he chose it, and the realm is learning it
	MASTERED,
	CLOSED,    ## he chose another of the three
}

## The sheet's own piece of vellum.
@export var paper: PaperStyle
## The shade that lies on a sheet by how it stands, and on what is written on it.
@export var shut_shade := Color(0.7, 0.635, 0.537)
@export var closed_shade := Color(0.56, 0.494, 0.408)
@export var shut_ink := 0.77
@export var closed_ink := 0.55
@export var shut_picture := 0.75
@export var closed_picture := 0.4
## The sheet under the mouse, while it can be chosen.
@export var lit := Color(1.06, 1.05, 1.02)
## The sheet in the king's hand: how far it is lifted, its gilt edge, and its shadow.
@export var lift_px := 5.0
@export var edge := Color("e0bb6a")
@export var edge_px := 2.0
@export var held_shadow := Vector2(4, 11)

var __stand := Stand.SHUT
var __held := false


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## The sheet is for `rule`, which stands at `now`; `held` while the king has it in hand; `below` is what is
## written at its foot.
func show_thing(repo: DataRepository, rule: LearningRule, now: Stand, held: bool, below: String) -> void:
	__stand = now
	__held = held
	%Picture.texture = picture_of(rule.code)
	%Name.text = LearningWords.named(repo, rule)
	%Says.text = LearningWords.says(repo, rule)
	%Harms.text = LearningWords.harms(repo, rule)
	%Harms.visible = %Harms.text != ""
	%Foot.text = below
	var chosen := now in [Stand.AT_WORK, Stand.MASTERED]
	%Seal.visible = chosen
	%SealRoom.visible = chosen
	disabled = now != Stand.OPEN
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	var ink := shut_ink if now == Stand.SHUT else closed_ink if now == Stand.CLOSED else 1.0
	%Words.modulate = Color(ink, ink, ink)
	%Picture.modulate = Color(1, 1, 1, shut_picture if now == Stand.SHUT else closed_picture if now == Stand.CLOSED else 1.0)
	%Face.position.y = -lift_px if held else 0.0
	queue_redraw()


func stand() -> Stand:
	return __stand


## The thing's name on the sheet, which can lead to THE BOOKS (LearningScreen, BookTerm).
func name_label() -> Label:
	return %Name


static func picture_of(code: String) -> Texture2D:
	return UiPalette.load_art("res://assets/2D/icons/learning/%s.png" % code)


func _draw() -> void:
	if paper == null:
		return
	var sheet: PaperStyle = paper.duplicate()
	match __stand:
		Stand.SHUT: sheet.tint *= shut_shade
		Stand.CLOSED: sheet.tint *= closed_shade
		Stand.OPEN: sheet.tint *= lit if is_hovered() else Color.WHITE
	var rect := Rect2(Vector2(0, -lift_px if __held else 0.0), size)
	if __held:
		sheet.shadow_offset = held_shadow
	sheet.draw(get_canvas_item(), rect)
	if __held:
		var rim := sheet.outline(rect)
		rim.append(rim[0])
		draw_polyline(rim, edge, edge_px, true)
