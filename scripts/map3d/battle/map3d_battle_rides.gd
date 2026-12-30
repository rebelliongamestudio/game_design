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


## A ride the map shows: the kernel's answer, and the unit they strike, in a raid the one in the line
## behind the foe where there is one.
class Drawn:
	var ride: BattleTacticUse.RideOut
	var struck := ""

	func _init(p_ride: BattleTacticUse.RideOut, p_struck: String) -> void:
		ride = p_ride
		struck = p_struck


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
			__end(piece, pieces)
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
			__end(piece, pieces)  # called off
			ride = null
		if begun and out != null and ride == null and __lay_out(ctx, cam, pieces, battle, code, out, today, t):
			return


## Whom of `riding` (BattleAnswers.riding_out) the map shows riding. A unit that is struck stays to be
## struck: where two ride at each other, those who came to fight ride.
static func drawn_out(battle: Battle, riding: Dictionary[String, BattleTacticUse.RideOut]) -> Dictionary[String, Drawn]:
	var out: Dictionary[String, Drawn] = {}
	var struck := {}
	for code: String in battle.att.units + battle.def.units:
		if not riding.has(code) or struck.has(code):
			continue
		var foe := riding[code].foe
		var to := foe
		if BattleTacticUse.of(battle, code) == Map3DBattleRide.RAID:
			var behind := BattleLines.holder(battle, Battle.side_of(battle, foe), BattleCells.SECOND, int(BattleLines.cell_of(battle, foe)["file"]))
			if behind != "" and not out.has(behind):
				to = behind
		if not out.has(to):
			out[code] = Drawn.new(riding[code], to)
			struck[to] = true
	return out


static func __end(piece: Map3DPiece, pieces: Dictionary) -> void:
	var struck: Map3DPiece = pieces.get(piece.battle.ride.struck)
	if struck != null and struck.in_battle() and struck.battle.groups.any(func(group: Map3DPiece.Group) -> bool:
			return group.figure.figure.thrown in piece.battle.ride.throws.values()):
		Map3DBattleThrow.release(struck, true)  # nobody is left to say when they get up
	for rider in piece.battle.ride.riders:
		rider.man.figure.rider = null
	piece.battle.ride = null
	Map3DBattleGroups.rouse(piece)


## Whether `code`'s ride of the day was laid out.
static func __lay_out(ctx: Map3DContext, cam: Map3DCameraView, pieces: Dictionary, battle: Battle, code: String, out: Drawn,
		today: int, t: float) -> bool:
	var piece: Map3DPiece = pieces[code]
	var foe := out.ride.foe
	var struck := out.struck
	var tactic := BattleTacticUse.of(battle, code)
	if not __stands(pieces.get(struck)):
		struck = foe
	if not __stands(piece) or not __stands(pieces.get(foe)):
		return false  # not placed yet, or he cannot be seen: nobody is shown riding at nothing
	var day_s := LookTables.number("time_day_seconds")
	var begins := LookTables.number("map3d_ride_begins_share") * day_s
	var ends := LookTables.number("map3d_ride_ends_share") * day_s
	if t >= ends:
		return false
	var afresh := t <= begins + LookTables.number("map3d_ride_turn_s")  # else the day was joined part-way: he rides from his place
	var field := __field(ctx, cam, piece, pieces[foe], pieces[struck], battle, foe, tactic, afresh)
	var ride := Map3DPiece.Ride.new()
	ride.day = today
	ride.foe = foe
	ride.struck = struck
	ride.tactic = tactic
	ride.t = t
	ride.balks = out.ride.into_spears and Map3DBattleBrace.can(pieces[foe])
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
	var spacing := LookTables.number("map3d_ride_spacing") * field.length
	if ride.balks:
		Map3DBattleRide.time(ride, riders, ways, from_s, ends, gallop, least, spacing,
			LookTables.number("map3d_ride_turn_s"), LookTables.number("map3d_ride_strike_min_s"), LookTables.number("map3d_ride_strike_max_s"))
	else:
		Map3DBattleRide.time_through(ride, riders, ways, from_s, ends, gallop, least, spacing, LookTables.number("map3d_ride_turn_s"))
	ride.riders.assign(riders.values())
	ride.aside = __aside(pieces[struck], ride)
	if not ride.balks:
		var places: Dictionary[int, Vector2] = {}
		for group in (pieces[struck] as Map3DPiece).battle.groups:
			places[group.slot] = __local(piece, Map3DBattleGroups.stand_xz(ctx, pieces[struck], group))
		Map3DBattleThrow.lay_out(ride, pieces[struck], places, field, __across(piece), MapCoords.facing_vector(piece.battle.lay_deg))
		if not ride.throws.is_empty():  # the men they knock down have until then to get up
			ride.ends = maxf(ends, LookTables.number("map3d_down_ends_share") * day_s)
	piece.battle.ride = ride
	for rider in ride.riders:
		Map3DBattleGroups.ride_off(rider)
	return true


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
		if not __stands(struck):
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
