class_name Map3DBattleGroups
extends RefCounted
## A battle's units as the map draws them: each a compact block of figures (Map3DBlock) in the cell
## the kernel holds for it, admitted through the ordinary player-map sight.

## How a unit's figures stand in its battle today, before they have their models.
class Sample:
	var battle := -1  ## the battle's id
	var groups: Array[Map3DPiece.Group] = []  ## a figure each, at its unit's point; `figure` is still null
	var facing_deg := 0  ## the way the figures look
	## The way the block's front lies: a unit that turns to leave keeps its files and ranks and turns
	## about in them.
	var lay_deg := 0
	var closed := true  ## the lines have met (a storm forms none), so its front stands at a weapon's length
	var tactic := ""  ## the one it is drawn in
	var foot: Map3DBattleFoot.Meet = null  ## the clash of foot it takes part in

	func men() -> int:
		return groups.reduce(func(sum: int, group: Map3DPiece.Group) -> int: return sum + group.count, 0)

	## What its block is built anew for when it changes (Map3DPiece.InBattle.sample_key).
	func key() -> Array:
		var out: Array = [facing_deg, lay_deg, closed, tactic, foot.key() if foot != null else []]
		for group in groups:
			out.append([group.slot, group.count, group.role, group.x_m, group.y_m])
		return out


## `code`'s figures today; null for a unit in no battle the crown sees, and for one that left its
## battle's lines: those are drawn as any other piece, on its road or in the town it has reached. It is
## drawn in the tactic the player is weighing for it (`Map3DGameView.weighed`), else in its own.
static func sample(ctx: Map3DContext, game: Map3DGameView, code: String) -> Sample:
	var state := game.state()
	if state == null or code.begins_with(Sighting.GHOST_CODE):
		return null
	var stand := game.battles.stand_of(code)
	if stand == null or stand.gone or not game.regiments().any(
			func(seen: UnitSign) -> bool: return seen.code == code):
		return null
	var out := Sample.new()
	out.battle = stand.battle
	out.facing_deg = stand.facing_deg
	out.lay_deg = stand.lay_deg
	out.tactic = String(game.weighed.get(code, stand.tactic))
	out.groups = _block(game, stand.men, code, out.tactic)
	out.closed = stand.closed
	if not game.weighed.has(code):
		out.foot = Map3DBattleFoot.meet_of(ctx, game, code, stand.battle)
	return out


## The figures of `code`: as many as its men call for (Map3DBlock.figures), who are shared out among
## them; the block thins from the back as they are lost. `men` are those the crown knows of,
## so the block tells no more than the unit's bar.
static func _block(game: Map3DGameView, men: int, code: String, tactic: String) -> Array[Map3DPiece.Group]:
	var repo := game.repo
	var figures := Map3DBlock.figures(men)
	var at := game.units.at_m(code)
	var groups: Array[Map3DPiece.Group] = []
	for slot in figures:
		@warning_ignore("integer_division")
		var count := men * (slot + 1) / figures - men * slot / figures
		var group := Map3DPiece.Group.new()
		group.slot = slot
		group.count = count
		group.place = Map3DBlock.place_of(tactic, slot)
		group.role = "front" if group.place.rank == 0 else "reserve"
		group.x_m = at.x
		group.y_m = at.y
		groups.append(group)
	return groups


## `starts` (starts_of the piece it replaces): where each group's figure walks in from.
static func build(repo: DataRepository, seen: UnitSign, sampled: Sample,
		starts: Array[Map3DPiece.Stand] = []) -> Map3DPiece:
	var b := Map3DPieceBuild.new()
	b.node = Node3D.new()
	b.model = Map3DFormation.figure_of(seen)
	b.footprint = seen.piece
	b.node.top_level = true
	var piece := Map3DPiece.new(b)
	piece.battle = Map3DPiece.InBattle.new()
	sync(repo, seen, piece, sampled)
	walk_in(piece, starts)
	return piece


## `piece` is yet to be placed: its figures walk in from `starts`, none for where they are to stand.
static func walk_in(piece: Map3DPiece, starts: Array[Map3DPiece.Stand]) -> void:
	if not starts.is_empty():
		piece.battle.starts = starts   # paired to the groups at their first placing (Map3DBattleWalk.lanes)


## Where an ordinary piece's figures stand as drawn, in figure order; [] for one never seated.
static func starts_of(old: Map3DPiece) -> Array[Map3DPiece.Stand]:
	var starts: Array[Map3DPiece.Stand] = []
	if old != null and not old.seat.key.is_empty() and not old.in_battle():
		starts.assign(old.build.figs.map(Map3DPiece.Stand.of))
	return starts


## One frame of a walking figure's step at its ground over its stride (Map3DDuelPace.step_rate,
## on the walks' clock), so its feet keep the ground at any length of walk; held back on a late
## lane it stands its guard, arrived its clips play at their own speed. A man stepping up into a
## fallen man's place walks alone: he takes his piece's own action again when he stands (`key`).
## Its clip and blend are map3d_animation.csv's (`rows`): figure_stepping, figure_halted. A figure
## whose step is not its MARCH takes it up at the share of the loop the MARCH has come to: the feet of
## the two walks fall together.
static func pace_walk(rows: Dictionary[String, Array], piece: Map3DPiece, child: Map3DPiece, k: float, key := "") -> void:
	var anim: AnimationPlayer = child.build.anims[0]
	var march := Map3DAnimator.clip_named(anim, "MARCH")
	var fig := child.figure
	if anim.has_meta("duel") or march == "" or not fig.walking or (piece.clip.action != "MARCH" and not fig.step_up):
		if not fig.paced.is_empty() and not anim.has_meta("duel"):
			anim.speed_scale = 1.0
			if piece.clip.action != "MARCH" and __plays_a_walk(rows, piece.build.model, anim, march):
				Map3DAnimator.act([anim], piece.clip.action, Map3DAnimator.row_of(rows, Map3DSituations.FIGURE_HALTED, piece.build.model).blend_s, key)
		fig.paced = []
		return
	var at := fig.at
	var clock := piece.battle.clock
	var was: Array = fig.paced if not fig.paced.is_empty() else [at.xz, clock]
	fig.paced = [at.xz, clock]
	if clock <= float(was[1]):
		return
	var rate := Map3DDuelPace.step_rate(at.xz - (was[0] as Vector2), at.yaw, clock - float(was[1]),
		k, child.build.loop_s(), child.build.loop_m())
	var situation := Map3DSituations.figure(true, rate)
	var row := Map3DAnimator.row_of(rows, situation, piece.build.model)
	var clip := Map3DAnimator.clip_named(anim, row.action)
	if situation == Map3DSituations.FIGURE_HALTED:
		anim.speed_scale = 1.0
		if clip != "" and anim.current_animation != clip and __plays_a_walk(rows, piece.build.model, anim, march):
			Map3DAnimator.play(anim, clip, row.blend_s)
		return
	if clip != "" and anim.current_animation != clip:
		if __plays_a_walk(rows, piece.build.model, anim, march):
			Map3DAnimator.play_from(anim, clip, row.blend_s, anim.current_animation_position / anim.current_animation_length)
		else:
			Map3DAnimator.play(anim, clip, row.blend_s)
	anim.speed_scale = rate


## Whether `anim` plays a walk of `model`'s: its `march`, or the clip it steps with in a battle.
static func __plays_a_walk(rows: Dictionary[String, Array], model: String, anim: AnimationPlayer, march: String) -> bool:
	return march != "" and anim.current_animation in [march,
		Map3DAnimator.clip_named(anim, Map3DAnimator.row_of(rows, Map3DSituations.FIGURE_STEPPING, model).action)]


## The walks' own clock: true (and `delta` counted) while a figure of `piece` is on its way, or is to be.
static func tick(piece: Map3DPiece, delta: float) -> bool:
	if piece.battle == null or not piece.battle.easing:
		return false
	piece.battle.clock += delta
	return true


## `piece`'s men have a new place or a new way to face: a block that stands is placed again from the next frame.
static func rouse(piece: Map3DPiece) -> void:
	piece.battle.easing = true


## Where a group's figure is DRAWN now: in its place, or walking to it over
## `map3d_battle_walk_s` from where it last stood. A man stepping up walks at his own cadence.
## View-only; the kernel's point is never moved.
static func walk_figure(piece: Map3DPiece, child: Map3DPiece, xz: Vector2, yaw: float,
		k := 0.0) -> Map3DPiece.Stand:
	var fig := child.figure
	var walk := fig.walk
	var clock := piece.battle.clock
	if walk == null or walk.to.xz != xz or walk.to.yaw != yaw:
		var to := Map3DPiece.Stand.new(xz, yaw)
		var at := fig.at if fig.at != null else to
		walk = Map3DPiece.Walk.new(at, to, clock, LookTables.number("map3d_battle_walk_s"))
		if piece.battle.hurried:  # out of the way of horse, or back when they are by
			walk.s = LookTables.number("map3d_ride_gives_way_s")
		elif fig.step_up:  # it turns in place at both ends: a short way still gives those turns their time
			walk.s = maxf(LookTables.number("map3d_battle_walk_s"),
				Map3DBattleWalk.paced_s(at.xz.distance_to(xz), k, child.build.loop_s(), child.build.loop_m(), walk.s))
		else:  # its block's walk: `place` gives every walk begun with it the longest one's length
			walk.need = Map3DBattleWalk.walk_in_s([at.xz.distance_to(xz)], [at.delay], k,
				child.build.loop_s(), child.build.loop_m(), 0.0, LookTables.number("map3d_battle_pace_least_mps")) \
				/ Map3DBattleWalk.walk_share(at, xz, yaw, child.build.stand_deg)  # its turns in place take their share
		fig.walk = walk
	var from := walk.from  # a lane sets off its `delay`, a share of the walk, late
	var t := 1.0 if walk.s <= 0.0 or from.xz == xz and from.yaw == yaw \
		else ((clock - walk.t0) / walk.s - from.delay) / (1.0 - from.delay)
	fig.at = Map3DBattleWalk.eased(from.xz, from.yaw, xz, yaw, t, child.build.stand_deg) if t < 1.0 else walk.to
	fig.walking = t < 1.0
	return fig.at


## The men of the blocks that form up at one refresh for the same battle step off at one moment, when
## the last of them has turned into his way, and keep the pace of their slowest arm; those of one block
## are as long on their way as its farthest man. So a crowd closes into its block evenly, and two lines
## that will stand apart never pass through each other, though one of them walks back from the foe.
static func set_off_together(battles: Array[Battle], pieces: Dictionary) -> void:
	for battle in battles:
		var blocks: Array[Map3DPiece] = []
		for code: String in battle.att.units + battle.def.units:
			var piece: Map3DPiece = pieces.get(code)
			if piece != null and piece.in_battle() and piece.battle.forming:
				piece.battle.forming = false
				blocks.append(piece)
		var slowest := INF
		for piece in blocks:
			slowest = minf(slowest, _pace(piece))
		var turned := 0.0  # seconds until the last of them has turned into its way
		for piece in blocks:
			var on_foot := 0.0  # seconds its farthest man walks, his turns left out
			for group in piece.battle.groups:
				var walk := group.figure.figure.walk
				on_foot = maxf(on_foot, maxf(walk.s * __walks(group.figure),
					walk.from.xz.distance_to(walk.to.xz) / slowest if slowest > 0.0 else 0.0))
			for group in piece.battle.groups:
				group.figure.figure.walk.s = on_foot / __walks(group.figure)
				turned = maxf(turned, _turning_s(group.figure))
		for piece in blocks:
			for group in piece.battle.groups:
				var walk := group.figure.figure.walk
				var wait := turned - _turning_s(group.figure)
				walk.s += wait
				walk.from.delay = wait / walk.s if walk.s > 0.0 else 0.0


## The ground `piece`'s men cover a second as they walk into their block, world metres: at their step's own pace,
## or `map3d_battle_pace_least_mps` when that is slower.
static func _pace(piece: Map3DPiece) -> float:
	var figure := piece.battle.groups[0].figure.build if not piece.battle.groups.is_empty() else null
	return Map3DBattleWalk.pace(figure.node.scale.x, figure.loop_s(), figure.loop_m(), LookTables.number("map3d_battle_pace_least_mps")) \
		if figure != null else 0.0


## The share of the man `child`'s walk that he walks, his turns in place left out.
static func __walks(child: Map3DPiece) -> float:
	var walk := child.figure.walk
	return Map3DBattleWalk.walk_share(walk.from, walk.to.xz, walk.to.yaw, child.build.stand_deg)


## The seconds the man `child` turns in place before he steps off.
static func _turning_s(child: Map3DPiece) -> float:
	var walk := child.figure.walk
	if walk.from.xz.is_equal_approx(walk.to.xz):
		return 0.0
	return walk.s * Map3DBattleWalk.turn_share(walk.from.yaw, Map3DUnits.facing_yaw(walk.to.xz - walk.from.xz, child.build.stand_deg))


## Nobody of a block on the march waits for the man who fell ahead of him: the men stepping up set
## off from where they are and stand in their places when the block stands.
static func _take_along(battle: Map3DPiece.InBattle) -> void:
	for group in battle.groups:
		var fig := group.figure.figure
		if fig.step_up:
			fig.step_up = false
			fig.walk = Map3DPiece.Walk.new(fig.at, fig.walk.to, battle.clock, battle.ends - battle.clock)


## Slots retain their model and animation player across removal/refresh. With `duels`
## (Map3DDuelDriver; none after a state swap) a LOSS is shown: the front man of a lost figure's
## file falls and the men behind him step up (Map3DFall.step_up).
static func sync(repo: DataRepository, seen: UnitSign, piece: Map3DPiece, sampled: Sample, duels: Map3DDuelDriver = null) -> void:
	var battle := piece.battle
	var previous: Dictionary = {}  # slot -> its figure
	for group: Map3DPiece.Group in battle.groups:
		previous[group.slot] = group.figure
	if duels != null and Map3DFall.is_loss(piece, sampled):
		var files := PackedInt32Array(range(Map3DBlock.full(repo)).map(
			func(slot: int) -> int: return Map3DBlock.place_of(battle.tactic, slot).file))
		var bodies := Map3DFall.out_of_ride(previous, sampled.groups.size(), battle.ride.t) if battle.ride != null and (battle.ride.clash or battle.ride.foot != null) \
			else Map3DFall.step_up(previous, sampled.groups.size(), files)
		duels.lose(bodies,
			LookTables.all().figure_art(piece.build.model), Map3DDuelTune.of(repo), battle.id)
	var groups: Array[Map3DPiece.Group] = []
	var anims: Array = []
	for group in sampled.groups:
		var child: Map3DPiece = previous.get(group.slot)
		if child == null:
			child = figure_of(seen)
			if child == null:
				continue
			child.build.node.name = "Group%d" % group.slot
			piece.build.node.add_child(child.build.node)
			child.build.node.top_level = true
			if not piece.clip.action.is_empty():
				Map3DAnimator.act(child.build.anims, piece.clip.action, 0.0, seen.code + ":" + str(group.slot))
		previous.erase(group.slot)
		group.figure = child
		groups.append(group)
		anims.append_array(child.build.anims)
	for child: Map3DPiece in previous.values():
		child.build.node.queue_free()
	if battle.reference_height_m <= 0.0:
		var ref_piece: Map3DPiece = groups[0].figure if not groups.is_empty() else figure_of(seen)
		if ref_piece != null:
			battle.reference_height_m = ref_piece.build.reference_height_m
			battle.reference_size = ref_piece.build.size
			piece.build.chains = ref_piece.build.chains.duplicate(true)
			if groups.is_empty():
				ref_piece.build.node.free()
	battle.groups = groups
	battle.id = sampled.battle
	piece.build.anims = anims
	piece.build.figures = groups.size()
	battle.facing_deg = sampled.facing_deg
	battle.lay_deg = sampled.lay_deg
	battle.closed = sampled.closed
	battle.tactic = sampled.tactic
	if sampled.foot == null or battle.foot == null or sampled.foot.key() != battle.foot.key():
		battle.foot = sampled.foot
	battle.sample_key = sampled.key()


## `piece`'s block is to stand in the order of `tactic` before it was sampled in it: a foe shows his only as he sets out. Each
## place falls to the figure nearest to it, so that most stand as they are; who has to ride there is the ride's to say.
static func order_by(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, tactic: String) -> void:
	var battle := piece.battle
	if battle.tactic == tactic:
		return
	battle.tactic = tactic
	var men: Array[Map3DPiece] = []
	for group in battle.groups:
		men.append(group.figure)
		group.place = Map3DBlock.place_of(tactic, group.slot)
		group.role = "front" if group.place.rank == 0 else "reserve"
	battle.shape = shape_of(ctx, cam, piece)
	var from := PackedVector2Array()
	for man in men:
		from.append(man.figure.at.xz if man.figure.at != null else battle.centre)
	var to := PackedVector2Array()
	for group in battle.groups:
		to.append(stand_xz(ctx, piece, group))
	var taken := nearest(from, to)
	for i in men.size():
		battle.groups[taken[i]].figure = men[i]


## Which of the places `to` each of `from` takes: the pair that is nearest first.
static func nearest(from: PackedVector2Array, to: PackedVector2Array) -> PackedInt32Array:
	var pairs: Array[Vector3] = []
	for i in from.size():
		for j in to.size():
			pairs.append(Vector3(roundf(from[i].distance_to(to[j])), i, j))
	pairs.sort()
	var out := PackedInt32Array()
	out.resize(from.size())
	out.fill(-1)
	for pair in pairs:
		if out[int(pair.y)] < 0 and not out.has(int(pair.z)):
			out[int(pair.y)] = int(pair.z)
	return out


## Hands `piece` its unit's place, world XZ, which its block is laid out round, each time the layer
## places it. A block that moves takes the men stepping up in it along: they walk to their places
## with the others, not at their own time.
static func stand_on(piece: Map3DPiece, centre: Vector2) -> void:
	if not piece.battle.centre.is_equal_approx(centre):
		for group in piece.battle.groups:
			group.figure.figure.step_up = false
	piece.battle.centre = centre


## How far, world metres, `piece`'s block must stand back so that it is clear of the block `ahead`
## of it in its file: a deep one (horse, and the commander behind them) reaches over its own cell.
static func set_back(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, ahead: Map3DPiece) -> float:
	if ahead == null or not ahead.in_battle() or ahead.battle.groups.is_empty() or piece.battle.groups.is_empty():
		return 0.0
	var figure := piece.battle.groups[0].figure.build
	var nose := shape_of(ctx, cam, piece).front - figure.bounds_model.position.z * scale_of(ctx, cam, figure.reference_height_m, figure.size)
	var back := shape_of(ctx, cam, ahead).back
	var foot := ahead.battle.foot
	if foot != null and foot.k > 0.0:  # they form up farther back for their clash
		back = maxf(back, foot.deep(ahead.battle.centre, MapCoords.facing_vector(ahead.battle.lay_deg))
			- figure.bounds_model.position.z * scale_of(ctx, cam, figure.reference_height_m, figure.size))
	return maxf(0.0, back + nose - lane_m(ctx))


## From one cell's centre to the next one's, world metres.
static func lane_m(ctx: Map3DContext) -> float:
	return ctx.to_world(MapCoords.metres_to_pack(ctx.repo, Vector2i(BattleCells.pitch_m(ctx.repo), 0))).distance_to(
		ctx.to_world(MapCoords.metres_to_pack(ctx.repo, Vector2i.ZERO)))


## The shape of `piece`'s block at the scale its figures are drawn at, with room for its commander,
## in the tactic it stands in, or in `tactic`.
static func shape_of(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, tactic := "") -> Map3DBlock.Shape:
	var figure := piece.battle.groups[0].figure.build
	var rider := Map3DCommanderRider.of_piece(piece)
	return Map3DBlock.shape_of(ctx.repo, figure, LookTables.all().figure_art(piece.build.model),
		scale_of(ctx, cam, figure.reference_height_m, figure.size), lane_m(ctx), rider.room_m() if rider != null else 0.0,
		piece.battle.closed, tactic if tactic != "" else piece.battle.tactic)


## The scale a battle figure of `height_m` and `size` is drawn at.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView, height_m: float, size: float) -> float:
	var repo := ctx.repo
	return Map3DUnits.scale_for(LookTables.number("map3d_fov_deg"), cam.view_size.y,
		Map3DGeometry.distance_for_bar(repo, ctx.meta, LookTables.number("map3d_zoom_start_scale"), cam.view_size.y), height_m, size)


## Ends `child`'s walk where it is (a rallied man leaving his piece).
static func halt(child: Map3DPiece) -> void:
	child.figure.walking = false


## One group's figure, built alone and measured by its meshes' box (`model_bounds`): its
## `height_m` and `extent` are the box's, its model's own height kept as `reference_height_m`.
static func figure_of(seen: UnitSign) -> Map3DPiece:
	var child := Map3DFormation.of_regiment(seen, 1, 1.0)
	if child == null:
		return null
	var b := child.build
	b.reference_height_m = b.height_m
	var bounds := model_bounds(b.node)
	b.bounds_model = bounds
	b.height_m = bounds.size.y
	b.extent = Vector2(maxf(absf(bounds.position.x), absf(bounds.end.x)), maxf(absf(bounds.position.z), absf(bounds.end.z)))
	b.half_w_m = maxf(b.extent.x, b.extent.y)
	child.figure = Map3DPiece.Figure.new()
	return child


## Stands every figure of `piece` where it is drawn now. A figure that has not moved keeps its
## seat: only a step, a turn or a resize samples the ground again. Its boxes on
## screen are `boxes`' own, cut when they are asked for.
static func place(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, anchor: Vector2, selected: bool) -> void:
	var battle := piece.battle
	var root := piece.build.node
	root.global_transform = Transform3D(Basis.IDENTITY, Vector3(anchor.x, ctx.height_at(anchor), anchor.y))
	var repo := ctx.repo
	Map3DUnitWalk.size_seat(piece, scale_of(ctx, cam, battle.reference_height_m, battle.reference_size))
	battle.shape = shape_of(ctx, cam, piece) if not battle.groups.is_empty() else null
	if battle.foot != null and not battle.groups.is_empty():
		battle.foot.k = scale_of(ctx, cam, battle.reference_height_m, battle.reference_size)
	var extent := Vector2.ZERO
	var height := 0.0
	var easing := false
	var marching := false
	var whole := battle.ride == null  # its ground is where it stands, not where its men ride or are thrown
	if not battle.starts.is_empty():
		var targets := PackedVector2Array(battle.groups.map(
			func(group: Map3DPiece.Group) -> Vector2: return stand_xz(ctx, piece, group)))
		var heading := MapCoords.facing_vector(battle.lay_deg)
		var paired := Map3DBattleWalk.lanes(battle.starts, targets, Vector2(-heading.y, heading.x))
		for i in paired.size():
			battle.groups[i].figure.figure.at = paired[i]
		battle.forming = true
		battle.starts = []
	for group: Map3DPiece.Group in battle.groups:
		var child := group.figure
		var fig := child.figure
		if fig.rider != null:
			continue  # he is out on his unit's ride (ride_on), and his place waits
		if fig.thrown != null:
			whole = false
			continue  # horse have thrown him out of it (Map3DBattleThrow)
		var node := child.build.node
		var k := scale_of(ctx, cam, child.build.reference_height_m, child.build.size)
		var drawn := walk_figure(piece, child, stand_xz(ctx, piece, group), target_yaw(piece, group), k)
		var xz := drawn.xz
		var yaw := drawn.yaw
		easing = easing or fig.walking
		marching = marching or (fig.walking and not fig.step_up)
		Map3DUnitTurn.step_figure(piece, child)  # its turn in place is stepped
		pace_walk(Map3DTables.all().animation, piece, child, k, "%s:%d" % [root.name, group.slot])
		if not fig.walking:
			fig.step_up = false
		var stand := [xz, yaw, k]
		if fig.stand_key != stand or group.bounds_world.is_empty():
			fig.stand_key = stand
			if piece.battle.hurried and fig.walking and not group.bounds_world.is_empty():
				__seat_moving(ctx, child, k, group.slot, false)  # its box is taken again where it stands
				continue
			# seated as a marching piece is (Map3DUnitRig.seat): tilted with its own ground, never
			# raised to the highest point under its footprint
			var sit := Map3DUnits.seat_at(ctx.height_at, xz, child.build.extent, yaw, k)
			var y := sit.y + child.build.height_m * k * LookTables.number("map3d_unit_seat_clear") - LookTables.number("map3d_unit_sink_m")
			node.global_transform = Transform3D(seat_basis(sit.up, yaw).scaled(Vector3.ONE * k), Vector3(xz.x, y, xz.y))
			Map3DUnitRig.planted(child, node.position, y - ctx.height_at(xz))
			var round_it := Rect2(xz, Vector2.ZERO)
			for i in 8:
				var point: Vector3 = node.global_transform * child.build.bounds_model.get_endpoint(i)
				round_it = round_it.expand(Vector2(point.x, point.z))
			group.bounds_world = [round_it.position.x, round_it.position.y, round_it.size.x, round_it.size.y]
		var b: Array = group.bounds_world
		var bounds := Rect2(b[0], b[1], b[2], b[3])
		extent.x = maxf(extent.x, maxf(absf(bounds.position.x - anchor.x), absf(bounds.end.x - anchor.x)))
		extent.y = maxf(extent.y, maxf(absf(bounds.position.y - anchor.y), absf(bounds.end.y - anchor.y)))
		height = maxf(height, child.build.height_m * k)
	var begun: Array = battle.groups.map(func(group: Map3DPiece.Group) -> Map3DPiece.Walk: return group.figure.figure.walk) \
		.filter(func(walk: Map3DPiece.Walk) -> bool: return walk != null and not is_nan(walk.need))
	var walk_s: float = begun.reduce(func(s: float, walk: Map3DPiece.Walk) -> float: return maxf(s, walk.need), LookTables.number("map3d_battle_walk_s"))
	for walk: Map3DPiece.Walk in begun:
		walk.s = walk_s  # begun this frame, still on its first step: every walk of the block ends together
		walk.need = NAN
	if marching:
		battle.ends = battle.groups.reduce(func(ends: float, group: Map3DPiece.Group) -> float:
			var fig := group.figure.figure
			return maxf(ends, fig.walk.t0 + fig.walk.s) if fig.walk != null and fig.walking and not fig.step_up else ends, battle.clock)
	marching = marching or (easing and battle.marching and battle.clock < battle.ends)
	if marching:
		_take_along(battle)
	if whole:
		battle.height_m = height
		battle.extent = extent
		battle.half_w_m = maxf(extent.x, extent.y)
	Map3DUnitRig.planted(piece, root.position, piece.seat.lift)
	battle.easing = easing
	battle.marching = marching
	Map3DUnitGlow.place_block(ctx.height_at, piece, selected)
	Map3DUnits.show_piece(piece, not battle.groups.is_empty())


## A man is taken out of his place, or is to walk back to it from where he is drawn.
static func take_out(fig: Map3DPiece.Figure) -> void:
	fig.walk = null


## Seats a man in the air: `lift_h` of his heights over the ground under him, leaning `lean` radians towards `way`.
static func seat_thrown(ctx: Map3DContext, cam: Map3DCameraView, child: Map3DPiece, way: Vector2, lift_h: float, lean: float) -> void:
	var k := scale_of(ctx, cam, child.build.reference_height_m, child.build.size)
	__seat_moving(ctx, child, k, 0, true)
	if way.is_zero_approx():
		return
	var node := child.build.node
	node.global_position.y += lift_h * child.build.height_m * k
	node.global_basis = Basis(Vector3(way.y, 0.0, -way.x).normalized(), lean) * node.global_basis


## `rider`'s man leaves his place for his unit's ride.
static func ride_off(rider: Map3DPiece.Rider) -> void:
	var fig := rider.man.figure
	var at := fig.at
	fig.rider = rider
	fig.walk = null
	fig.at = Map3DPiece.Stand.new(rider.out.get_point_position(0), at.yaw if at != null else rider.from_yaw)


## One frame of `piece`'s horse on their ride (Map3DBattleRide.stand), at the clock's `speed`; who stands is
## stood once.
static func ride_on(ctx: Map3DContext, cam: Map3DCameraView, piece: Map3DPiece, speed: int) -> void:
	var repo := ctx.repo
	var ride := piece.battle.ride
	if ride.riders.is_empty():
		return
	var turn_s := LookTables.number("map3d_ride_turn_s")
	var build := ride.riders[0].man.build
	var k := scale_of(ctx, cam, build.reference_height_m, build.size)
	var march := Map3DAnimator.clip_named(build.anims[0], "MARCH")
	for i in ride.riders.size():
		var rider := ride.riders[i]
		var child := rider.man
		var fig := child.figure
		if ride.foot != null:
			fig.walking = Map3DBattleFoot.stand(piece, rider)
			__seat_moving(ctx, child, k, i, not fig.walking and not rider.still)
			rider.still = not fig.walking
			continue
		if rider.track != null:
			fig.walking = Map3DBattleClash.step(piece, rider, k, i, speed)
			__seat_moving(ctx, child, k, i, not fig.walking and not rider.still)
			rider.still = not fig.walking
			continue
		var gallops := Map3DBattleRide.stand(rider, ride.t, turn_s, fig.at)
		fig.walking = gallops or not fig.at.turn.is_empty()
		if not Map3DBattleCharge.step(piece, rider, speed):
			__gait(Map3DTables.all().animation, piece, rider, march, gallops, ride.pace * speed, i)
		if not fig.walking and rider.still:
			continue
		__seat_moving(ctx, child, k, i, not fig.walking or rider.still)
		rider.still = not fig.walking


## Seats a figure that moves on every frame, where its `at` has it: by the ground under its middle, and the lie of
## the land under its whole footprint sampled once in `map3d_seat_moving_frames`, the men of a block (`slot`) by turns,
## or now when it `stops`.
static func __seat_moving(ctx: Map3DContext, child: Map3DPiece, k: float, slot: int, stops: bool) -> void:
	var repo := ctx.repo
	var fig := child.figure
	var node := child.build.node
	var xz := fig.at.xz
	var ground := ctx.height_at(xz)
	if stops or (Engine.get_process_frames() + slot) % maxi(int(LookTables.number("map3d_seat_moving_frames")), 1) == 0:
		var sit := Map3DUnits.seat_at(ctx.height_at, xz, child.build.extent, fig.at.yaw, k)
		fig.up = sit.up
		fig.rise = sit.y - ground
	var lift := fig.rise + child.build.height_m * k * LookTables.number("map3d_unit_seat_clear") - LookTables.number("map3d_unit_sink_m")
	node.global_transform = Transform3D(seat_basis(fig.up + (fig.rider.heel if fig.rider != null else Vector3.ZERO), fig.at.yaw).scaled(Vector3.ONE * k), Vector3(xz.x, ground + lift, xz.y))
	Map3DUnitRig.planted(child, node.position, lift)


## A rider's clip: `march` at `rate` while he gallops, his piece's own while he stands; a duellist is his driver's.
static func __gait(rows: Dictionary[String, Array], piece: Map3DPiece, rider: Map3DPiece.Rider, march: String, gallops: bool,
		rate: float, slot: int) -> void:
	var anim: AnimationPlayer = rider.man.build.anims[0]
	if march == "" or anim.has_meta("duel"):
		return
	if gallops:
		if anim.current_animation != march:
			Map3DAnimator.play(anim, march, Map3DAnimator.row_of(rows, Map3DSituations.FIGURE_STEPPING).blend_s)
		anim.speed_scale = rate
	elif anim.current_animation == march or Map3DBattleCharge.plays(piece, rider, anim.current_animation):
		anim.speed_scale = 1.0
		Map3DAnimator.act([anim], piece.clip.action, Map3DAnimator.row_of(rows, Map3DSituations.FIGURE_HALTED, piece.build.model).blend_s,
			"%s:%d" % [piece.build.node.name, slot])


## The box `piece` covers on screen, design px (no area: none of it before the camera), and
## its `figure_rects`, each drawn soldier's own: a click on one picks its unit where blocks overlap on screen
## (Map3DPicker.figure_at). Read off where `place` stood the figures.
static func boxes(cam: Map3DCameraView, piece: Map3DPiece) -> Rect2:
	var box := Rect2()
	var figure_rects: Array[Rect2] = []
	var px := cam.viewport_px_scale()
	for group: Map3DPiece.Group in piece.battle.groups:
		var child := group.figure
		var node := child.build.node
		if cam.camera == null or cam.camera.is_position_behind(node.global_position):
			continue
		var at := node.global_transform
		var k := at.basis.get_scale().x
		var child_box := Map3DUnits.screen_box(cam.camera, at.origin, child.build.height_m * k, child.build.half_w_m * k, px)
		for i in 0 if child.figure.rider != null or piece.battle.hurried else 8:  # a box of its own is for who stands
			var point: Vector3 = at * child.build.bounds_model.get_endpoint(i)
			if not cam.camera.is_position_behind(point):
				child_box = child_box.expand(cam.camera.unproject_position(point) / px)
		group.screen_bounds = [child_box.position.x, child_box.position.y, child_box.size.x, child_box.size.y]
		box = child_box if figure_rects.is_empty() else box.merge(child_box)
		figure_rects.append(child_box)
	piece.battle.figure_rects = figure_rects
	return box


## A figure's turn `yaw` tilted so its up is `normal`, as Euler YXZ: its global_rotation.y
## stays `yaw` exactly (starts_of, evidence read it back as its facing).
static func seat_basis(normal: Vector3, yaw: float) -> Basis:
	var n := Basis(Vector3.UP, yaw).inverse() * normal.normalized()  # the up in its turned frame
	return Basis.from_euler(Vector3(atan2(n.z, n.y), yaw, asin(clampf(-n.x, -1.0, 1.0))))


## The yaw a group's figure turns to: horse who come at him, else its block's facing and its place's
## own turn from it.
static func target_yaw(piece: Map3DPiece, group: Map3DPiece.Group) -> float:
	if not is_nan(group.figure.figure.look):
		return group.figure.figure.look
	return home_yaw(piece, group)


## The yaw a group's figure has in its place, whoever comes at him.
static func home_yaw(piece: Map3DPiece, group: Map3DPiece.Group) -> float:
	var foot := piece.battle.foot
	if foot != null and foot.k > 0.0:
		return foot.home_yaw(group.place.rank, group.place.file)
	return Map3DUnits.facing_yaw(MapCoords.facing_vector(piece.battle.facing_deg + group.place.turn_deg), group.figure.build.stand_deg)


## Where a group's figure STANDS, world XZ: its place in its unit's block (Map3DBlock.spot).
## View-only; a piece not placed yet stands on its unit's point.
static func stand_xz(ctx: Map3DContext, piece: Map3DPiece, group: Map3DPiece.Group) -> Vector2:
	var battle := piece.battle
	if battle.shape == null:
		return ctx.to_world(MapCoords.metres_to_pack(ctx.repo, Vector2i(group.x_m, group.y_m)))
	if battle.foot != null and battle.foot.k > 0.0:
		return battle.foot.home(group.place.rank, group.place.file)
	return spot_xz(battle, battle.shape, group.place)


## Where `place` of a block of `shape` lies round `battle`'s unit, world XZ.
static func spot_xz(battle: Map3DPiece.InBattle, shape: Map3DBlock.Shape, place: BlockPlace) -> Vector2:
	var face := MapCoords.facing_vector(battle.lay_deg)
	var spot := Map3DBlock.spot(shape, place)
	return battle.centre + Vector2(-face.y, face.x) * spot.x + face * spot.y


static func evidence(piece: Map3DPiece) -> Array:
	var out: Array = []
	for group: Map3DPiece.Group in piece.battle.groups:
		var node := group.figure.build.node
		var anims := group.figure.build.anims
		var at := node.global_position
		var scale := node.global_basis.get_scale()
		out.append({"slot": group.slot, "count": group.count, "role": group.role,
			"node_id": str(node.get_instance_id()), "phase": (anims[0] as AnimationPlayer).current_animation_position if not anims.is_empty() and not (anims[0] as AnimationPlayer).current_animation.is_empty() else 0.0,
			"x_m": group.x_m, "y_m": group.y_m, "xz_world": [at.x, at.z],
			"y_world": at.y, "yaw_rad": node.global_rotation.y,
			"scale": [scale.x, scale.y, scale.z], "bounds_world": group.bounds_world, "screen_bounds": group.screen_bounds})
	return out


## Include every ancestor, especially the existing per-figure stature scale.
static func model_bounds(root: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	for mesh: MeshInstance3D in Map3DUnits.meshes(root):
		if mesh.mesh == null:
			continue
		var transform := Map3DUnitRig.local_to(root, mesh)
		var box := mesh.mesh.get_aabb()
		for i in 8:
			var point := transform * box.get_endpoint(i)
			bounds = bounds.expand(point) if found else AABB(point, Vector3.ZERO)
			found = true
	if not found:
		var extent := Map3DUnits.stand_extent(root)
		bounds = AABB(Vector3(-extent.x, 0, -extent.y), Vector3(extent.x * 2, Map3DUnits.model_size(root).y, extent.y * 2))
	return bounds
