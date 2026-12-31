class_name Map3DBattleFoot
extends RefCounted
## Two units of foot that go at each other (BattleTacticUse.clashing_foot) on the map, for an arm and a pair of tactics
## that have a film (foot_films.csv, Map3DFootFilm): their men stand where the film begins, and once both blocks are
## there each man plays the road of his rank and file, clash after clash with a rest between, the sparks, the blows and
## the horn with it. The film's men go through each other and both stand where they began. Its clock is the ride's
## second, from when it was laid out, so it stops with the game's; nothing of it is saved.
##
## The horse's parts carry it: the unit's ride (Map3DPiece.Ride) and each man's (Rider), stood by
## Map3DBattleGroups.ride_on. Map3DBattleGroups says where a man stands before and after it (Meet).

const HELD_M := 2.0  ## world metres off his place within which a man stands ready for the film to begin
const NEAR_M := 1.6  ## stage metres from a blow within which a man of either side must be for it to be shown
const LEAD_F := 2    ## frames a burst takes to be seen


## The clash one unit of a pair takes part in: part of its sample and of its block.
class Meet:
	var foe := ""
	var path := ""             ## the film's
	var film: Map3DFootFilm
	var side := 0              ## the side of the film he plays
	var origin := Vector2.ZERO ## world XZ of the film's middle
	var fwd := Vector2.ZERO    ## the way the film's side 0 goes, world XZ
	var mid := 0.0             ## the film's z that lies at `origin`
	var k := 0.0               ## world metres a model metre, the figures' scale (set as the block is placed)

	func key() -> Array:
		return [foe, path, side, origin, fwd]

	## A vector of the film (x the right of side 0, y behind it) in the world.
	func turned(v: Vector2) -> Vector2:
		return Vector2(-fwd.y, fwd.x) * v.x - fwd * v.y

	func world(p: Vector2) -> Vector2:
		return origin + turned(p - Vector2(0.0, mid)) * k

	func yaw_of(looks_deg: float) -> float:
		var heading := turned(Vector2(0.0, -1.0).rotated(-deg_to_rad(looks_deg)))
		return Map3DUnits.facing_yaw(heading)

	## Where the man of `rank` and `file` stands before the first clash, and which way he looks.
	func home(rank: int, file: int) -> Vector2:
		return world(film.place(Map3DFootFilm.road_of(side, rank, file), 0))

	func home_yaw(rank: int, file: int) -> float:
		return yaw_of(film.looks(Map3DFootFilm.road_of(side, rank, file), 0))

	## How far behind `point`, along `face`, the last of his side's men stands, world metres.
	func deep(point: Vector2, face: Vector2) -> float:
		var out := 0.0
		for road in range(side * Map3DFootFilm.SIDE, (side + 1) * Map3DFootFilm.SIDE):
			out = maxf(out, -(world(film.place(road, 0)) - point).dot(face))
		return out


## A blow or a call of the film, to be shown and heard by whoever does that (Map3DDuelDriver, Map3DChargeSound).
class Note:
	var burst := ""     ## Map3DImpactBursts' kind, "" none
	var size := 0.0     ## of a man's height
	var sound := ""     ## HIT | BLOCK | SHOCK | TRAMPLE | SWING, "" none
	var at := Vector3.ZERO  ## world
	var by := ""        ## the unit of the man nearest it
	var slot := 0
	var man: Map3DPiece


## The clash as one unit's ride plays it.
class Play:
	var meet: Meet
	var t0 := 0.0
	var clashes := 0          ## how many are over
	var f := 0.0              ## the frame of the film he is on
	var seen := -1.0          ## the frame the events were last told to
	var other: Map3DPiece     ## the foe's piece, whose men a blow may be at
	var order: PackedInt32Array  ## the film's events by frame
	var due: Array[Note] = []    ## Map3DDuelDriver drains it
	var horn := false            ## Map3DChargeSound drains these two
	var roar := false


## The film's length, and the rest after it, seconds.
static func cycle_s(film: Map3DFootFilm) -> float:
	return film.frames / Map3DFootFrame.FPS + LookTables.number("map3d_foot_rest_s")


## The clash `code` takes part in today, or null: its arm has a film for the two tactics and both are drawn with it.
static func meet_of(ctx: Map3DContext, game: Map3DGameView, code: String, battle_id: int) -> Meet:
	var foes := game.battles.clashing_foot(battle_id)
	if not foes.has(code):
		return null
	var foe := foes[code]
	var battle: Battle = null
	for each in game.battles.fought():
		if each.id == battle_id:
			battle = each
	if battle == null:
		return null
	var arms: Array[String] = []
	for unit: String in [code, foe]:
		for seen in game.regiments():
			if seen.code == unit:
				arms.append(Map3DFormation.figure_of(seen))
	if arms.size() != 2 or arms[0] != arms[1]:
		return null
	var own := BattleTacticUse.of(battle, code)
	var theirs := BattleTacticUse.of(battle, foe)
	var films := LookTables.all().foot_films
	var side := 0
	var path: String = films.get("%s|%s|%s" % [arms[0], own, theirs], "")
	if path == "":
		side = 1
		path = films.get("%s|%s|%s" % [arms[0], theirs, own], "")
	if path == "":
		return null
	if own == theirs:  # either may be the film's first side: the one that came to attack
		side = 0 if code in battle.att.units else 1
	var out := Meet.new()
	out.foe = foe
	out.path = path
	out.film = load("res://" + path) as Map3DFootFilm
	out.side = side
	var first := code if side == 0 else foe
	var second := foe if side == 0 else code
	var a := ctx.to_world(MapCoords.metres_to_pack(ctx.repo, game.units.at_m(first)))
	var b := ctx.to_world(MapCoords.metres_to_pack(ctx.repo, game.units.at_m(second)))
	out.origin = (a + b) / 2.0
	out.fwd = (b - a).normalized()
	out.mid = __middle(out.film)
	return out


## Halfway between the two fronts as the film begins.
static func __middle(film: Map3DFootFilm) -> float:
	var front := [INF, -INF]
	for road in Map3DFootFilm.MEN:
		var z := film.place(road, 0).y
		if road < Map3DFootFilm.SIDE:
			front[0] = minf(front[0], z)
		else:
			front[1] = maxf(front[1], z)
	return (float(front[0]) + float(front[1])) / 2.0


## Lays out, ends and clocks the foot's clashes, once a frame before the blocks are placed.
static func run(ctx: Map3DContext, game: Map3DGameView, pieces: Dictionary) -> void:
	var day_s := LookTables.number("time_day_seconds")
	var now := (game.time.today() + game.march_share()) * day_s
	for code: String in pieces:
		var piece: Map3DPiece = pieces[code]
		if not piece.in_battle():
			continue
		var meet := piece.battle.foot
		var ride := piece.battle.ride
		if ride != null and ride.foot != null:
			if meet == null or meet.key() != ride.foot.meet.key():
				Map3DBattleRides.end(piece, pieces)
				continue
			Map3DBattleRides.drop_lost(piece)
			_clock(ride, now, game.settling(), day_s)
		elif ride == null and meet != null and not game.settling():
			var foe: Map3DPiece = pieces.get(meet.foe)
			if foe != null and __ready(piece) and __ready(foe) and foe.battle.foot != null and foe.battle.foot.foe == code:
				for each: Array in [[piece, foe], [foe, piece]]:
					if (each[0] as Map3DPiece).battle.ride == null:
						__lay_out(each[0], each[1], now)


static func __ready(piece: Map3DPiece) -> bool:
	var meet := piece.battle.foot if piece.in_battle() else null
	return meet != null and meet.k > 0.0 and not piece.battle.groups.is_empty() \
		and piece.battle.groups.all(func(group: Map3DPiece.Group) -> bool:
			var fig := group.figure.figure
			return not fig.walking and not group.figure.build.anims.is_empty() and fig.at != null \
				and fig.at.xz.distance_to(meet.home(group.place.rank, group.place.file)) < HELD_M)


static func __lay_out(piece: Map3DPiece, foe: Map3DPiece, now: float) -> void:
	var meet := piece.battle.foot
	var play := Play.new()
	play.meet = meet
	play.t0 = now
	play.other = foe
	var order := range(meet.film.event_frame.size())
	order.sort_custom(func(a: int, b: int) -> bool: return meet.film.event_frame[a] < meet.film.event_frame[b])
	play.order = PackedInt32Array(order)
	var ride := Map3DPiece.Ride.new()
	ride.foot = play
	ride.foe = meet.foe
	for group in piece.battle.groups:
		var rider := Map3DPiece.Rider.new()
		rider.man = group.figure
		rider.road = Map3DFootFilm.road_of(meet.side, group.place.rank, group.place.file)
		var model: Node3D = group.figure.build.figs[0]
		rider.own = model.transform
		model.transform = Transform3D(Basis.from_scale(rider.own.basis.get_scale()), Vector3.ZERO)  # the man's own frame is his node's
		ride.riders.append(rider)
	play.horn = true
	Map3DBattleRides.take(piece, ride)


## The ride's second and the frame of the film it is on.
static func _clock(ride: Map3DPiece.Ride, now: float, settling: bool, day_s: float) -> void:
	var play := ride.foot
	var t := now - play.t0
	# the state turns to the next day a little before the day is over on the map
	ride.t = t - day_s if settling and t > ride.t + day_s / 2.0 else maxf(t, 0.0)
	var film := play.meet.film
	var cycle := cycle_s(film)
	var clashes := floori(ride.t / cycle)
	if clashes != play.clashes:
		play.clashes = clashes
		play.seen = -1.0
		play.horn = true
	play.f = minf((ride.t - clashes * cycle) * Map3DFootFrame.FPS, film.frames - 1.0)


## Stands `rider`, a man of `piece`'s block, on the frame his clash is on. Whether he moves.
static func stand(piece: Map3DPiece, rider: Map3DPiece.Rider) -> bool:
	var play := piece.battle.ride.foot
	var meet := play.meet
	var film := meet.film
	var road := film.after(rider.road, play.clashes)
	var f := floori(play.f)
	var on := mini(f + 1, film.frames - 1)
	var share := play.f - f
	var at := rider.man.figure.at
	var was := at.xz
	at.xz = meet.world(film.place(road, f).lerp(film.place(road, on), share))
	at.yaw = lerp_angle(meet.yaw_of(film.looks(road, f)), meet.yaw_of(film.looks(road, on)), share)
	if play.f != rider.posed_f or play.clashes != rider.posed_clash:
		__pose(rider, film, road, play, f, on, share)
		rider.posed_f = play.f
		rider.posed_clash = play.clashes
	return at.xz.distance_to(was) > 0.001


static func __pose(rider: Map3DPiece.Rider, film: Map3DFootFilm, road: int, play: Play, f: int, on: int, share: float) -> void:
	var anim: AnimationPlayer = rider.man.build.anims[0]
	var skeleton := Map3DLocomotionPolicy.skeleton(anim)
	var what := film.what(road, f)
	var begun := film.begun(road, f)
	var key := [play.clashes, road, begun]
	if key != rider.clip_key:  # into another clip: it is eased into from the pose he stands in
		rider.eased = [] if rider.clip_key.is_empty() else range(skeleton.get_bone_count()).map(skeleton.get_bone_pose)
		rider.clip_key = key
	if share > 0.0 and film.begun(road, on) == begun:
		var next := film.what(road, on)
		if next[0] == what[0] and next.size() == what.size():
			var to := float(next[1])
			if what.size() == 3 and to < float(what[1]):  # a loop come round
				to += anim.get_animation(Map3DAnimator.clip_named(anim, what[0])).length * Map3DFootFrame.FPS
			what[1] = lerpf(float(what[1]), to, share)
			if what.size() == 3:
				what[1] = fmod(what[1], anim.get_animation(Map3DAnimator.clip_named(anim, what[0])).length * Map3DFootFrame.FPS)
	Map3DFootFrame.pose(anim, skeleton, what)
	var into := (play.f - begun + 1.0) / (float(what[2]) + 1.0)
	if into < 1.0:
		for bone in rider.eased.size():
			skeleton.set_bone_pose(bone, (rider.eased[bone] as Transform3D).interpolate_with(skeleton.get_bone_pose(bone), smoothstep(0.0, 1.0, into)))
	var own: Transform3D = rider.man.build.node.global_transform.affine_inverse() * skeleton.global_transform
	for s in 2:
		var held: Variant = film.foot(road, f, s)
		if held == null:
			continue
		var next_held: Variant = film.foot(road, on, s) if share > 0.0 else null
		if next_held != null:
			held = (held as Transform3D).interpolate_with(next_held, share)
		Map3DFootFrame.stand(skeleton, s, own.affine_inverse() * (held as Transform3D))
	rider.lies = String(what[0]).contains("_FALL_")


## Tells the blows and calls of the film's side 0 that have come by its frame, each once.
static func tell(ctx: Map3DContext, piece: Map3DPiece) -> void:
	var play := piece.battle.ride.foot
	if play.meet.side != 0 or play.f <= play.seen:
		return
	var film := play.meet.film
	var from := play.seen
	play.seen = play.f
	if play.f - from > Map3DFootFrame.FPS:
		return  # the clash was joined part-way
	for i in play.order:
		var frame := film.event_frame[i]
		var sound := film.event_sound[i]
		var burst := film.event_burst[i]
		var shows := burst != "" and frame - LEAD_F > from and frame - LEAD_F <= play.f
		var sounds := sound != "" and frame > from and frame <= play.f
		if not shows and not sounds:
			continue
		if sound == "ROAR":
			play.roar = true
			continue
		if sound in ["RUN", "WALK"]:
			continue
		var note := Note.new()
		note.burst = burst if shows else ""
		note.sound = sound if sounds else ""
		note.size = film.event_size[i]
		if not __at(ctx, piece, film.event_at[i], note):
			continue
		play.due.append(note)


## Gives `note` its place and the man nearest `p`, a place of the film; false when no man of either side is there.
## A blow with no place of its own (a swing that found nobody) is a man's of this side.
static func __at(ctx: Map3DContext, piece: Map3DPiece, p: Vector3, note: Note) -> bool:
	var meet := piece.battle.ride.foot.meet
	var placed := p != Vector3.ZERO
	var xz := meet.world(Vector2(p.x, p.z))
	var best := NEAR_M * meet.k if placed else INF
	var other := piece.battle.ride.foot.other
	for each: Map3DPiece in [piece, other]:
		if not is_instance_valid(each.build.node) or each.battle == null:
			continue
		for group in each.battle.groups:
			var fig := group.figure.figure
			var off := xz.distance_to(fig.at.xz) if placed else 0.0
			if fig.at != null and off < best:
				best = off
				note.by = piece.battle.ride.foot.meet.foe if each == other else ""
				note.slot = group.slot
				note.man = group.figure
		if not placed:
			break
	if note.man == null:
		return false
	note.at = Vector3(xz.x, ctx.height_at(xz) + p.y * meet.k, xz.y) if placed else note.man.build.node.global_position
	return true


## A man of `piece` leaves the clash: his figure is stood as it was and takes up his piece's action again.
static func let_go(piece: Map3DPiece, rider: Map3DPiece.Rider) -> void:
	if rider.man.build.figs.is_empty() or not is_instance_valid(rider.man.build.figs[0]):
		return
	(rider.man.build.figs[0] as Node3D).transform = rider.own
	if not piece.clip.action.is_empty():
		Map3DAnimator.act(rider.man.build.anims, piece.clip.action, piece.clip.blend_s,
			"%s:%d" % [piece.build.node.name, rider.road])
