class_name Map3DBattleRides
extends RefCounted
## The horse of the drawn battles out on their tactic's ride: who rides today (BattleAnswers.riding_out,
## asked while the day runs, for the kernel fights the day's round as it ends), each rider's way
## (Map3DBattleRide), and what the block they come at does: its men turn to them, are ridden
## down (Map3DBattleThrow) or, with spears, go down behind them (Map3DBattleBrace), its commander keeps out of their way.
## A ride is laid out once a day and is a function of the day's share, so it stops with the clock and is
## over before the losses of its round are known.
## View-only: nothing of it is saved. Map3DLayerUnits steps it before it places the pieces.


const OPENS := 1  ## in Battle.yields: it is ridden through
const TURNS := 2  ## and this for each unit of horse its men turn to


static func step(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, pieces: Dictionary) -> void:
	var riding: Array[Map3DPiece] = []
	var yielding: Array[Map3DPiece] = []
	for piece: Map3DPiece in pieces.values():
		if not piece.in_battle():
			continue
		if piece.battle.ride != null:
			riding.append(piece)
		if piece.battle.yields != 0 or piece.battle.hurried or piece.battle.aside != 0 or piece.battle.braced:
			yielding.append(piece)
	if riding.is_empty() and yielding.is_empty() and not game.battles.has_any():
		return
	var day_s := LookTables.number("time_day_seconds")
	var share := game.march_share()
	var today := game.time.today()
	for piece in riding:
		var ride := piece.battle.ride
		if ride.foot != null:
			continue  # Map3DBattleFoot's
		# the state turns to the next day a little before the day is over on the map: he rides it out
		var t := (share + today - ride.day) * day_s
		ride.t = t - day_s if game.settling() and t > ride.t + day_s / 2.0 else t
		if ride.clash:
			drop_lost(piece)
			var foe: Map3DPiece = pieces.get(ride.foe)
			if ride.riders.is_empty() or not __stands(foe):
				end(piece, pieces)
				continue
			if ride.meeting != null:
				if not game.settling():
					count_toll(piece, Map3DFall.men_of(piece), today)
				Map3DBattleClash.look(ride.meeting, ride.t + Map3DBattleClash.AHEAD_S)
			Map3DBattleClash.strike(ride, foe)
		if ride.t >= ride.ends or ride.t < 0.0:
			end(piece, pieces)
	if not game.settling():
		for battle in game.battles.fought():
			__set_out(ctx, cam, game, pieces, battle, today, share * day_s)
	if not riding.is_empty() or not yielding.is_empty():
		__make_way(ctx, cam, pieces, riding, yielding, game.clock_speed())


## Lays out one ride of `battle`'s day that is not under way yet, and ends those that will not be: one a
## frame, so that the morning on which many ride out has no stop in it.
static func __set_out(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, pieces: Dictionary, battle: Battle,
		today: int, t: float) -> void:
	var riding: Dictionary[String, BattleTacticUse.RideOut] = game.per_revision(StringName("battle_rides|%d" % battle.id),
		func() -> Dictionary[String, BattleTacticUse.RideOut]: return drawn_out(battle, game.battles.riding_out(battle.id)))
	# not before the day has begun: on a clock stopped at its dawn a block still walks into its place
	var begun := t >= LookTables.number("map3d_ride_begins_share") * LookTables.number("time_day_seconds")
	for code: String in battle.att.units + battle.def.units:
		var piece: Map3DPiece = pieces.get(code)
		if piece == null or not piece.in_battle():
			continue
		var out: BattleTacticUse.RideOut = riding.get(code)
		var ride := piece.battle.ride
		if ride != null and ride.foot != null:
			continue
		if ride != null and (ride.day == today or ride.clash) and (out == null or ride.foe != out.foe or ride.day != today - out.day):
			end(piece, pieces)  # called off
			ride = null
		if begun and out != null and ride == null and __lay_out(ctx, cam, pieces, battle, code, out, riding[out.foe] if meet(riding, code) else null, today, t):
			return


## Whom of `riding` (BattleAnswers.riding_out) the map shows riding: both of two units of horse that ride at each other,
## and all others but those who are struck themselves, who stay to be struck.
static func drawn_out(battle: Battle, riding: Dictionary[String, BattleTacticUse.RideOut]) -> Dictionary[String, BattleTacticUse.RideOut]:
	var out: Dictionary[String, BattleTacticUse.RideOut] = {}
	var struck := {}
	for code: String in battle.att.units + battle.def.units:
		if not riding.has(code):
			continue
		var foe := riding[code].foe
		if meet(riding, code):
			out[code] = riding[code]
		elif riding.has(foe) and meet(riding, foe):
			if riding[foe].day == riding[foe].days - 1:  # he meets another in mid-field: they fall on his ground as he comes home
				out[code] = riding[code]
		elif not struck.has(code) and not out.has(foe):
			out[code] = riding[code]
			struck[foe] = true
	return out


## Whether `code` and the foe it rides at ride at each other.
static func meet(riding: Dictionary[String, BattleTacticUse.RideOut], code: String) -> bool:
	return riding[code].clash and riding.has(riding[code].foe) and riding[riding[code].foe].foe == code


## Counts what `piece`'s unit has lost since it was last counted, `men` of it now: so many of its riders are to fall today.
## Whoever rides at horse loses some each day, before the crown knows of it: the first of the day falls on account.
static func count_toll(piece: Map3DPiece, men: int, day: int) -> void:
	var ride := piece.battle.ride
	if ride.counted_day == day:
		return
	ride.counted_day = day
	if piece.battle.men_counted > 0:
		piece.battle.toll += maxi(piece.battle.men_counted - men, 0) / LookTables.number("map3d_clash_fall_men")
	piece.battle.men_counted = men
	var falls := clampf(floorf(piece.battle.toll), 1.0, LookTables.number("map3d_clash_falls_most"))
	piece.battle.toll = maxf(piece.battle.toll - falls, -1.0)
	ride.toll += falls


## Puts `piece`'s block on `ride`, each man on his rider: a ride laid out by another, the foot's clash (Map3DBattleFoot).
static func take(piece: Map3DPiece, ride: Map3DPiece.Ride) -> void:
	piece.battle.ride = ride
	for rider in ride.riders:
		var fig := rider.man.figure
		fig.rider = rider
		fig.walk = null
		if fig.at != null:  # a stepped turn of his is over
			fig.at = Map3DPiece.Stand.new(fig.at.xz, fig.at.yaw)


## Riders whose men are no longer in the block, lost as a day ended, are out of the ride.
static func drop_lost(piece: Map3DPiece) -> void:
	var men := piece.battle.groups.map(func(group: Map3DPiece.Group) -> Map3DPiece: return group.figure)
	var ride := piece.battle.ride
	if ride.riders.size() == men.size() and ride.riders.all(func(rider: Map3DPiece.Rider) -> bool: return rider.man in men):
		return
	for rider in ride.riders:
		if not rider.man in men:
			__let_go(piece, ride, rider)
	ride.riders.assign(ride.riders.filter(func(rider: Map3DPiece.Rider) -> bool: return rider.man in men))


static func end(piece: Map3DPiece, pieces: Dictionary) -> void:
	var struck: Map3DPiece = pieces.get(piece.battle.ride.struck)
	if struck != null and struck.in_battle() and struck.battle.groups.any(func(group: Map3DPiece.Group) -> bool:
			return group.figure.figure.thrown in piece.battle.ride.throws.values()):
		Map3DBattleThrow.release(struck, true)  # nobody is left to say when they get up
	for rider in piece.battle.ride.riders:
		__let_go(piece, piece.battle.ride, rider)
	piece.battle.ride = null
	Map3DBattleGroups.rouse(piece)


static func __let_go(piece: Map3DPiece, ride: Map3DPiece.Ride, rider: Map3DPiece.Rider) -> void:
	rider.man.figure.rider = null
	if ride.clash:
		Map3DBattleClash.let_go(rider)
	elif ride.foot != null:
		Map3DBattleFoot.let_go(piece, rider)


## Whether `code`'s ride of the day was laid out; `foe_out` is the foe's where the two ride at each other.
static func __lay_out(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, battle: Battle, code: String, out: BattleTacticUse.RideOut,
		foe_out: BattleTacticUse.RideOut, today: int, t: float) -> bool:
	var piece: Map3DPiece = pieces[code]
	var foe := out.foe
	var tactic := BattleTacticUse.of(battle, code)
	if not __stands(piece) or not __stands(pieces.get(foe)):
		return false  # not placed yet, or he cannot be seen: nobody is shown riding at nothing
	var day_s := LookTables.number("time_day_seconds")
	var begins := LookTables.number("map3d_ride_begins_share") * day_s
	var ends := LookTables.number("map3d_ride_ends_share") * day_s
	if t >= ends and out.day == out.days - 1:
		return false
	var afresh := t <= begins + LookTables.number("map3d_ride_turn_s")  # else the day was joined part-way: he rides from his place
	var ride := Map3DPiece.Ride.new()
	ride.day = today - out.day
	ride.foe = foe
	ride.struck = foe
	ride.tactic = tactic
	ride.t = t + out.day * day_s
	if foe_out != null and Map3DBattleClash.can(piece, pieces[foe]):
		return __lay_clash(ctx, cam, pieces, battle, code, out, foe_out, ride, ends + (out.days - 1) * day_s, afresh and out.day == 0)
	var field := __field(ctx, cam, piece, pieces[foe], battle, foe, afresh)
	ride.balks = out.into_spears and Map3DBattleBrace.can(pieces[foe])
	if ride.balks:
		field.points = __points(ctx, cam, pieces[foe])
	var ways := Map3DBattleRide.ways(tactic, field)
	var riders: Dictionary[int, Map3DPiece.Rider] = {}
	for group in piece.battle.groups:
		var way := ways[group.slot]
		var rider := Map3DPiece.Rider.new()
		var radius := LookTables.number("map3d_ride_corner") * field.length
		rider.man = group.figure
		rider.out = Map3DBattleRide.rounded(__world(piece, way.out), radius)
		rider.back = Map3DBattleRide.rounded(__world(piece, way.back), radius)
		rider.out_m = rider.out.get_baked_length()
		rider.back_m = rider.back.get_baked_length()
		rider.to_yaw = Map3DBattleGroups.target_yaw(piece, group)
		rider.from_yaw = group.figure.figure.at.yaw if afresh and group.figure.figure.at != null else rider.to_yaw
		rider.strike_yaw = Map3DUnits.facing_yaw(__turned(piece, way.face))
		rider.strikes = way.strikes
		riders[group.slot] = rider
	var figure := piece.battle.groups[0].figure.build
	var gallop := figure.stride_m * Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size) / maxf(figure.clip_s, 0.001)
	var least := gallop
	if Map3DBattleCharge.can(piece):
		least = maxf(gallop, Map3DBattleCharge.fit(piece, ride, Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)))
		for slot in ways:  # at spears the rows behind stand close: they keep their lances up
			riders[slot].lowers = not ride.balks or ways[slot].strikes or ways[slot].row == 0
	var from_s := (maxf(begins, t) if afresh else begins) + LookTables.number("map3d_charge_horn_lead_s")
	var spacing := LookTables.number("map3d_ride_spacing") * field.length * (LookTables.number("map3d_wave_spacing") if tactic == Map3DBattleBout.WAVES else 1.0)
	if ride.balks:
		Map3DBattleRide.time(ride, riders, ways, from_s, ends, gallop, least, spacing,
			LookTables.number("map3d_ride_turn_s"), LookTables.number("map3d_ride_strike_min_s"), LookTables.number("map3d_ride_strike_max_s"))
	else:
		Map3DBattleRide.time_through(ride, riders, ways, from_s, ends, gallop, least, spacing, LookTables.number("map3d_ride_turn_s"))
	ride.riders.assign(riders.values())
	ride.aside = __aside(pieces[foe], ride)
	if not ride.balks and not out.clash:  # horse that fight another in mid-field are not thrown about
		var places: Dictionary[int, Vector2] = {}
		for group in (pieces[foe] as Map3DPiece).battle.groups:
			places[group.slot] = __local(piece, Map3DBattleGroups.stand_xz(ctx, pieces[foe], group))
		Map3DBattleThrow.lay_out(ride, pieces[foe], places, field, __across(piece), MapCoords.facing_vector(piece.battle.lay_deg))
		if not ride.throws.is_empty():  # the men they knock down have until then to get up
			ride.ends = maxf(ends, LookTables.number("map3d_down_ends_share") * day_s)
	piece.battle.ride = ride
	for rider in ride.riders:
		Map3DBattleGroups.ride_off(rider)
	return true


## The same for one of two that ride at each other: with the second of them their shocks are looked for.
static func __lay_clash(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, battle: Battle, code: String, out: BattleTacticUse.RideOut,
		foe_out: BattleTacticUse.RideOut, ride: Map3DPiece.Ride, ends: float, afresh: bool) -> bool:
	var piece: Map3DPiece = pieces[code]
	var foe: Map3DPiece = pieces[ride.foe]
	var figure := piece.battle.groups[0].figure.build
	var k := Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)
	var open := [code, ride.foe].all(func(unit: String) -> bool:
		var file := int(BattleLines.cell_of(battle, unit).get("file", 0))
		return [-1, 1].all(func(step: int) -> bool:
			return BattleLines.holder(battle, Battle.side_of(battle, unit), BattleCells.FRONT, file + step) == ""))
	var backed := BattleLines.holder(battle, Battle.side_of(battle, ride.foe), BattleCells.SECOND, int(BattleLines.cell_of(battle, ride.foe).get("file", 0))) != ""
	for each: Array in [[piece, ride.tactic], [foe, BattleTacticUse.of(battle, ride.foe)]]:
		if (each[0] as Map3DPiece).battle.ride == null:
			Map3DBattleGroups.order_by(ctx, cam, each[0], each[1])
	if not Map3DBattleClash.lay_out(ctx, piece, foe, ride, out, foe_out, BattleTacticUse.of(battle, ride.foe), open, backed, k, ends, afresh):
		return false
	ride.gallop = Map3DBattleCharge.fit(piece, ride, k)
	piece.battle.ride = ride
	for rider in ride.riders:
		Map3DBattleGroups.ride_off(rider)
	var theirs := foe.battle.ride
	if theirs != null and theirs.clash and theirs.foe == code:
		Map3DBattleClash.meet(ride, theirs, figure.bounds_model.size.x * k * LookTables.number("map3d_clash_reach"),
			figure.bounds_model.size.x * k * LookTables.number("map3d_clash_touch"))
	return true


## How far before its men `piece`'s spears reach when they are set, world metres: as far as they thrust.
static func __points(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece) -> float:
	var figure := piece.battle.groups[0].figure.build
	return LookTables.all().figure_art(piece.build.model).reach_ahead() * Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)


## Whether `piece` is a block that stands in its battle as drawn.
static func __stands(piece: Map3DPiece) -> bool:
	return piece != null and piece.in_battle() and piece.battle.shape != null and not piece.battle.groups.is_empty()


static func __field(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, foe: Map3DPiece,
		battle: Battle, foe_code: String, afresh: bool) -> Map3DBattleRide.Field:
	var field := Map3DBattleRide.Field.new()
	for group in piece.battle.groups:
		var home := __local(piece, Map3DBattleGroups.stand_xz(ctx, piece, group))
		var at := group.figure.figure.at
		field.home[group.slot] = home
		field.from[group.slot] = __local(piece, at.xz) if afresh and at != null else home
		field.rank[group.slot] = group.place.rank
	for group in foe.battle.groups:
		field.men.append(__local(piece, Map3DBattleGroups.stand_xz(ctx, foe, group)))
	field.parts = __local(piece, Map3DBattleGroups.spot_xz(foe.battle, foe.battle.shape, BlockPlace.new())).x
	field.room = foe.battle.shape.pitch
	field.lane = Map3DBattleGroups.lane_m(ctx)
	# the open sides of the foe, as the rider sees them, the one nearer to his own cell
	var cell := BattleLines.cell_of(battle, foe_code)
	var side := Battle.side_of(battle, foe_code)
	var here := __local(piece, foe.battle.centre)
	for step: int in [-1, 1]:
		if BattleLines.holder(battle, side, BattleCells.FRONT, int(cell["file"]) + step) == "":
			var beside := BattleCells.centre(ctx.repo, Vector2i.ZERO, BattleDeployment.axis_of(battle), side, 0, int(cell["file"]) + step, 0) \
				- BattleCells.centre(ctx.repo, Vector2i.ZERO, BattleDeployment.axis_of(battle), side, 0, int(cell["file"]), 0)
			field.sides.append(1 if __across(piece).dot(Vector2(beside)) > 0.0 else -1)
	field.shut = field.sides.is_empty()
	if field.shut:
		field.sides = [1]
	field.sides.sort_custom(func(a: int, b: int) -> bool:
		var da := absf(here.x + a * field.lane / 2.0)
		var db := absf(here.x + b * field.lane / 2.0)
		return a > b if is_equal_approx(da, db) else da < db)
	var figure := piece.battle.groups[0].figure.build
	var other := foe.battle.groups[0].figure.build
	var k := Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)
	var skin := LookTables.number("map3d_melee_skin_m")
	var art := LookTables.all().figure_art(piece.build.model)
	var hold := Map3DBlock.hold_of(figure, art, skin) * k + Map3DBlock.hold_of(other, LookTables.all().figure_art(foe.build.model), skin) \
		* Map3DBattleGroups.scale_of(ctx, cam, other.reference_height_m, other.size)
	field.reach = Vector2.from_angle(PI / 2.0 - art.bearing()) * hold
	field.length = figure.bounds_model.size.z * k
	field.width = figure.bounds_model.size.x * k
	return field


## What the blocks that horse come at do this frame: worked out when it changes, not on every frame.
static func __make_way(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, riding: Array[Map3DPiece], yielding: Array[Map3DPiece],
		speed: int) -> void:
	var wants: Dictionary[Map3DPiece, int] = {}
	var asides: Dictionary[Map3DPiece, int] = {}
	var near: Array[Map3DPiece] = []
	var throwing: Array[Map3DPiece] = []  # whose men are thrown, or not back in their places yet
	var braced: Array[Map3DPiece] = []
	var braces := LookTables.number("map3d_ride_braced_s")
	var warned := LookTables.number("map3d_ride_warned_s")
	for piece in riding:
		var ride := piece.battle.ride
		var struck: Map3DPiece = pieces.get(ride.struck) if ride != null else null
		if not __stands(struck) or ride.clash:
			continue
		if ride.balks:
			if ride.t > ride.first_blow - braces and ride.t < ride.inside.y:
				braced.append(struck)
			continue
		if ride.tactic != Map3DBattleRide.FLANK and ride.t < ride.inside.y:
			asides[struck] = ride.aside
		var comes := Map3DBattleThrow.begins(ride)
		if not __opens(ride):
			comes = minf(comes, ride.inside.x - warned)
		if ride.t > Map3DBattleThrow.begins(ride) and ride.t < Map3DBattleThrow.ends(ride):
			throwing.append(piece)
		if ride.t > comes and ride.t < ride.inside.y:
			near.append(piece)
			wants[struck] = wants.get(struck, 0) | OPENS if __opens(ride) else wants.get(struck, 0) + TURNS
	for piece in throwing:
		var ride := piece.battle.ride
		var rides: Array[Map3DPiece.Ride] = []
		for other in riding:
			if other.battle.ride != null and other.battle.ride.struck == ride.struck and not other.battle.ride.balks:
				rides.append(other.battle.ride)
		Map3DBattleThrow.step(ctx, cam, pieces[ride.struck], ride, rides, speed)
	for piece in yielding + braced:
		if piece.battle.braced or piece in braced:
			Map3DBattleBrace.step(piece, piece in braced, speed)
	for piece: Map3DPiece in yielding + asides.keys():
		if not wants.has(piece):
			wants[piece] = 0
	for piece in wants:
		piece.battle.aside = asides.get(piece, 0)
		if piece.battle.yields != wants[piece]:
			__yield(ctx, piece, wants[piece], near.filter(func(by: Map3DPiece) -> bool: return pieces.get(by.battle.ride.struck) == piece))
		elif piece.battle.yields == 0 and not piece.battle.easing:
			piece.battle.hurried = false


static func __opens(ride: Map3DPiece.Ride) -> bool:
	return ride.tactic in BattleCharge.CHARGES


## `piece`'s men give way as `yields` says to the horse of `by`, or fall in again.
static func __yield(ctx: Map3DContext, piece: Map3DPiece, yields: int, by: Array[Map3DPiece]) -> void:
	piece.battle.yields = yields
	piece.battle.hurried = true
	var opens := by.filter(func(horse: Map3DPiece) -> bool: return __opens(horse.battle.ride))
	if by.is_empty():
		Map3DBattleThrow.release(piece)
	for group in piece.battle.groups:
		var look := NAN
		if by.size() > opens.size() and group.place.rank > 0:
			look = __look(piece, group)
		group.figure.figure.look = look
	Map3DBattleGroups.rouse(piece)


## The hand of `piece` its commander goes to: the one the horse do not come round.
static func __aside(piece: Map3DPiece, ride: Map3DPiece.Ride) -> int:
	var way := ride.riders[0].out
	var half := way.sample_baked(way.get_baked_length() * 0.5)
	return -1 if (half - piece.battle.centre).dot(__across(piece)) > 0.0 else 1


## The yaw `group`'s man takes when horse come at his block from the flank: an outer file turns to them.
static func __look(piece: Map3DPiece, group: Map3DPiece.Group) -> float:
	return Map3DUnits.facing_yaw(__across(piece) * signf(group.place.across)) if absf(group.place.across) > 1.0 else NAN


static func __across(piece: Map3DPiece) -> Vector2:
	var face := MapCoords.facing_vector(piece.battle.lay_deg)
	return Vector2(-face.y, face.x)


static func __local(piece: Map3DPiece, xz: Vector2) -> Vector2:
	var off := xz - piece.battle.centre
	return Vector2(off.dot(__across(piece)), off.dot(MapCoords.facing_vector(piece.battle.lay_deg)))


static func __turned(piece: Map3DPiece, way: Vector2) -> Vector2:
	return __across(piece) * way.x + MapCoords.facing_vector(piece.battle.lay_deg) * way.y


static func __world(piece: Map3DPiece, corners: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner in corners:
		out.append(piece.battle.centre + __turned(piece, corner))
	return out
