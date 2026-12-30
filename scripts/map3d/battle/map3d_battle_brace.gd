class_name Map3DBattleBrace
extends RefCounted
## The men of a block of spears that horse charge (BattleCharge.into_spears): they go down behind their
## pavises with the spears set, hold, and get up when the horse have turned away. Map3DBattleRides says
## when. A man who braces is marked as a duellist is, so that his piece's action leaves him alone.
## View-only.

const UNEVEN := 0.12  ## how much faster or slower than the clock one man goes down than another


## Whether `piece`'s arm has the clips to brace with.
static func can(piece: Map3DPiece) -> bool:
	return not piece.battle.groups.is_empty() \
		and __clip(piece, piece.battle.groups[0].figure, Map3DSituations.BRACE_HELD) != ""


## One frame of `piece`: its men are to be `down`, or up again, on a clock at `speed`.
static func step(piece: Map3DPiece, down: bool, speed: int) -> void:
	var busy := false
	for group in piece.battle.groups:
		__man(piece, group, down, speed)
		busy = busy or group.figure.figure.brace != ""
	piece.battle.braced = down or busy


## `child` is knocked down by other horse: he braces no more until he is back in his place.
static func break_off(child: Map3DPiece) -> void:
	if child.figure.brace != "":
		child.figure.brace = ""
		(child.build.anims[0] as AnimationPlayer).remove_meta("duel")


static func __man(piece: Map3DPiece, group: Map3DPiece.Group, down: bool, speed: int) -> void:
	var child := group.figure
	var fig := child.figure
	if child.build.anims.is_empty():
		return
	if fig.thrown != null:
		return  # other horse have knocked him down
	var anim: AnimationPlayer = child.build.anims[0]
	if fig.brace == "":
		if not down or fig.walking or anim.has_meta("duel"):
			return  # he walks or fights on, and goes down when he is free
		anim.set_meta("duel", true)
		Map3DClipChain.stop(anim)
		__take_up(piece, group, Map3DSituations.BRACE_DOWN, Map3DSituations.BRACE_HELD)
	elif not down and fig.brace == Map3DSituations.BRACE_DOWN:
		__take_up(piece, group, Map3DSituations.BRACE_UP, Map3DSituations.TURN_SETTLED)
	elif fig.brace == Map3DSituations.BRACE_UP and anim.current_animation != __clip(piece, child, Map3DSituations.BRACE_UP):
		fig.brace = ""
		anim.remove_meta("duel")
		anim.speed_scale = 1.0
		Map3DAnimator.act([anim], piece.clip.action, __row(piece, Map3DSituations.FIGURE_RELEASED).blend_s,
			"%s:%d" % [piece.build.node.name, group.slot])
		return
	# as fast as the horse come, and no two men at quite one time
	anim.speed_scale = maxf(speed, 1.0) * lerpf(1.0 - UNEVEN, 1.0 + UNEVEN, Map3DMarchLag.unit("brace|%d" % group.slot))


## Plays the clip of `situation` and, when it ends, that of `then`.
static func __take_up(piece: Map3DPiece, group: Map3DPiece.Group, situation: String, then: String) -> void:
	var anim: AnimationPlayer = group.figure.build.anims[0]
	group.figure.figure.brace = situation
	Map3DAnimator.play_at(anim, __clip(piece, group.figure, situation), __row(piece, situation).blend_s, 0.0)
	Map3DAnimator.queue(anim, __clip(piece, group.figure, then))


static func __row(piece: Map3DPiece, situation: String) -> FigureClip:
	return Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model)


static func __clip(piece: Map3DPiece, child: Map3DPiece, situation: String) -> String:
	var action := __row(piece, situation).action
	return "" if action == "" or child.build.anims.is_empty() else Map3DAnimator.clip_named(child.build.anims[0], action)
