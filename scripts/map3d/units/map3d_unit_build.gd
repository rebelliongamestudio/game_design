class_name Map3DUnitBuild
extends RefCounted
## The regiments' pieces (Map3DLayerUnits' building): which are drawn, each
## built on first sight and anew when its figures' number changes or its battle
## begins or ends, the GHOSTS where the crown last knew a foe, and the pieces
## freed when no longer drawn (out of a battle, their men walk off the field
## first). It owns the pieces and the drawn set; where a piece stands is
## Map3DUnitWalk's, which it tells through its methods. View-only.

## A piece stands (built now or kept): its action is synced.
signal piece_ready(code: String)
## A piece is about to be freed: everything kept about `code` is forgotten.
signal dropped(code: String, piece: Map3DPiece)

const BattleGroupsView := preload("res://scripts/map3d/battle/map3d_battle_groups.gd")

## The node the pieces stand under (the units layer).
var parent: Node3D
## The camera's view, whose size sets the pieces' (handed in at bind).
var cam: Map3DCameraView
## The layer's look, handed in at each refresh: figure spacing, a ghost's opacity, the flags.
var formation_gap := 1.6
var ghost_alpha := 0.35
var realm_flags: ArtTable
var national_standard: PackedScene
## Where the pieces stand (told through its methods) and the duels (a loss falls in one).
var walk: Map3DUnitWalk
var duels: Map3DDuelDriver

## code -> its Map3DPiece.
var pieces: Dictionary = {}
var live: Array = []  ## the codes drawn, in roster order
var roster_was: Array = []  ## the state the drawn set was last cut for (roster_key)
var same_state := false  ## the drawn set was last cut from the state it was cut from before
var _cold: Array[Map3DPiece] = []  ## the pieces whose players have looked up no clip yet (warm)
var leaving: Array[Map3DRally.Leaver] = []  ## men of units drawn no more, walking off a battlefield (Map3DRally.leave)


## What the drawn set reads: the reign, what its units are drawn by, the tactics weighed, DEV MODE.
static func roster_key(game: Map3DGameView) -> Array:
	return [game.time.reign(), game.units.drawn_key(), game.weighed, game.dev]


## What is drawn for a regiment now.
class Look:
	var seen: UnitSign
	var sampled: BattleGroupsView.Sample  ## its place in a battle, null out of one
	var figures := 0  ## out of a battle: how many stand for it

	## Whether a piece made for `other` is the one to draw.
	func is_like(other: Look) -> bool:
		return is_same(seen, other.seen) and figures == other.figures \
			and (sampled == null) == (other.sampled == null) \
			and (sampled == null or (sampled.battle == other.sampled.battle and sampled.key() == other.sampled.key()))


## A piece made ahead: it stands hidden under the parent until the cut takes it.
class Spare:
	var look: Look
	var gap := 0.0  ## the formation_gap it was made with
	var piece: Map3DPiece


const LOOK_US := 2000  ## how long one `ready_next` looks for a regiment that wants a new piece
var __spares: Dictionary[String, Spare] = {}
var __to_look: Array[String] = []  ## the regiments `ready_next` has not looked at
var __looked_for: Array = []  ## the roster_key it looks for
var __looks: Dictionary[String, Look] = {}  ## what it saw, for the cut of that key


## A little of what the next `recut` would do at once: it looks for the regiments that want a new piece (of more
## or fewer figures, or for a battle begun or ended) and makes one a call. What is drawn stays as it is until the
## cut, which changes all together. True when every piece is there; a state that moves meanwhile is looked through
## again, and a piece made still serves when it is still the one.
func ready_next(ctx: Map3DContext, game: Map3DGameView) -> bool:
	var key := roster_key(game)
	if key == roster_was:   # as it was before what they were made for
		__drop_spares()
		return true
	if key != __looked_for:
		__looked_for = key
		__to_look.clear()
		__looks.clear()
		for seen in game.regiments():
			__to_look.append(seen.code)
	var until := Time.get_ticks_usec() + LOOK_US
	while not __to_look.is_empty():
		var code: String = __to_look.pop_back()
		var look := __look_of(ctx, game, code)
		__looks[code] = look
		if look != null and __wants_new(game, code, look):
			var spare: Spare = __spares.get(code)
			if spare == null or not spare.look.is_like(look) or spare.gap != formation_gap:
				__drop_spare(code)
				__make_spare(ctx, code, look)
				return __to_look.is_empty()
		if Time.get_ticks_usec() >= until:
			break
	return __to_look.is_empty()


func __look_of(ctx: Map3DContext, game: Map3DGameView, code: String) -> Look:
	var look := Look.new()
	look.seen = game.units.sign_of(code)
	if look.seen == null or look.seen.is_naval:
		return null
	look.sampled = BattleGroupsView.sample(ctx, game, code)
	if look.sampled == null:
		look.figures = Map3DBlock.figures(ctx.repo, game.sight.men_drawn(code))
	return look


func __wants_new(game: Map3DGameView, code: String, look: Look) -> bool:
	var was: Map3DPiece = pieces.get(code)
	if look.sampled != null:
		return was == null or not was.in_battle()
	if was != null and was.in_battle():
		return look.figures > 0 and game.units.has_fit(code)
	return look.figures > 0 and (was == null or was.build.figures != look.figures)


func __make_spare(ctx: Map3DContext, code: String, look: Look) -> void:
	var piece := __made(ctx, look)
	if piece == null:
		return
	piece.build.node.visible = false
	parent.add_child(piece.build.node)
	var spare := Spare.new()
	spare.look = look
	spare.gap = formation_gap
	spare.piece = piece
	__spares[code] = spare


func __made(ctx: Map3DContext, look: Look) -> Map3DPiece:
	if look.sampled != null:
		return BattleGroupsView.build(ctx.repo, look.seen, look.sampled)
	return Map3DFormation.of_regiment(ctx.repo, look.seen, look.figures, formation_gap)


## The piece for `look`, in the tree: the one made ahead, else made now; null for an arm with no model.
func __take(ctx: Map3DContext, code: String, look: Look) -> Map3DPiece:
	var spare: Spare = __spares.get(code)
	if spare != null and spare.look.is_like(look) and spare.gap == formation_gap:
		__spares.erase(code)
		spare.piece.build.node.visible = true
		return spare.piece
	var piece := __made(ctx, look)
	if piece != null:
		parent.add_child(piece.build.node)
	return piece


func __drop_spare(code: String) -> void:
	var spare: Spare = __spares.get(code)
	if spare != null:
		spare.piece.build.node.queue_free()
		__spares.erase(code)


func __drop_spares() -> void:
	for code: String in __spares.keys():
		__drop_spare(code)


## Re-cut the drawn set when the state it reads moved; true when it did.
func recut(ctx: Map3DContext, game: Map3DGameView) -> bool:
	var key := roster_key(game)
	if key == roster_was:
		return false
	same_state = not roster_was.is_empty() and roster_was[0] == key[0]  # a loaded state walks nobody in
	roster_was = key
	if key != __looked_for:
		__looks.clear()
	_cut(ctx, game)
	__looks.clear()
	__looked_for = []
	__drop_spares()
	return true


## The pieces to draw: every regiment the context gives, then the ghosts; the rest freed.
func _cut(ctx: Map3DContext, game: Map3DGameView) -> void:
	var drawn: Dictionary = {}
	for seen in game.regiments():
		var code := seen.code
		var piece := piece_of(ctx, game, code)
		if piece == null:
			continue
		var worn := [seen.realm, Map3DCommanderRider.leads(code, game.units), realm_flags]
		if piece.in_battle() or piece.looks.worn != worn:  # a battle's figures come and go under one realm
			Map3DUnitDress.sync(ctx.repo, piece, seen, realm_flags, national_standard)  # standard, tunics
			piece.looks.worn = worn
		drawn[code] = true
		if not walk.has_position(code):
			walk.settle(ctx, cam, game, code, piece)
	# the GHOSTS (Map3DGameView.ghosts): where the crown last knew a foe, its unit's piece (a host's: its
	# first column's) with the men it was reckoned at, whole when nobody knew, see-through, standing still
	for g in game.ghosts():
		var key := Sighting.GHOST_CODE + g.key
		var men := Map3DBlock.full(ctx.repo)
		if g.men > 0:
			men = mini(men, Map3DBlock.figures(ctx.repo, g.men))
		if pieces.has(key) and (pieces[key] as Map3DPiece).build.figures != men:
			drop(key)
		if not pieces.has(key) and build(ctx, key, g.sign, men) != null:
			Map3DCourierRide.fade((pieces[key] as Map3DPiece).build.node, ghost_alpha)
			var ghost := Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.GHOST_STANDING)
			Map3DUnitAction.play_row(ctx.repo, key, pieces[key], ghost.action, ghost.blend_s)
		if pieces.has(key):
			drawn[key] = true
			walk.put(key, ctx.to_world(MapCoords.metres_to_pack(ctx.repo, g.at)))
	for code: String in pieces.keys():  # no longer drawn: FREED, not hidden (hidden ones pile up)
		if not drawn.has(code): part(ctx, game, code)
	live = drawn.keys()


## The piece for a regiment, built on first sight; null for an arm with no model (a fleet).
func piece_of(ctx: Map3DContext, game: Map3DGameView, code: String) -> Map3DPiece:
	var look: Look = __looks[code] if __looks.has(code) else __look_of(ctx, game, code)
	if look == null:
		return null
	var seen := look.seen
	var sampled := look.sampled
	var was: Map3DPiece = pieces.get(code)
	if sampled != null:
		if was == null or not was.in_battle():
			var starts: Array[Map3DPiece.Stand] = []
			if same_state: starts = BattleGroupsView.starts_of(was)  # read before the block is dropped
			if was != null: drop(code)
			var built := __take(ctx, code, look)
			BattleGroupsView.walk_in(built, starts)
			pieces[code] = built
			_cold.append(built)
		elif was.battle.sample_key != sampled.key():
			BattleGroupsView.sync(ctx.repo, seen, pieces[code], sampled, duels if same_state else null)  # a loss falls in the duel
		walk.put(code, Map3DUnitWalk.target_xz(ctx, game, code))
		piece_ready.emit(code)
		return pieces[code]
	var left: Array[Map3DPiece.Stand] = []  # out of its battle: where its men stood, and the unit still where it was drawn
	if was != null and was.in_battle():
		if not game.units.has_fit(code):
			part(ctx, game, code)
			return null
		var fought: Vector2 = walk.position_of(code, Map3DUnitWalk.target_xz(ctx, game, code))
		if same_state: left = Map3DRally.starts_of(was)
		drop(code)
		was = null
		if not left.is_empty(): walk.put(code, fought)
	var figures := look.figures
	if figures == 0:
		if pieces.has(code): drop(code)
		return null
	if was != null and was.build.figures == figures:
		piece_ready.emit(code)
		return was
	if was != null:  # a figure more or fewer: built anew
		was.build.node.queue_free()
		pieces.erase(code)
	if __keep(code, __take(ctx, code, look)) == null:
		return null
	Map3DRally.begin(pieces[code], left)
	piece_ready.emit(code)
	return pieces[code]


## Frees the piece of a unit drawn no more: out of a battle its men leave the field first (Map3DRally.leave).
func part(ctx: Map3DContext, game: Map3DGameView, code: String) -> void:
	var piece: Map3DPiece = pieces[code]
	if same_state and piece.in_battle() and piece.build.node.visible:
		Map3DRally.leave(parent, leaving, piece, code, game.units.has_fallen(code), ctx.repo, duels)
	drop(code)


## Frees `code`'s piece and has everything kept about it forgotten; rebuilt if it returns.
func drop(code: String) -> void:
	var piece: Map3DPiece = pieces[code]
	dropped.emit(code, piece)
	if same_state: Map3DRally.keep_fallen(piece.build.node, parent)
	piece.build.node.queue_free()
	pieces.erase(code)


## Builds the piece of `seen`, `figures` strong, as `pieces[key]`; null when its
## arm has no model.
func build(ctx: Map3DContext, key: String, seen: UnitSign, figures: int) -> Map3DPiece:
	var look := Look.new()
	look.seen = seen
	look.figures = figures
	return __keep(key, __take(ctx, key, look))


func __keep(key: String, built: Map3DPiece) -> Map3DPiece:
	if built == null:
		return null
	built.build.node.name = key.replace(":", "_")   # no owner: never saved into the authored scene
	pieces[key] = built
	_cold.append(built)
	return built


## Each frame, shown or not: one new piece's players look up the tracks of their clips, so that
## the frame which first shows the pieces finds it done for all of them.
func warm() -> void:
	while not _cold.is_empty():
		var piece: Map3DPiece = _cold.pop_back()
		if is_instance_valid(piece.build.node) and piece.build.node.is_inside_tree():
			for anim: AnimationPlayer in piece.build.node.find_children("*", "AnimationPlayer", true, false):
				Map3DAnimator.by_hand(anim, true)  # before the look-up, which the change would undo (Map3DPoses)
				Map3DAnimator.warm(anim)
			return


## Each frame: the men of freed units walk off the field (a loaded state keeps none).
func step_leaving(ctx: Map3DContext, delta: float) -> void:
	Map3DRally.step_leaving(ctx.repo, leaving, pieces, delta if same_state else INF, ctx.height_at)
