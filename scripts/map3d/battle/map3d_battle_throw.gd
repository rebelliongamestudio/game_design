class_name Map3DBattleThrow
extends RefCounted
## The men of a block whom horse run into. Where horse charge through it, each man keeps his place with his guard up
## until a horse is on him, and is then thrown clear of its way, the front rank first and the outer files after the
## inner. Where they strike its flank or its rear, the men they strike are knocked in on the block. A man thrown is
## hurled off his feet, plays his arm's own HIT, comes down with his face to the horse, and walks back when they are
## by. When and where is a function of the ride's second, so it stops with the clock and a day joined part-way finds
## him right. Map3DBattleRides lays it out with the ride and says when. View-only: nobody is hurt by it, for the
## round's losses fall as the day ends.


## Lays out `ride`'s throws of the men of `struck`: `places` where each stands in the riders' frame, `across` that
## frame's own right, world XZ, and `ahead` the way they ride.
static func lay_out(repo: DataRepository, ride: Map3DPiece.Ride, struck: Map3DPiece, places: Dictionary[int, Vector2],
		field: Map3DBattleRide.Field, across: Vector2, ahead: Vector2) -> void:
	var through := ride.riders.filter(func(rider: Map3DPiece.Rider) -> bool: return rider.through)
	if through.is_empty():
		__knocked(repo, ride, struck, field)
		return
	for group in struck.battle.groups:
		var here: Vector2 = places[group.slot]
		var hand := 1 if here.x > field.parts else -1
		var row := (here - Vector2(field.parts, 0.0)).abs().x / maxf(field.room.x, 0.001)
		var throw := Map3DPiece.Throw.new()
		throw.at_s = INF
		var xz := Map3DBattleGroups.spot_xz(struck.battle, struck.battle.shape, group.place)
		for rider: Map3DPiece.Rider in through:
			var along := (xz - rider.out.get_point_position(0)).dot(ahead) - field.length * 0.62  # his nose, and the lance before it
			throw.at_s = minf(throw.at_s, Map3DBattleRide.passes(rider, ahead, along))
		throw.at_s += floorf(row) * repo.bal("map3d_throw_next_file_s")
		throw.lasts_s = repo.bal("map3d_throw_s")
		throw.from = xz
		throw.to = xz + across * hand * Map3DBattleRide.corridor(field.width)
		if row < 1.0:  # the horse carries him on
			throw.to += ahead * field.length * repo.bal("map3d_throw_carry")
		throw.yaw = Map3DUnits.facing_yaw(across * -hand if row < 1.0 else -ahead)
		throw.inner = row < 1.0
		ride.throws[group.slot] = throw


## The throws of the men the riders of `ride` strike in the flank or the rear: each his own man, a step in on his block.
static func __knocked(repo: DataRepository, ride: Map3DPiece.Ride, struck: Map3DPiece, field: Map3DBattleRide.Field) -> void:
	for rider in ride.riders:
		if not rider.strikes:
			continue
		var stand := rider.out.get_point_position(rider.out.point_count - 1)
		var best: Map3DPiece.Group = null
		var least := field.length * 1.5
		for group in struck.battle.groups:
			var apart := Map3DBattleGroups.spot_xz(struck.battle, struck.battle.shape, group.place).distance_to(stand)
			if apart < least and not ride.throws.has(group.slot):
				least = apart
				best = group
		if best == null:
			continue
		var throw := Map3DPiece.Throw.new()
		var xz := Map3DBattleGroups.spot_xz(struck.battle, struck.battle.shape, best.place)
		var way := Vector2.from_angle(PI / 2.0 - rider.strike_yaw)
		throw.at_s = rider.arrives - rider.slows * 0.5
		throw.lasts_s = repo.bal("map3d_throw_s")
		throw.from = xz
		throw.to = xz + way * field.length * repo.bal("map3d_throw_carry")
		throw.yaw = Map3DUnits.facing_yaw(-way)
		throw.inner = true
		ride.throws[best.slot] = throw


## The second of `ride` at which the first of its men has his guard up.
static func begins(repo: DataRepository, ride: Map3DPiece.Ride) -> float:
	var first := INF
	for throw: Map3DPiece.Throw in ride.throws.values():
		first = minf(first, throw.at_s)
	return first - repo.bal("map3d_throw_guard_s")


## One frame of the men of `struck` before `ride`, on a clock at `speed`.
static func step(ctx: Map3DContext, cam: Map3DCameraView, struck: Map3DPiece, ride: Map3DPiece.Ride, speed: int) -> void:
	for group in struck.battle.groups:
		var throw: Map3DPiece.Throw = ride.throws.get(group.slot)
		var child := group.figure
		var fig := child.figure
		if throw == null or fig.at == null or child.build.anims.is_empty():
			continue
		if ride.t < throw.at_s:
			__clip(struck, child, "BLOCK", group.slot, ride.t - throw.at_s + ctx.repo.bal("map3d_throw_guard_s"), speed)
			continue
		var into := ride.t - throw.at_s
		if fig.thrown == null:
			ride.met.append(group.slot)
			Map3DBattleGroups.take_out(fig)
			fig.thrown = throw
			throw.down = false
			throw.from = fig.at.xz
			throw.from_yaw = fig.at.yaw
		if throw.down:
			continue
		var share := minf(into / throw.lasts_s, 1.0)
		throw.down = share >= 1.0
		fig.walking = not throw.down
		__clip(struck, child, "HIT", group.slot, into, speed)
		__stand(ctx, cam, child, throw, share)


## `struck`'s men are up and free to walk back to their places.
static func release(struck: Map3DPiece) -> void:
	for group in struck.battle.groups:
		var fig := group.figure.figure
		if fig.thrown != null:
			fig.thrown = null
			Map3DBattleGroups.take_out(fig)


## He flies out fast and lands slow, off the ground between, leaning the way he is thrown.
static func __stand(ctx: Map3DContext, cam: Map3DCameraView, child: Map3DPiece, throw: Map3DPiece.Throw, share: float) -> void:
	var fig := child.figure
	var out := 1.0 - pow(1.0 - share, 4.0)
	fig.at = Map3DPiece.Stand.new(throw.from.lerp(throw.to, out), lerp_angle(throw.from_yaw, throw.yaw, out))
	Map3DBattleGroups.seat_thrown(ctx, cam, child, throw.to - throw.from,
		sin(PI * share) * ctx.repo.bal("map3d_throw_hop_h"), sin(PI * sqrt(share)) * deg_to_rad(ctx.repo.bal("map3d_throw_lean_deg")))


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
