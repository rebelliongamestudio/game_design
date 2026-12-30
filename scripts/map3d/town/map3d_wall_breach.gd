class_name Map3DWallBreach
extends RefCounted
## A breach in a town's curtain: where it is (`find`, on the main thread, where the ground is read), and the
## masonry of it (`build`, on a worker, for Map3DWallMasonry). The wall is down for WIDE_M. Its broken ends go
## down course by course, and what fell lies as a slope of rubble before the gap, over the stump of the wall
## and a little way into the town. Metres of the wall, twice life size like all of it.

const WIDE_M := 36.0
const OUT_M := 30.0  ## how far the rubble reaches into the field, and into the town
const IN_M := 13.0
const SPREAD_M := 9.0  ## and along the wall past the gap on either hand, at its foot
const HIGH_M := 6.6  ## its height over the stump
const CELL_M := 2.0  ## the slope's own facets
const COLUMN_M := 1.3  ## the width a broken end is stepped in
const COURSE_M := 0.6
const BROKEN_M := 8.5  ## how far from the gap's side the wall is down to its stump
const STUMP_M := 1.6
const STONES := 620
const STONES_FAR := 260  ## without the carving
const BEAMS := 9
const CLEAR_M := 9.0  ## the ground a tower or a gatehouse keeps beside the gap
const DRY_M := 6.0  ## it is fresh stone: no damp has climbed it, as it has the wall's foot
const DUST := Color(0.92, 0.87, 0.78)
const CORE := Color(0.8, 0.77, 0.71)
const WOOD := Color(0.3, 0.2, 0.12)

var run: Map3DTownWall.Run
var from := 0.0  ## along the run
var to := 0.0
var __middle := Vector3.ZERO
var __out := Vector3.BACK
var __side := Vector3.RIGHT
var __columns := 0
var __grounds := PackedFloat32Array()  ## the ground under the slope's corners, row by row outwards


## The breach on the side `way` of `works`, clear of its towers and gates where the wall leaves room; null for a
## town with no wall that long.
static func find(works: Map3DTownWall.Works, way: Vector2, height_at: Callable) -> Map3DWallBreach:
	var spot := front(works, way, WIDE_M * 0.5)
	if spot == null:
		return null
	var out := Map3DWallBreach.new()
	out.run = spot.run
	out.from = spot.u - WIDE_M * 0.5
	out.to = spot.u + WIDE_M * 0.5
	var cut := spot.run.point(spot.u)
	out.__middle = cut[0]
	out.__out = Vector3(cut[2].x, 0.0, cut[2].y)
	out.__side = Vector3(out.__out.z, 0.0, -out.__out.x)
	out.__columns = ceili((WIDE_M + 2.0 * SPREAD_M) / CELL_M)
	for row in out.__rows() + 1:
		for column in out.__columns + 1:
			var at := out.__corner(row, column)
			out.__grounds.append(float(height_at.call(Vector2(at.x, at.z))))
	return out


## A place on the wall: `u` metres along `run`.
class Spot:
	var run: Map3DTownWall.Run
	var u := 0.0


## The place on the wall on the side `way` with `half` metres of it on either hand; null where no stretch is that long.
## One that a tower or a gate stands in counts as farther round than it is.
static func front(works: Map3DTownWall.Works, way: Vector2, half: float) -> Spot:
	var middle := Vector2.ZERO
	var count := 0
	for run in works.runs:
		for p in run.at:
			middle += Vector2(p.x, p.z)
			count += 1
	if count == 0:
		return null
	middle /= count
	var best: Spot
	var least := INF
	for run in works.runs:
		var u := half + 1.0
		while u <= run.length() - half - 1.0:
			var p: Vector3 = run.point(u)[0]
			var at := Vector2(p.x, p.z)
			var off := absf(way.angle_to(at - middle))
			for post in works.posts:
				var room := half + CLEAR_M + (Map3DWallMasonry.GATE_APART_M if post.gate else 0.0)
				off += maxf(room - at.distance_to(Vector2(post.at.x, post.at.z)), 0.0) * 0.3
			if off < least:
				least = off
				best = Spot.new()
				best.run = run
				best.u = u
			u += 2.0
	return best


## Whether the bay from `u` to `v` along `p_run` is down.
func holds(p_run: Map3DTownWall.Run, u: float, v: float) -> bool:
	var mid := (u + v) * 0.5
	return is_same(run, p_run) and mid > from and mid < to


## What is left of the bay from `u` to `v`, whose walk was `walk` high: columns of stone that go down to the stump.
func ruin(stone: Map3DWallMasonry.Surface, u: float, v: float, walk: float) -> void:
	var half := Map3DWallMasonry.HALF_M
	var steps := maxi(roundi((v - u) / COLUMN_M), 1)
	for i in steps:
		var a := run.point(lerpf(u, v, float(i) / steps))
		var b := run.point(lerpf(u, v, float(i + 1) / steps))
		var mid := lerpf(u, v, (i + 0.5) / steps)
		var gone := clampf(minf(mid - from, to - mid) / BROKEN_M, 0.0, 1.0)
		var ground: float = (a[0].y + b[0].y) * 0.5
		for face: float in [1.0, -1.0]:  # the outer half of the wall and the inner, each broken off at its own height
			var luck := Map3DWallMasonry.luck(Vector3(mid, 0.0, face * 7.3)) - 0.5
			var top := lerpf(walk - 0.4, ground + STUMP_M, pow(gone, 0.7)) + luck * 2.6 * (1.0 if gone < 1.0 else 0.4)
			top = minf(ground + roundf((top - ground) / COURSE_M) * COURSE_M, walk)
			var far := face * (half + (0.6 if face > 0.0 else 0.0) + 0.5 * (Map3DWallMasonry.luck(Vector3(mid, 3.1, face)) - 0.5))
			__column(stone, a, b, far, ground, top, walk)


## One column: its plan from the wall's middle line to `far` out of it, broken off at `top`.
func __column(stone: Map3DWallMasonry.Surface, a: Array, b: Array, far: float, ground: float, top: float, walk: float) -> void:
	var foot := ground - Map3DWallMasonry.FOOT_M
	var plan: Array[Vector3] = []
	for corner: Array in [[a, 0.0], [b, 0.0], [b, far], [a, far]]:
		var p: Vector3 = corner[0][0]
		var lean: Vector2 = corner[0][1]
		plan.append(Vector3(p.x + lean.x * float(corner[1]), 0.0, p.z + lean.y * float(corner[1])))
	var middle := (plan[0] + plan[1] + plan[2] + plan[3]) * 0.25
	for i in 4:
		var p := plan[i]
		var q := plan[(i + 1) % 4]
		var normal := (q - p).cross(Vector3.UP).normalized()
		if normal.dot((p + q) * 0.5 - middle) < 0.0:
			normal = -normal
		stone.face([p + Vector3.UP * foot, q + Vector3.UP * foot, q + Vector3.UP * top, p + Vector3.UP * top] as Array[Vector3],
			normal, ground, walk, Color.WHITE if i == 2 else CORE)
	var lid: Array[Vector3] = []
	for p in plan:
		lid.append(p + Vector3.UP * top)
	stone.face(lid, Vector3.UP, ground, walk, CORE)


## The rubble: a slope of dust and small stuff, larger stones on it and round its foot, a few of the walk's beams.
func fall(stone: Map3DWallMasonry.Surface, ashlar: Map3DWallMasonry.Surface, carved: bool) -> void:
	for row in __rows():
		for column in __columns:
			var c: Array[Vector3] = []
			for at: Vector2i in [Vector2i(row, column), Vector2i(row, column + 1), Vector2i(row + 1, column + 1), Vector2i(row + 1, column)]:
				var p := __corner(at.x, at.y)
				var ground := __grounds[at.x * (__columns + 1) + at.y]
				c.append(Vector3(p.x, ground + __height(p), p.z))
			if c.all(func(p: Vector3) -> bool: return __height(p) < 0.0):
				continue
			for part: Array in [[c[0], c[1], c[2]], [c[0], c[2], c[3]]]:
				var normal: Vector3 = ((part[2] as Vector3) - (part[0] as Vector3)).cross((part[1] as Vector3) - (part[0] as Vector3)).normalized()
				if normal.y < 0.0:
					normal = -normal
				stone.face([part[0], part[1], part[2]] as Array[Vector3], normal, c[0].y - DRY_M, c[0].y + DRY_M, DUST)
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(Vector2i(roundi(__middle.x), roundi(__middle.z)))
	for i in STONES if carved else STONES_FAR:
		var size := chance.randf_range(0.4, 1.1) * (1.6 if chance.randf() < 0.14 else 1.0)
		var p := __chance_spot(chance)
		var turned := Basis.from_euler(Vector3(chance.randf_range(-0.6, 0.6), chance.randf() * TAU, chance.randf_range(-0.6, 0.6)))
		var middle := Vector3(p.x, __ground_at(p) + maxf(__height(p), 0.0) + size * 0.2, p.z)
		var shade := Color.WHITE * chance.randf_range(0.86, 1.0)
		shade.a = 1.0
		(ashlar if i % 3 == 0 else stone).box(middle, turned.x * size * chance.randf_range(0.8, 1.35), turned.z * size * 0.85, turned.y * size * 0.62,
			middle.y - DRY_M, middle.y + DRY_M, shade)
	for i in BEAMS:
		var p := __chance_spot(chance)
		var along := Vector3(chance.randf_range(-1.0, 1.0), chance.randf_range(-0.1, 0.35), chance.randf_range(-1.0, 1.0)).normalized()
		var middle := Vector3(p.x, __ground_at(p) + maxf(__height(p), 0.0) + 0.5, p.z)
		stone.pole(middle - along * chance.randf_range(1.6, 3.2), middle + along * chance.randf_range(1.6, 3.2), 0.24, WOOD)


## A spot of the fall by chance: most on the slope, some thrown past its foot.
func __chance_spot(chance: RandomNumberGenerator) -> Vector3:
	var x := clampf(chance.randfn(0.0, WIDE_M * 0.36), -WIDE_M * 0.5 - SPREAD_M, WIDE_M * 0.5 + SPREAD_M)
	var d := lerpf(-IN_M, OUT_M, pow(chance.randf(), 0.85))
	return __middle + __side * x + __out * d


## How high the rubble lies over the ground at `p`; under 0 beyond its foot.
func __height(p: Vector3) -> float:
	var off := p - __middle
	var x := absf(off.dot(__side))
	var d := off.dot(__out)
	var across := clampf(1.0 - x / (WIDE_M * 0.5 + SPREAD_M), 0.0, 1.0)
	var fall_off := clampf(1.0 - (d / OUT_M if d > 0.0 else -d / IN_M), 0.0, 1.0)
	var heap := HIGH_M * smoothstep(0.0, 0.75, across) * pow(fall_off, 1.25)
	return heap + (Map3DWallMasonry.luck(Vector3(snappedf(p.x, 0.1), 0.0, snappedf(p.z, 0.1))) - 0.5) * minf(heap, 1.1) - 0.35


func __rows() -> int: return ceili((OUT_M + IN_M) / CELL_M)


func __corner(row: int, column: int) -> Vector3:
	return __middle + __side * ((column - __columns * 0.5) * CELL_M) + __out * (row * CELL_M - IN_M)


## The ground at `p`, from the corners read.
func __ground_at(p: Vector3) -> float:
	var off := p - __middle
	var x := clampf(off.dot(__side) / CELL_M + __columns * 0.5, 0.0, __columns - 0.001)
	var y := clampf((off.dot(__out) + IN_M) / CELL_M, 0.0, __rows() - 0.001)
	var wide := __columns + 1
	var i := int(y) * wide + int(x)
	return lerpf(lerpf(__grounds[i], __grounds[i + 1], fposmod(x, 1.0)), lerpf(__grounds[i + wide], __grounds[i + wide + 1], fposmod(x, 1.0)), fposmod(y, 1.0))


## The middle of the slope and half its length, for what grows there: (x, z, half).
func ground_taken() -> Vector3:
	var at := __middle + __out * (OUT_M - IN_M) * 0.5
	return Vector3(at.x, at.z, (OUT_M + IN_M) * 0.5)
