class_name Map3DDuelDriver
extends RefCounted
## Plays the front ranks' blows on the drawn battle blocks, once a frame from Map3DLayerUnits.step.
## A figure strikes only in a fight the kernel fights today (BattleAnswers.fights): the front men
## of its two blocks pair with the foe before them, standing where their blocks stand them. A paired
## figure leaves its piece's action for its pair's turns: one schedule drives both, so the strike
## and the reply meet; the duel's own clock stops with the game's and runs in real seconds at any
## speed. At a turn's contact instant a pooled burst shows (Map3DImpactBursts), the struck one plays its
## HIT or BLOCK where it stands and the contact is told (`take_impacts`), and both hold a hit-stop on it
## (Map3DDuelBout.Turn.hold_at); the archers' arrows fly in `volleys`. Everyone else stands ready. The
## driver keeps the pairs and runs the frame; who pairs is Map3DDuelPairing's, a figure's claims
## Map3DDuelPace's, a pair's turns Map3DDuelBout's, the fallen Map3DDuelFalls'.

var _pairs: Dictionary[String, Map3DDuelBout.Pair] = {}  ## by Map3DDuelPairing.key_of
var _loose: Dictionary[String, Map3DDuellist] = {}  ## by key: figures striking on their own (Fight.loose)
var falls := Map3DDuelFalls.new()  ## the fallen bodies
var _impacts: Array[Map3DDuelBout.Blow] = []  ## this frame's contacts (take_impacts)
var bursts: Map3DImpactBursts  ## the meeting-point bursts; made by `step` on first use (none in a bare run)
var sound := Map3DUnitSound.new()  ## the blows' clash and thud, sounded from `step`
var volleys := Map3DVolleys.new()  ## the archers' drawn arrows, flown from `step`
var __tune: Map3DDuelTune  ## `__tune_repo`'s, read once
var __tune_repo: DataRepository


## The blows that met in the last frame run; drained (the unit sounds play them).
func take_impacts() -> Array[Map3DDuelBout.Blow]:
	var out := _impacts
	_impacts = []
	return out


func is_duelling(anim: AnimationPlayer) -> bool:
	return is_instance_valid(anim) and anim.has_meta("duel")


func pair_time(key: String) -> float:
	return _pairs[key].t if _pairs.has(key) else 0.0


## The pairs fighting now, by key (tests).
func pair_keys() -> Array[String]: return _pairs.keys()


## The slots of `code` now in a duel.
func paired_slots(code: String) -> Array[int]:
	var out: Array[int] = []
	for p: Map3DDuelBout.Pair in _pairs.values():
		for f in p.figs:
			if f.code == code:
				out.append(f.slot)
	return out


## Whether a step would find nothing to do with nobody in a battle: no figure held, no body on the
## field, no arrow in the air, and its bursts and its arrows' node made (that is a first step's work).
func idle() -> bool:
	return bursts != null and _pairs.is_empty() and _loose.is_empty() and _impacts.is_empty() \
		and sound.swings.is_empty() and falls.none() and volleys.idle()


func step(ctx: Map3DContext, cam: Map3DCameraView, game: Map3DGameView, pieces: Dictionary, delta: float) -> void:
	if ctx == null or game.state() == null:
		return
	if not is_same(ctx.repo, __tune_repo):
		__tune_repo = ctx.repo
		__tune = Map3DDuelTune.of(ctx.repo)
	if bursts == null and not pieces.is_empty():
		var node: Variant = (pieces.values()[0] as Map3DPiece).build.node
		if is_instance_valid(node) and (node as Node3D).get_parent() is Node3D:
			bursts = Map3DImpactBursts.new((node as Node3D).get_parent(), GameArt.table(GameArt.IMPACT_BURSTS),
				int(LookTables.number("map3d_impact_burst_max")))
			bursts.near_m = LookTables.number("map3d_impact_near_m")
			bursts.full_m = LookTables.number("map3d_impact_full_m")
	if bursts != null:
		bursts.eye = cam.camera.global_position if cam.camera != null else Vector3.INF
	falls.watch(game)
	run(gather(game, pieces), delta, game.clock_speed() > 0, __tune)
	__ridden_down(pieces)
	__clash_blows(ctx, pieces)
	sound.play_swings(ctx.repo, cam.camera)
	sound.play_impacts(ctx.repo, cam.camera, take_impacts())
	volleys.step(ctx, cam, game, pieces, delta)


## The men horse have just run into (Map3DBattleThrow): each contact shows its burst at his feet and is told,
## some with a spark where the lance finds his shield; the first of a charge is the heaviest.
func __ridden_down(pieces: Dictionary) -> void:
	for piece: Map3DPiece in pieces.values():
		var ride := piece.battle.ride if piece.in_battle() else null
		if ride == null or ride.met.is_empty():
			continue
		var struck: Map3DPiece = pieces.get(ride.struck)
		for group: Map3DPiece.Group in struck.battle.groups if struck != null and struck.in_battle() else []:
			if group.slot in ride.met:
				var first := not ride.struck_first
				ride.struck_first = true
				var f := Map3DDuellist.new(ride.struck, group.slot)
				f.child = group.figure
				var node := f.child.build.node
				var h := f.child.build.height_m * node.global_basis.get_scale().y
				_impacts.append(Map3DDuelBout.Blow.new("SHOCK" if first else "TRAMPLE", f, f, node.global_position))
				if bursts != null:
					bursts.burst("HIT", node.global_position + Vector3.UP * h * 0.15, h * __tune.trample_size)
					if first or Map3DMarchLag.unit("%s|%d|%d|spark" % [ride.struck, group.slot, ride.day]) < __tune.charge_sparks:
						var shield := node.global_position + Vector3.UP * h * __tune.impact_at_h
						if bursts.eye.is_finite():
							shield += shield.direction_to(bursts.eye) * h * 0.5  # on his near side: the horse would hide it
						bursts.burst("BLOCK", shield, h * __tune.charge_spark_size)
		ride.met.clear()


## The blows of the foot's clashes that have come (Map3DBattleFoot.tell): each shows its burst and is told.
func __clash_blows(ctx: Map3DContext, pieces: Dictionary) -> void:
	for code: String in pieces:
		var piece: Map3DPiece = pieces[code]
		var play: Map3DBattleFoot.Play = piece.battle.ride.foot if piece.in_battle() and piece.battle.ride != null else null
		if play == null:
			continue
		Map3DBattleFoot.tell(ctx, piece)
		for note in play.due:
			var f := Map3DDuellist.new(note.by if note.by != "" else code, note.slot)
			f.child = note.man
			var h := f.child.build.height_m * f.child.build.node.global_basis.get_scale().y
			if note.burst != "" and bursts != null:
				var at := note.at
				if note.burst == "BLOCK" and bursts.eye.is_finite():  # on the near side: the men would hide it
					at += at.direction_to(bursts.eye) * h * 0.8
				bursts.burst(note.burst, at, h * note.size)
			if note.sound != "":
				var blow := Map3DDuelBout.Blow.new(note.sound, f, f, note.at)
				if note.sound == "SWING":
					sound.swings.append(blow)
				else:
					_impacts.append(blow)
		play.due.clear()


## The men a unit lost at once fall one after the other, `tune.fall.apart_s` seconds between them.
func lose(men: Array[Map3DPiece], art: FigureArt, tune: Map3DDuelTune, battle: int) -> void:
	for i in men.size():
		fall(men[i], art, tune, battle, i * tune.fall.apart_s)


## A body falls (Map3DDuelFalls.fall); a man shot down outside a duel is struck by an arrow as he falls.
func fall(child: Map3DPiece, art: FigureArt, tune: Map3DDuelTune, battle := -1, wait_s := 0.0) -> void:
	var duelled := _pairs.values().any(func(p: Map3DDuelBout.Pair) -> bool:
		return p.figs.any(func(f: Map3DDuellist) -> bool: return is_same(f.child, child)))
	if falls.fall(child, art, tune, battle, wait_s) and not duelled:
		volleys.pierce(child)


## The fights the kernel fights today, each with the front figures of its two blocks that are drawn
## and stand in their places. Those who strike with no foe of their own before them are `loose`: a
## storm's stormers, who strike at the defences, and a main block whose arm has no duel (the king's).
static func gather(game: Map3DGameView, pieces: Dictionary) -> Array[Map3DDuelPairing.Fight]:
	var out: Array[Map3DDuelPairing.Fight] = []
	var battles: Dictionary[int, bool] = {}
	for code: String in pieces:
		if (pieces[code] as Map3DPiece).in_battle() and not code.begins_with(Sighting.GHOST_CODE):
			var stand := game.battles.stand_of(code)
			if stand != null:
				battles[stand.battle] = true
	for id: int in battles:
		for pair in game.battles.fights(id):
			var fight := Map3DDuelPairing.Fight.new()
			fight.a = __front(pieces, pair.att)
			fight.b = __front(pieces, pair.def)
			for side: String in Battle.SIDES:
				for code: String in pair.fighters(side):
					var storms: bool = pair.kind == "storm" and side == "att"
					var mute: bool = code == pair.main(side) and pieces.has(code) \
						and not LookTables.all().figure_art((pieces[code] as Map3DPiece).build.model).strikes()
					if not (storms or mute) or not pieces.has(code):
						continue
					var stand := game.battles.stand_of(code)   # null: he came to it within the day
					if stand != null and not stand.shooter:
						fight.loose.append_array(__front(pieces, code, false))
			out.append(fight)
	return out


## The front figures of `code`'s block that stand in their places; `duel`: only those that can duel.
static func __front(pieces: Dictionary, code: String, duel := true) -> Array[Map3DDuellist]:
	return __standing(pieces, code, duel, func(group: Map3DPiece.Group) -> bool: return group.role == "front" and group.figure.figure.rider == null)


## Those of `code`'s block whom `picked` names and who stand still; `duel`: only those that can duel.
static func __standing(pieces: Dictionary, code: String, duel: bool, picked: Callable) -> Array[Map3DDuellist]:
	var out: Array[Map3DDuellist] = []
	var piece: Map3DPiece = pieces.get(code)
	if piece == null or not piece.in_battle() or piece.battle.foot != null:
		return out  # foot in their clash strike by its film (Map3DBattleFoot)
	var art := LookTables.all().figure_art(piece.build.model)
	for group: Map3DPiece.Group in piece.battle.groups:
		var child := group.figure
		var fig := child.figure
		if not picked.call(group) or fig.brace != "" or fig.walking or fig.at == null or child.build.anims.is_empty() \
				or (duel and not can_duel(child, art, child.build.anims[0])):
			continue
		var f := Map3DDuellist.new(code, group.slot)
		f.child = child
		f.anim = child.build.anims[0]
		f.piece = piece
		f.art = art
		f.xz = fig.at.xz
		f.yaw = fig.at.yaw
		f.h = child.build.height_m * child.build.node.global_basis.get_scale().y
		out.append(f)
	return out


## One frame of every duel.
func run(fights: Array[Map3DDuelPairing.Fight], delta: float, running: bool, tune: Map3DDuelTune) -> void:
	_impacts.clear()
	var wanted := Map3DDuelPairing.pair_up(fights, _pairs)
	var held: Array[AnimationPlayer] = []  # the figures that fight on, by their player: a man may have changed his place
	for key in wanted:
		for f: Map3DDuellist in wanted[key]:
			held.append(f.anim)
	var loose: Dictionary[String, Map3DDuellist] = {}
	for fight in fights:
		for f in fight.loose:
			if not f.anim in held:
				loose[f.key] = f
	for f in loose.values() as Array[Map3DDuellist]:
		held.append(f.anim)
	for key: String in _pairs.keys():
		if not wanted.has(key):
			for f in _pairs[key].figs:
				__let_go(f, held, tune.clips)
			_pairs.erase(key)
	for f in _loose.values() as Array[Map3DDuellist]:
		__let_go(f, held, tune.clips)
	__strike_loose(loose, running, tune.clips)
	for key in wanted:
		__fight_on(key, wanted[key], tune)
	for key: String in _pairs:
		Map3DDuelBout.advance(_pairs[key], key, delta, running, tune, _impacts, bursts, sound.swings)
	falls.step(delta, running, tune)


## A figure whose fight is over takes its piece's own action again, unless it fights on (`held`), fell or was freed.
func __let_go(f: Map3DDuellist, held: Array[AnimationPlayer], clips: Map3DClipTune) -> void:
	if is_instance_valid(f.anim) and not f.anim in held and f.anim.has_meta("duel") and not f.anim.has_meta("fallen"):
		Map3DDuelPace.hand_back(f.anim, f.piece, f.key, clips)


## The figures that strike on their own play their arm's blows (its ATTACK, chained when it chains).
func __strike_loose(loose: Dictionary[String, Map3DDuellist], running: bool, clips: Map3DClipTune) -> void:
	for key in loose:
		var f := loose[key]
		if not _loose.has(key) or not is_same(_loose[key].anim, f.anim) or not f.anim.has_meta("duel"):
			f.anim.remove_meta("duel")
			Map3DDuelPace.act(f.anim, f.piece, "ATTACK", key, clips)
			f.anim.set_meta("duel", true)
		f.anim.speed_scale = 1.0 if running else 0.0
	_loose = loose


## Pair `key` of this frame's `figs`: begun, or its turn carried on.
func __fight_on(key: String, figs: Array[Map3DDuellist], tune: Map3DDuelTune) -> void:
	if not _pairs.has(key):
		# each pair opens after its own hashed guard, so a front never strikes in unison
		_pairs[key] = Map3DDuelBout.Pair.new(figs, -Map3DMarchLag.unit(key + "|open") * tune.open_max_s)
		for f in figs:
			Map3DDuelPace.claim(f, tune.clips)
		Map3DDuelBout.begin(_pairs[key], key, tune)
		return
	var pair := _pairs[key]
	var was := pair.figs
	pair.figs = figs
	Map3DDuelMelee.follow(pair)
	if figs.any(func(f: Map3DDuellist) -> bool: return not f.anim.has_meta("duel")) \
			or not is_same(was[0].anim, figs[0].anim) or not is_same(was[1].anim, figs[1].anim):
		for f in figs:  # a figure built again, or another in its place (a fall): claimed, the turn restarted on it
			Map3DDuelPace.claim(f, tune.clips)
		pair.t = 0.0
		pair.hold = 0.0
		Map3DDuelBout.begin(pair, key, tune)


## Whether a figure can duel, worked out once per AnimationPlayer and kept on its group child.
static func can_duel(child: Map3DPiece, art: FigureArt, anim: AnimationPlayer) -> bool:
	var fig := child.figure
	if fig.duels_for != anim.get_instance_id():
		fig.duels_for = anim.get_instance_id()
		fig.duels = Map3DDuel.duels(art, anim)
	return fig.duels
