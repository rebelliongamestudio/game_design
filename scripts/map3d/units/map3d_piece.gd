class_name Map3DPiece
extends RefCounted
## A unit's piece on the 3D map: its build and one part for each file that keeps
## state on it. Each part is written only by its owner's functions; other files
## read its fields or call its owner (docs/architecture/MAP3D.md). A battle
## group's figure is a piece too. View-only: nothing reaches the kernel.

## What the piece is (Map3DPieceBuild): made once, only read after.
var build: Map3DPieceBuild
## Where it stands on the ground. Owner: Map3DUnitWalk.seat, Map3DUnitRig.seat and plant.
var seat := Seat.new()
## The clip its figures play. Owner: Map3DUnitAction (Map3DUnitRig.play_piece).
var clip := Clip.new()
## Its march's pace (owner: Map3DUnitRig) and its men on their feet (owner: Map3DMarchMen).
var lag := Lag.new()
## A standing turn being stepped; null when none. Owner: Map3DUnitTurn.
var turn: Turn
## Those of its men who kneel on guard, or are on their way down or up. Owner: Map3DUnitGuard.
var guard := Guard.new()
## Its men walking in out of a battle; null when none. Owner: Map3DRally.
var rally: Rally
## A battle piece's groups and their walks' clock; null for an ordinary piece. Owner: Map3DBattleGroups.
var battle: InBattle
## A battle group's figure: its walk, its turn in place, its duel steps; null otherwise.
var figure: Figure
## What the glow, the dress and the signals last drew it with: each file's own.
var looks := Looks.new()


func _init(p_build: Map3DPieceBuild = null) -> void:
	build = p_build if p_build != null else Map3DPieceBuild.new()


## Its root node (the build's).
func node() -> Node3D: return build.node
## Whether it is a battle piece.
func in_battle() -> bool: return battle != null
## Its figures' height as drawn, model metres: a battle piece's this frame (Map3DBattleGroups.place), else its build's.
func height_m() -> float: return battle.height_m if battle != null else build.height_m
## Its figures' rest half extents as drawn, the same way.
func extent() -> Vector2: return battle.extent if battle != null else build.extent


class Seat:
	var key: Array = []  ## [xz, yaw, k] it was last seated at: a pan moves none of it
	var camp_scale := 0.0  ## its scale at the camera's zoom; 0 before its first seating
	var ground := Vector3.ZERO  ## where its root stands
	var lift := 0.0  ## how far over its seat
	var home := Vector2.INF  ## where the camp stands that is drawn in its place, world XZ; INF in none (Map3DUnitWalk.rehome)


class Clip:
	var action := ""  ## the action its figures play ("" none yet)
	var blend_s := 0.0  ## its map3d_animation.csv row's blend
	var settling := false  ## a halt held to its next footfall (Map3DUnitSettle, the action's own part)


class Lag:
	var men: Array[Walker] = []  ## each figure on its own feet on the march; [] while all stand in their places
	var places := PackedVector2Array()  ## where the crowd's places were last frame, world XZ
	var centre := Vector2.ZERO  ## and its middle
	var slot_of := PackedInt32Array()  ## the place each man has in the crowd; [] while each has his own
	var retaken := false  ## the places have turned at once: the men take them anew
	var scale := 0.0  ## the scale they walk at
	var pace_key: Array = []  ## [pace, walking] its rates were last set for
	var running := true  ## its players run (off screen they are stopped: Map3DUnits.show_piece)


class Turn:
	var from := 0.0  ## the yaw it turns from
	var by := 0.0  ## radians it turns
	var udeg := 0  ## the provider's pack turn, microdegrees
	var clip := ""  ## PIVOT_LEFT or PIVOT_RIGHT
	var t := 0.0  ## seconds turned
	var s := 0.0  ## seconds the turn takes
	var solve: Callable  ## the arm's turn -> pose provider


class Guard:
	var men: Dictionary[int, Kneeler] = {}  ## by figure; empty while all are on their feet
	var at_once := false  ## it was not seen to come to its place: its men are down there at once


## A man of a unit on guard who kneels (Map3DUnitGuard).
class Kneeler:
	var situation := ""  ## of the clip he plays (map3d_animation.csv kneel_*); "" while he waits to go down
	var waits := 0.0  ## seconds until he does


## Where a figure is drawn: its point and its facing.
class Stand:
	var xz := Vector2.ZERO  ## world XZ
	var yaw := 0.0
	var delay := 0.0  ## the share of its walk it holds back before setting off (Map3DBattleWalk.lanes)
	var turn: Array = []  ## [from yaw, to yaw, the share done] of a turn in place; [] when none

	func _init(p_xz := Vector2.ZERO, p_yaw := 0.0, p_turn: Array = []) -> void:
		xz = p_xz
		yaw = p_yaw
		turn = p_turn

	## The same stand, moved.
	func be(p_xz: Vector2, p_yaw: float, p_turn: Array = []) -> void:
		xz = p_xz
		yaw = p_yaw
		turn = p_turn

	## Where `node` stands now.
	static func of(node: Node3D) -> Stand:
		return Stand.new(Vector2(node.global_position.x, node.global_position.z), node.global_rotation.y)


## A walk from one stand to another, on the battle piece's clock.
class Walk:
	var from: Stand
	var to: Stand
	var t0 := 0.0  ## when it began
	var s := 0.0  ## seconds it takes
	var need := NAN  ## seconds it needs by itself, until `s` is set to its block's longest; NAN after

	func _init(p_from: Stand, p_to: Stand, p_t0: float, p_s: float) -> void:
		from = p_from
		to = p_to
		t0 = p_t0
		s = p_s


## A man of a unit on the march (Map3DMarchMen).
class Walker extends Stand:
	var tau := 0.3  ## seconds in which he makes up what he is off his place
	var speed := 0.0  ## world metres a second he goes
	var moved := 0.0  ## the ground he covered this frame
	var turns := false  ## his feet step round this frame
	var there := false  ## in a place that stands, facing as he should

	func _init(p_xz: Vector2, p_yaw: float, p_tau: float) -> void:
		super(p_xz, p_yaw)
		tau = p_tau


## A man walking out of a battle into his place.
class RallyMan extends Stand:
	var moved := 0.0  ## the ground he covered this frame
	var there := false  ## on his place, turning to face with his piece


class Rally:
	var starts: Array[Stand] = []  ## where the battle's men stood, until they are paired
	var men: Array[RallyMan] = []  ## each figure on its way; null once in his place
	var centre := Vector2.ZERO  ## where the piece stood last frame
	var has_centre := false
	var sizes: Array[Vector3] = []  ## each figure's own scale in the piece
	var grown := 0.0  ## 0 the size he fought at .. 1 his piece's


## A battle block's horse out on their tactic's ride for the day (Map3DBattleRides).
class Ride:
	var day := 0  ## the day it belongs to
	var foe := ""  ## the unit they ride at
	var struck := ""  ## the unit they strike: it, or the one in the line behind it
	var tactic := ""  ## the one they ride by
	var balks := false  ## they charge men who have set their spears: they stop at the points, and nobody opens a way
	var t := 0.0  ## seconds into the day, at the clock's first speed
	var strikes := Vector2.ZERO  ## from when to when they stand and strike
	var inside := Vector2.ZERO  ## from when to when any of them is among the men they strike; else as `strikes`
	var ends := 0.0  ## when the last of them is back
	var first_blow := 0.0  ## when the first of those who strike is there
	var pace := 1.0  ## how many times their gallop's own speed they ride, at the clock's first speed
	var aside := 0  ## the hand the commander of those they strike goes to
	var riders: Array[Rider] = []
	var throws: Dictionary[int, Throw] = {}  ## slot of the block ridden through -> how its man is thrown clear. Owner: Map3DBattleThrow
	var struck_first := false  ## the first of them has been told: the blow of the charge
	var met: Array[int] = []  ## the slots of those a horse has just run into, until the duels have told it
	var clash := false  ## the foe is horse that ride at them (Map3DBattleClash): `t` runs on over its days
	var horn_s := 0.0  ## of a clash: when the horn sounds; else it does before they set off
	var gallop := 0.0  ## of a clash: their gallop's own pace, world metres a second
	var touches: Array[Map3DBattleClash.Touch] = []  ## its shocks still to come
	var toll := 0.0  ## of a clash: how many of them have yet to fall
	var felled_s := -INF  ## when the last of them did
	var counted_day := -1  ## the day whose toll was reckoned last (Map3DBattleRides.count_toll)
	var meeting: Map3DBattleClash.Meeting = null  ## with the foe's ride, once both are laid out
	var foot: Map3DBattleFoot.Play = null  ## of two units of foot (Map3DBattleFoot): its clashes, one after another; null else
	var charge: Charge = null  ## the clips they charge with (Map3DBattleCharge); null when they do not lower their lances


## The clips of a charge, in seconds at their own pace (Map3DBattleCharge.fit).
class Charge:
	var lower_s := 0.0  ## the lance coming down, whole strides
	var stride_s := 0.0  ## one stride with it couched
	var strike_s := 0.0  ## the blow, from the last stride on to the guard
	var stands_s := 0.0  ## how far into the blow the horse stands
	var slows_s := 0.0  ## how long before that it begins to slow
	var couched := 0.0  ## the most strides he rides with it couched: before that it is up
	var rate := 1.0  ## how many times their own pace they play, at the clock's first speed


## A man thrown clear of horse that ride through his block (Map3DBattleThrow).
class Throw:
	var at_s := 0.0  ## the second of the ride at which a horse is on him
	var lasts_s := 0.0  ## until he is down
	var from := Vector2.ZERO  ## world XZ
	var to := Vector2.ZERO
	var from_yaw := 0.0
	var yaw := 0.0  ## the way he faces when he is down
	var by := Vector2.ZERO  ## the way the horse that strikes him rides
	var down := false
	var over := false  ## he is back in his place, or was down already when this horse came
	var fall: Fall = null  ## how he falls and gets up; null for an arm without the clips, whose men land on their feet


## A man knocked off his feet (Map3DBattleFall): what he does, in the ride's seconds.
class Fall:
	var falls := ""  ## the situations whose clips he plays (map3d_animation.csv): down
	var rises := ""  ## up again, into the guard he was struck in
	var stands := ""  ## and off his knee, when he knelt; "" else
	var carries := Vector2.ZERO  ## how far from the place he stands the fall lays his body, world XZ
	var pace := 1.0  ## how many times their own pace they play, his own
	var hurry := 1.0  ## and once more from when he gets up, so that he is home in time
	var air_s := 0.0  ## the seconds of his fall in which he is off the ground
	var goes_s := 0.0  ## the seconds he walks at his arm's pace, his turns left out
	var down_s := 0.0  ## when he lies still
	var up_s := 0.0  ## when he begins to get up
	var risen_s := 0.0  ## when he is up
	var afoot_s := 0.0  ## when he sets off for his place
	var home_s := 0.0  ## when he is in it


## One of them: his way out and back.
class Rider:
	var man: Map3DPiece  ## his figure
	var out: Curve2D  ## world XZ, from where he stood until he is through them, or at their points
	var back: Curve2D  ## and home to his place
	var sets_off := 0.0  ## when he leaves his place
	var arrives := 0.0  ## when he is through them, or stands at their points
	var turns_back := 0.0  ## when he leaves the foe
	var home := 0.0
	var from_yaw := 0.0
	var strike_yaw := 0.0  ## the way he strikes
	var to_yaw := 0.0  ## the way he faces in his place
	var strikes := false  ## he stands before a foe of his own
	var lowers := false  ## he charges with his lance lowered (Map3DBattleCharge)
	var among_s := 0.0  ## seconds before `arrives` in which he rides among them, when he does not stop
	var slows := 0.0  ## seconds before he arrives in which his horse slows to a stand; 0: it stops where it is
	var out_m := 0.0  ## the length of his way out, and of his way back
	var back_m := 0.0
	var track: Map3DRideTrack = null  ## of a clash: his whole way, in place of `out` and `back`
	var jolts: Array[Map3DClashJolts.Jolt] = []  ## of a clash: the shocks he feels now, or will in a moment
	var heel := Vector3.ZERO  ## of a clash: how far horse and man lean off the ground's own up, the way they do, as a tangent
	var falls_s := INF  ## of a clash: the second he is struck from the saddle and dies; INF while he rides
	var fell := Stand.new()  ## and where, at `fell_mps`
	var fell_mps := 0.0
	var fresh: Map3DRideTrack = null  ## the way of who comes up into his place
	var answered := -INF  ## of a clash: the last of them he took or answered standing, its second
	var still := false  ## he stands, and is drawn where he stands. Owner: Map3DBattleGroups.ride_on
	var road := -1  ## of foot: the road of the film he began on; these are Map3DBattleFoot's
	var own := Transform3D.IDENTITY  ## his model's own place in his node, set back when he leaves the clash
	var clip_key: Array = []  ## [clashes over, road, frame begun] of the clip he is in
	var eased: Array = []  ## the bone poses he eases out of into it
	var posed_f := -1.0  ## the frame and the clash he was last posed on
	var posed_clash := -1
	var lies := false  ## he lies where he fell


## One group of a battle piece: the men it stands for and its figure.
class Group:
	var slot := 0
	var place: BlockPlace  ## where it stands in the block
	var count := 0
	var role := ""  ## "front" or "reserve"
	var x_m := 0
	var y_m := 0
	var figure: Map3DPiece  ## the group's figure; null in a sample (Map3DBattleGroups.sample)
	var bounds_world: Array = []  ## [x, z, w, d] its figure covers, world XZ
	var screen_bounds: Array = []  ## [x, y, w, h] its figure covers on screen, design px


class InBattle:
	var id := -1  ## the battle it stands in
	var groups: Array[Group] = []
	var starts: Array[Stand] = []  ## where the block it replaces stood, until the first placing pairs them
	var clock := 0.0  ## the walks' own clock (Map3DBattleGroups.tick)
	var easing := false  ## a figure is on its way
	var marching := false  ## the block walks, not only a man stepping up in it
	var ends := 0.0  ## when that walk ends, on `clock`: it goes on though every man left has stepped up in it
	var forming := false  ## its men have just been called into it (Map3DBattleGroups.set_off_together)
	var facing_deg := 0  ## the saved facing
	var lay_deg := 0  ## the way the block's front lies (Map3DBattleGroups.sample)
	var tactic := ""  ## the one its figures stand in (Map3DBlock.place_of); "" the plain block
	var ride: Ride  ## its horse are out on their ride, or its foot in their clash; null else. Owner: Map3DBattleRides, Map3DBattleFoot
	var foot: Map3DBattleFoot.Meet = null  ## it is foot that goes at foot today, and where its men stand for that
	var men_counted := 0  ## the men it had when its falls in a clash were last reckoned. Owner: Map3DBattleRides
	var toll := 0.0  ## and the falls, in figures, that those it lost are worth and were not shown: under 0 what fell on account. Owner: Map3DBattleRides
	var yields := 0  ## what its men do for horse who come at it: 1 they are ridden through, and 2 for each unit they turn to; 0 nothing. Owner: Map3DBattleRides
	var hurried := false  ## its men give way or fall in again: they turn on the spot, with no pivot stepped. Owner: Map3DBattleRides
	var braced := false  ## its men are down behind their spears for horse that charge them, or getting up. Owner: Map3DBattleBrace
	var aside := 0  ## the hand its commander keeps to while horse ride behind it, 1 its right; 0 none. Owner: Map3DBattleRides
	var closed := true  ## the lines have met: its front stands at a weapon's length
	var sample_key: Array = []  ## the key of the sample its groups were made from
	var figure_rects: Array[Rect2] = []  ## each figure's box on screen (Map3DPicker.figure_at)
	var centre := Vector2.ZERO  ## the unit's place, which the block is laid out round
	var shape: Map3DBlock.Shape  ## how the block lies there; null before it is placed
	var reference_height_m := 0.0  ## a group figure's own height: the scale's measure
	var reference_size := 1.0
	var height_m := 0.0  ## what its figures cover now, world metres (place)
	var extent := Vector2.ZERO
	var half_w_m := 0.0


class Figure:
	var walk: Walk  ## the walk it is on (Map3DBattleGroups.walk_figure); null before its first
	var at: Stand  ## where it is drawn now; null before its first placing
	var walking := false
	var rider: Rider  ## his way on his unit's ride; null while he keeps to the block. Owner: Map3DBattleRides
	var brace := ""  ## the situation of the clip he braces in (Map3DBattleBrace); "" when he does not
	var thrown: Throw  ## he is thrown clear by horse, or lies clear of them still; null else. Owner: Map3DBattleThrow
	var look := NAN  ## the yaw he turns to for horse who come at him from elsewhere; NAN his block's. Owner: Map3DBattleRides
	var paced: Array = []  ## [xz, clock] its MARCH was last paced from
	var stand_key: Array = []  ## [xz, yaw, k] it was last seated at
	var up := Vector3.UP  ## the ground's own up under it when its whole footprint was last sampled
	var rise := 0.0  ## and how far its seat was then over the ground at its middle
	var pivot := ""  ## the PIVOT clip of a turn in place it is posed by
	var posed: Array = []  ## the solve's key it was last posed by
	var ease: Array = []  ## [clock, bone poses] it eases out of into a pivot
	var duels_for := 0  ## the AnimationPlayer `duels` was worked out for
	var duels := false  ## whether it can duel (Map3DDuelDriver.can_duel)
	var step_up := false  ## it walks up into a fallen man's place (Map3DFall.step_up)
	var dead := false  ## a body's: he lay already, fallen in a clash of horse (Map3DBattleClash)
	var fell_ahead := false  ## a body's: he fell at the front, ahead of his place
	var walkers: Array[Map3DPiece] = []  ## a body's: the men of its file stepping up, held until it lies


class Looks:
	var glow_key: Array = []  ## what its glow was last draped for (Map3DUnitGlow.place)
	var worn: Array = []  ## [realm, whether a commander leads it, the flags] it was last dressed for (Map3DUnitBuild._cut)
	var tint := Color()  ## its realm's tint on its figures (Map3DUnitDress.dress)
	var has_tint := false
	var signal_dimensions: Array = []  ## [height_m, extent] its signals were laid for (Map3DBattleSignals)
