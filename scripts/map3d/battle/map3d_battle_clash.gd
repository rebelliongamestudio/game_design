class_name Map3DBattleClash
extends RefCounted
## Two units of horse at each other on the map: each unit's riders on the roads Map3DBattleBout gives them, over the days
## the clash takes (BattleTacticUse.RideOut.days), the clip each plays by how fast he goes, and the shock wherever two of
## them run into each other: every rank is struck as it comes to the foe's, not the first alone, and both feel it
## (Map3DClashJolts). Map3DBattleRides lays a clash out and ends it as any other ride; Map3DBattleGroups.ride_on steps it.
## Where a rider goes is a function of the ride's second, so it stops with the clock. The shocks are looked for a little
## ahead of it, at the steps of a fixed grid, for each one checks two riders and so moves the next. View-only: nobody
## falls in it, for the kernel settles the losses as a day ends.

const STEP_S := 0.05  ## between two looks for who runs into whom
const AHEAD_S := 0.8  ## how far ahead of the ride's second they are looked for


## A shock between a rider and one of the foe's.
class Touch:
	var at_s := 0.0
	var foe: Map3DPiece  ## the figure of the foe's he runs into
	var first := false  ## the first of its meeting, the heavy one


## The shocks between two rides at each other, kept by both.
class Meeting:
	var a: Map3DPiece.Ride
	var b: Map3DPiece.Ride
	var reach := 0.0  ## how near two must pass, world metres
	var step := -1  ## the last step of the grid that was looked at
	var was := PackedVector2Array()  ## where everybody was then, `a`'s riders first
	var met: Dictionary[int, float] = {}  ## a pair -> when it last met
	var began_s := -INF  ## when they last came together
	var shocks := 0  ## how many there have been since
	var told := 0  ## and how many of them are shown and heard


## Whether `a` and `b` can be shown: both have the clips.
static func can(a: Map3DPiece, b: Map3DPiece) -> bool:
	return Map3DBattleCharge.can(a) and Map3DBattleCharge.can(b)


## Lays out `ride` of `piece` at `foe`, each stood in its block; `foe_tactic` is his, `open` whether nobody stands beside
## either, `backed` whether a second line stands behind the foe, `k` the scale its figures are drawn at, `ends` the ride's second at which all are home. `afresh`: they set out from
## where they stand now, not from their places. False when they stand too near each other for it.
static func lay_out(ctx: Map3DContext, piece: Map3DPiece, foe: Map3DPiece, ride: Map3DPiece.Ride, out: BattleTacticUse.RideOut,
		foe_out: BattleTacticUse.RideOut, foe_tactic: String, open: bool, backed: bool, k: float, ends: float, afresh: bool) -> bool:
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
	field.lane = piece.battle.shape.pitch.x
	field.rank = piece.battle.shape.pitch.y
	field.corner = length * LookTables.number("map3d_clash_corner")
	field.backed = backed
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
		rider.track = Map3DBattleBout.track_of(ways[group.slot], lay, yaw)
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


## `rider` is out of the clash: nothing bends him any more.
static func let_go(rider: Map3DPiece.Rider) -> void:
	if not rider.man.build.anims.is_empty() and is_instance_valid(rider.man.build.anims[0]):
		Map3DFlungRider.bend(rider.man.build.anims[0], Vector2.ZERO)


## The middle of the front of `piece`'s block, world XZ.
static func __front(ctx: Map3DContext, piece: Map3DPiece) -> Vector2:
	var face := MapCoords.facing_vector(piece.battle.lay_deg)
	var most := -INF
	for group in piece.battle.groups:
		most = maxf(most, (Map3DBattleGroups.stand_xz(ctx, piece, group) - piece.battle.centre).dot(face))
	return piece.battle.centre + face * most


## Lets `a` and `b`, both laid out, run into each other where two of them pass within `reach`.
static func meet(a: Map3DPiece.Ride, b: Map3DPiece.Ride, reach: float) -> void:
	var meeting := Meeting.new()
	meeting.a = a
	meeting.b = b
	meeting.reach = reach
	a.meeting = meeting
	b.meeting = meeting


## Looks for the shocks of `meeting` up to the second `until`: each jolts both riders and is told by both rides.
static func look(meeting: Meeting, until: float) -> void:
	var last := floori(until / STEP_S)
	if meeting.step < last - 60:  # a day joined part-way: what is long past has died away
		meeting.step = maxi(last - 40, 0)
		meeting.was = PackedVector2Array()
	var most := maxf(meeting.a.gallop, 1.0)
	while meeting.step < last:
		meeting.step += 1
		var t := meeting.step * STEP_S
		var own := __stands(meeting.a, t)
		var now := own + __stands(meeting.b, t)
		if meeting.was.size() == now.size():
			for i in own.size():
				for j in range(own.size(), now.size()):
					var before := meeting.was[j] - meeting.was[i]
					if maxf(absf(before.x), absf(before.y)) > meeting.reach + 40.0:
						continue
					var on := now[j] - now[i] - before
					var closing := on.length() / STEP_S
					if closing < 0.35 * most:
						continue  # they ride side by side, or stand
					var share := -before.dot(on) / on.length_squared()
					var apart := (before + on * share).length()
					if share < 0.0 or share >= 1.0 or apart > meeting.reach or t < meeting.met.get(i * 64 + j, -INF) + LookTables.number("map3d_clash_pair_s"):
						continue
					meeting.met[i * 64 + j] = t
					__strike_both(meeting, i, j - own.size(), t - STEP_S * (1.0 - share), clampf(closing / (2.0 * most), 0.35, 1.0), meeting.reach - apart, on)
		meeting.was = now


static func __stands(ride: Map3DPiece.Ride, t: float) -> PackedVector2Array:
	var at := Map3DPiece.Stand.new()
	var out := PackedVector2Array()
	for rider in ride.riders:
		rider.track.stand(t - Map3DClashJolts.checked(rider.jolts, t), 1.0, at)
		out.append(at.xz)
	return out


## The rider `i` of the one and `j` of the other run into each other at `at_s`; `on` is the way the second goes past the first.
static func __strike_both(meeting: Meeting, i: int, j: int, at_s: float, weight: float, close: float, on: Vector2) -> void:
	var one := meeting.a.riders[i]
	var other := meeting.b.riders[j]
	for pair: Array in [[one, other], [other, one]]:
		var rider: Map3DPiece.Rider = pair[0]
		var side := __hand(rider, pair[1], at_s)
		var fresh: bool = rider.jolts.is_empty() or at_s > rider.jolts[-1].at_s + LookTables.number("map3d_clash_apart_s")
		# two of a rank strike him at one time: he is checked once
		rider.jolts.append(Map3DClashJolts.Jolt.new(at_s, side, weight if fresh else 0.25 * weight, close / 2.0 + LookTables.number("map3d_clash_shove_m")))
		rider.jolts[-1].hard = fresh and Map3DMarchLag.unit("%d|%d" % [i * 64 + j + (0 if rider == one else 4096), roundi(at_s * 20.0)]) < LookTables.number("map3d_clash_hard_share")
	if at_s > meeting.began_s + LookTables.number("map3d_clash_lasts_s"):
		meeting.began_s = at_s
		meeting.shocks = 0
		meeting.told = 0
	meeting.shocks += 1
	if (meeting.shocks - 1) % int(LookTables.number("map3d_clash_blow_of")) > 0 or meeting.told >= int(LookTables.number("map3d_clash_blows")):
		return
	meeting.told += 1
	var to_b := meeting.told % 2 == 1
	var touch := Touch.new()
	touch.at_s = at_s
	touch.first = meeting.told == 1
	touch.foe = other.man if to_b else one.man
	(meeting.a if to_b else meeting.b).touches.append(touch)


## The hand of `rider` that `foe` is on at the second `t`.
static func __hand(rider: Map3DPiece.Rider, foe: Map3DPiece.Rider, t: float) -> float:
	var here := Map3DPiece.Stand.new()
	var there := Map3DPiece.Stand.new()
	rider.track.stand(t, 1.0, here)
	foe.track.stand(t, 1.0, there)
	return 1.0 if (there.xz - here.xz).dot(__right(here.yaw)) >= 0.0 else -1.0


## The right hand of one who looks along `yaw`, world XZ.
static func __right(yaw: float) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


## Tells the shocks of `ride` that have come by its second, each once, by the slot the man has now in `foe`'s block.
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
	var goes := __stand(piece, rider, anim)
	if anim.has_meta("duel"):
		return goes > 0.5
	var rear := Map3DAnimator.clip_named(anim, __action(piece, Map3DSituations.CHARGE_REAR))
	var into := rider.track.rearing(ride.t, anim.get_animation(rear).length if rear != "" else 0.0)
	if not is_nan(into) and goes < 0.5:
		__play(piece, anim, rear, Map3DSituations.CHARGE_REAR, into, speed)
		return goes > 0.5
	if goes < 0.5:
		if __fights(rider, anim, ride.t, speed):
			return true
		if anim.current_animation == "" or __moves(piece, anim):
			anim.speed_scale = speed
			Map3DAnimator.act([anim], piece.clip.action, Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.FIGURE_HALTED,
				piece.build.model).blend_s, "%s:%d" % [piece.build.node.name, slot])
		elif speed > 0:
			anim.speed_scale = speed
		return not rider.jolts.is_empty()
	var couched := rider.track.couched(ride.t)
	if not is_nan(couched):
		var charge := ride.charge
		var brings := charge.lower_s / Map3DBattleBout.LOWERED  # the lance comes down in one breath, whatever his pace
		var lowers := couched < Map3DBattleBout.LOWERED
		__play(piece, anim, Map3DAnimator.clip_named(anim, __action(piece, Map3DSituations.CHARGE_LOWER if lowers else Map3DSituations.CHARGE_RUN)),
			Map3DSituations.CHARGE_LOWER if lowers else Map3DSituations.CHARGE_RUN,
			couched * brings if lowers else fposmod(couched, charge.stride_s), (brings if lowers else __rate(goes, ride.gallop)) * speed)
		return true
	var walk := Map3DAnimator.clip_named(anim, "MARCH_WALK")
	var walks := LookTables.number("map3d_duel_walk_stride_m") * k / maxf(anim.get_animation(walk).length if walk != "" else 0.0, 0.001)
	if walk != "" and goes < sqrt(walks * ride.gallop):
		__play(piece, anim, walk, Map3DSituations.COMMANDER_WALK, Map3DMarchLag.unit("%d|walk" % slot), __rate(goes, walks) * speed)
	else:
		__play(piece, anim, Map3DAnimator.clip_named(anim, "MARCH"), Map3DSituations.FIGURE_STEPPING, Map3DMarchLag.unit("%d|gallop" % slot) * 0.5,
			__rate(goes, ride.gallop) * speed)
	return true


## Stands `rider` where he is at the ride's second, with what the shocks do to him; his speed.
static func __stand(piece: Map3DPiece, rider: Map3DPiece.Rider, anim: AnimationPlayer) -> float:
	var ride := piece.battle.ride
	var fig := rider.man.figure
	var turn_s := LookTables.number("map3d_ride_turn_s")
	Map3DClashJolts.forget(rider.jolts, ride.t)
	var t := ride.t - Map3DClashJolts.checked(rider.jolts, ride.t)
	rider.track.stand(t - 0.04, turn_s, fig.at)
	var before := fig.at.yaw
	var goes := rider.track.stand(t, turn_s, fig.at)
	# a horse leans into its turn, as far as its pace asks
	var into := clampf(angle_difference(fig.at.yaw, before) / 0.04 * goes / maxf(ride.gallop, 1.0) * LookTables.number("map3d_clash_lean_s"), -1.0, 1.0)
	var heel := Map3DClashJolts.tilt(rider.jolts, ride.t) + Vector2(into * deg_to_rad(LookTables.number("map3d_clash_lean_deg")), 0.0)
	var right := __right(fig.at.yaw)
	var back := Vector2(sin(fig.at.yaw), cos(fig.at.yaw))
	var over := right * tan(heel.x) + back * tan(heel.y)
	rider.heel = Vector3(over.x, 0.0, over.y)
	fig.at.xz += right * Map3DClashJolts.shoved(rider.jolts, ride.t)
	Map3DFlungRider.bend(anim, Map3DClashJolts.flung(rider.jolts, ride.t))
	return goes


## Has `rider`, who stands as one of the foe's runs into him, answer it: he takes the blow or strikes, by turns. Whether he does.
static func __fights(rider: Map3DPiece.Rider, anim: AnimationPlayer, t: float, speed: int) -> bool:
	if speed > 0 and not rider.jolts.is_empty() and rider.jolts[-1].weight > 0.3 and rider.jolts[-1].at_s > rider.answered + 1.2:
		var jolt := rider.jolts[-1]
		var art := LookTables.all().figure_art(rider.man.build.model)
		var struck := Map3DMarchLag.unit("%d|%.2f" % [rider.man.get_instance_id() % 97, jolt.at_s]) < 0.5
		var clips: Array = art.duel.get("HIT" if struck else "STRIKE", [])
		if not clips.is_empty():
			var action: String = clips[int(jolt.at_s * 20.0) % clips.size()]
			var clip := Map3DAnimator.clip_named(anim, action)
			# his own blow meets as the foe is on him
			var lead := 0.0 if struck else float(art.contact.get(action, 0.0)) * anim.get_animation(clip).length
			if t >= jolt.at_s - lead:
				rider.answered = jolt.at_s
				Map3DClipChain.stop(anim)
				Map3DAnimator.play(anim, clip, 0.12)
	var plays := rider.answered > -INF and anim.current_animation != "" and t < rider.answered + anim.current_animation_length
	if plays:
		anim.speed_scale = speed
	return plays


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
