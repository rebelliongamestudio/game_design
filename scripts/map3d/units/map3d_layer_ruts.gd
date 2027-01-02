class_name Map3DLayerRuts
extends Node3D
## A march's RUTS (node World/Ruts): the band of ground a walking column has trodden, mud where the
## land is soaked and a thin worn path where it is dry, fading over `lasts_days`. It is laid by the
## metres walked (Map3DLayerUnits.drawn_positions, so a march seen only as a symbol leaves its ruts
## too), only while the clock runs, and never on the yards of houses or on water. The corn and the
## grass under it lie down (`trodden`).
##
## A way is cut into pieces, each a MultiMesh on one small grid: an instance is the stretch between
## two rows, and march_ruts.gdshader lays it on the ground. So a step of a march writes ONE instance,
## whatever lies behind it, and a piece is culled, and let go when it has faded, as a whole.
## Presentation only: nothing is saved or read by the kernel. Never the session.

## The spots on which a march has laid the corn and the grass, near the camera, as Map3DSwardBare takes them.
signal trodden(spots: PackedVector3Array)

const MATERIAL := preload("res://scenes/map3d/materials/march_ruts.tres")
const ACROSS := 9  ## vertices across a row
const PIECE_ROWS := 48  ## stretches a piece
const BUCKET_M := 256.0  ## the houses are filed by squares of this
const RISES := 6  ## the corn stands up again in this many steps
const TICK_DAYS := 0.008  ## the marches are looked at no oftener

@export var ruts_on := true
## Between two rows, metres.
@export var step_m := 12.0
## A column found farther than this from where it was has not walked there.
@export var jump_m := 400.0
@export var lasts_days := 12.0
## How deep a dry march treads, to a soaked one's 1; and one over bare rock, whatever the weather.
@export_range(0.0, 1.0) var dry_depth := 0.34
@export_range(0.0, 1.0) var rock_share := 0.35
## The band is this much wider than the men stand, and this wide where no man is drawn (metres).
@export var spare_m := 26.0
@export var plain_width_m := 90.0
## How fast the band's middle follows the column: the share of the way to it each row.
@export_range(0.0, 1.0) var follow := 0.25
## The band keeps this far off a house's wall, and is whole this much farther on.
@export var yard_m := 6.0
@export var yard_soft_m := 22.0
@export_group("Corn")
## The corn lies down within this of the camera's target; the spots' half width.
@export var corn_reach_m := 2400.0
@export var corn_half_m := 8.0
## The share of the spots left standing in the middle of the band, and at its sides: tufts the hoofs missed.
@export_range(0.0, 1.0) var tufts_middle := 0.1
@export_range(0.0, 1.0) var tufts_side := 0.5
## It lies this far past the column's middle already, or it would stand between the men until the next telling.
@export var corn_lead_m := 90.0
## How often the spots are told anew while somebody walks there, and while nobody does (days): every
## tile of grass is laid again each time. A faster clock waits longer, by the root of its speed.
@export var corn_walk_days := 0.1
@export var corn_still_days := 1.0

var __ctx: Map3DContext
var __cam: Map3DCameraView
var __game: Map3DGameView
var __units: Map3DLayerUnits
var __weather: Map3DLayerWeather
var __ground: Map3DDustGround
var __mat: ShaderMaterial
var __grid: ArrayMesh
var __ways: Dictionary[String, Way] = {}
var __pieces: Array[Piece] = []  ## oldest first
var __houses: Dictionary[Vector2i, PackedVector3Array] = {}  ## (x, z, half width) by bucket
var __reign := 0
var __last_now := -1.0
var __ticked := -1.0
var __told := -1.0  ## when the spots were told last
var __told_at := Vector2.INF  ## and round what
var __told_any := false
var __walked_near := false


## One column's way, while it is still walked.
class Way:
	var last := Vector2.ZERO  ## where the column was
	var drawn := Vector2.ZERO  ## the band's middle, which comes after it and rounds its corners
	var ahead := Vector2.ZERO  ## its heading, smoothed; zero before the first step
	var arc := 0.0  ## metres of band so far
	var wide := 0.0
	var rows := 0
	var row: Row  ## the last one; null before the first
	var piece: Piece  ## the one it lies in


class Row:
	var at := Vector2.ZERO
	var side := Vector2.ZERO  ## across the band, as long as it is wide
	var arc := 0.0
	var day := 0.0
	var depth := Vector3.ZERO  ## how deep it is trodden at one side, the middle and the other
	var soaked := 0.0


## PIECE_ROWS stretches of a way.
class Piece:
	var node: MultiMeshInstance3D
	var count := 0
	var box := Rect2()
	var rows: Array[Row] = []
	var day := 0.0  ## the last one's
	var corn := PackedVector3Array()  ## where the corn lies on it, as `risen` was
	var risen := 0  ## of RISES


func bind(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, units: Map3DLayerUnits,
		weather: Map3DLayerWeather, ground: Map3DDustGround) -> void:
	clear()
	__ctx = ctx
	__cam = cam
	__game = game
	__units = units
	__weather = weather
	__ground = ground
	__mat = MATERIAL.duplicate() as ShaderMaterial
	__mat.render_priority = Map3DPriority.RUTS
	__mat.set_shader_parameter("lasts_days", lasts_days)
	for key: String in weather.mud_uniforms():
		__mat.set_shader_parameter(key, weather.mud_uniforms()[key])
	Map3DShaderGround.give(__mat, ctx.terrain, float(ctx.meta.get("sea_y", 0.0)))
	__grid = grid()
	__houses.clear()
	for houses: Dictionary in [ctx.houses(), ctx.farms()]:
		for code: String in houses:
			for h: Map3DHouse in houses[code]:
				__file(h.at, Map3DTables.all().house_kind(h.type).footprint_m * h.scale * 0.5)


func __file(at: Vector2, half: float) -> void:
	var key := Vector2i((at / BUCKET_M).floor())
	var got: PackedVector3Array = __houses.get(key, PackedVector3Array())
	got.append(Vector3(at.x, at.y, half))
	__houses[key] = got  # a packed array is a value


## Untrodden land (a new game, a load).
func clear() -> void:
	for piece in __pieces:
		piece.node.queue_free()
	__pieces.clear()
	__ways.clear()
	if __told_any:
		__told_any = false
		trodden.emit(PackedVector3Array())


## Per frame, after the pieces have stepped.
func step() -> void:
	if __ctx == null:
		return
	if not ruts_on or not __game.has_reign() or __weather.look.mud_close <= 0.0:
		clear()
		return
	var now := float(__game.time.today()) + __game.day_share()
	if __game.time.reign() != __reign or now < __last_now - 0.5:
		clear()  # another game than the one these were trodden in
		__ticked = -1.0
	__reign = __game.time.reign()
	__last_now = now
	__mat.set_shader_parameter("today", now)
	if __game.clock_speed() > 0 and absf(now - __ticked) >= TICK_DAYS:
		__ticked = now
		__let_go(now)
		var shown := __units.drawn_positions()
		for code: String in shown:
			if not code.begins_with(Sighting.GHOST_CODE):
				__walk(code, shown[code], now)
		for code: String in __ways.keys():
			if not shown.has(code):
				__ways.erase(code)
	__tell(now)


func __let_go(now: float) -> void:
	while not __pieces.is_empty() and now - __pieces[0].day > lasts_days:
		# a piece still being walked is never so old, unless its column has stood since: it begins a new one
		for way: Way in __ways.values():
			if way.piece == __pieces[0]:
				way.piece = null
		__pieces.pop_front().node.queue_free()


func __walk(code: String, xz: Vector2, now: float) -> void:
	var way: Way = __ways.get(code)
	if way == null:
		way = Way.new()
		way.last = xz
		way.drawn = xz
		__ways[code] = way
		return
	var far := way.last.distance_to(xz)
	if far < step_m:
		return
	var piece := __units.built_piece(code)
	if far > jump_m or piece != null and piece.in_battle():
		__ways.erase(code)
		return
	var heading := (xz - way.last) / far
	while way.last.distance_to(xz) >= step_m:
		way.last += heading * step_m
		__tread(code, way, heading, now)


## One row more, now that the column has come to `way.last`.
func __tread(code: String, way: Way, heading: Vector2, now: float) -> void:
	var to := way.drawn.lerp(way.last, follow)
	way.arc += way.drawn.distance_to(to)
	way.drawn = to
	way.ahead = heading if way.ahead == Vector2.ZERO else way.ahead.lerp(heading, 0.15)
	if way.ahead.length_squared() < 0.01:
		way.ahead = heading  # it turned about
	var across := way.ahead.normalized().orthogonal()
	if way.rows % 8 == 0:
		var wide := __width(code, across)
		way.wide = wide if way.wide <= 0.0 else lerpf(way.wide, wide, 0.5)
	way.rows += 1
	var row := Row.new()
	row.at = to
	row.side = across * way.wide
	row.arc = way.arc
	row.day = now
	var look := __weather.look_at(to)
	row.soaked = clampf(maxf(look.r * 0.75, look.g), 0.0, 1.0)
	var bears := 0.0 if __ground.at(to) == Vector2.ZERO else rock_share if __ground.tread_at(to) == Map3DDustGround.ROCK else 1.0
	var depth := lerpf(dry_depth, 1.0, row.soaked) * bears * (1.0 - look.b) * smoothstep(0.0, 60.0, way.arc)
	if depth > 0.0:
		for i in 3:
			row.depth[i] = depth * clear_of_houses(to + row.side * (i - 1) * 0.35)
	if way.row != null and (way.row.depth != Vector3.ZERO or row.depth != Vector3.ZERO):
		__lay(way, way.row, row)
	way.row = row


## How wide the column's men stand `across` its way, with a little to spare.
func __width(code: String, across: Vector2) -> float:
	var piece := __units.built_piece(code) if __units.shown else null
	if piece == null:
		return plain_width_m
	var lo := INF
	var hi := -INF
	for fig: Node3D in Map3DUnitGround.figures(piece):
		if fig.is_inside_tree():
			var at := across.dot(Vector2(fig.global_position.x, fig.global_position.z))
			lo = minf(lo, at)
			hi = maxf(hi, at)
	return clampf(hi - lo, 20.0, 400.0) + spare_m if hi >= lo else plain_width_m


## How much of a march is seen at a world XZ for the houses round it: 0 in their yards, 1 clear of them.
func clear_of_houses(p: Vector2) -> float:
	var out := 1.0
	var lo := Vector2i(((p - Vector2.ONE * 64.0) / BUCKET_M).floor())
	var hi := Vector2i(((p + Vector2.ONE * 64.0) / BUCKET_M).floor())
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			for s: Vector3 in __houses.get(Vector2i(x, z), PackedVector3Array()):
				var off := p.distance_to(Vector2(s.x, s.y)) - s.z - yard_m
				if off < yard_soft_m:
					out = minf(out, smoothstep(0.0, yard_soft_m, off))
	return out


## The stretch from row `a` to row `b`, as march_ruts.gdshader unpacks it.
func __lay(way: Way, a: Row, b: Row) -> void:
	if way.piece == null or way.piece.count >= PIECE_ROWS or way.piece.risen > 0:
		way.piece = __new_piece(a)
	var piece := way.piece
	var mm := piece.node.multimesh
	mm.set_instance_transform(piece.count, Transform3D(Vector3(a.at.x, a.at.y, b.at.x), Vector3(b.at.y, a.side.x, a.side.y),
		Vector3(b.side.x, b.side.y, a.arc), Vector3(b.arc, a.day, b.day)))
	mm.set_instance_color(piece.count, Color(a.depth.x, a.depth.y, a.depth.z, a.soaked))
	mm.set_instance_custom_data(piece.count, Color(b.depth.x, b.depth.y, b.depth.z, b.soaked))
	piece.count += 1
	mm.visible_instance_count = piece.count
	piece.rows.append(b)
	if piece.risen == 0:
		lay_corn(piece.corn, b, corn_half_m)
	piece.box = piece.box.expand(b.at - b.side * 0.5).expand(b.at + b.side * 0.5)
	piece.node.custom_aabb = AABB(Vector3(piece.box.position.x, -Map3DShaderGround.TALL_M, piece.box.position.y),
		Vector3(piece.box.size.x, Map3DShaderGround.TALL_M * 2.0, piece.box.size.y))
	piece.day = b.day
	if __cam.target.distance_to(b.at) < corn_reach_m:
		__walked_near = true


func __new_piece(from: Row) -> Piece:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = __grid
	mm.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE)  # its transforms are no transforms: nothing to work out of them
	mm.instance_count = PIECE_ROWS
	mm.visible_instance_count = 0
	var piece := Piece.new()
	piece.node = MultiMeshInstance3D.new()
	piece.node.multimesh = mm
	piece.node.material_override = __mat
	piece.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.box = Rect2(from.at, Vector2.ZERO)
	piece.day = from.day
	add_child(piece.node)  # no owner: never saved into the authored scene
	__pieces.append(piece)
	return piece


## One stretch: x 0..1 across the band, z 0 at its first row and 1 at its second.
static func grid() -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in 2:
		for i in ACROSS:
			verts.append(Vector3(float(i) / float(ACROSS - 1), 0.0, z))
	for i in ACROSS - 1:
		idx.append_array(PackedInt32Array([i, i + 1, i + ACROSS + 1, i, i + ACROSS + 1, i + ACROSS]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Tells where the corn lies, when somebody has walked near the camera, the camera has come
## elsewhere, or the corn has risen a little again; from high up, where no blade is drawn, nothing.
func __tell(now: float) -> void:
	if __cam.distance > corn_reach_m or __pieces.is_empty() and not __told_any:
		return
	var moved := __told_at.distance_to(__cam.target) > corn_reach_m * 0.25
	var wait := corn_walk_days * sqrt(maxf(__game.clock_speed(), 1.0)) if __walked_near else corn_still_days
	if not moved and absf(now - __told) < wait:
		return
	__told = now
	__told_at = __cam.target
	__walked_near = false
	var spots := spots_near(__cam.target, now)
	if spots.is_empty() and not __told_any:
		return
	__told_any = not spots.is_empty()
	trodden.emit(spots)


## The spots the corn lies on round `at`: whole when they are fresh, smaller as it rises again. A
## piece keeps its own, worked out again only as it rises by a step.
func spots_near(at: Vector2, now: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var round_it := Rect2(at - Vector2.ONE * corn_reach_m, Vector2.ONE * corn_reach_m * 2.0)
	for piece in __pieces:
		if not piece.box.intersects(round_it):
			continue
		var risen := clampi(floori((now - piece.day) / lasts_days * RISES), 0, RISES)
		if risen != piece.risen:
			piece.risen = risen
			piece.corn = PackedVector3Array()
			for row in piece.rows:
				lay_corn(piece.corn, row, corn_half_m * (1.0 - float(risen) / RISES))
		out.append_array(piece.corn)
	for way: Way in __ways.values():
		if way.row == null or now - way.row.day > corn_still_days or not round_it.has_point(way.last):
			continue
		var ahead := way.ahead.normalized()
		for n in range(1, ceili((way.drawn.distance_to(way.last) + corn_lead_m) / step_m) + 1):
			var row := Row.new()
			row.at = way.row.at + ahead * n * step_m
			row.side = way.row.side
			row.arc = way.row.arc + n * step_m
			row.depth = way.row.depth
			lay_corn(out, row, corn_half_m)
	return out


## Adds the spots, `half` wide to either side, on which the corn lies along `row`.
func lay_corn(out: PackedVector3Array, row: Row, half: float) -> void:
	if half < 2.0:
		return
	var wide := row.side.length()
	var n := maxi(ceili(wide * 0.8 / (corn_half_m * 2.0)), 1)
	for i in n:
		var t := ((i + 0.5) / n - 0.5) * 0.8
		var chance := __chance(row.arc, i)
		if row.depth[clampi(roundi(t / 0.35) + 1, 0, 2)] <= 0.1 or chance < lerpf(tufts_middle, tufts_side, absf(t) / 0.4):
			continue
		# strayed a little along the way, or the corn would lie in squares
		var p := row.at + row.side * t + row.side.orthogonal() / wide * (fposmod(chance * 17.0, 1.0) - 0.5) * step_m
		out.append(Vector3(p.x, p.y, half))


## A chance 0..1 that stays the same for spot `i` of the row at `arc`.
static func __chance(arc: float, i: int) -> float:
	return float(hash(Vector2i(roundi(arc * 8.0), i)) & 0xffff) / 65536.0


## The stretches lying now (tests, tools).
func stretch_count() -> int:
	return __pieces.reduce(func(n: int, p: Piece) -> int: return n + p.count, 0)


## Test seam: how deep the band of `code` lies at its two sides and its middle, where the column is now.
func depth_of(code: String) -> Vector3:
	return __ways[code].row.depth if __ways.has(code) and __ways[code].row != null else Vector3.ZERO


## The look the ruts wear, with what the code sets on it.
func material() -> ShaderMaterial: return __mat
