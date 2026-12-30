class_name Map3DMotion
extends RefCounted
## The one time everything that moves on the map keeps (docs/architecture/MAP3D.md, "The map's
## time"): `seconds` runs at real time while the map moves and stands while it is `still`. What a
## part does by the frame takes `of(delta)`, what a shader draws reads the shader global `map_time`
## (map_time.gdshaderinc), and what the engine moves by itself stands under Map3DWorld.hold_still.
## The camera, the HUD and the pointer keep the frame's own delta.
##
## The map is still while the game's clock stands. A scene that plays in stopped time (the riders
## before a battle, the lines drawing up for it) is the exception: until it is played out the map
## goes on, and only somebody's hold on the clock makes a scene of it, never the player's own pause.

## The engine starts its own TIME again after as long.
const ROLLS_OVER_S := 3600.0

## Whether nothing on the map moves.
var still := false
## Seconds the map has moved; never set back.
var seconds := 0.0
## The clock's speed when the map last moved: what is held still was drawn at it.
var speed := 0


## One frame of `delta` seconds, the clock at `clock` (0 stopped): `held` whether somebody holds it,
## `acts` whether a scene plays on the map. A new map moves for `map3d_still_after_s` first, so that
## what is held still is a map alive.
func step(delta: float, clock: int, held: bool, acts: bool) -> void:
	still = clock <= 0 and not (held and acts) and seconds >= LookTables.number("map3d_still_after_s")
	if not still:
		speed = clock
		seconds += delta
	take_shaders()


## How much of a frame of `delta` seconds passes on the map.
func of(delta: float) -> float:
	return 0.0 if still else delta


## The shaders keep this map's time (its view is shown): said each frame, still or not.
func take_shaders() -> void:
	RenderingServer.global_shader_parameter_set(&"map_time", fposmod(seconds, ROLLS_OVER_S))


## They keep the engine's again (its view is hidden: another screen may draw the same materials).
static func let_shaders_go() -> void:
	RenderingServer.global_shader_parameter_set(&"map_time", -1.0)
