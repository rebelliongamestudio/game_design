class_name Map3DPieceBuild
extends RefCounted
## What a unit's piece IS: its figures and the measures of its model, made once
## when the piece is built (Map3DFormation.piece; a battle piece's by
## Map3DBattleGroups from its groups' models) and only read after, but for its figures' places. Model metres
## throughout. View-only.

## The piece's root; not in the tree when made, never owned (never saved into a scene).
var node: Node3D
## Every figure's AnimationPlayer, in order (a battle piece: every group's).
var anims: Array = []
## The figures under `node`, in order, taken at build (before any glow quad is a child).
var figs: Array = []
## Each figure's place in the model's own frame, Vector3 (x right, z to the rear): the crowd's, or `drawn_up` the
## ranks' of a regiment before a besieged town or on guard (Map3DFormation.draw_up, which gives `extent` and `half_w_m` anew too).
var slots: Array = []
## Its figure's army_models.tres / army_art.csv key (Map3DFormation.figure_of).
var model := ""
## Its arm's piece (Units.piece_of), whatever figure draws it: its march's dust goes by it.
var footprint := ""
var figures := 0
var height_m := 0.0  ## the whole model's height
var head_m := 0.0  ## how high a figure's head stands (Map3DUnitRig.head_m)
var half_w_m := 0.0  ## the piece's larger half extent
var extent := Vector2.ZERO  ## the piece's half extents, across and back
var figure_extent := Vector2.ZERO  ## one figure's half extents
var pitch := Vector2.ZERO  ## one figure's room, across and back
var crowd_pitch := Vector2.ZERO  ## the same in a crowd (Map3DFormation.crowd)
var drawn_up := false
var on_guard := false  ## and its men stand in those ranks as guard_ranks.csv has it (Map3DUnitGuard)
var turns := PackedFloat32Array()  ## `on_guard`: the yaw each place looks off the piece's, radians; else empty
var kneels: Array[bool] = []  ## `on_guard`: whether each place kneels; else empty
var size := 1.0  ## army_art.csv size
var statures: Array = []  ## an exact-pace arm's: each man's height share (Map3DMarchLag.stature), float
var stride_m := 0.0  ## the model metres one MARCH loop walks
var clip_s := 0.0  ## the MARCH clip's length
## A battle figure's step (its figure_stepping clip), where that is not its MARCH: the model metres one loop
## walks and its length; 0 where it is (`loop_m`, `loop_s`).
var step_stride_m := 0.0
var step_clip_s := 0.0
var exact_pace := false  ## army_art.csv exact_pace: each man has a height and a cadence of his own (`statures`)
var stand_deg := 0.0  ## army_art.csv stand_deg: the yaw its rest pose stands turned
var steps: Array = []  ## its MARCH clip's footfall shares (Map3DUnitSettle)
var chains: Dictionary = {}  ## action -> [clip, ...] it plays by turns (Map3DClipChain)
var phase_map := PackedFloat64Array()  ## Map3DMarchPhase
## A battle group's figure: its model's own height, before `height_m` is its bounds'.
var reference_height_m := 0.0
var bounds_model := AABB()  ## a battle group's figure: its meshes' box (Map3DBattleGroups.model_bounds)


## The yaw the man at place `slot` looks off the piece's.
func turn_of(slot: int) -> float:
	return turns[slot] if on_guard else 0.0


## The model metres one loop of the clip it steps with in a battle walks.
func loop_m() -> float:
	return step_stride_m if step_clip_s > 0.0 else stride_m


## The length of that clip.
func loop_s() -> float:
	return step_clip_s if step_clip_s > 0.0 else clip_s
