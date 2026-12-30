class_name Map3DUnitGuard
extends RefCounted
## The men of a foot unit that stands in ranks under a garrison order (`Map3DPieceBuild.on_guard`). Once
## each is in his place and faces his way (Map3DMarchMen), those whose place kneels (guard_ranks.csv) go down on
## one knee behind their shields and hold there; the rest stand in the piece's own clip. When the unit is to go,
## or to stand otherwise, they get up first, and nobody walks until all are up (`holds`). A piece off the screen,
## or one just built, has its men down, or up, at once. A man on his knee is marked as a duellist is, so that his
## piece's action leaves him alone. View-only; real seconds, no RNG.

const UNEVEN := 0.12  ## how much faster or slower one man goes down, or gets up, than another


## Whether `model`'s men stand in ranks under a garrison order: an arm with a row for it.
static func can(model: String) -> bool:
	return Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.GARRISONED_RANKS, model).action != ""


## Its men are down at once when they next are to be: they have not been seen to stand here.
static func set_at_once(piece: Map3DPiece) -> void:
	piece.guard.at_once = true


## Whether a man of `piece` who is to walk is not on his feet yet.
static func holds(piece: Map3DPiece) -> bool:
	return not piece.guard.men.is_empty() and not piece.lag.men.is_empty()


## Whether nobody is on his way down or up, or still to go.
static func settled(piece: Map3DPiece) -> bool:
	if not piece.build.on_guard:
		return piece.guard.men.is_empty()
	return range(piece.build.figs.size()).all(func(i: int) -> bool:
		return not __kneels(piece, i) or __situation(piece, i) == Map3DSituations.KNEEL_HELD)


## One frame of `code`'s men, on a clock at `clock` times the pace.
static func step(piece: Map3DPiece, code: String, delta: float, clock: int) -> void:
	var guard := piece.guard
	if not piece.build.on_guard and guard.men.is_empty() or delta <= 0.0:
		return
	var down := __in_ranks(piece)
	if not down and guard.men.is_empty():
		return
	var once := guard.at_once or not piece.lag.running
	for i in piece.build.anims.size():
		if down and __kneels(piece, i):
			__go_down(piece, code, i, delta, clock, once)
		elif guard.men.has(i):
			__get_up(piece, code, i, clock, once)
	if down:
		guard.at_once = false


## Whether all of `piece`'s men stand in their places on guard, with nothing left to walk or turn.
static func __in_ranks(piece: Map3DPiece) -> bool:
	return piece.build.on_guard and piece.lag.men.is_empty() and piece.rally == null and piece.turn == null \
		and not piece.clip.settling and piece.clip.action not in ["", Map3DLayerUnits.MARCH]


static func __go_down(piece: Map3DPiece, code: String, i: int, delta: float, clock: int, once: bool) -> void:
	var men := piece.guard.men
	var anim: AnimationPlayer = piece.build.anims[i]
	var held := __clip(piece, anim, Map3DSituations.KNEEL_HELD)
	if once:
		if __situation(piece, i) != Map3DSituations.KNEEL_HELD or anim.current_animation != held:
			__take(piece, i, Map3DSituations.KNEEL_HELD)
			Map3DAnimator.play_from(anim, held, 0.0, Map3DMarchLag.unit("%s|kneel|%d" % [code, i]))
			anim.speed_scale = __rest_rate(code, i)
		return
	if not men.has(i):
		men[i] = Map3DPiece.Kneeler.new()
		men[i].waits = Map3DMarchLag.unit("%s|kneels|%d" % [code, i]) * LookTables.number("map3d_guard_apart_s")
	var man := men[i]
	if man.situation == Map3DSituations.KNEEL_HELD:
		return
	if man.situation != Map3DSituations.KNEEL_DOWN:
		man.waits -= delta * clock
		if man.waits > 0.0:
			return
		__play(piece, i, Map3DSituations.KNEEL_DOWN, held)
	if anim.current_animation == held:
		man.situation = Map3DSituations.KNEEL_HELD
		anim.speed_scale = __rest_rate(code, i)
		return
	anim.speed_scale = __pace(code, i, clock)


static func __get_up(piece: Map3DPiece, code: String, i: int, clock: int, once: bool) -> void:
	var man := piece.guard.men[i]
	var anim: AnimationPlayer = piece.build.anims[i]
	var up := __clip(piece, anim, Map3DSituations.KNEEL_UP)
	if man.situation == "" or once or man.situation == Map3DSituations.KNEEL_UP and anim.current_animation != up:
		__release(piece, code, i)
		return
	if man.situation != Map3DSituations.KNEEL_UP:
		__play(piece, i, Map3DSituations.KNEEL_UP, Map3DAnimator.clip_named(anim, piece.clip.action))
	anim.speed_scale = __pace(code, i, clock)


## On his feet again: he plays what his piece does.
static func __release(piece: Map3DPiece, code: String, i: int) -> void:
	var anim: AnimationPlayer = piece.build.anims[i]
	var knelt := piece.guard.men[i].situation != ""
	piece.guard.men.erase(i)
	if not knelt:
		return
	anim.remove_meta("duel")
	Map3DUnitRig.drop_pace(piece)
	if piece.clip.action != "":
		Map3DAnimator.act([anim], piece.clip.action, piece.clip.blend_s, "%s:%d" % [code, i])


## Plays the clip of `situation`, then `then`. One stopped half-way down gets up from there, and the other way round.
static func __play(piece: Map3DPiece, i: int, situation: String, then: String) -> void:
	var anim: AnimationPlayer = piece.build.anims[i]
	var was := piece.guard.men[i].situation
	var left := 0.0
	if was in [Map3DSituations.KNEEL_DOWN, Map3DSituations.KNEEL_UP] and anim.current_animation == __clip(piece, anim, was):
		left = 1.0 - anim.current_animation_position / anim.current_animation_length
	__take(piece, i, situation)
	var clip := __clip(piece, anim, situation)
	Map3DAnimator.play_at(anim, clip, __row(piece, situation).blend_s, left * anim.get_animation(clip).length)
	Map3DAnimator.queue(anim, then)


static func __take(piece: Map3DPiece, i: int, situation: String) -> void:
	var anim: AnimationPlayer = piece.build.anims[i]
	if not piece.guard.men.has(i):
		piece.guard.men[i] = Map3DPiece.Kneeler.new()
	piece.guard.men[i].situation = situation
	anim.set_meta("duel", true)
	Map3DClipChain.stop(anim)


## Whether man `i`'s place kneels, and his arm has the clips to.
static func __kneels(piece: Map3DPiece, i: int) -> bool:
	return piece.build.on_guard and piece.build.kneels[Map3DMarchMen.slot_for(piece, i)] \
		and __clip(piece, piece.build.anims[i], Map3DSituations.KNEEL_HELD) != ""


static func __situation(piece: Map3DPiece, i: int) -> String:
	return piece.guard.men[i].situation if piece.guard.men.has(i) else ""


static func __pace(code: String, i: int, clock: int) -> float:
	return maxf(clock, 1.0) * lerpf(1.0 - UNEVEN, 1.0 + UNEVEN, Map3DMarchLag.unit("%s|knee|%d" % [code, i]))


static func __rest_rate(code: String, i: int) -> float:
	return Map3DMarchLag.rest_rate(code, i, LookTables.number("map3d_unit_rest_desync_pace"))


static func __row(piece: Map3DPiece, situation: String) -> FigureClip:
	return Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model)


static func __clip(piece: Map3DPiece, anim: AnimationPlayer, situation: String) -> String:
	var action := __row(piece, situation).action
	return "" if action == "" else Map3DAnimator.clip_named(anim, action)
