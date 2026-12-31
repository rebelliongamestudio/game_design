class_name Map3DUnitWalk
extends RefCounted
## Where each regiment's piece is drawn and how it is turned (Map3DLayerUnits'
## walking): the day's march it walks along (Map3DDayMarch), the way it
## last advanced, the yaw it turns toward and the yaw it is at, and its seat on
## the ground. It owns those; the units layer asks it each frame and on every
## placing. View-only: nothing reaches the kernel.

const LATEST := 0.8  ## the latest share of a day a besieger sets off for his post at

## code -> where its piece is DRAWN, world XZ.
var _shown_xz: Dictionary[String, Vector2] = {}
## code -> the way it last ADVANCED.
var _track: Dictionary[String, Map3DTrack] = {}
var _want_yaw: Dictionary = {}  ## code -> the yaw it turns toward
var _yaw: Dictionary = {}  ## code -> the yaw it is at
var _days: Dictionary[String, Map3DDayMarch] = {}  ## code -> its day's march
var _stands := Map3DUnitStands.new()
var posts := Map3DSiegePosts.new()  ## where the besiegers of a town stand instead of on their stands
var _unsettled: Array[String] = []  ## the pieces placed before the open ground was known
var _owed: Array[String] = []  ## the pieces whose new day is still to be reckoned, the nearest first


## Where each piece is drawn, {code: world XZ}.
func shown_positions() -> Dictionary: return _shown_xz
func has_position(code: String) -> bool: return _shown_xz.has(code)
func position_of(code: String, fallback := Vector2.ZERO) -> Vector2: return _shown_xz.get(code, fallback)
## Where it will be at the `share` of the day it walks.
func place_at(code: String, share: float) -> Vector2:
	return _days[code].at(share) if _days.has(code) else position_of(code)
## Draw `code`'s piece at `xz` (a new piece, a ghost, a piece out of its battle).
func put(code: String, xz: Vector2) -> void: _shown_xz[code] = xz
func yaw_of(code: String) -> float: return float(_yaw.get(code, 0.0))
func wanted_yaw_of(code: String) -> float: return float(_want_yaw.get(code, 0.0))
func yaws() -> Dictionary: return _yaw
## Whether `code` walks its day's march now (a day known for it, on a running clock).
func walking(ctx: Map3DContext, game: Map3DGameView, code: String) -> bool:
	return marching(game, code) and game.clock_speed() > 0
func has_day(code: String) -> bool: return _days.has(code)
## Whether `code` is on the march today, the clock running or not.
func marching(game: Map3DGameView, code: String) -> bool:
	return _days.has(code) and _days[code].walks(game.share_of(_days[code].day))


## The state moved: the `codes`' pieces want their day of it, which `next_owed` hands out one at a time,
## the pieces nearest to `at` first. Until its turn comes a piece walks on in the day it has.
func owe(codes: Array, at: Vector2) -> void:
	_owed.assign(codes)
	_owed.sort_custom(func(a: String, b: String) -> bool:
		return position_of(a).distance_squared_to(at) < position_of(b).distance_squared_to(at))


## The next piece whose day is to be reckoned, no longer owed; "" when none is left.
func next_owed() -> String:
	return "" if _owed.is_empty() else _owed.pop_front()


func owes(code: String) -> bool:
	return _owed.has(code)


## `code`'s day, if it is still owed, is the next to be reckoned.
func hurry(code: String) -> void:
	if owes(code):
		_owed.erase(code)
		_owed.push_front(code)


## Forget where every piece stood (a review tool lays them afresh).
func reset() -> void:
	for kept: Dictionary in [_shown_xz, _track, _want_yaw, _yaw, _days]:
		kept.clear()
	_owed.clear()


## Forget all kept about `code` (its piece was freed).
func forget(code: String) -> void:
	for kept: Dictionary in [_shown_xz, _track, _want_yaw, _yaw, _days]:
		kept.erase(code)
	_owed.erase(code)
	_stands.forget(code)
	posts.leave(code)


## Where the KERNEL has a regiment today, world XZ.
static func target_xz(ctx: Map3DContext, game: Map3DGameView, code: String) -> Vector2:
	return ctx.to_world(game.units.position_of(code))


## Asks for the open ground units stand on (Map3DUnitStands); once it is there the pieces that march
## nowhere are put on their stands, one a call, the pieces shown or not: a search takes its time.
## The code of the one moved, "" for none.
func find_ground(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, pieces: Dictionary, road_step: float) -> String:
	if _stands.seek(ctx, road_step):
		_unsettled.assign(pieces.keys())
	while not _unsettled.is_empty():
		var code: String = _unsettled.pop_back()
		var piece: Map3DPiece = pieces.get(code)
		if piece != null and not piece.in_battle() and _days.has(code) and _days[code].stands:
			_days.erase(code)
			settle(ctx, cam, game, code, piece)
			return code
	return ""


## Whether the open ground is known, which a camp waits for.
func knows_ground() -> bool: return _stands.known()
## Where a camp known as `key`, whose site is `place` (world XZ), stands with `room` metres round it.
func camp_stand(ctx: Map3DContext, key: String, place: Vector2, room: float) -> Vector2: return _stands.of(ctx, key, place, room)
## Takes the open ground `room` metres round `place` (world XZ) for `key`; false where it is not open.
func claim_stand(ctx: Map3DContext, key: String, place: Vector2, room: float) -> bool: return _stands.claim(ctx, key, place, room)
## The same for the several `spots` of one thing, the first of them its middle, with as many `rooms`.
func claim_stands(ctx: Map3DContext, key: String, spots: PackedVector2Array, rooms: PackedFloat64Array) -> bool: return _stands.claim_all(ctx, key, spots, rooms)
## Whether no house, road or river lies between `a` and `b` (world XZ).
func open_way(a: Vector2, b: Vector2) -> bool: return _stands.open_way(a, b)
## The ground `key`, a unit, a camp or an engine, stood on is free again.
func leave_stand(key: String) -> void: _stands.forget(key)


## `code`'s piece is put where it stands now that its regiment moved into its camp, `at` world XZ, or out of it
## (INF); true when it was not so before. One on the march walks on.
func rehome(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece, at: Vector2) -> bool:
	if piece.seat.home == at:
		return false
	piece.seat.home = at
	if not piece.in_battle() and (not _days.has(code) or _days[code].stands):
		_days.erase(code)
		settle(ctx, cam, game, code, piece)
	return true


## The sieges the crown knows of. The regiments that came to one, or left it, walk from where they are drawn to their
## post, or to their stand; returns them.
func apply_rings(ctx: Map3DContext, rings: Array[BattleMapView.Ring]) -> Array[String]:
	var changed := posts.apply_rings(ctx, rings)
	for code in changed:
		if _days.has(code):
			_days[code].key = []
	return changed


## Draw `code`'s new piece where it stands: its place, or, marching nowhere, its stand by it.
func settle(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece) -> void:
	put(code, target_xz(ctx, game, code))
	if not piece.in_battle():
		var day := day_of(ctx, cam, game, code, piece)
		if day.stands:
			var track := Map3DTrack.new(position_of(code))
			track.advance(day.to)
			if track.heading != Vector2.ZERO:
				_track[code] = track
				_yaw.erase(code)  # it stands so, it does not turn there
			put(code, day.to)
			day.from = day.to


## A piece's day's march (Map3DDayMarch.of), remade when its row, the day or the couriers turn,
## but not while a day settles, nor before its turn (`owe`) unless the day it has is older than
## yesterday. One that marches nowhere goes to its stand (`stands`).
func day_of(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece) -> Map3DDayMarch:
	if _days.has(code) and (game.settling() or (owes(code) and game.time.today() - _days[code].day <= 1)):
		return _days[code]
	var key := game.units.march_key(code)
	# a foe gone out of sight while his piece still stands walks the day he had: where he is now nobody saw
	if not _days.has(code) or (_days[code].key != key and game.units.has(code)):
		var here := target_xz(ctx, game, code)
		var day := Map3DDayMarch.of(ctx.repo, game.units, code, ctx.meta, here, _shown_xz.get(code, here),
			game.march_share())
		day.key = key
		day.day = game.time.today()
		day.stands = day.to.distance_to(here) < 0.5
		_days[code] = day
		__fall_in(game, code, piece)
		if day.stands:
			day.stand_on(_stand(ctx, cam, game, code, piece, here))
			if posts.besieges(code):  # it walks there from where it is drawn, in what is left of the day
				day.from = _shown_xz.get(code, here)
				day.starts = clampf(game.march_share(), 0.0, LATEST)
		else:
			_stands.forget(code)
			posts.leave(code)
	return _days[code]


## `code`'s men take the places they stand in: in ranks before a besieged town and on guard under a garrison order,
## else in their crowd (Map3DMarchMen.fall_in).
func __fall_in(game: Map3DGameView, code: String, piece: Map3DPiece) -> void:
	if piece.in_battle():
		return
	var guards := _days[code].stands and __guards(game, code, piece)
	var ranks := guards or _days[code].stands and posts.besieges(code)
	if piece.build.drawn_up != ranks or piece.build.on_guard != guards:
		Map3DMarchMen.fall_in(piece, code, ranks, guards)


## Whether `code` is a foot unit under a garrison order, of as many ranks as stand on guard, and in no camp.
static func __guards(game: Map3DGameView, code: String, piece: Map3DPiece) -> bool:
	return piece.seat.home == Vector2.INF and Map3DFormation.deep_of(piece.build.figures) >= Map3DTables.all().guard_deep() \
		and Map3DUnitGuard.can(piece.build.model) and game.units.order_of(code) == ArmySystem.ORDER_GARRISON


## A hidden piece made ready to be shown: its day and its seat, unless it has today's already.
func ready_ahead(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece) -> void:
	var known: Map3DDayMarch = _days.get(code)
	if day_of(ctx, cam, game, code, piece) != known or piece.seat.key.is_empty():
		seat(ctx, cam, game, code, piece)


## One frame of a marching piece: along its day, and its pace (the turn and its
## men's steps follow in turn_piece, after the action is synced). `place` re-seats
## the piece; true when it moved along its march (the HUD redraws).
func step_piece(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece, delta: float, place: Callable) -> bool:
	var repo := ctx.repo
	var moved := false
	var now := _shown_xz[code]
	var day := day_of(ctx, cam, game, code, piece)
	var share := game.share_of(day.day)
	var want := day.at(share)
	var walks := day.walks(share) and game.clock_speed() > 0
	if walks:
		Map3DMarchMen.set_off(piece, code)
	if now != want:
		_shown_xz[code] = want
		if not _track.has(code):
			_track[code] = Map3DTrack.new(now)
		Map3DUnitTurn.follow(piece, _track[code], want, day, share, walks)
		place.call(code, piece)
		moved = true
	Map3DUnitRig.keep_pace(piece, day, share, game.clock_speed(), code, delta)
	return moved


## The turn after the action is synced: a facing set at the day's end turns the
## piece without a camera move; a visible piece turns toward its wanted yaw.
func turn_piece(ctx: Map3DContext, game: Map3DGameView, code: String, piece: Map3DPiece, delta: float, turn_deg_per_s: float,
		place: Callable) -> void:
	var repo := ctx.repo
	var node := piece.build.node
	var walks := walking(ctx, game, code)
	var facing := __front(game, code)
	if facing != Vector2.ZERO:
		_want_yaw[code] = Map3DUnits.facing_yaw(facing, piece.build.stand_deg)
	if node.visible and (float(_yaw.get(code, 0.0)) != float(_want_yaw.get(code, 0.0)) or Map3DUnitTurn.turning(piece)):
		var from := float(_yaw.get(code, 0.0))
		var to := float(_want_yaw.get(code, 0.0))
		if piece.build.on_guard and game.clock_speed() > 0:
			Map3DMarchMen.set_off(piece, code)  # in ranks each man takes his place anew
		if piece.lag.men.is_empty():
			_yaw[code] = Map3DUnitTurn.turn(repo, piece, from, to, delta, deg_to_rad(turn_deg_per_s), walks or piece.rally != null)
		else:  # its men are on their feet: they turn themselves
			Map3DUnitTurn.stop(piece)
			_yaw[code] = Map3DMarchMen.turn_places(piece, from, to,
				_days[code].speed(LookTables.number("time_day_seconds"), game.clock_speed()) if walks else 0.0, delta, game.clock_speed())
		place.call(code, piece)  # re-seated: a long piece turned across a slope meets other ground
	Map3DRally.step(repo, piece, code, delta, ctx.height_at)  # its men walking out of a battle
	Map3DMarchMen.step(piece, code, delta, game.clock_speed(), walks, ctx.height_at)


## Keeps `k`, the camera's scale `piece` is drawn at, on its seat (`camp_scale`): a marching
## piece's from `seat`, a battle block's from Map3DBattleGroups.place. Its camp and its rider read it.
static func size_seat(piece: Map3DPiece, k: float) -> void:
	piece.seat.camp_scale = k


## The scale a piece outside a battle is drawn at.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece) -> float:
	var repo := ctx.repo
	var ref_m := Map3DGeometry.distance_for_bar(repo, ctx.meta, LookTables.number("map3d_zoom_start_scale"), cam.view_size.y)
	return Map3DUnits.scale_for(LookTables.number("map3d_fov_deg"), cam.view_size.y, ref_m,
		piece.build.height_m, piece.build.size * LookTables.number("map3d_piece_size"))


## Where `code`, marching nowhere from its place `here`, is drawn (Map3DUnitStands). Off its place it
## faces the way it walked there, out of the town, unless it holds a front. One in its camp is where that is.
func _stand(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece, here: Vector2) -> Vector2:
	if piece.seat.home != Vector2.INF:
		return piece.seat.home
	var rider := Map3DCommanderRider.of_piece(piece)
	var k := scale_of(ctx, cam, piece)
	var held := game.units.facing_of(code)
	var ahead := func(at: Vector2) -> Vector2:
		var heading := held
		if heading == Vector2.ZERO:
			heading = at - here if at != here else Map3DUnitRig.heading_for(game.units, code, __advanced(code))
		var yaw := Map3DUnits.facing_yaw(heading, piece.build.stand_deg)
		return Vector2(-sin(yaw), -cos(yaw))
	var lead := piece.build.extent.y * k + rider.lead_ahead_m() if rider != null else 0.0
	var lead_room := rider.reach_m() if rider != null else 0.0
	if posts.besieges(code) and _stands.known():
		var post := posts.stand(ctx, _stands, code, here, _shown_xz.get(code, here), piece.build.half_w_m * k, lead, lead_room)
		if post != Vector2.INF:
			return post
	return _stands.of(ctx, code, here, piece.build.half_w_m * k, lead, lead_room, ahead)


## The front `code` holds: at its post before a besieged town the town, else what the kernel says; ZERO for none.
func __front(game: Map3DGameView, code: String) -> Vector2:
	var post := posts.post_of(code)
	if post == null:
		return game.units.facing_of(code)
	return post.facing if position_of(code).distance_to(post.at) < 0.5 else Vector2.ZERO


## Stand a marching piece where it is SHOWN, at the camera's scale, facing its
## way, SEATED on its footprint (Map3DUnits.seat), so no part of a figure sinks into the slope.
## Its scale is kept on the piece (`camp_scale`).
func seat(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, code: String, piece: Map3DPiece) -> void:
	if piece.seat.key.is_empty() and _days.has(code):
		__fall_in(game, code, piece)  # built anew in the middle of its day
	var xz := _shown_xz[code]
	var k := scale_of(ctx, cam, piece)
	size_seat(piece, k)
	var heading := __front(game, code)
	if heading == Vector2.ZERO:
		heading = Map3DUnitRig.heading_for(game.units, code, __advanced(code))
	_want_yaw[code] = Map3DUnits.facing_yaw(heading, piece.build.stand_deg)
	_yaw[code] = _yaw.get(code, _want_yaw[code])
	var yaw := float(_yaw[code])
	if piece.seat.key != [xz, yaw, k]:  # a pan moves none of it: seated once per stand
		piece.seat.key = [xz, yaw, k]
		Map3DUnitRig.seat(ctx.height_at, piece, xz, yaw, k)
		Map3DRally.lay(piece, ctx.height_at)


## Whether `code`'s piece stands with nothing left to do until the state moves: no march today, no
## figure still on its feet, turning, rallying or held for a footfall, and it faces its way (a hidden
## one turns when it is shown).
func at_rest(code: String, piece: Map3DPiece) -> bool:
	var day: Map3DDayMarch = _days.get(code)
	return day != null and not day.goes() and _shown_xz[code] == day.to \
		and piece.lag.men.is_empty() and Map3DUnitGuard.settled(piece) and piece.clip.action != Map3DLayerUnits.MARCH and piece.turn == null and piece.rally == null and not piece.clip.settling \
		and (not piece.build.node.visible or float(_yaw.get(code, 0.0)) == float(_want_yaw.get(code, 0.0)))


## The way `code` last advanced, ZERO for one that never moved.
func __advanced(code: String) -> Vector2:
	return _track[code].heading if _track.has(code) else Vector2.ZERO


## A battle piece faces its front: its yaw follows the battle's facing.
func face_front(code: String, piece: Map3DPiece) -> void:
	_yaw[code] = Map3DUnits.facing_yaw(MapCoords.facing_vector(piece.battle.facing_deg))
