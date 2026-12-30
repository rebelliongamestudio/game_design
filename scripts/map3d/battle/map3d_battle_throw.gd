class_name Map3DBattleThrow
extends RefCounted
## The men of a block whom horse run into. Where horse charge through it, each man keeps his place with his guard up
## until a horse is on him, and is then thrown clear of its way, rank by rank as they come through. Where they ride down its flank
## or its rear, the men there are knocked in on the block and those beside them over. A man thrown is
## hurled off his feet and falls, lies until they are by, gets up and walks back (Map3DBattleFall); one of an arm without
## those clips plays its own HIT, comes down on his feet with his face to the horse, and walks back when they are all by. When and where is a function of the ride's second, so it stops with the clock and a day joined part-way finds
## him right. Map3DBattleRides lays it out with the ride and says when. View-only: nobody is hurt by it, for the
## round's losses fall as the day ends.


## Lays out `ride`'s throws of the men of `struck`: `places` where each stands in the riders' `field`, `across` that
## frame's own right, world XZ, and `ahead` the way it faces.
static func lay_out(ride: Map3DPiece.Ride, struck: Map3DPiece, places: Dictionary[int, Vector2],
		field: Map3DBattleRide.Field, across: Vector2, ahead: Vector2) -> void:
	for group in struck.battle.groups:
		var here := places[group.slot]
		var off := Map3DBattleRide.thrown(ride.tactic, field, here) - here
		if off.is_zero_approx():
			continue
		var throw := Map3DPiece.Throw.new()
		throw.from = Map3DBattleGroups.spot_xz(struck.battle, struck.battle.shape, group.place)
		throw.to = throw.from + across * off.x + ahead * off.y
		throw.yaw = Map3DUnits.facing_yaw(throw.from - throw.to)
		throw.lasts_s = LookTables.number("map3d_throw_s") / (maxf(ride.charge.rate, 1.0) if ride.charge != null else 1.0)  # faster horse, a faster fall
		throw.at_s = INF
		for rider in ride.riders:
			var meets := Map3DBattleRide.meets(rider, throw.from, field.length * 0.75, Map3DBattleRide.lane_of(field) * 0.55)
			if meets < throw.at_s:
				throw.at_s = meets
				throw.by = Map3DBattleRide.heading(rider, meets)
		ride.throws[group.slot] = throw
	var met: Array[Map3DPiece.Throw] = []
	met.assign(ride.throws.values().filter(func(throw: Map3DPiece.Throw) -> bool: return throw.at_s < INF))
	for slot: int in ride.throws.keys():
		var throw := ride.throws[slot]
		if throw.at_s < INF:
			continue
		for beside in met:  # no horse comes at him: the man beside him knocks him over
			var then := beside.at_s + LookTables.number("map3d_throw_next_file_s")
			if beside.from.distance_to(throw.from) < field.room.length() and then < throw.at_s:
				throw.at_s = then
				throw.by = beside.by
		if throw.at_s == INF:
			ride.throws.erase(slot)


## The second of `ride` at which the first of its men has his guard up.
static func begins(ride: Map3DPiece.Ride) -> float:
	var first := INF
	for throw: Map3DPiece.Throw in ride.throws.values():
		first = minf(first, throw.at_s)
	return first - LookTables.number("map3d_throw_guard_s")


## The second of `ride` at which the last of its men is back in his place, as far as it is known yet: who is not struck yet has none.
static func ends(ride: Map3DPiece.Ride) -> float:
	var last := ride.inside.y
	for throw: Map3DPiece.Throw in ride.throws.values():
		if throw.fall != null and not throw.over:
			last = ride.ends
	return last


## One frame of the men of `struck` before `ride`, one of the `rides` at them today, on a clock at `speed`.
static func step(ctx: Map3DContext, cam: Map3DCameraView, struck: Map3DPiece, ride: Map3DPiece.Ride, rides: Array[Map3DPiece.Ride],
		speed: int) -> void:
	for group in struck.battle.groups:
		var throw: Map3DPiece.Throw = ride.throws.get(group.slot)
		var child := group.figure
		var fig := child.figure
		if throw == null or throw.over or fig.at == null or child.build.anims.is_empty() or (fig.thrown != null and fig.thrown != throw):
			continue
		if ride.t < throw.at_s:
			if Map3DBattleFall.can(struck, child) and Map3DBattleFall.guard_of(struck, child) != "standby":
				continue  # his guard is up: he is struck in it
			__clip(struck, child, "BLOCK", group.slot, ride.t - throw.at_s + LookTables.number("map3d_throw_guard_s"), speed)
			continue
		var into := ride.t - throw.at_s
		if fig.thrown == null:
			ride.met.append(group.slot)
			Map3DBattleGroups.take_out(fig)
			fig.thrown = throw
			throw.down = false
			throw.from = fig.at.xz
			throw.from_yaw = fig.at.yaw
			if Map3DBattleFall.can(struck, child):
				Map3DBattleFall.begin(ctx, cam, struck, group, throw, ride, rides)
				Map3DBattleBrace.break_off(child)
				for other in rides:  # while he is down no other horse strikes him
					var again: Map3DPiece.Throw = other.throws.get(group.slot)
					if again != null and again != throw and again.at_s < throw.fall.home_s:
						again.over = true
		if throw.fall != null:
			Map3DBattleFall.step(ctx, cam, struck, group, throw, ride.t, speed)
			if ride.t >= throw.fall.home_s:
				__let_go(struck, group)
			continue
		if throw.down:
			continue
		var share := minf(into / throw.lasts_s, 1.0)
		throw.down = share >= 1.0
		fig.walking = not throw.down
		__clip(struck, child, "HIT", group.slot, into, speed)
		__stand(ctx, cam, child, throw, share)


## `struck`'s men who landed on their feet are free to walk back to their places; with `all` those who fell too, wherever they are.
static func release(struck: Map3DPiece, all := false) -> void:
	for group in struck.battle.groups:
		var thrown := group.figure.figure.thrown
		if thrown != null and (all or thrown.fall == null):
			__let_go(struck, group)


static func __let_go(struck: Map3DPiece, group: Map3DPiece.Group) -> void:
	var fig := group.figure.figure
	var throw := fig.thrown
	throw.over = throw.fall != null
	fig.thrown = null
	Map3DBattleGroups.take_out(fig)
	if throw.fall != null:
		Map3DBattleFall.end(struck, group)
	Map3DBattleGroups.rouse(struck)


## How much of his way a man thrown has behind him, at `share` of his time in the air: out fast, and slow at the end.
static func flown(share: float) -> float:
	return 1.0 - pow(1.0 - share, 4.0)


## He flies out fast and lands slow, off the ground between, leaning the way he is thrown.
static func __stand(ctx: Map3DContext, cam: Map3DCameraView, child: Map3DPiece, throw: Map3DPiece.Throw, share: float) -> void:
	var fig := child.figure
	var out := flown(share)
	fig.at = Map3DPiece.Stand.new(throw.from.lerp(throw.to, out), lerp_angle(throw.from_yaw, throw.yaw, out))
	Map3DBattleGroups.seat_thrown(ctx, cam, child, throw.to - throw.from,
		sin(PI * share) * LookTables.number("map3d_throw_hop_h"), sin(PI * sqrt(share)) * deg_to_rad(LookTables.number("map3d_throw_lean_deg")))


## Has the man play one of his arm's clips of `kind`, `into_s` seconds into it; past its end he stands ready.
static func __clip(piece: Map3DPiece, child: Map3DPiece, kind: String, slot: int, into_s: float, speed: int) -> void:
	var clips: Array = LookTables.all().figure_art(piece.build.model).duel.get(kind, [])
	var anim: AnimationPlayer = child.build.anims[0]
	if clips.is_empty() or into_s < 0.0:
		return
	var clip := String(clips[int(Map3DMarchLag.unit("throw|%d" % slot) * clips.size()) % clips.size()])
	anim.speed_scale = speed
	if anim.current_animation == clip or into_s >= anim.get_animation(clip).length:
		return
	var rows := Map3DTables.all().animation
	Map3DClipChain.stop(anim)
	Map3DAnimator.play_at(anim, clip, minf(Map3DAnimator.row_of(rows, Map3DSituations.TURN_SETTLED, piece.build.model).blend_s, 0.08), into_s)
	Map3DAnimator.queue(anim, Map3DAnimator.clip_named(anim, Map3DAnimator.row_of(rows, Map3DSituations.TURN_SETTLED, piece.build.model).action))
