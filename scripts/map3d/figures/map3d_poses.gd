class_name Map3DPoses
extends RefCounted
## How often the pieces' figures are posed. Posing a skeleton and skinning its mesh is the dearest
## thing a standing figure does, and on a small one nobody sees every frame of it: each piece's
## height on the screen says how many times a second its players are advanced, by all the time since
## their last pose, so a clip runs at its own pace and the figure's place on the ground still moves
## in every frame. It advances every player of a piece and of its commander, those near by in every
## frame; a figure taken out of its piece (the fallen, the men leaving a field) is handed back to
## the engine (Map3DAnimator.by_hand). A figure whose cloth has bones of its own leaves them still while
## he is small (FarCloth).

const CHANGES := 4  ## figures a frame that take other clips as they grow or shrink: each costs a fifth of a millisecond

## A player it advances: the time it is behind, and how much of it calls for a pose.
class Beat:
	var anim: AnimationPlayer
	var owed := 0.0
	var clip := ""  ## what it played when last posed
	var hung := ""  ## the clip its cloth hangs for while it wears its far clips
	var due := INF  ## before its first pose, its turn in the interval: the figures of a piece take turns

var __beats: Dictionary[int, Beat] = {}  ## by the player's instance id
var __changes := 0  ## figures that may still change their clips in this frame


## After the pieces are placed and their clips picked: poses those whose turn it is. A piece off
## the view is not posed; its clips go on from there when it is seen again.
func step(cam: Map3DCameraView, pieces: Dictionary, delta: float) -> void:
	__changes = CHANGES
	for code: String in pieces:
		var piece: Map3DPiece = pieces[code]
		if not piece.lag.running:
			continue
		var px := height_px(cam, piece)
		var stands := rate(px, true)
		var moves := rate(px, false)
		for i in piece.build.anims.size():
			__beat(piece.build.anims[i], stands, moves, delta, code, i)
			__drape(piece.build.anims[i], px)
		var rider := Map3DCommanderRider.of_piece(piece)
		if rider != null:
			__beat(rider.player(), stands, moves, delta, code, piece.build.anims.size())
	for id: int in __beats.keys():
		if not is_instance_valid(__beats[id].anim):
			__beats.erase(id)


## The men of the camps in view, as the pieces' figures of their height.
func step_camps(cam: Map3DCameraView, camps: Array, delta: float) -> void:
	var view := Rect2(Vector2.ZERO, cam.view_size)
	for camp: Map3DCamp in camps:
		if camp.anims.is_empty() or cam.camera.is_position_behind(camp.ground()) or not view.intersects(
				Map3DUnits.screen_box(cam.camera, camp.ground(), camp.high(), camp.reach(), cam.viewport_px_scale())):
			continue
		var px := camp.man_m() / maxf(cam.camera.global_position.distance_to(camp.ground()) * cam.px_per_dist(), 0.0001)
		for i in camp.anims.size():
			__beat(camp.anims[i], rate(px, true), rate(px, false), delta, camp.name, i)
			__drape(camp.anims[i], px)


## How high `piece`'s figures stand on the screen, in the view's own pixels.
static func height_px(cam: Map3DCameraView, piece: Map3DPiece) -> float:
	var high := piece.battle.height_m if piece.in_battle() else piece.build.height_m * piece.seat.camp_scale
	return high / maxf(cam.camera.global_position.distance_to(piece.seat.ground) * cam.px_per_dist(), 0.0001)


## Poses a second for a figure `px` high; INF for every frame. One that does more than stand is
## taken a class higher: its feet are seen against the ground, and its strokes are fast.
static func rate(px: float, stands: bool) -> float:
	var small := px < LookTables.number("map3d_pose_mid_px")
	if px >= LookTables.number("map3d_pose_full_px") or not small and not stands:
		return INF
	return LookTables.number("map3d_pose_small_hz" if small and stands else "map3d_pose_mid_hz")


## Where in the interval figure `index` of piece `code` has its turn, 0 to 1: however many figures a
## piece has, steps of the golden ratio leave them evenly over it, so about as many are posed in each
## frame. The piece's code says where they begin, so two pieces do not keep the same beat.
static func __turn(code: String, index: int) -> float:
	return fmod(code.hash() % 1009 / 1009.0 + index * 0.618034, 1.0)


## The cloth of `anim`'s figure, `px` high: still under map3d_pose_cloth_px, and moving again only
## map3d_pose_cloth_margin above it, so a zoom resting at the line changes nothing.
func __drape(anim: AnimationPlayer, px: float) -> void:
	var cloth := FarCloth.of(anim)
	if cloth == null or not Map3DAnimator.runs(anim):
		return
	var beat := __beats[anim.get_instance_id()]
	var worn := cloth.worn(anim)
	var line := LookTables.number("map3d_pose_cloth_px")
	var far := px < (line * (1.0 + LookTables.number("map3d_pose_cloth_margin")) if worn else line)
	if far != worn and __changes > 0 and Map3DAnimator.wear_far(anim, far):
		__changes -= 1
		beat.hung = anim.current_animation
	elif worn and beat.hung != anim.current_animation:
		beat.hung = anim.current_animation
		cloth.hang(anim, beat.hung)


## `anim` posed if its turn has come: `stands` times a second while its figure stands, `moves` times
## while it does more. A clip played faster is posed as much more often, so a gallop at 4x has as
## many poses a stride as at 1x. It is figure `index` of piece `code`: its place in the first interval (__turn).
func __beat(anim: AnimationPlayer, stands: float, moves: float, delta: float, code: String, index: int) -> void:
	if not Map3DAnimator.runs(anim):
		return
	var every := 1.0 / ((stands if Map3DAnimator.stands(anim) else moves) * maxf(anim.speed_scale, 1.0))
	var id := anim.get_instance_id()
	var beat: Beat = __beats.get(id)
	if beat == null:
		beat = Beat.new()
		beat.anim = anim
		beat.due = __turn(code, index) * every + delta * 0.5  # the half frame is taken off again below
		__beats[id] = beat
		Map3DAnimator.by_hand(anim, true)
	if delta <= 0.0:  # the map is still: a figure new to it, or given another clip, takes its pose and no more
		if beat.clip != anim.current_animation:
			beat.clip = anim.current_animation
			Map3DAnimator.advance(anim, 0.0)
		return
	beat.owed += delta
	if beat.owed + delta * 0.5 >= minf(beat.due, every):
		Map3DAnimator.advance(anim, beat.owed)
		beat.owed = 0.0
		beat.clip = anim.current_animation
		beat.due = INF
