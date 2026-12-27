@tool
class_name LearningTree
extends Control
## The tree tooled into the LEARNING page's leather: a stem of two trunks grown together, one branch to each
## side of the page, a twig to each sheet that hangs from it. It is pressed blind into the leather, and gilded
## as far along each branch as that side's score has come (`grow`): the stem is always gold, the whole branch,
## with its twigs, once the first choice stands open. Its place is drawn for the page's own size in design px,
## the scene's; the leaves' small turns come from a fixed `seed_of_leaves` (presentation only).

## The gold from the branch down to the root.
@export var gold: Gradient
@export var gold_top := 150.0
@export var gold_foot := 500.0
## The tool's mark in the leather: its floor, the shadow of its upper edge and the light on its lower one.
@export var floor_ink := Color("1a120c")
@export var edge_shadow := Color(0.043, 0.027, 0.02, 0.75)
@export var edge_light := Color(0.42, 0.32, 0.212, 0.55)
## Where the gilding has been rubbed off.
@export var wear: Texture2D
@export var wear_alpha := 0.35
@export var seed_of_leaves := 7

const STEPS := 40              ## points along one curve
const FEATHER := 0.7           ## design px over which an edge fades
const MIDDLE := 580.0
const TWIGS := {102.0: 163.0, 284.0: 165.0, 466.0: 161.0}   ## how far out a sheet hangs, and where its twig leaves the branch
const TWIG_FOOT := 192.0
const FIRST_LEAF := 52
const LEAF_EVERY := 4
const STEM := 1.0 / 3.0        ## the share of a side that is its stem

## How far each side has come, 0 to 1: Renaissance on the left, Chivalry on the right.
@export var left := 0.0
@export var right := 0.0

## How far the gold has come along each branch, 0 to 1.
func grow(p_left: float, p_right: float) -> void:
	if is_equal_approx(p_left, left) and is_equal_approx(p_right, right):
		return
	left = p_left
	right = p_right
	queue_redraw()


func _draw() -> void:
	# the whole tree blind first, then the gold over it, so no blind edge lies on a gilded one
	for gilded: bool in [false, true]:
		var turn := RandomNumberGenerator.new()
		turn.seed = seed_of_leaves
		__side(-1.0, clampf(left, 0.0, 1.0), turn, gilded)
		__side(1.0, clampf(right, 0.0, 1.0), turn, gilded)


func __side(way: float, share: float, turn: RandomNumberGenerator, gilded: bool) -> void:
	var at := func(x: float, y: float) -> Vector2: return Vector2(MIDDLE + way * x, y)
	var open := share >= 1.0
	var reach := 1.0 if open else STEM + (1.0 - STEM) * share
	var branch := __along([[at.call(2, 494), at.call(5, 400), at.call(0, 300), at.call(10, 226)],
		[at.call(10, 226), at.call(16, 158), at.call(80, 160), at.call(170, 163)],
		[at.call(170, 163), at.call(290, 167), at.call(400, 148), at.call(498, 166)]])
	__limb(branch, 10.5, 2.8, gilded, reach)
	for out: float in TWIGS:
		var y: float = TWIGS[out]
		if open or not gilded:
			__limb(__along([[at.call(out - 26.0, y), at.call(out - 8.0, y + 4.0), at.call(out, y + 10.0), at.call(out, TWIG_FOOT)]]), 4.4, 2.4, gilded)
	var roots := [[488.0, 46.0], [491.0, 30.0], [493.0, 13.0]]
	for i in roots.size():
		var foot: float = roots[i][1]
		__limb(__along([[at.call(1, 448.0 + i * 7.0), at.call(3, 470.0 + i * 4.0), at.call(foot * 0.35, 484), at.call(foot, roots[i][0] + 1.0)]]),
			7.0 - i, 1.6, gilded)
	for j in range(FIRST_LEAF, branch.size() - 1, LEAF_EVERY):
		var on := branch[j]
		@warning_ignore("integer_division")
		var side := 1.0 if (j / LEAF_EVERY) % 2 == 1 else -1.0
		var lean := side * (0.75 + 0.25 * turn.randf())
		var long := 0.82 + 0.4 * turn.randf()
		if j < FIRST_LEAF + 8 and side * way > 0.0:
			continue   # the crook of the branch is too narrow for it
		if not gilded or float(j) / branch.size() < reach:
			__leaf(on + Vector2(0, side * 2.0), (branch[mini(j + 2, branch.size() - 1)] - on).angle() + lean, long, gilded)
	if open or not gilded:
		__leaf(at.call(498, 166), 0.1 if way > 0.0 else PI - 0.1, 1.0, gilded)


static func __along(curves: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in curves.size():
		var p: Array = curves[c]
		for k in range(0 if c == 0 else 1, STEPS + 1):
			out.append((p[0] as Vector2).bezier_interpolate(p[1], p[2], p[3], float(k) / STEPS))
	return out


## A limb along `line`, tapering, its width a little uneven as a hand tool leaves it; only its first `share` when gilded.
func __limb(line: PackedVector2Array, from_px: float, to_px: float, gilded: bool, share := 1.0) -> void:
	var n := maxi(2, roundi(line.size() * (share if gilded else 1.0)))
	var one := PackedVector2Array()
	var other := PackedVector2Array()
	for i in n:
		var across := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		var half := lerpf(from_px, to_px, float(i) / line.size()) * 0.5 * (1.0 + 0.1 * sin(i * 0.55) + 0.06 * sin(i * 1.7))
		one.append(line[i] + across * half)
		other.append(line[i] - across * half)
	__press(one, other, gilded)


## A leaf from its stalk at `at`, pointing along `angle`: two curves from stalk to tip.
func __leaf(at: Vector2, angle: float, long: float, gilded: bool) -> void:
	var set_on := Transform2D(angle, Vector2(long, long), 0.0, at)
	var one := PackedVector2Array()
	var other := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		var up := Vector2.ZERO.bezier_interpolate(Vector2(3, -5), Vector2(9, -5), Vector2(15, 0), t)
		one.append(set_on * up)
		other.append(set_on * Vector2(up.x, -up.y))
	__press(one, other, gilded)


## The strip between two edges, pressed into the leather or laid over with gold.
func __press(one: PackedVector2Array, other: PackedVector2Array, gilded: bool) -> void:
	if gilded:
		__strip(one, other, Vector2.ZERO, Color.WHITE, true)
		return
	__strip(one, other, Vector2(0, -1), edge_shadow)
	__strip(one, other, Vector2(0, 1.2), edge_light)
	__strip(one, other, Vector2.ZERO, floor_ink)


## The strip in one colour, or in the gold of each point's height, its edges fading over FEATHER.
func __strip(one: PackedVector2Array, other: PackedVector2Array, by: Vector2, tint: Color, golden := false) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for i in one.size():
		var out := (one[i] - other[i]).normalized() * FEATHER
		var ink := gold.sample(clampf(inverse_lerp(gold_top, gold_foot, one[i].y), 0.0, 1.0)) if golden and gold != null else tint
		points.append_array([one[i] + out + by, one[i] + by, other[i] + by, other[i] - out + by])
		colours.append_array([Color(ink, 0.0), ink, ink, Color(ink, 0.0)])
		if i == 0:
			continue
		for lane in 3:
			var a := (i - 1) * 4 + lane
			indices.append_array([a, a + 1, a + 4, a + 1, a + 5, a + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours)
	if golden and wear != null:
		var rubbed := PackedColorArray()
		for c in colours:
			rubbed.append(Color(floor_ink, wear_alpha * c.a))
		var on_wear := PackedVector2Array()
		for p in points:
			on_wear.append(p / wear.get_size())
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, rubbed, on_wear, PackedInt32Array(), PackedFloat32Array(), wear.get_rid())
