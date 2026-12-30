class_name Map3DBattleClash
extends RefCounted
## Two units of horse at each other on the map: each unit's riders on the roads Map3DBattleBout gives them, over the days
## the clash takes (BattleTacticUse.RideOut.days), the clip each plays by how fast he goes, and the blows where two of them
## pass. Map3DBattleRides lays a clash out and ends it as any other ride; Map3DBattleGroups.ride_on steps it. Everything is
## a function of the ride's second, so it stops with the clock. View-only: nobody falls in it, for the kernel settles the
## losses as a day ends.

const STEP_S := 0.12  ## between two looks for who passes whom


## A blow where a rider passes one of the foe's.
class Touch:
	var at_s := 0.0
	var foe: Map3DPiece  ## the figure he passes
	var first := false  ## the first of its clash, the heavy one


## Whether `a` and `b` can be shown: both have the clips.
static func can(a: Map3DPiece, b: Map3DPiece) -> bool:
	return Map3DBattleCharge.can(a) and Map3DBattleCharge.can(b)


## Lays out `ride` of `piece` at `foe`, each stood in its block; `foe_tactic` is his, `open` whether nobody stands beside
## either, `k` the scale its figures are drawn at, `ends` the ride's second at which all are home. `afresh`: they set out from
## where they stand now, not from their places. False when they stand too near each other for it.
static func lay_out(ctx: Map3DContext, piece: Map3DPiece, foe: Map3DPiece, ride: Map3DPiece.Ride, out: BattleTacticUse.RideOut,
		foe_out: BattleTacticUse.RideOut, foe_tactic: String, open: bool, k: float, ends: float, afresh: bool) -> bool:
	var figure := piece.battle.groups[0].figure.build
	var length := figure.bounds_model.size.z * k
	var here := __front(ctx, piece)
	var ahead := __front(ctx, foe) - here
	var field := Map3DBattleBout.Field.new()
	field.gap = ahead.length()
	if field.gap < length * LookTables.number("map3d_clash_least_gap"):
		return false
	ahead /= field.gap
	var across := Vector2(-ahead.y, ahead.x)
	field.tactic = ride.tactic
	field.foe = foe_tactic
	field.wide = out.wide
	field.foe_wide = foe_out.wide
	field.open = open
	field.lane = figure.bounds_model.size.x * k * LookTables.number("map3d_clash_lane")
	field.rank = length * LookTables.number("map3d_clash_rank")
	field.ends = ends
	for group in piece.battle.groups:
		var home := Map3DBattleGroups.stand_xz(ctx, piece, group) - here
		var at := group.figure.figure.at
		var now := at.xz - here if afresh and at != null else home
		field.home[group.slot] = Vector2(home.dot(across), home.dot(ahead))
		field.from[group.slot] = Vector2(now.dot(across), now.dot(ahead))
	var ways := Map3DBattleBout.ways(field)
	var lay := func(at: Vector2) -> Vector2: return here + across * at.x + ahead * at.y
	var yaw := Map3DUnits.facing_yaw(ahead)
	ride.clash = true
	ride.horn_s = Map3DBattleBout.HORN
	ride.first_blow = Map3DBattleBout.MEETS
	ride.inside = Vector2(Map3DBattleBout.MEETS, Map3DBattleBout.MEETS)
	ride.ends = ends
	for group in piece.battle.groups:
		var rider := Map3DPiece.Rider.new()
		rider.man = group.figure
		rider.track = Map3DBattleBout.track_of(ways[group.slot], lay, yaw, length * LookTables.number("map3d_clash_corner"))
		rider.out = rider.track.roads[0].way
		rider.sets_off = Map3DBattleBout.GOES
		rider.home = rider.track.roads[-1].times[-1]
		rider.from_yaw = yaw
		rider.to_yaw = yaw
		ride.inside.y = maxf(ride.inside.y, rider.track.last_blow())
		ride.ends = maxf(ride.ends, rider.home)
		ride.riders.append(rider)
	ride.ends = minf(ride.ends, out.days * LookTables.number("time_day_seconds") - 0.05)
	return true


## The middle of the front of `piece`'s block, world XZ.
static func __front(ctx: Map3DContext, piece: Map3DPiece) -> Vector2:
	var face := MapCoords.facing_vector(piece.battle.lay_deg)
	var most := -INF
	for group in piece.battle.groups:
		most = maxf(most, (Map3DBattleGroups.stand_xz(ctx, piece, group) - piece.battle.centre).dot(face))
	return piece.battle.centre + face * most


## The blows of `ride` with `foe`'s, both laid out: of each clash the first, the heavy one, and up to
## `map3d_clash_blows` in all, where two ride by each other within `reach`.
static func touches(ride: Map3DPiece.Ride, foe: Map3DPiece.Ride, reach: float) -> Array[Touch]:
	var found: Array[Touch] = []
	for pair: Array in [[ride, foe], [foe, ride]]:
		var by: Map3DPiece.Ride = pair[0]
		var to: Map3DPiece.Ride = pair[1]
		for rider in by.riders:
			for lance in rider.track.lances:
				var touch := __pass(rider, to, lance.y, reach)
				if touch != null:
					found.append(touch)
	found.sort_custom(func(a: Touch, b: Touch) -> bool: return a.at_s < b.at_s)
	var out: Array[Touch] = []
	var began := -INF
	var most := int(LookTables.number("map3d_clash_blows"))
	var told := 0
	for touch in found:
		if touch.at_s > began + LookTables.number("map3d_clash_lasts_s"):
			began = touch.at_s
			told = 0
			touch.first = true
		if told >= most or (told > 0 and touch.at_s < out[-1].at_s + LookTables.number("map3d_clash_blow_apart_s")):
			continue
		told += 1
		out.append(touch)
	return out


## Where `rider` passes the nearest of `to`'s men while his lance is down, until the second `until`; null when none is
## within `reach`.
static func __pass(rider: Map3DPiece.Rider, to: Map3DPiece.Ride, until: float, reach: float) -> Touch:
	var at := Map3DPiece.Stand.new()
	var was := PackedVector2Array()
	var best: Touch = null
	var least := reach
	var t := until - 7.0 * STEP_S
	while t <= until:
		rider.track.stand(t, 1.0, at)
		var here := at.xz
		var now := PackedVector2Array()
		for foe in to.riders:
			foe.track.stand(t, 1.0, at)
			now.append(at.xz - here)
		for i in was.size():
			var on := now[i] - was[i]
			var share := clampf(-was[i].dot(on) / maxf(on.length_squared(), 0.001), 0.0, 1.0)
			var apart := (was[i] + on * share).length()
			if apart < least:
				least = apart
				best = Touch.new()
				best.at_s = t - STEP_S * (1.0 - share)
				best.foe = to.riders[i].man
		was = now
		t += STEP_S
	return best


## Riders whose men are no longer in the block, lost as a day ended, are out of the ride.
static func drop_lost(piece: Map3DPiece) -> void:
	var men := piece.battle.groups.map(func(group: Map3DPiece.Group) -> Map3DPiece: return group.figure)
	var ride := piece.battle.ride
	if ride.riders.size() == men.size() and ride.riders.all(func(rider: Map3DPiece.Rider) -> bool: return rider.man in men):
		return
	for rider in ride.riders:
		if not rider.man in men:
			rider.man.figure.rider = null
	ride.riders.assign(ride.riders.filter(func(rider: Map3DPiece.Rider) -> bool: return rider.man in men))


## Tells the blows of `ride` that have landed by its second, each once, by the slot the man has now in `foe`'s block.
static func strike(ride: Map3DPiece.Ride, foe: Map3DPiece) -> void:
	while not ride.touches.is_empty() and ride.t >= ride.touches[0].at_s:
		var touch: Touch = ride.touches.pop_front()
		if ride.t > touch.at_s + 1.0:
			continue  # the day was joined after it
		if touch.first:
			ride.struck_first = false
		for group in foe.battle.groups:
			if group.figure == touch.foe:
				ride.met.append(group.slot)


## One frame of `rider`, a figure of `piece`, on a clock at `speed`: stands him at the ride's second and has him play what he
## does there. `k` is the scale he is drawn at. Whether he moves.
static func step(piece: Map3DPiece, rider: Map3DPiece.Rider, k: float, slot: int, speed: int) -> bool:
	var ride := piece.battle.ride
	var anim: AnimationPlayer = rider.man.build.anims[0]
	var goes := rider.track.stand(ride.t, LookTables.number("map3d_ride_turn_s"), rider.man.figure.at)
	if anim.has_meta("duel"):
		return goes > 0.5
	var rear := Map3DAnimator.clip_named(anim, __action(piece, Map3DSituations.CHARGE_REAR))
	var into := rider.track.rearing(ride.t, anim.get_animation(rear).length if rear != "" else 0.0)
	if not is_nan(into):
		__play(piece, anim, rear, Map3DSituations.CHARGE_REAR, into, speed)
		return goes > 0.5
	if goes < 0.5:
		if anim.current_animation == "" or __moves(piece, anim):
			anim.speed_scale = speed
			Map3DAnimator.act([anim], piece.clip.action, Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.FIGURE_HALTED,
				piece.build.model).blend_s, "%s:%d" % [piece.build.node.name, slot])
		elif speed > 0:
			anim.speed_scale = speed
		return false
	var couched := rider.track.couched(ride.t)
	if not is_nan(couched):
		var charge := ride.charge
		var lowers := couched < charge.lower_s
		__play(piece, anim, Map3DAnimator.clip_named(anim, __action(piece, Map3DSituations.CHARGE_LOWER if lowers else Map3DSituations.CHARGE_RUN)),
			Map3DSituations.CHARGE_LOWER if lowers else Map3DSituations.CHARGE_RUN,
			couched if lowers else fposmod(couched - charge.lower_s, charge.stride_s), __rate(goes, ride.gallop) * speed)
		return true
	var walk := Map3DAnimator.clip_named(anim, "MARCH_WALK")
	var walks := LookTables.number("map3d_duel_walk_stride_m") * k / maxf(anim.get_animation(walk).length if walk != "" else 0.0, 0.001)
	if walk != "" and goes < sqrt(walks * ride.gallop):
		__play(piece, anim, walk, Map3DSituations.COMMANDER_WALK, Map3DMarchLag.unit("%d|walk" % slot), __rate(goes, walks) * speed)
	else:
		__play(piece, anim, Map3DAnimator.clip_named(anim, "MARCH"), Map3DSituations.FIGURE_STEPPING, Map3DMarchLag.unit("%d|gallop" % slot) * 0.5,
			__rate(goes, ride.gallop) * speed)
	return true


## How many times a clip's own pace it plays for one who goes at `goes`: his legs neither fly nor stand still.
static func __rate(goes: float, own: float) -> float:
	return clampf(goes / maxf(own, 0.001), LookTables.number("map3d_clash_least_rate"), LookTables.number("map3d_clash_most_rate"))


static func __play(piece: Map3DPiece, anim: AnimationPlayer, clip: String, situation: String, into: float, rate: float) -> void:
	if clip != "" and anim.current_animation != clip:
		Map3DClipChain.stop(anim)
		Map3DAnimator.play_at(anim, clip, Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model).blend_s, into)
	anim.speed_scale = rate


static func __moves(piece: Map3DPiece, anim: AnimationPlayer) -> bool:
	return anim.current_animation in ["MARCH_WALK", "MARCH", __action(piece, Map3DSituations.CHARGE_LOWER), __action(piece, Map3DSituations.CHARGE_RUN)].map(
		func(action: String) -> String: return Map3DAnimator.clip_named(anim, action))


static func __action(piece: Map3DPiece, situation: String) -> String:
	return Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model).action
