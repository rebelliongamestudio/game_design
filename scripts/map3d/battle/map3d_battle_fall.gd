class_name Map3DBattleFall
extends RefCounted
## A man of an arm with the clips for it, ridden down: he falls out of the guard he was struck in, lies until the last
## horse is by, gets up into that guard and walks back to his place. Map3DBattleThrow says when he is struck and to
## where he is thrown. `plan` lays the rest of his day out in the ride's seconds, so that he is home before the ride is
## over; `step` stands him by it, a function of that second. What moves him over the ground is the map's alone and only
## while he is off his feet or walks: his clips begin and end on the place he stands, and the ground his body
## covers in the fall is taken off the throw. View-only.

const BACK := "back"  ## he falls on his back, his head away from the horse
const SIDE := "side"  ## the horse's shoulder spins him, and he falls on his face, his head to his right


## Whether a man of `child`'s arm falls when horse strike him in the guard he is in.
static func can(piece: Map3DPiece, child: Map3DPiece) -> bool:
	return __clip(piece, child, Map3DSituations.fall(guard_of(piece, child), BACK)) != ""


## The guard the man is in, one of Map3DSituations.GUARDS: on his knee, in the clip his arm defends in (the shield wall; an
## archer's aim), or open.
static func guard_of(piece: Map3DPiece, child: Map3DPiece) -> String:
	if child.figure.brace in [Map3DSituations.BRACE_DOWN, Map3DSituations.BRACE_HELD]:
		return "brace"
	var anim: AnimationPlayer = child.build.anims[0]
	var action := piece.clip.action
	if action == "MARCH":  # his block stirs as the horse come: he is struck in the guard it stands in
		action = __row(piece, Map3DSituations.BATTLE_PREFIX + "garrison").action
	return "defend" if Map3DAnimator.clip_named(anim, action) == Map3DAnimator.clip_named(anim, "DEFEND") else "standby"


## Which way a man who faces `facing` falls when a horse that rides along `by` strikes him: the way he has to be turned
## less for, and `other` says whether he takes the second when neither turns him by more than `map3d_down_turn_most_deg`.
static func way_of(facing: Vector2, by: Vector2, other: bool) -> String:
	var back := absf(facing.angle_to(faces(BACK, by)))
	var side := absf(facing.angle_to(faces(SIDE, by)))
	var least := BACK if back <= side else SIDE
	if not other or maxf(back, side) > deg_to_rad(LookTables.number("map3d_down_turn_most_deg")):
		return least
	return SIDE if least == BACK else BACK


## The way he faces as he falls, so that he lies along the horse's way `by`, his head away from it: between two of their
## lanes there is room for a man who lies along them, not across.
static func faces(way: String, by: Vector2) -> Vector2:
	return -by if way == BACK else Vector2(by.y, -by.x)


## Lays out the fall of `group`'s man of `struck`, whom `throw` strikes now, before the horse of `rides`.
static func begin(ctx: Map3DContext, cam: Map3DCameraView, struck: Map3DPiece, group: Map3DPiece.Group, throw: Map3DPiece.Throw,
		ride: Map3DPiece.Ride, rides: Array[Map3DPiece.Ride]) -> void:
	var child := group.figure
	var fig := child.figure
	var guard := guard_of(struck, child)
	var key := "fall|%s|%d|%d" % [ride.struck, group.slot, ride.day]
	var odd := posmod(group.place.file + group.place.rank, 2) == 1  # the man beside him, before him and behind him is not
	var way := way_of(Vector2(-sin(fig.at.yaw), -cos(fig.at.yaw)), throw.by, odd)
	var fall := Map3DPiece.Fall.new()
	fall.falls = Map3DSituations.fall(guard, way)
	fall.rises = Map3DSituations.rise(guard, way)
	if guard == "brace" and __clip(struck, child, Map3DSituations.BRACE_UP) != "":
		fall.stands = Map3DSituations.BRACE_UP
	var uneven := LookTables.number("map3d_down_uneven")
	var askew := deg_to_rad(LookTables.number("map3d_down_askew_deg"))
	throw.yaw = Map3DUnits.facing_yaw(faces(way, throw.by), child.build.stand_deg) + lerpf(-askew, askew, Map3DMarchLag.unit(key + "|askew"))
	var k := Map3DBattleGroups.scale_of(ctx, cam, child.build.reference_height_m, child.build.size)
	var lies := throw.to  # his body's place; the clip has carried it there from the place he stands
	var facing := Vector2(-sin(throw.yaw), -cos(throw.yaw))
	fall.carries = (-facing if way == BACK else Vector2(-facing.y, facing.x)) * LookTables.number("map3d_down_lies_%s_m" % (way if way == SIDE or guard != "brace" else "knee")) * k
	throw.to -= fall.carries
	var home := Map3DBattleGroups.stand_xz(ctx, struck, group)
	var clear := -INF
	for each in rides:
		var horse := each.riders[0].man.build
		var size := horse.bounds_model.size * Map3DBattleGroups.scale_of(ctx, cam, horse.reference_height_m, horse.size)
		for rider in each.riders:
			clear = maxf(clear, Map3DBattleRide.past(rider, lies, home, size.x * 0.5 + LookTables.number("map3d_down_clear_m") * k, size.z * 0.5))
	var turns := __turns(throw, home, Map3DBattleGroups.home_yaw(struck, group), child.build.stand_deg, k)
	fall.air_s = __length(struck, child, fall.falls) * LookTables.number("map3d_down_air_share")
	fall.goes_s = throw.to.distance_to(home) / maxf(Map3DBattleWalk.pace(k, child.build.loop_s(), child.build.loop_m(),
		LookTables.number("map3d_battle_pace_least_mps")), 0.001)
	fall.pace = lerpf(1.0 - uneven, 1.0 + uneven, Map3DMarchLag.unit(key + "|pace"))
	plan(fall, throw.at_s, clear, ride.ends, __length(struck, child, fall.falls), __length(struck, child, fall.rises),
		__length(struck, child, fall.stands), turns.x + fall.goes_s + turns.y, 0.6 * float(odd) + 0.4 * Map3DMarchLag.unit(key + "|late"))
	throw.fall = fall


## The seconds of `fall`: struck at `at_s`, he is up when no horse is near, after `clear_s`, and home by `ends`. The
## clips' own lengths and his walk's are given; `late` 0..1 is how far he lags behind the first to get up. When the day is short he hurries.
static func plan(fall: Map3DPiece.Fall, at_s: float, clear_s: float, ends: float, fall_s: float, rise_s: float, stand_s: float,
		walk_s: float, late: float) -> void:
	fall.down_s = at_s + fall_s / fall.pace
	var ready := maxf(fall.down_s + LookTables.number("map3d_down_lies_s"), clear_s)
	var left := maxf(ends - ready, 0.1)
	var need := (rise_s + stand_s) / fall.pace + walk_s
	fall.up_s = ready + late * minf(LookTables.number("map3d_down_apart_s"), maxf(left - need, left * 0.08))
	fall.hurry = maxf(1.0, need / (ends - fall.up_s))
	fall.risen_s = fall.up_s + rise_s / fall.pace / fall.hurry
	fall.afoot_s = fall.risen_s + stand_s / fall.pace / fall.hurry
	fall.home_s = fall.afoot_s + walk_s / fall.hurry


## Stands `group`'s man where he is at the second `t` of the ride that threw him, on a clock at `speed`.
static func step(ctx: Map3DContext, cam: Map3DCameraView, struck: Map3DPiece, group: Map3DPiece.Group, throw: Map3DPiece.Throw, t: float,
		speed: int) -> void:
	var child := group.figure
	var fig := child.figure
	var fall := throw.fall
	var anim: AnimationPlayer = child.build.anims[0]
	anim.set_meta("duel", true)  # as a duellist is: his piece's action leaves him alone
	fig.walking = true  # and neither a duel nor a volley takes him
	if t < fall.up_s:
		__play(struck, child, fall.falls, t - throw.at_s, fall.pace, speed)
	elif t < fall.risen_s:
		__play(struck, child, fall.rises, t - fall.up_s, fall.pace * fall.hurry, speed)
	elif t < fall.afoot_s:
		__play(struck, child, fall.stands, t - fall.risen_s, fall.pace * fall.hurry, speed)
	if t < fall.afoot_s:
		if not throw.down:
			var share := minf((t - throw.at_s) * fall.pace / fall.air_s, 1.0)
			throw.down = share >= 1.0
			var flown := Map3DBattleThrow.flown(minf((t - throw.at_s) / throw.lasts_s, 1.0))
			# his body flies as any man's who is thrown; what his clip does of it by itself is taken off as the clip does it
			fig.at = Map3DPiece.Stand.new(throw.from.lerp(throw.to + fall.carries, flown) - fall.carries * smoothstep(0.0, 1.0, share),
				lerp_angle(throw.from_yaw, throw.yaw, smoothstep(0.0, 1.0, share)))
			Map3DBattleGroups.seat_thrown(ctx, cam, child, throw.to - throw.from, 4.0 * share * (1.0 - share) * LookTables.number("map3d_down_hop_h"), 0.0)
		return
	var k := Map3DBattleGroups.scale_of(ctx, cam, child.build.reference_height_m, child.build.size)
	fig.at = walk(throw, (t - fall.afoot_s) / (fall.home_s - fall.afoot_s), Map3DBattleGroups.stand_xz(ctx, struck, group),
		Map3DBattleGroups.home_yaw(struck, group), child.build.stand_deg, k)
	var least := LookTables.number("map3d_battle_pace_least_mps")
	var own := Map3DBattleWalk.pace(k, child.build.loop_s(), child.build.loop_m())
	__play(struck, child, Map3DSituations.FIGURE_STEPPING, 0.0, fall.hurry * maxf(1.0, least / maxf(own, 0.001)), speed)
	Map3DBattleGroups.seat_thrown(ctx, cam, child, Vector2.ZERO, 0.0, 0.0)


## Where he is at `share` 0..1 of his way from where he got up to `home`, where he faces `yaw`: he turns into the way,
## walks it and turns to his front; one who has only a step to go takes it as he turns.
static func walk(throw: Map3DPiece.Throw, share: float, home: Vector2, yaw: float, stand_deg: float, k: float) -> Map3DPiece.Stand:
	var turns := __turns(throw, home, yaw, stand_deg, k)
	var goes_s := throw.fall.goes_s
	var at_s := clampf(share, 0.0, 1.0) * (turns.x + goes_s + turns.y)
	if share >= 1.0:
		return Map3DPiece.Stand.new(home, yaw)
	if __steps(throw, home, k):
		return Map3DPiece.Stand.new(throw.to.lerp(home, share), lerp_angle(throw.yaw, yaw, share))
	var way := Map3DUnits.facing_yaw(home - throw.to, stand_deg)
	if at_s < turns.x:
		return Map3DPiece.Stand.new(throw.to, lerp_angle(throw.yaw, way, at_s / turns.x))
	if at_s < turns.x + goes_s:
		return Map3DPiece.Stand.new(throw.to.lerp(home, (at_s - turns.x) / goes_s), way)
	return Map3DPiece.Stand.new(home, lerp_angle(way, yaw, (at_s - turns.x - goes_s) / maxf(turns.y, 0.001)))


## The seconds he turns before he walks home, and there.
static func __turns(throw: Map3DPiece.Throw, home: Vector2, yaw: float, stand_deg: float, k: float) -> Vector2:
	var half_s := LookTables.number("map3d_down_turn_s")
	if __steps(throw, home, k):
		return Vector2(absf(angle_difference(throw.yaw, yaw)) / PI * half_s, 0.0)
	var way := Map3DUnits.facing_yaw(home - throw.to, stand_deg)
	return Vector2(absf(angle_difference(throw.yaw, way)), absf(angle_difference(way, yaw))) / PI * half_s


static func __steps(throw: Map3DPiece.Throw, home: Vector2, k: float) -> bool:
	return throw.to.distance_to(home) < LookTables.number("map3d_down_step_m") * k


## The man is his block's again: he takes up what it does.
static func end(struck: Map3DPiece, group: Map3DPiece.Group) -> void:
	var anim: AnimationPlayer = group.figure.build.anims[0]
	Map3DBattleGroups.halt(group.figure)
	anim.remove_meta("duel")
	anim.speed_scale = 1.0
	Map3DAnimator.act([anim], struck.clip.action, __row(struck, Map3DSituations.FIGURE_RELEASED).blend_s,
		"%s:%d" % [struck.build.node.name, group.slot])


## Has him play the clip of `situation`, `into_s` seconds of the ride into it at `pace` times its own; one that is over holds its last pose.
static func __play(struck: Map3DPiece, child: Map3DPiece, situation: String, into_s: float, pace: float, speed: int) -> void:
	var anim: AnimationPlayer = child.build.anims[0]
	var clip := __clip(struck, child, situation)
	anim.speed_scale = pace * speed
	if clip == "" or anim.assigned_animation == clip:
		return
	Map3DClipChain.stop(anim)
	Map3DAnimator.play_at(anim, clip, __row(struck, situation).blend_s, minf(into_s * pace, anim.get_animation(clip).length))


static func __length(struck: Map3DPiece, child: Map3DPiece, situation: String) -> float:
	var clip := __clip(struck, child, situation)
	return (child.build.anims[0] as AnimationPlayer).get_animation(clip).length if clip != "" else 0.0


static func __row(piece: Map3DPiece, situation: String) -> FigureClip:
	return Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model)


static func __clip(piece: Map3DPiece, child: Map3DPiece, situation: String) -> String:
	var action := __row(piece, situation).action if situation != "" else ""
	return "" if action == "" or child.build.anims.is_empty() else Map3DAnimator.clip_named(child.build.anims[0], action)
