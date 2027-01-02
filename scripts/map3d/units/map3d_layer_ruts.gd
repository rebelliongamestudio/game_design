class_name Map3DLayerRuts
extends Node3D
## A march's RUTS: the band of ground a walking column has trodden, mud where the land is soaked and a
## thin worn path where it is dry, fading over `LASTS_DAYS`. Laid by the metres walked
## (Map3DLayerUnits.shown_positions) while the clock runs. Each column's way is cut into pieces of
## PIECE_ROWS rows; only the last one is written again as the column walks on.
## Presentation only: nothing is saved or read by the kernel.

const SHADER := preload("res://scripts/map3d/units/march_ruts.gdshader")
const STEP_M := 9.0  ## between two rows
const ACROSS := 9  ## vertices a row
const PIECE_ROWS := 24
const LASTS_DAYS := 12.0
const DRY := 0.34  ## how deep a dry march treads, to a soaked one's 1

var __ctx: Map3DContext
var __game: Map3DGameView
var __units: Map3DLayerUnits
var __weather: Map3DLayerWeather
var __ground: Map3DDustGround
var __mat: ShaderMaterial
var __ways: Dictionary[String, Way] = {}


## One column's way.
class Way:
	var last := Vector2.ZERO
	var drawn := Vector2.ZERO  ## the band's middle, which comes after the column and rounds its corners
	var ahead := Vector2.ZERO  ## its heading, smoothed
	var arc := 0.0
	var wide := 0.0
	var rows: Array[Row] = []  ## the last piece's
	var node: MeshInstance3D


class Row:
	var at := Vector2.ZERO
	var side := Vector2.ZERO
	var arc := 0.0
	var wide := 0.0
	var day := 0.0
	var depth := 0.0
	var soaked := 0.0


func bind(ctx: Map3DContext, game: Map3DGameView, units: Map3DLayerUnits, weather: Map3DLayerWeather, ground: Map3DDustGround) -> void:
	__ctx = ctx
	__game = game
	__units = units
	__weather = weather
	__ground = ground
	__mat = ShaderMaterial.new()
	__mat.shader = SHADER
	__mat.render_priority = Map3DPriority.APRONS
	__mat.set_shader_parameter("lasts_days", LASTS_DAYS)
	__mat.set_shader_parameter("mud_gain", Map3DLayerWeather.mud_gain())
	Map3DShaderGround.give(__mat, ctx.terrain, float(ctx.meta.get("sea_y", 0.0)))


## Per frame, after the pieces have stepped.
func step() -> void:
	if __ctx == null or not __game.has_reign() or not __units.shown or Map3DLayerWeather.mud_gain() <= 0.0:
		return
	var now := float(__game.time.today()) + __game.day_share()
	__mat.set_shader_parameter("today", now)
	if __game.clock_speed() <= 0:
		return
	var shown := __units.shown_positions()
	for code: String in shown:
		__walk(code, shown[code], now)


func __walk(code: String, xz: Vector2, now: float) -> void:
	if not __ways.has(code):
		__ways[code] = Way.new()
		__ways[code].last = xz
		__ways[code].drawn = xz
		return
	var way := __ways[code]
	var d := way.last.distance_to(xz)
	if d < STEP_M:
		return
	var heading := (xz - way.last) / d
	if d > STEP_M * 12.0:  # a jump bridges nothing
		way.rows.clear()
		way.node = null
		way.last = xz
		way.drawn = xz
		way.ahead = Vector2.ZERO
		way.arc = 0.0
		return
	var to := way.drawn.lerp(xz, 0.2)
	way.arc += way.drawn.distance_to(to)
	way.ahead = heading if way.ahead == Vector2.ZERO else way.ahead.lerp(heading, 0.15).normalized()
	way.drawn = to
	way.last = xz
	var row := Row.new()
	row.at = to
	row.side = way.ahead.orthogonal()
	row.arc = way.arc
	var wide := __width(code, row.side)
	way.wide = wide if way.wide <= 0.0 else lerpf(way.wide, wide, 0.1)
	row.wide = way.wide
	row.day = now
	var look := __weather.look_at(xz)
	row.soaked = clampf(maxf(look.r * 0.75, look.g), 0.0, 1.0)
	var bears := 0.0 if __ground.at(xz) == Vector2.ZERO else 0.35 if __ground.tread_at(xz) == Map3DDustGround.ROCK else 1.0
	row.depth = lerpf(DRY, 1.0, row.soaked) * bears * (1.0 - look.b) * smoothstep(0.0, 60.0, way.arc)
	if way.rows.size() >= PIECE_ROWS:
		way.rows = [way.rows[-1]]
		way.node = null
	way.rows.append(row)
	if way.rows.size() >= 2:
		__write(way)


## How wide the column's men stand across its way, with a little to spare.
func __width(code: String, side: Vector2) -> float:
	var piece := __units.built_piece(code)
	if piece == null:
		return 60.0
	var lo := INF
	var hi := -INF
	for fig: Node3D in piece.build.figs:
		if fig.is_inside_tree():
			var at := side.dot(Vector2(fig.global_position.x, fig.global_position.z))
			lo = minf(lo, at)
			hi = maxf(hi, at)
	return clampf(hi - lo, 20.0, 400.0) + 26.0 if hi >= lo else 60.0


func __write(way: Way) -> void:
	if way.node == null:
		way.node = MeshInstance3D.new()
		way.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		way.node.material_override = __mat
		way.node.extra_cull_margin = Map3DShaderGround.TALL_M
		add_child(way.node)
	var verts := PackedVector3Array()
	var sides := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for r in way.rows.size():
		var row := way.rows[r]
		for i in ACROSS:
			var t := float(i) / float(ACROSS - 1)
			var p := row.at + row.side * (t - 0.5) * row.wide
			verts.append(Vector3(p.x, 0.0, p.y))
			sides.append(Vector3(row.side.x, 0.0, row.side.y))
			uvs.append(Vector2(row.arc, t))
			uv2s.append(Vector2(row.wide, row.day))
			cols.append(Color(row.depth, row.soaked, 0.0))
			if r > 0 and i > 0:
				var b := r * ACROSS + i
				idx.append_array(PackedInt32Array([b - ACROSS - 1, b - ACROSS, b, b - ACROSS - 1, b, b - 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = sides
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	way.node.mesh = mesh
