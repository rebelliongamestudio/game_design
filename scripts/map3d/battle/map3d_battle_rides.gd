class_name Map3DBattleRides
extends RefCounted
## The horse of the drawn battles out on their tactic's ride: who rides today (BattleAnswers.riding_out,
## asked while the day runs, for the kernel fights the day's round as it ends), each rider's way
## (Map3DBattleRide), and what the block they come at does: its men turn to them, are thrown
## aside by a charge (Map3DBattleThrow) or, with spears, go down behind them (Map3DBattleBrace), its commander keeps out of their way.
## A ride is laid out once a day and is a function of the day's share, so it stops with the clock and is
## over before the losses of its round are known.
## Two units of horse that ride at each other both ride out, and what they do as they meet is Map3DBattleMeet's.
## View-only: nothing of it is saved. Map3DLayerUnits steps it before it places the pieces.


const OPENS := 1  ## in Battle.yields: it is ridden through
const TURNS := 2  ## and this for each unit of horse its men turn to


## A ride the map shows: the kernel's answer, and the unit they strike, in a raid the one in the line
## behind the foe where there is one.
class Drawn:
	var ride: BattleTacticUse.RideOut
	var struck := ""
	var meets := false  ## the foe rides at them as well

	func _init(p_ride: BattleTacticUse.RideOut, p_struck: String, p_meets := false) -> void:
		ride = p_ride
		struck = p_struck
		meets = p_meets


## A ride as it is laid out, before its times are given.
class Plan:
	var piece: Map3DPiece
	var struck: Map3DPiece
	var ride := Map3DPiece.Ride.new()
	var field: Map3DBattleRide.Field
	var ways: Dictionary[int, Map3DBattleRide.Way] = {}
	var riders: Dictionary[int, Map3DPiece.Rider] = {}
	var gallop := 0.0  ## their gallop's own pace, world metres a second
	var least := 0.0  ## the slowest they ride
	var from_s := 0.0  ## when they may set out
	var spacing := 0.0  ## from one rider of a column to the next

	## How fast they have to ride to be home by `ends` when they set out `waits` metres of riding after they may.
	func needs(waits: float, ends: float, turn_s: float) -> float:
		return maxf(least, (Map3DBattleRide.length_of(riders, ways, spacing).x + waits) / maxf(ends - from_s - 2.0 * turn_s, 0.1))

	func time_through(waits: float, ends: float, turn_s: float, speed: float) -> void:
		Map3DBattleRide.time_through(ride, riders, ways, from_s + waits / speed, ends, gallop, least, speed, spacing, turn_s)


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
		# the state turns to the next day a little before the day is over on the map: he rides it out
		ride.t = (share + today - ride.day) * day_s
		if ride.t >= ride.ends or ride.t < 0.0:
			__end(piece)
	if not game.settling():
		for battle in game.battles.fought():
			__set_out(ctx, cam, game, pieces, battle, today, share * day_s)
	if not riding.is_empty() or not yielding.is_empty():
		__make_way(ctx, cam, pieces, riding, yielding, game.clock_speed())


## Lays out one ride of `battle`'s day that is not under way yet, and ends those that will not be: one a
## frame, so that the morning on which many ride out has no stop in it.
static func __set_out(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, pieces: Dictionary, battle: Battle,
		today: int, t: float) -> void:
	var riding: Dictionary[String, Drawn] = game.per_revision(StringName("battle_rides|%d" % battle.id),
		func() -> Dictionary[String, Drawn]: return drawn_out(battle, game.battles.riding_out(battle.id)))
	# not before the day has begun: on a clock stopped at its dawn a block still walks into its place
	var begun := t >= LookTables.number("map3d_ride_begins_share") * LookTables.number("time_day_seconds")
	for code: String in battle.att.units + battle.def.units:
		var piece: Map3DPiece = pieces.get(code)
		if piece == null or not piece.in_battle():
			continue
		var out: Drawn = riding.get(code)
		var ride := piece.battle.ride
		if ride != null and ride.day == today and (out == null or ride.foe != out.ride.foe):
			__end(piece)  # called off
			ride = null
		if begun and out != null and ride == null and __ride_out(ctx, cam, pieces, battle, code, riding, today, t):
			return


## Whom of `riding` (BattleAnswers.riding_out) the map shows riding: both of two that ride at each other, and of the
## others those who come at a unit that is not out itself. A unit that is struck by them stays to be struck.
static func drawn_out(battle: Battle, riding: Dictionary[String, BattleTacticUse.RideOut]) -> Dictionary[String, Drawn]:
	var out: Dictionary[String, Drawn] = {}
	var struck := {}
	var codes := battle.att.units + battle.def.units
	var meet := codes.filter(func(code: String) -> bool:
		return riding.has(code) and riding.has(riding[code].foe) and riding[riding[code].foe].foe == code)
	for code: String in meet + codes.filter(func(code: String) -> bool: return riding.has(code) and not code in meet):
		if struck.has(code):
			continue
		var foe := riding[code].foe
		var to := foe
		if BattleTacticUse.of(battle, code) == Map3DBattleRide.RAID:
			var behind := BattleLines.holder(battle, Battle.side_of(battle, foe), BattleCells.SECOND, int(BattleLines.cell_of(battle, foe)["file"]))
			if behind != "" and not out.has(behind):
				to = behind
		if code in meet:
			out[code] = Drawn.new(riding[code], to, true)
			if to != foe:
				struck[to] = true
		elif not out.has(to):
			out[code] = Drawn.new(riding[code], to)
			struck[to] = true
	return out


static func __end(piece: Map3DPiece) -> void:
	for rider in piece.battle.ride.riders:
		rider.man.figure.rider = null
	piece.battle.ride = null
	Map3DBattleGroups.rouse(piece)


## Whether `code`'s ride of the day was laid out; with it that of the foe who rides at it.
static func __ride_out(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, battle: Battle, code: String,
		riding: Dictionary[String, Drawn], today: int, t: float) -> bool:
	var plans: Array[Plan] = []
	for rides: String in [code, riding[code].ride.foe] if riding[code].meets else [code]:
		if pieces.get(rides) != null and (pieces[rides] as Map3DPiece).in_battle() and (pieces[rides] as Map3DPiece).battle.ride != null:
			__end(pieces[rides])
		var plan := __plan(ctx, cam, pieces, battle, rides, riding[rides], today, t)
		if plan == null:
			return false
		plans.append(plan)
	var ends := LookTables.number("map3d_ride_ends_share") * LookTables.number("time_day_seconds")
	var turn_s := LookTables.number("map3d_ride_turn_s")
	for plan in plans:
		plan.ride.riders.assign(plan.riders.values())
	if plans.size() > 1:
		Map3DBattleMeet.lay_out(plans[0], plans[1], __points(ctx, cam, plans[0].piece), ends, turn_s)
	elif plans[0].ride.balks:
		Map3DBattleRide.time(plans[0].ride, plans[0].riders, plans[0].ways, plans[0].from_s, ends, plans[0].gallop, plans[0].least, plans[0].spacing, turn_s,
			LookTables.number("map3d_ride_strike_min_s"), LookTables.number("map3d_ride_strike_max_s"))
	else:
		plans[0].time_through(0.0, ends, turn_s, plans[0].needs(0.0, ends, turn_s))
	for plan in plans:
		plan.ride.aside = __aside(plan.struck, plan.ride)
		if plan.ride.balks or (plan.ride.meets and plan.ride.struck == plan.ride.foe):  # at spears nobody is thrown, and an empty cell has nobody
			continue
		var places: Dictionary[int, Vector2] = {}
		for group in plan.struck.battle.groups:
			places[group.slot] = __local(plan.piece, Map3DBattleGroups.stand_xz(ctx, plan.struck, group))
		Map3DBattleThrow.lay_out(plan.ride, plan.struck, places, plan.field, __across(plan.piece), MapCoords.facing_vector(plan.piece.battle.lay_deg))
	for plan in plans:
		plan.piece.battle.ride = plan.ride
		for rider in plan.ride.riders:
			Map3DBattleGroups.ride_off(rider)
	return true


## The ride of `code`'s day, all but its times; null while it cannot be shown.
static func __plan(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, battle: Battle, code: String, out: Drawn,
		today: int, t: float) -> Plan:
	var piece: Map3DPiece = pieces.get(code)
	var foe := out.ride.foe
	var struck := out.struck
	var tactic := BattleTacticUse.of(battle, code)
	if not __stands(pieces.get(struck)):
		struck = foe
	if not __stands(piece) or not __stands(pieces.get(foe)):
		return null  # not placed yet, or he cannot be seen: nobody is shown riding at nothing
	var day_s := LookTables.number("time_day_seconds")
	var begins := LookTables.number("map3d_ride_begins_share") * day_s
	if t >= LookTables.number("map3d_ride_ends_share") * day_s:
		return null
	var afresh := t <= begins + LookTables.number("map3d_ride_turn_s")  # else the day was joined part-way: he rides from his place
	var plan := Plan.new()
	plan.piece = piece
	plan.struck = pieces[struck]
	var field := __field(ctx, cam, piece, pieces[foe], pieces[struck], battle, foe, tactic, afresh)
	plan.field = field
	var ride := plan.ride
	ride.day = today
	ride.foe = foe
	ride.struck = struck
	ride.tactic = tactic
	ride.t = t
	ride.meets = out.meets
	ride.balks = out.ride.into_spears and Map3DBattleBrace.can(pieces[foe])
	if ride.balks:
		field.points = __points(ctx, cam, pieces[foe])
	if ride.meets:
		field.parts = __local(piece, (pieces[foe] as Map3DPiece).battle.centre).x / 2.0  # the one line both ride by
		var theirs := __horse(ctx, cam, pieces[foe])  # one lane for both, as wide as the greater horse and the wider block ask
		field.width = maxf(field.width, theirs.x)
		field.length = maxf(field.length, theirs.y)
		field.room = piece.battle.shape.pitch.max((pieces[foe] as Map3DPiece).battle.shape.pitch)
		field.right = Map3DBattleRide.lane_of(field) / 4.0
		field.mates = __beside(ctx, piece, battle, code, false)
	plan.ways = Map3DBattleRide.ways(tactic, field)
	for group in piece.battle.groups:
		var way := plan.ways[group.slot]
		var rider := Map3DPiece.Rider.new()
		var radius := LookTables.number("map3d_ride_corner") * field.length
		rider.man = group.figure
		rider.slot = group.slot
		rider.out = Map3DBattleRide.rounded(__world(piece, way.out), radius)
		rider.back = Map3DBattleRide.rounded(__world(piece, way.back), radius)
		rider.out_m = rider.out.get_baked_length()
		rider.back_m = rider.back.get_baked_length()
		rider.to_yaw = Map3DBattleGroups.target_yaw(piece, group)
		rider.from_yaw = group.figure.figure.at.yaw if afresh and group.figure.figure.at != null else rider.to_yaw
		rider.strike_yaw = Map3DUnits.facing_yaw(__turned(piece, way.face))
		rider.strikes = way.strikes
		plan.riders[group.slot] = rider
	var figure := piece.battle.groups[0].figure.build
	plan.gallop = figure.stride_m * Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size) / maxf(figure.clip_s, 0.001)
	plan.least = plan.gallop
	if Map3DBattleCharge.can(piece):
		plan.least = maxf(plan.gallop, Map3DBattleCharge.fit(piece, ride, Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)))
		for slot in plan.ways:  # at spears the rows behind stand close: they keep their lances up
			plan.riders[slot].lowers = not ride.balks or plan.ways[slot].strikes or plan.ways[slot].row == 0
	plan.from_s = (maxf(begins, t) if afresh else begins) + LookTables.number("map3d_charge_horn_lead_s")
	plan.spacing = LookTables.number("map3d_ride_spacing") * field.length
	return plan


## How far before its men `piece`'s spears reach when they are set, world metres: as far as they thrust.
static func __points(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece) -> float:
	var figure := piece.battle.groups[0].figure.build
	return LookTables.all().figure_art(piece.build.model).reach_ahead() * Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)


## Whether `piece` is a block that stands in its battle as drawn.
static func __stands(piece: Map3DPiece) -> bool:
	return piece != null and piece.in_battle() and piece.battle.shape != null and not piece.battle.groups.is_empty()


static func __field(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, foe: Map3DPiece, struck: Map3DPiece,
		battle: Battle, foe_code: String, tactic: String, afresh: bool) -> Map3DBattleRide.Field:
	var field := Map3DBattleRide.Field.new()
	for group in piece.battle.groups:
		var home := __local(piece, Map3DBattleGroups.stand_xz(ctx, piece, group))
		var at := group.figure.figure.at
		field.home[group.slot] = home
		field.from[group.slot] = __local(piece, at.xz) if afresh and at != null else home
		field.rank[group.slot] = group.place.rank
	for group in foe.battle.groups:
		field.front.append(__local(piece, Map3DBattleGroups.stand_xz(ctx, foe, group)))
	for group in struck.battle.groups:
		field.men.append(__local(piece, Map3DBattleGroups.stand_xz(ctx, struck, group)))
	field.parts = __local(piece, Map3DBattleGroups.spot_xz(foe.battle, foe.battle.shape, BlockPlace.new())).x
	field.room = struck.battle.shape.pitch
	field.lane = Map3DBattleGroups.lane_m(ctx)
	# the open sides of the foe, as the rider sees them: for a raid the foe's right first, else the one nearer to his own cell
	var here := __local(piece, foe.battle.centre)
	field.sides = __beside(ctx, piece, battle, foe_code, true)
	field.shut = field.sides.is_empty()
	if field.shut:
		field.sides = [1]
	field.sides.sort_custom(func(a: int, b: int) -> bool:
		if tactic == Map3DBattleRide.RAID:  # round his right, where he has no shield
			return a < b
		var da := absf(here.x + a * field.lane / 2.0)
		var db := absf(here.x + b * field.lane / 2.0)
		return a > b if is_equal_approx(da, db) else da < db)
	var figure := piece.battle.groups[0].figure.build
	var other := struck.battle.groups[0].figure.build
	var k := Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)
	var skin := LookTables.number("map3d_melee_skin_m")
	var art := LookTables.all().figure_art(piece.build.model)
	var hold := Map3DBlock.hold_of(figure, art, skin) * k + Map3DBlock.hold_of(other, LookTables.all().figure_art(struck.build.model), skin) \
		* Map3DBattleGroups.scale_of(ctx, cam, other.reference_height_m, other.size)
	field.reach = Vector2.from_angle(PI / 2.0 - art.bearing()) * hold
	var horse := __horse(ctx, cam, piece)
	field.width = horse.x
	field.length = horse.y
	return field


## How wide and how long a figure of `piece` is drawn, world metres.
static func __horse(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece) -> Vector2:
	var figure := piece.battle.groups[0].figure.build
	return Vector2(figure.bounds_model.size.x, figure.bounds_model.size.z) * Map3DBattleGroups.scale_of(ctx, cam, figure.reference_height_m, figure.size)


## The sides, -1 or 1 as `piece` sees them, on which the cell beside `code`'s in the front line is `empty`, or held.
static func __beside(ctx: Map3DContext, piece: Map3DPiece, battle: Battle, code: String, empty: bool) -> Array[int]:
	var out: Array[int] = []
	var side := Battle.side_of(battle, code)
	var file := int(BattleLines.cell_of(battle, code)["file"])
	var axis := BattleDeployment.axis_of(battle)
	for step: int in [-1, 1]:
		if (BattleLines.holder(battle, side, BattleCells.FRONT, file + step) == "") == empty:
			var beside := BattleCells.centre(ctx.repo, Vector2i.ZERO, axis, side, 0, file + step, 0) - BattleCells.centre(ctx.repo, Vector2i.ZERO, axis, side, 0, file, 0)
			out.append(1 if __across(piece).dot(Vector2(beside)) > 0.0 else -1)
	return out


## What the blocks that horse come at do this frame: worked out when it changes, not on every frame.
static func __make_way(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, riding: Array[Map3DPiece], yielding: Array[Map3DPiece],
		speed: int) -> void:
	var wants: Dictionary[Map3DPiece, int] = {}
	var asides: Dictionary[Map3DPiece, int] = {}
	var near: Array[Map3DPiece] = []
	var braced: Array[Map3DPiece] = []
	var braces := LookTables.number("map3d_ride_braced_s")
	var warned := LookTables.number("map3d_ride_warned_s")
	for piece in riding:
		var ride := piece.battle.ride
		var struck: Map3DPiece = pieces.get(ride.struck) if ride != null else null
		if not __stands(struck):
			continue
		if ride.meets:
			Map3DBattleMeet.step(ride)
			if ride.struck == ride.foe:  # nobody is at home to give way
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
		if ride.t > comes and ride.t < ride.inside.y:
			near.append(piece)
			wants[struck] = wants.get(struck, 0) | OPENS if __opens(ride) else wants.get(struck, 0) + TURNS
	for piece in near:
		if not piece.battle.ride.throws.is_empty():
			Map3DBattleThrow.step(ctx, cam, pieces[piece.battle.ride.struck], piece.battle.ride, speed)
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
	return ride.tactic in ["", "charge"]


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
			look = __look(piece, group, by)
		group.figure.figure.look = look
	Map3DBattleGroups.rouse(piece)


## The hand of `piece` its commander goes to: the one its raiders do not come round.
static func __aside(piece: Map3DPiece, ride: Map3DPiece.Ride) -> int:
	var way := ride.riders[0].out
	var half := way.sample_baked(way.get_baked_length() * 0.5)
	return -1 if (half - piece.battle.centre).dot(__across(piece)) > 0.0 else 1


## The yaw `group`'s man takes when horse of `by` come at his block from elsewhere than its front: about, for a raid,
## or, in an outer file, to the flank they come in on.
static func __look(piece: Map3DPiece, group: Map3DPiece.Group, by: Array[Map3DPiece]) -> float:
	if by.any(func(horse: Map3DPiece) -> bool: return horse.battle.ride.tactic == Map3DBattleRide.RAID):
		return Map3DUnits.facing_yaw(-MapCoords.facing_vector(piece.battle.lay_deg))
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
