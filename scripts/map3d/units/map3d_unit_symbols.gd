@tool
class_name Map3DUnitSymbols
extends Resource
## The marks of the far map, shared by the map and its legend: a card of vellum in a
## frame of the realm's hue, the arm's own weapon on it in ink.

## A stack shows two or three cards for two or three units, four for four and more.
const MAX_CARDS := 4

## Arm -> its sign, a white Texture2D (assets/2D/ui/military/marks/) drawn in the ink of the moment;
## `royal` is the crown on the frame's top, `unknown` the sign of a unit whose arm is not known.
@export var glyphs: Dictionary = {}
## Frame -> its outline, in halves of the marker's size from its centre. A path starts in the middle
## of a side: where it closes, its line has no corner to leave open.
@export var frames: Dictionary = {}
## Frame -> how high the sign stands in it, in shares of the marker's height: a diamond holds less.
@export var glyph_share: Dictionary = {}
@export var legend_keys: PackedStringArray = []
@export var marker_size := Vector2.ZERO
@export var line_px := 0.0
@export var frame_px := 0.0
## The hairline of ink on both sides of the hue, and the soft shadow under a card.
@export var edge_px := 0.0
@export var shadow := Color()
@export var shadow_px := 0.0
## The crown over a royal unit's frame, in shares of the marker's height.
@export var crown_share := 0.0
## How far each card of a stack stands behind the one before it.
@export var card_step := Vector2.ZERO
@export var dash_px := 0.0
@export var ink := Color()
@export var paper := Color()
@export var selected_ink := Color()
@export var font: Font
@export var font_px := 0


func arm_of(repo: DataRepository, reg: Unit) -> String:
	var arm := "fleet" if reg.is_naval else (reg.organization_arm if reg.organization_arm != "" else Units.arm_of(repo, reg))
	return arm if glyphs.has(arm) else "unknown"


## A realm's hue on its units' frames: the tunics' family, at one lightness for every realm.
func hue_of(repo: DataRepository, realm: String) -> Color:
	return Map3DUnitDress.tint(MapPalette.color_of(repo, realm), repo.bal("map3d_unit_symbol_sat"), repo.bal("map3d_unit_symbol_lum"))


## What a unit's symbol is grouped, drawn and picked by, its frame in `hue`; never its men.
func point_of(repo: DataRepository, reg: Unit, pos: Vector2, hue: Color) -> Map3DSymbolPoint:
	var realm := reg.kingdom_code
	var out := Map3DSymbolPoint.new()
	out.code = reg.regiment_code
	out.pos = pos
	out.arm = arm_of(repo, reg)
	out.frame = "own" if realm == repo.resolve_realm("player_realm") else "hostile"
	out.side = out.frame + ":" + realm
	out.royal = reg.is_royal
	out.naval = reg.is_naval
	out.ink = hue
	return out


## A last-known unit: no arm, and no realm's hue, for neither is known to stand there now.
func ghost_of(code: String, pos: Vector2) -> Map3DSymbolPoint:
	var out := Map3DSymbolPoint.new()
	out.code = code
	out.pos = pos
	out.arm = "unknown"
	out.frame = "ghost"
	out.side = "ghost"
	out.ink = ink
	return out


## The ground one stack keeps to itself, design px: its cards and the gap round them.
func cell(repo: DataRepository) -> Vector2:
	return marker_size + (card_step * (MAX_CARDS - 1)).abs() + Vector2.ONE * repo.bal("map_army_stack_gap_px")


## One marker a stack, each on its lead's own ground. Only stacks of different
## sides can meet there (Map3DUnitStacks keeps one side's apart): own, then
## hostile, then last known, each later one takes the nearest clear place within
## map3d_unit_stack_nudge_px, on land where `on_land` finds any. All of them step
## off `taken`, the boxes of what the player asked to read there (MANORS' badges).
func layout(repo: DataRepository, stacks: Array[Map3DSymbolStack], on_land := Callable(),
		taken: Array = []) -> Array[Map3DSymbolMarker]:
	var rank := {"own": 0, "hostile": 1, "ghost": 2}
	var order := stacks.duplicate()
	order.sort_custom(func(a: Map3DSymbolStack, b: Map3DSymbolStack) -> bool:
		var x := a.lead
		var y := b.lead
		return rank[x.frame] < rank[y.frame] if x.frame != y.frame else x.code < y.code)
	var size := cell(repo)
	var boxes := order.map(func(s: Map3DSymbolStack) -> Rect2: return Rect2(s.lead.pos - size * 0.5, size))
	var afloat := order.map(func(s: Map3DSymbolStack) -> bool: return s.lead.naval)
	var never := order.map(func(_s: Map3DSymbolStack) -> bool: return false)
	var offsets := Map3DDeclutter.place(boxes, never, taken, repo.bal("map3d_declutter_step_px"),
		repo.bal("map3d_unit_stack_nudge_px"), on_land, afloat)
	var out: Array[Map3DSymbolMarker] = []
	for i: int in order.size():
		var stack: Map3DSymbolStack = order[i]
		out.append(marker(stack, stack.lead.pos, offsets[i]))
	return out


## The symbol of `stack`, `offset` from its place `at`.
func marker(stack: Map3DSymbolStack, at: Vector2, offset := Vector2.ZERO) -> Map3DSymbolMarker:
	var top := Map3DUnitStacks.top(stack.members)
	var cards := mini(stack.members.size(), MAX_CARDS)
	var symbol_rect := Rect2(at + offset - marker_size * 0.5, marker_size)
	var rect := symbol_rect.merge(Rect2(symbol_rect.position + card_step * (cards - 1), marker_size))
	if top.royal: rect = rect.merge(_crown_rect(symbol_rect, top.frame))
	var out := Map3DSymbolMarker.new()
	out.code = top.code
	out.codes = stack.codes()
	out.cards = cards
	out.pos = rect.get_center()
	out.anchor = at
	out.arm = top.arm
	out.frame = top.frame
	out.royal = top.royal
	out.ink = top.ink
	out.symbol_rect = symbol_rect
	out.rect = rect
	return out


## The frame in `hue` (the realm's; none: plain ink), the arm in ink; a stack's
## other cards show behind it. Selected, all of it is in the selected ink.
func draw_symbol(canvas: CanvasItem, rect: Rect2, arm: String, frame: String, royal := false, selected := false,
		hue := ink, cards := 1) -> void:
	var color := selected_ink if selected else ink
	var edge := selected_ink if selected else hue
	for card: int in range(cards - 1, -1, -1):
		var outline := _points(frames.get(frame, PackedVector2Array()), Rect2(rect.position + card_step * card, rect.size))
		if outline.size() <= 2: break
		_draw_card(canvas, outline, frame, edge, color)
	if arm != "":
		var side := rect.size.y * float(glyph_share.get(frame, 1.0))
		_draw_glyph(canvas, Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), arm, color)
	if royal:
		var crown := _crown_rect(rect, frame)
		for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_draw_glyph(canvas, Rect2(crown.position + off * edge_px * 1.5, crown.size), "royal", paper)
		_draw_glyph(canvas, crown, "royal", color)


## One card: its shadow, its vellum, and the hue between two hairlines of ink; a last-known one is dashes alone.
func _draw_card(canvas: CanvasItem, outline: PackedVector2Array, frame: String, edge: Color, line: Color) -> void:
	if frame == "ghost":
		canvas.draw_colored_polygon(outline, paper)
		MapRuler.dashed_path(canvas, outline, edge, frame_px, dash_px)
		return
	canvas.draw_set_transform(Vector2(0.0, shadow_px * 0.5))
	canvas.draw_polyline(outline, shadow, frame_px + shadow_px * 2.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_colored_polygon(outline, paper)
	canvas.draw_polyline(outline, line, frame_px + edge_px * 2.0, true)
	canvas.draw_polyline(outline, edge, frame_px, true)


func _draw_glyph(canvas: CanvasItem, rect: Rect2, key: String, color: Color) -> void:
	var sign_of := glyphs.get(key, glyphs.get("unknown")) as Texture2D
	if sign_of != null: canvas.draw_texture_rect(sign_of, rect, false, color)


## Where a royal unit's crown sits: on the top of its frame, a little over the line.
func _crown_rect(rect: Rect2, frame: String) -> Rect2:
	var top := rect.end.y
	for point: Vector2 in _points(frames.get(frame, PackedVector2Array()), rect): top = minf(top, point.y)
	var side := rect.size.y * crown_share
	return Rect2(Vector2(rect.get_center().x - side * 0.5, top - side * 0.7), Vector2.ONE * side)


func _points(path: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point: Vector2 in path: out.append(rect.get_center() + point * rect.size * 0.5)
	return out
