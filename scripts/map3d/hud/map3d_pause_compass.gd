@tool
class_name Map3DPauseCompass
extends Control
## The compass that lies over the map while the player has stopped the clock: it comes up faint and
## turning, turns ever slower and pales as it comes to rest, and stays as a very faint layer with
## the pause sign in its middle (ART_DIRECTION.md, "Lines and marks"). At rest its north is the
## map's. Under a page or a scene that holds the clock it is away; when that closes on a clock
## that still stands, it comes back at rest. It stands under the HUD's own marks and takes no click.

enum Look { ROSE, WHEEL, RING }

const ART: Dictionary[Look, String] = {
	Look.ROSE: "res://assets/2D/ui/compass/pause_rose.png",
	Look.WHEEL: "res://assets/2D/ui/compass/pause_wheel.png",
	Look.RING: "res://assets/2D/ui/compass/pause_ring.png",
}
## The art's middle left open for the sign, a share of its half width.
const OPEN := 0.19

@export var look := Look.ROSE:
	set(value):
		look = value
		queue_redraw()
## Its width, a share of the map's height.
@export var size_share := 0.62
## How strongly it shows as it comes up, and at rest.
@export var turning_alpha := 0.42
@export var resting_alpha := 0.13
## The same for the pause sign at rest.
@export var sign_alpha := 0.3
@export var sign_colour := Color(0.965, 0.925, 0.83)
@export var sign_shade := Color(0.17, 0.12, 0.07)
@export_group("Time")
## A stop shorter than this shows nothing (seconds).
@export var waits_s := 0.25
@export var comes_s := 0.35
## From its first turn to its rest.
@export var settles_s := 2.4
@export var leaves_s := 0.3
## A clock that ran for less than this between two stops: the compass comes back at rest, unturned.
@export var again_s := 4.0
## How far it turns before it rests.
@export var turns_deg := 300.0

var __game: Map3DGameView
var __cam: Map3DCameraView
var __ran_s := INF  ## how long the clock has run since the last stop; INF: it has not been stopped yet
var __stood_s := 0.0  ## how long it has stood with nobody holding it
var __turned := 0.0  ## its way to rest, 0 to 1
var __shown := 0.0  ## 0 away, 1 there
var __drawn: Array = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)


func bind(game: Map3DGameView, cam: Map3DCameraView) -> void:
	__game = game
	__cam = cam
	set_process(not Engine.is_editor_hint())


func _process(delta: float) -> void:
	step(delta)


## One frame: where it is between away, turning and at rest. It draws itself anew only on a change.
func step(delta: float) -> void:
	if __game.running_speed() > 0:
		__ran_s += delta
		__stood_s = 0.0
	elif __game.held():
		__stood_s = 0.0
	else:
		__stood_s += delta
		if __stood_s >= waits_s and __shown <= 0.0:
			__turned = 0.0 if __ran_s >= again_s else 1.0
			__ran_s = 0.0
	var here := __stood_s >= waits_s
	__shown = move_toward(__shown, 1.0 if here else 0.0, delta / maxf(comes_s if here else leaves_s, 0.001))
	if here:
		__turned = minf(__turned + delta / maxf(settles_s, 0.001), 1.0)
	var now := [__shown, __turned, __cam.yaw] if __shown > 0.0 else []
	if now != __drawn:
		__drawn = now
		queue_redraw()


## How strongly the compass shows now, 0 to 1.
func strength() -> float:
	return smoothstep(0.0, 1.0, __shown) * lerpf(turning_alpha, resting_alpha, smoothstep(0.0, 1.0, __turned))


## How far it still has to turn, degrees: fast at first, ever slower.
func to_turn_deg() -> float:
	return turns_deg * pow(1.0 - __turned, 3.0)


func _draw() -> void:
	if __shown <= 0.0:
		return
	var half := size.y * size_share * 0.5
	var art := UiPalette.load_art(ART[look])
	if art != null:
		draw_set_transform(size * 0.5, Map3DHud.needle_angle(__cam.yaw) - deg_to_rad(to_turn_deg()), Vector2.ONE)
		draw_texture_rect(art, Rect2(Vector2.ONE * -half, Vector2.ONE * half * 2.0), false, Color(1.0, 1.0, 1.0, strength()))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	__draw_sign(half * OPEN, sign_alpha * smoothstep(0.0, 1.0, __shown) * smoothstep(0.35, 0.9, __turned))


## Two upright bars in the open middle, `r` its half width: they never turn.
func __draw_sign(r: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var bar := Vector2(r * 0.26, r * 0.98)
	for side: float in [-1.0, 1.0]:
		var at := size * 0.5 + Vector2(side * r * 0.29, 0.0) - bar * 0.5
		draw_rect(Rect2(at, bar).grow(1.0), Color(sign_shade, alpha * 0.6))
		draw_rect(Rect2(at, bar), Color(sign_colour, alpha))
