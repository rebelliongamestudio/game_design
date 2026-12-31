@tool
class_name Map3DLayerUnits
extends Node3D
## Admitted regiments: one animated GLB per configured fit group (at most ten);
## in a battle, the unit's block (Map3DBattleGroups).
## Each figure has its own AnimationPlayer; the view hides them in symbol mode.
## Fixed miniature world size, facing, seating and hit boxes belong to Map3DUnits.
## Uses Map3DContext; never reads the session (a test scans).

## The camps, the siege engines or the besiegers' tents stand elsewhere: their trodden ground, spots of (x, z, half width) (the grass keeps off it).
signal camps_stood(spots: PackedVector3Array)
## What the besiegers have done to the towns' walls, by town: all of them (Map3DSiegeWays).
signal assaulted(towns: Dictionary[String, Map3DTownAssault])

@export var preview := false: set = set_preview  ## the regiments from the pack alone

const GARRISON := "GARRISON"
const STANDBY := "STANDBY"
const MARCH := "MARCH"
## The tables of sounds and effects the figures' first step reads.
const ART: Array[String] = [GameArt.UNIT_SOUNDS, GameArt.UNIT_SETTLE_SOUNDS, GameArt.UNIT_IMPACT_SOUNDS, GameArt.CHARGE_SOUNDS,
	GameArt.VOLLEY_SOUNDS, GameArt.PARLEY_SOUNDS, GameArt.IMPACT_BURSTS]

## Figure spacing, × a figure's footprint.
@export var formation_gap := 1.6
@export var figure_footprint_gap := 1.6  ## legacy serialized setting: no effect
## Degrees a second a piece turns (instant turning read as a glitch).
@export var turn_deg_per_s := 220.0
## The scouting fan of a marching crown unit (Map3DUnitScout): the polar grid's
## rings and spokes, and its metres over the ground.
@export var scout_rings := 6
@export var scout_spokes := 24
@export var scout_lift_m := 4.0
@export var national_standard: PackedScene
@export var realm_flags: ArtTable
@export var battle_refusal_flag: PackedScene
@export var battle_herald: PackedScene
@export var battle_signal_height_ratio := 1.0
@export var battle_signal_gap := 1.5
const BattleGroupsView := preload("res://scripts/map3d/battle/map3d_battle_groups.gd")
var _battle := Map3DBattleSignals.new()
var _scouts := Map3DUnitScout.new()  ## the fans of the marching crown units
var fires := Map3DUnitFires.new()  ## the torches and campfires by night; the Fires layer casts their light
var _camps := Map3DUnitCamps.new()  ## the camps, those the regiments live in and those left standing
var _engines := Map3DSiegeEngines.new()  ## the siege engines before the besieged towns
var _ways := Map3DSiegeWays.new()  ## the sides the besieged towns are gone at from
var _tents := Map3DSiegeTents.new()  ## the tents behind the besiegers' ranks
var _sound := Map3DUnitSound.new()  ## the marching pieces' loops
var __charge_sound := Map3DChargeSound.new()  ## and what a charge sounds like
## How solid a GHOST's figures stand,
## 1 opaque — see-through as a courier's fading piece (Map3DCourierRide.apply).
@export_range(0.0, 1.0) var ghost_alpha := 0.35

var ctx: Map3DContext
## The camera this part reads (Map3DCameraView), given at bind.
var cam: Map3DCameraView
## The game this part draws (Map3DGameView), given at bind.
var game: Map3DGameView
## The graphics tier the camps' road clearance is sampled at (Map3DQualityView); unset at bind: high's.
var qual: Map3DQualityView
## How the map shows itself (Map3DView's): symbols far out.
var mode := Map3DDisplayMode.new()
## Whether the pieces show; Map3DView sets it from set_military.
var shown := false
## Hidden, with the camera so near that a zoom in would soon show the pieces: they follow the state all the same.
var soon := false
## The pieces' following of a moved state, first the cut of who is drawn, then a piece a step: the
## [state, revision] they follow, and whether the cut is still to be made for it.
var __recut := FrameWork.new(FrameWork.For.DAY, __recut_step)
var __follow := FrameWork.new(FrameWork.For.DAY, __follow_step)
var __followed: Array = []
var __cut_due := false
## The parts, each owning its state: the pieces and the drawn set, where each
## stands and turns, what it plays; the front ranks' duels.
var _build := Map3DUnitBuild.new()
var _walk := Map3DUnitWalk.new()
var _act := Map3DUnitAction.new()
var _duels := Map3DDuelDriver.new()  ## the front ranks' duels
## code -> the piece's box on screen, design px. What a click hits.
var _poses := Map3DPoses.new()  ## how often each figure is posed
var _rects: Dictionary = {}
var _unboxed: Dictionary = {}  ## the battle pieces whose boxes are owed (screen_rects)
var _placed_size := Vector2.ZERO  ## the view's size the pieces were placed for
## The pieces that stand with nothing left to do, {code: true}: `step` passes them by until the
## kernel's state moves (`_rest_of`) and their turn for it comes, they are placed anew or they come
## into view.
var _resting: Dictionary = {}
var _rest_of: Array = []  ## the [state, revision] _resting holds for
var _selected: Array = []  ## the selected codes: their pieces glow (Map3DUnitGlow)
var _moves := 0
var __stands := 0  ## stands()
var __fought := false  ## whether a piece stood in a battle at the last step
var __fans_of: Array = []  ## what the scouting fans were last cut from
var _marks: Map3DTacticMarks  ## a tactic's places, laid while the player points at it
var foe_marks := Map3DFoeMarks.new()  ## the foes a unit may be set to face, ringed while he chooses
var duel_show := Map3DDuelShow.new()  ## the champions' duel before a battle; Map3DInput hands it a click
var envoy_show := Map3DEnvoyShow.new()  ## the envoys who meet between the lines before it
var rite_show := Map3DRiteShow.new()  ## the king's rite before it, as the commander performs it


func _init() -> void:
	_build.parent = self
	_build.walk = _walk
	_build.duels = _duels
	_build.piece_ready.connect(_sync_action)
	_build.dropped.connect(_forget)


func apply_snapshot(snapshot: Map3DSnapshot) -> void:
	_camps.apply_snapshot(snapshot)
	__followed = []  # the next step has every piece placed again

## Map3DView.weigh_tactics.
func weigh(weighed: Dictionary, pointed: Dictionary) -> void:
	if game == null:
		return
	if game.weighed != weighed:
		game.weighed = weighed.duplicate()
		if game.state() != null:   # none between two reigns
			refresh()
	if _marks == null:
		_marks = Map3DTacticMarks.new()
		add_child(_marks)  # no owner: never saved into the authored scene
	_marks.lay(ctx, cam, _build.pieces.get(String(pointed.get("unit", ""))), String(pointed.get("tactic", "")))


## Map3DView.aim_foes.
func aim_foes(foes: Array[String], chosen: String) -> void:
	foe_marks.aim(foes, chosen)
	if ctx != null:
		foe_marks.lay(ctx, _build.pieces)


## A piece in no battle, before or now, does what it did: `step` gives it what is next once it has its day.
func apply_battle_snapshot(snapshot: BattleMapView) -> void:
	var did := {}
	for code: String in _build.live:
		did[code] = _battle.action_of(code)
	_battle.apply_snapshot(snapshot)
	_engines.apply_rings(snapshot.sieges)
	_ways.apply_rings(snapshot.sieges, snapshot.breached)
	_camps.apply_rings(snapshot.sieges)
	if ctx != null:
		for code in _walk.apply_rings(ctx, snapshot.sieges):
			_resting.erase(code)
	for code: String in _build.live:
		if _build.pieces[code].in_battle() or did[code] != _battle.action_of(code):
			_resting.erase(code)
			_sync_action(code)
	_sync_battle_signals()
	duel_show.apply(snapshot.duel_shows, _build.pieces)
	envoy_show.apply(snapshot.envoy_shows, _build.pieces)
	rite_show.apply(snapshot.rite_shows, _build.pieces)


## The ground its marching feet sound on.
func hear(ground: Map3DDustGround) -> void: _sound.ground = ground


func bind(p_ctx: Map3DContext, p_cam: Map3DCameraView, p_game: Map3DGameView, p_qual: Map3DQualityView = null) -> void:
	ctx = p_ctx
	cam = p_cam
	_build.cam = p_cam
	game = p_game
	qual = p_qual if p_qual != null else Map3DQualityView.new(p_ctx.repo)
	_scouts.ground_of(ctx.terrain, float(ctx.meta.get("sea_y", 0.0)), scout_lift_m)
	duel_show.bind(ctx, cam, _duels)
	if duel_show.get_parent() == null:
		add_child(duel_show)  # no owner: never saved into the authored scene
	envoy_show.bind(ctx, cam, realm_flags)
	if envoy_show.get_parent() == null:
		add_child(envoy_show)
	rite_show.bind(ctx, cam, realm_flags, turn_deg_per_s)
	if rite_show.get_parent() == null:
		add_child(rite_show)
	if foe_marks.get_parent() == null:
		add_child(foe_marks)
	if not cam.camera_moved.is_connected(_on_camera_moved):
		cam.camera_moved.connect(_on_camera_moved)
	for table: String in ART:
		GameArt.table(table)  # read with the map, not in the frame that first shows the figures


## Shown or hidden (built on the first showing, then only hidden).
func set_shown(on: bool) -> void:
	shown = on
	visible = on
	stir()
	if on: refresh()
	else:  # hidden: nothing to click, nothing heard
		_rects.clear()
		_unboxed.clear()
		_sound.silence()
		__charge_sound.silence()
		_scouts.clear()
		for piece: Map3DPiece in _build.pieces.values(): Map3DUnits.show_piece(piece, false)


func set_preview(on: bool) -> void:
	preview = on
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if on:
		preview_build(Map3DPreview.context_for(self))
	else:
		_build.pieces.clear()
		Map3DPreview.clear_generated(self)
	Map3DPreview.sync_viewport(self)


func preview_build(p_ctx: Map3DContext) -> void:
	bind(p_ctx, p_ctx.cam, p_ctx.game)
	Map3DPreview.prepare(self, p_ctx)
	if p_ctx.meta.is_empty():
		return
	shown = true
	visible = true
	refresh()


## Has the pieces follow the state when it moved. Until they have, they walk on in the day they know.
func __follow_state() -> void:
	var now := [game.state(), game.revision()]
	__cut_due = Map3DUnitBuild.roster_key(game) != _build.roster_was
	if now[0] == null:
		refresh()  # between two reigns nobody is drawn
		return
	if now == __followed and (not __cut_due or __recut.pending):
		return
	__followed = now
	__recut.what_for = FrameWork.For.DAY if shown else FrameWork.For.AHEAD
	__follow.what_for = __recut.what_for
	if __cut_due:  # first who is drawn, then their days: the days in hand would keep the cut from its turn
		__follow.drop()
	__owe_days()
	if __cut_due:
		FrameShare.soon(ctx.share, __recut)


## The pieces outside a battle want the state's day, one after the other.
func __owe_days() -> void:
	_walk.owe(_build.live.filter(func(code: String) -> bool: return not _build.pieces[code].in_battle()), cam.target)
	if not __cut_due:
		FrameShare.soon(ctx.share, __follow)


## Whether the pieces can be stood; when they cannot, the next step begins anew.
func __can_follow() -> bool:
	if game.state() == null or cam.camera == null or not is_inside_tree():
		__followed = []
		return false
	return true


## The new pieces are made, one a step; then who is drawn is cut, the battles' blocks with it, so that all of a
## battle change in one frame; the others follow (__follow_step). A day that has begun to settle meanwhile is not
## cut half done: `step` begins anew after it, and the pieces made wait.
func __recut_step() -> bool:
	if not __can_follow():
		return true
	if game.settling():
		__followed = []
		return true
	__hand_look()
	if not _build.ready_next(ctx, game):
		return false
	__cut()
	__owe_days()
	if shown:
		for code: String in _build.live:
			if _build.pieces[code].in_battle():
				_place(code, _build.pieces[code])
		BattleGroupsView.set_off_together(game.battles.fought(), _build.pieces)
	return true


## The next piece gets its day and its place. A hidden one gets them too, so that the frame which
## shows it has only to put it on the screen.
func __follow_step() -> bool:
	if not __can_follow():
		return true
	var next := _walk.next_owed()
	var piece: Map3DPiece = _build.pieces.get(next)
	if piece != null and not piece.in_battle():
		if shown:
			_walk.day_of(ctx, cam, game, next, piece)
			_place(next, piece)
		else:
			_walk.ready_ahead(ctx, cam, game, next, piece)
	if next == "":
		_duels.volleys.make_node(_build.pieces)
	return next == ""


## The camera moved: no piece does, only where it lies on screen. The drawn set is `step`'s to re-cut.
func _on_camera_moved() -> void:
	if not _placeable():
		return
	if _build.roster_was.is_empty() or _placed_size != cam.view_size:  # a piece's size is the view's
		refresh()
		return
	for code: String in _build.live: _box(code, _build.pieces[code])


## Whether pieces can be placed: shown, bound, and in the tree (a view handed between screens is not: the title's).
func _placeable() -> bool: return ctx != null and shown and cam.camera != null and is_inside_tree()


## Every piece placed (never turned by the camera); the drawn SET re-cut only when the state it reads moved.
func refresh() -> void:
	if not _placeable():
		return
	__cut()
	_placed_size = cam.view_size
	_rects.clear()
	_unboxed.clear()
	for code: String in _build.live: _place(code, _build.pieces[code])
	BattleGroupsView.set_off_together(game.battles.fought(), _build.pieces)


## The pieces to draw cut anew when the state they read moved; true when it did.
func __cut() -> bool:
	__hand_look()
	__cut_due = false
	return _build.recut(ctx, game)


## The layer's look (its exports, edited on the node) for the pieces it builds.
func __hand_look() -> void:
	_build.formation_gap = formation_gap
	_build.ghost_alpha = ghost_alpha
	_build.realm_flags = realm_flags
	_build.national_standard = national_standard


## A freed piece: its held halt, its fan, its box and where it stood are forgotten.
func _forget(code: String, piece: Map3DPiece) -> void:
	_act.settle.cancel(code, piece)
	_scouts.drop(code)
	_rects.erase(code)
	_unboxed.erase(code)
	_resting.erase(code)
	_walk.forget(code)
	stir()


## Stand one piece: a battle's figures where its groups stand, a marching
## piece seated where it is drawn (Map3DUnitWalk.seat); then its box and glow.
func _place(code: String, piece: Map3DPiece) -> void:
	_resting.erase(code)
	stir()
	if piece.in_battle():
		var back := MapCoords.facing_vector(piece.battle.lay_deg) * BattleGroupsView.set_back(ctx, cam, piece, _ahead_of(code))
		BattleGroupsView.stand_on(piece, Map3DUnitWalk.target_xz(ctx, game, code) - back)
		BattleGroupsView.place(ctx, cam, piece, _walk.position_of(code), _selected.has(code))
		_walk.face_front(code, piece)
		_box(code, piece)
		return
	_walk.seat(ctx, cam, game, code, piece)
	_box(code, piece)
	Map3DUnitGlow.place(ctx.height_at, piece, _selected.has(code), piece.seat.camp_scale)


## The piece of the friend whose cell lies before `code`'s in its file; null with none.
func _ahead_of(code: String) -> Map3DPiece:
	var stand := game.battles.stand_of(code)
	return _build.pieces.get(stand.ahead) if stand != null and stand.ahead != "" else null


## Where a placed piece lies on screen: hidden behind the camera, its clips frozen off the view's
## edge (its scouting fan and its sound are not). A battle's figures are boxed when asked for.
func _box(code: String, piece: Map3DPiece) -> void:
	_rects.erase(code)
	if piece.in_battle():
		_unboxed[code] = true
		return
	var home := _camps.home_of(code)
	if home != null:  # its men are in it: the camp is what is seen, and clicked
		if piece.build.node.visible:
			show_piece(piece, false)
			stir()
		if not cam.camera.is_position_behind(home.ground()):
			_rects[code] = Map3DUnits.screen_box(cam.camera, home.ground(), home.high(), home.reach() * 0.9, cam.viewport_px_scale())
		return
	var ground := piece.seat.ground
	if cam.camera.is_position_behind(ground) or _inside(piece):
		if piece.build.node.visible:
			stir()
		show_piece(piece, false)
		return
	if not piece.build.node.visible:
		_resting.erase(code)  # a hidden piece did not turn
		stir()
	var k := piece.seat.camp_scale
	var box := Map3DUnits.screen_box(cam.camera, ground, piece.build.height_m * k,
		piece.build.half_w_m * k, cam.viewport_px_scale())
	show_piece(piece, true, Rect2(Vector2.ZERO, cam.view_size).grow(LookTables.number("map_army_pick_px")).intersects(box))
	_rects[code] = box


## Whether the camera is so near `piece`, or its commander, that it would look out of his body.
## The piece it looks at is always drawn.
func _inside(piece: Map3DPiece) -> bool:
	var high := piece.build.height_m * piece.seat.camp_scale
	if Vector2(piece.seat.ground.x, piece.seat.ground.z).distance_to(cam.target) < high * 0.5:
		return false
	var eye := cam.camera.global_position - Vector3.UP * high * 0.5
	var rider := Map3DCommanderRider.of_piece(piece)
	var near := eye.distance_to(piece.seat.ground)
	if rider != null:
		near = minf(near, eye.distance_to(rider.global_position))
	return near < high * LookTables.number("map3d_piece_near")


## Per FRAME: draw every piece where the day's share has it on its march
## (Map3DUnitWalk), turned the way it last advanced; true when one moved (the HUD redraws).
func step(delta: float) -> bool:
	if ctx == null:
		return false
	_build.warm()
	var found := _walk.find_ground(ctx, cam, game, _build.pieces, qual.road_step())
	if found != "" and _placeable(): _place(found, _build.pieces[found])
	if not shown:
		if soon and not game.settling() and FrameShare.shares(ctx.share):  # else all at once, for nobody yet
			__follow_state()
		return false
	if not game.settling():
		__follow_state()  # a day turned or a unit came or went: the drawn set follows with the camera still
	var settling := game.settling() or __cut_due  # the pieces end their day's march; what they do next waits
	var repo := ctx.repo
	var moved := false
	var pieces := _build.pieces
	var now := [game.state(), game.revision()]
	if now != _rest_of or now[1] < 0:  # with no kernel behind the state nothing says when it moves
		_rest_of = now
		for code: String in _resting.keys():
			if not _walk.owes(code):   # one that waits for its day stands on until `_place` gives it
				_resting.erase(code)
	# with nobody in a battle, and nobody afoot, the parts below that have nothing to follow are not asked
	var war := game.battles.has_any()
	if war or __fought:
		Map3DBattleRides.step(ctx, cam, game, pieces)  # who of the horse rides out today, before their blocks are placed
		Map3DBattleFoot.run(ctx, game, pieces)  # and which foot are in their clash
	__fought = false
	var afoot := false
	for code: String in pieces:
		if _resting.has(code):
			continue
		if not _walk.has_position(code) or code.begins_with(Sighting.GHOST_CODE):
			continue  # a ghost stands where it was last known
		var piece: Map3DPiece = pieces[code]
		afoot = true
		if piece.in_battle():
			__fought = true
			if BattleGroupsView.tick(piece, delta):  # its figures walk to their battle points
				_place(code, piece)
				moved = moved or piece.battle.easing
			if piece.battle.ride != null:
				BattleGroupsView.ride_on(ctx, cam, piece, game.clock_speed())
				_box(code, piece)
				moved = true
			if not settling: _sync_action(code)
			continue
		var played := piece.clip.action
		if _walk.step_piece(ctx, cam, game, code, pieces[code], delta, _place):
			moved = true
		var owed := _walk.owes(code)  # still in the day before: what he does next waits too
		if not settling and not owed: _sync_action(code)
		Map3DUnitGuard.step(piece, code, delta, game.clock_speed())
		var plays := piece.clip.action
		_walk.turn_piece(ctx, game, code, pieces[code], delta, turn_deg_per_s, _place)
		Map3DUnitAction.resume(repo, code, piece, plays)
		if not settling and not owed and piece.clip.action == played and _walk.at_rest(code, piece): _resting[code] = true
	_camps.step(self, ctx, game, _walk, pieces, Map3DUnitCamps.scale_of(ctx, cam), delta)
	for code: String in pieces:
		var piece: Map3DPiece = pieces[code]
		var home := _camps.home_of(code)
		if _walk.rehome(ctx, cam, game, code, piece, home.at() if home != null else Vector2.INF):
			_place(code, piece)
			moved = true
		if home != null:
			home.light(_selected.has(code))
	_engines.step(self, ctx, _walk, pieces, Map3DSiegeEngines.scale_of(ctx, cam))
	_tents.step(self, ctx, _walk, pieces, Map3DSiegeTents.scale_of(ctx, cam), __cloth_of)
	if _ways.step(ctx, _walk, _engines.engines):
		assaulted.emit(_ways.towns)
	var moved_signs := [_camps.take_moved(), _engines.take_moved(), _tents.take_moved()]
	if moved_signs.has(true):
		stir()  # the wood gives way to them, or comes back
		camps_stood.emit(_camps.trodden() + _engines.trodden() + _tents.trodden())
	fires.step(self, pieces, _walk, delta)
	if afoot:
		stir()
	if afoot or _sound.heard():
		_sound.sync(cam.camera, pieces, delta)  # the march's sound
	if war or __charge_sound.heard():
		__charge_sound.step(cam.camera, pieces, game.clock_speed(), delta)
	_act.settle.step(self, delta)  # held halts drop into their guard on the footfall
	_sync_scouts()
	_build.step_leaving(ctx, delta)
	_sync_battle_signals()
	if war or __fought or not _duels.idle():
		_duels.step(ctx, cam, game, pieces, delta)  # the duels, after the actions are synced
	if game.motion.still:  # held with this layer: they stand by their pieces as the camera sizes them
		for piece: Map3DPiece in pieces.values():
			var rider := Map3DCommanderRider.of_piece(piece)
			if rider != null:
				rider.stand()
	_poses.step(cam, pieces, delta)
	_poses.step_camps(cam, _camps.camps.values(), delta)
	if moved:
		_moves += 1
	return moved


## Whether the men play a scene that goes on while the clock is held: a show rides or waits to begin, a
## block walks to its places, a commander rides to his.
func acts() -> bool:
	if duel_show.acts() or rite_show.acts() or envoy_show.acts():
		return true
	for piece: Map3DPiece in _build.pieces.values():
		if not piece.in_battle():
			continue
		var rider := Map3DCommanderRider.of_piece(piece)
		if piece.battle.easing or rider != null and rider.is_visible_in_tree() and rider.riding():
			return shown
	return false


func moves() -> int: return _moves  ## bumped each frame a piece moves
## Goes up whenever a piece or its commander may stand elsewhere, or come into sight or go out of it.
## What is worked out from where the men stand holds as long as this and the camera do
## (Map3DLayerTrees' clearing, the scouting fans).
func stands() -> int: return __stands
func stir() -> void: __stands += 1  ## said by what moves: this layer, a commander on his way
func show_piece(piece: Map3DPiece, on: bool, animate := true) -> void: Map3DUnits.show_piece(piece, on, animate)

## Where each piece is DRAWN, {code: world XZ} — where its road ahead starts.
func shown_positions() -> Dictionary: return _walk.shown_positions()
## Where each regiment is drawn, world XZ: its symbol far out, else its piece.
func drawn_positions() -> Dictionary: return symbol_positions() if mode.symbols else shown_positions()


## Whether `code`'s piece still walks out the day before: its new one is not reckoned yet.
func owes_day(code: String) -> bool: return _walk.owes(code)
## That day is reckoned before the others': something waits for where the piece will be.
func hurry_day(code: String) -> void: _walk.hurry(code)
## Where `code`'s piece will be at the `share` of the day it walks, world XZ; where it stands, without one.
func place_on_day(code: String, share: float) -> Vector2: return _walk.place_at(code, share)


## Strategic routes use the live admitted anchor while models are hidden.
func symbol_positions() -> Dictionary:
	if ctx == null:
		return {}
	var positions: Dictionary = {}
	for seen in game.regiments():
		positions[seen.code] = ctx.to_world(game.units.position_of(seen.code))
	return positions


## The selected units: each one's piece glows on the ground under it.
func set_selected(codes: Array) -> void:
	_selected = codes.duplicate()
	refresh()


## The colour of `code`'s realm or company, as its men wear it.
func __cloth_of(code: String) -> Color: return Map3DUnitDress.cloth_of(ctx.repo, game.units.sign_of(code))
## The camp drawn in the place of `code`'s men, null for one that is drawn itself.
func home_of(code: String) -> Map3DCamp: return _camps.home_of(code)
## The ground the camps, the siege engines and the besiegers' tents have cleared of trees, their ragged edge `pad_share` of their height.
func camp_clearings(pad_share: float) -> Array[Map3DUnitGround.Box]: return _camps.clearings(pad_share) + _engines.clearings(pad_share) + _tents.clearings(pad_share)
func rests(code: String) -> bool: return _resting.has(code)  ## it stands as it stood at the last step
func has_piece(code: String) -> bool: return _build.pieces.has(code)  ## a fleet has none: its counter
func built_piece(code: String) -> Map3DPiece: return _build.pieces.get(code)  ## its piece (null none)

## The pieces' boxes on screen, {code: Rect2} in design px — what a click on
## the SOLDIER hits (Map3DPicker), before the province under him.
## A battle's are cut here, once however often its figures were placed since.
func screen_rects() -> Dictionary:
	for code: String in _unboxed:
		var box := BattleGroupsView.boxes(cam, _build.pieces[code])
		if box.has_area(): _rects[code] = box
	_unboxed.clear()
	return _rects


## How many pieces are standing (tests, bench).
func drawn_count() -> int:
	return _build.pieces.values().filter(func(p: Map3DPiece) -> bool: return p.build.node.visible).size()


## Put a regiment's figures into an action by name (Map3DUnitAction.play).
func play(code: String, action: String) -> void:
	_resting.erase(code)
	if _build.pieces.has(code):
		Map3DUnitAction.play(ctx.repo, code, _build.pieces[code], action)


## The piece's clip from its situations (Map3DUnitAction.sync).
func _sync_action(code: String) -> void:
	var piece: Map3DPiece = _build.pieces[code]
	var afoot := (_walk.walking(ctx, game, code) or (game.clock_speed() > 0 and not piece.lag.men.is_empty())) \
		and not Map3DUnitGuard.holds(piece)  # they get up first
	_act.sync(ctx, game, code, piece, not piece.in_battle() and afoot,
		_battle.action_of(code))


## The fans (Map3DUnitScout.wanted), where the pieces are drawn, turned as they are drawn: cut anew
## when somebody stands elsewhere or the realm has changed.
func _sync_scouts() -> void:
	var now := [__stands, game.state(), game.revision(), scout_rings, scout_spokes]
	if now == __fans_of and game.revision() >= 0:
		return
	__fans_of = now
	_scouts.sync(self, ctx.repo, ctx.meta, Map3DUnitScout.wanted(game.sight, _build.pieces,
		_walk.shown_positions(), _walk.yaws()), scout_rings, scout_spokes)


## The codes whose scouting fan stands (tests).
func scout_codes() -> Array: return _scouts.codes()


func _sync_battle_signals() -> void:
	if ctx == null:
		return
	_battle.follow(_build.pieces, {"refusal": battle_refusal_flag, "herald": battle_herald},
		battle_signal_height_ratio, battle_signal_gap, ctx.repo, ctx.height_at)


## Actual instantiated group nodes for the developer capture, visible real units only.
func group_geometry() -> Dictionary:
	screen_rects()  # the figures' boxes, if they are owed
	var out: Dictionary = {}
	for code: String in _build.pieces:
		var piece: Map3DPiece = _build.pieces[code]
		if piece.in_battle() and piece.build.node.visible \
				and BattleGroupsView.sample(ctx, game, code) != null:
			out[code] = BattleGroupsView.evidence(piece)
	return out
