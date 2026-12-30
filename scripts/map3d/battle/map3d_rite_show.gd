class_name Map3DRiteShow
extends Node3D
## The king's rite before a field battle (docs/design/BATTLE_PARLEY.md §5.3, §6), acted out before the
## crown's line. The commander of the crown's side performs it in the king's name: he rides from behind
## his block round its flank to the open ground before it, does his part there and rides back:
##   raise   the banneret rides out from his unit to him and salutes; he answers (COMMAND) and the
##           crown's lines cheer.
##   pray    he halts facing his men, and for map3d_rite_pray_s nobody moves or cheers.
##   banner  a rider under the realm's flag comes up beside him; COMMAND, and the lines cheer.
##   strike  he halts facing the enemy, a horn sounds and he gives the order (COMMAND).
##
## It plays the battle snapshot's `rite_shows` (BattleRiteView.show) over the Units layer's live pieces
## and reads no battle state: the kernel did all of it before the show begins, so skipping it changes
## nothing. He is drawn by the show, in the place of the figure that stands with his block, which is not
## drawn meanwhile (Map3DCommanderRider.away). Real seconds, a stopped clock too; a left
## click ends it (take_click, through Map3DInput). A show whose row goes (the lines close, the battle
## is over) sends everyone back at once.

const NAME := "RiteShow"

## The show's course: they ride out, do their part, ride back.
enum Phase { OUT, PART, BACK }


## Where the commander stands when no show has him, and how he rides, world metres.
class Home:
	var at := Vector2.ZERO
	var yaw := 0.0
	var length := 0.0  ## his horse's, as drawn
	var width := 0.0  ## half of it across
	var gallop := 0.0  ## a second

	func _init(p_at: Vector2, p_yaw: float, half: Vector2, p_gallop: float) -> void:
		at = p_at
		yaw = p_yaw
		length = 2.0 * half.y
		width = half.x
		gallop = p_gallop


## Someone riding round the block: the commander, or the bearer of the banner.
class Rider:
	var node: Node3D
	var anim: AnimationPlayer  ## null for a model with no clips
	var scale := 1.0
	var plays := ""  ## the situation his clip was last taken for
	var at := Vector2.ZERO
	var yaw := 0.0
	var moving := false
	var situation := ""  ## what he does halted (Map3DSituations), "" for nothing of his own
	var route := PackedVector2Array()
	var faces := 0.0  ## the yaw he turns to when he is there


var __ctx: Map3DContext
var __cam: Map3DCameraView
var __flags: ArtTable  ## the realms' flags
var __turn := 0.0  ## radians a second a rider turns
var __pieces: Dictionary = {}  ## the layer's live pieces, code -> Map3DPiece
var __pending: Array[BattleMapView.RiteShow] = []  ## the last snapshot's rites not yet shown
var __shown: Dictionary = {}  ## key -> true: every rite shown
var __row: BattleMapView.RiteShow  ## the one that plays, null for none
var __home: Home  ## the commander's in the show that plays
var __lead: Rider  ## the commander
var __bearer: Rider  ## the royal banner's, null in another rite
var __aside := Vector2.ZERO  ## where he rides beside the commander
var __man: Map3DDuelRider  ## the banneret, null in another rite
var __cheer := Map3DLineCheer.new()
var __phase := Phase.OUT
var __t := 0.0  ## real seconds into the show
var __place := Vector2.ZERO  ## the open ground before his block where the commander does his part, world XZ
var __part_ends := 0.0  ## when the riders turn for home
var __answers_at := INF  ## when the commander does his part, INF once he has begun


func _init() -> void:
	name = NAME


## `turn_deg`: how fast a rider turns, degrees a second (the Units layer's).
func bind(ctx: Map3DContext, cam: Map3DCameraView, flags: ArtTable, turn_deg: float) -> void:
	__ctx = ctx
	__cam = cam
	__flags = flags
	__turn = deg_to_rad(turn_deg)


## The battle snapshot's `rite_shows`: one not yet shown plays once its commander's block stands drawn.
func apply(shows: Array[BattleMapView.RiteShow], pieces: Dictionary) -> void:
	__pieces = pieces
	__pending = shows.filter(func(row: BattleMapView.RiteShow) -> bool: return not __shown.has(row.key))
	if playing() and not shows.any(func(row: BattleMapView.RiteShow) -> bool: return row.key == __row.key):
		__go_back()


func playing() -> bool:
	return __row != null


## Whether a rite plays, or one waits whose block stands.
func acts() -> bool:
	return playing() or not __pending.is_empty() and Map3DDuelShow.lined(__pieces.get(__pending[0].lead_code))


## Whether a rite plays that is not yet done: they ride out, or do their part.
func is_untold() -> bool:
	return playing() and __phase != Phase.BACK


## Where the commander does his part, world XZ.
func middle() -> Vector2:
	return __place


## The commander's figure as the show rides it, null while none plays (tests, tools).
func lead() -> Node3D:
	return __lead.node if __lead != null else null


## The figures the show rides besides the commander (tests, tools).
func riders() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if __man != null:
		out.append(__man.piece.build.node)
	if __bearer != null:
		out.append(__bearer.node)
	return out


## Ends the show now: the commander stands with his block again, and the show's figures are freed.
func finish() -> void:
	if not playing():
		return
	for node in riders():
		node.queue_free()
	if __lead != null:
		__lead.node.queue_free()
	__stand_in(false)
	__row = null
	__lead = null
	__bearer = null
	__man = null
	__cheer.clear()


## Whether the figure that stands with the commander's block is away, the show riding him (`on`).
func __stand_in(on: bool) -> void:
	var own := Map3DCommanderRider.of_piece(__pieces.get(__row.lead_code))
	if own != null:
		own.away = on


## A left click while a rite plays ends it; whether the click was the show's.
func take_click(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if not playing() or mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return false
	finish()
	return true


func _process(delta: float) -> void:
	if not playing():
		__start()
		return
	var block: Map3DPiece = __pieces.get(__row.lead_code)
	__t += delta
	if __t >= LookTables.number("map3d_rite_show_s") or not Map3DDuelShow.lined(block):
		finish()
		return
	__stand_in(true)  # each frame: his block may have been built anew
	var there := __ride(__lead, delta)
	if __bearer != null:
		there = __ride(__bearer, delta) and there
	if __man != null:
		there = there and __t >= __man.stops[-1].at
	match __phase:
		Phase.OUT:
			if there:
				__do_part(block)
		Phase.PART:
			if __t >= __answers_at:
				__answer()
			if __t >= __part_ends:
				__go_back()
		Phase.BACK:
			if there:
				finish()
				return
	__cheer.play(__t)
	__pose()


## Begins the first waiting rite whose block stands drawn.
func __start() -> void:
	if __ctx == null or __pending.is_empty():
		return
	var row := __pending[0]
	var block: Map3DPiece = __pieces.get(row.lead_code)
	if not Map3DDuelShow.lined(block):
		return
	__pending.erase(row)
	__shown[row.key] = true
	var figure := Map3DCommanderFigure.rides_for(__ctx.repo, __flags, row.realm, self)
	if figure == null:
		return  # no model to ride (rides_for warned)
	__row = row
	__home = __home_of(block, figure)
	__lead = __rider_of(figure, __home.at)
	__stand_in(true)
	__t = 0.0
	__phase = Phase.OUT
	__answers_at = INF
	var face := MapCoords.facing_vector(block.battle.facing_deg)
	var across := Vector2(-face.y, face.x)
	var place := Map3DDuelShow.front(__ctx, block) + face * __bal("map3d_rite_ground_lengths") * __home.length
	__place = place
	var to_men := Map3DUnits.facing_yaw(-face)
	__send(__lead, block, place, Map3DUnits.facing_yaw(face) if row.kind == BattleKingsRite.STRIKE else to_men)
	if row.kind == BattleKingsRite.BANNER:
		__aside = across * __bal("map3d_rite_side_lengths") * __home.length
		__add_bearer()
		if __bearer != null:
			# half a horse further out, so neither hides the other from a line or along it, and turned to
			# the commander, so both lines see the banner's face and not its edge
			__send(__bearer, block, place + __aside + face * 0.5 * __home.length, Map3DUnits.facing_yaw(-__aside))
	elif row.man_code != "":
		__add_man(place, across)
	__pose()


## Where the commander of `block` stands, and how `figure` rides: where the figure that stands with his
## block is, else behind its rear rank.
func __home_of(block: Map3DPiece, figure: Node3D) -> Home:
	var own := Map3DCommanderRider.of_piece(block)
	var k := Map3DCommanderFigure.battle_scale(__ctx, __cam, figure)
	var half := Map3DUnits.stand_extent(figure)
	var anim := Map3DUnits.find_anim(figure)
	var gait := Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.COMMANDER_GALLOP).action
	var clip := Map3DAnimator.clip_named(anim, gait) if anim != null else ""
	var stride := __bal("map3d_commander_gallop_stride_m") * k
	var gallop := stride / anim.get_animation(clip).length if clip != "" else stride
	if own != null and own.is_visible_in_tree():
		return Home.new(Vector2(own.global_position.x, own.global_position.z), own.global_rotation.y, half * k, gallop)
	return Home.new(Map3DCommanderRider.behind(__ctx.repo, block, half.y, k),
		Map3DUnits.facing_yaw(MapCoords.facing_vector(block.battle.facing_deg)), half * k, gallop)


## The banneret rides out from the front of his unit, comes round to the commander's side (`across`: along
## the lines), the one the commander does not ride in on, and halts before him, and the commander turns to him:
## seen from either line, neither hides the other.
func __add_man(lead_at: Vector2, across: Vector2) -> void:
	var block: Map3DPiece = __pieces.get(__row.man_code)
	if not Map3DDuelShow.lined(block):
		return
	__man = Map3DDuelRider.champion(__ctx, __cam, block, self)
	if __man == null:
		return  # no model to ride (Map3DFormation warned)
	# clear of his first rank, as a champion of the duel is
	var from := Map3DDuelShow.front(__ctx, block) + MapCoords.facing_vector(block.battle.facing_deg) * __man.length
	var rode_in := lead_at - (__lead.route[-2] if __lead.route.size() > 1 else __lead.at)
	var side := across if rode_in.dot(across) >= 0.0 else -across
	var halt := lead_at + side * (__home.length + __man.length) / 2.0 * (1.0 + __bal("map3d_rite_meet_lengths"))
	var wheels := halt + side * __man.length  # a length further out he wheels toward the commander
	var gallop := maxf(__man.gallop, 0.0001)
	var there := from.distance_to(wheels) / gallop
	var turned := there + __bal("map3d_duel_turn_s")
	__man.ride_to(0.0, from)
	__man.ride_to(there, wheels)
	__man.ride_to(turned, wheels)
	__man.ride_to(turned + __man.length / maxf(__man.walk, 0.0001), halt)
	__man.walks_at = turned
	__lead.faces = Map3DUnits.facing_yaw(side)


## The bearer of the royal banner sets out with the commander, from beside him.
func __add_bearer() -> void:
	var figure := Map3DCommanderFigure.rides_for(__ctx.repo, __flags, __row.realm, self)
	if figure != null:
		__bearer = __rider_of(figure, __home.at + __aside)


## `figure`, a rider of the show's own, stood at `at`.
func __rider_of(figure: Node3D, at: Vector2) -> Rider:
	var out := Rider.new()
	out.node = figure
	out.anim = Map3DUnits.find_anim(figure)
	out.scale = Map3DCommanderFigure.battle_scale(__ctx, __cam, figure)
	out.at = at
	out.yaw = __home.yaw
	return out


## `rider` sets out for `to`, round the flank of `block`, where he turns to `faces`.
func __send(rider: Rider, block: Map3DPiece, to: Vector2, faces: float) -> void:
	var face := MapCoords.facing_vector(block.battle.facing_deg)
	var across := Vector2(-face.y, face.x)
	var box := [INF, -INF, -INF, INF]  # its flank files' outsides, its front, its rear
	for group: Map3DPiece.Group in block.battle.groups:
		var at := Map3DBattleGroups.stand_xz(__ctx, block, group)
		var half: Vector2 = group.figure.build.extent * group.figure.build.node.global_basis.get_scale().x
		box = [minf(box[0], at.dot(across) - half.x), maxf(box[1], at.dot(across) + half.x),
			maxf(box[2], at.dot(face) + half.y), minf(box[3], at.dot(face) - half.y)]
	rider.route = Map3DCommanderWay.route(rider.at, to, face, box[0], box[1], box[2], box[3],
		__home.width + __bal("map3d_commander_flank_gap") * __home.length, 0.0, __bal("map3d_commander_about_face") * __home.length)
	if rider.route.is_empty():  # no clear way: he is there at once
		rider.at = to
		rider.yaw = faces
	rider.faces = faces
	rider.situation = ""


## One frame of `rider`'s way; whether he is there and has turned.
func __ride(rider: Rider, delta: float) -> bool:
	var rode := Map3DCommanderWay.ride(rider.at, rider.yaw, rider.route, rider.faces, __pace() * delta, __turn * delta)
	rider.moving = rider.at.distance_to(rode[0]) > 0.0
	rider.at = rode[0]
	rider.yaw = rode[1]
	rider.route = rode[2]
	return rider.route.is_empty() and absf(angle_difference(rider.yaw, rider.faces)) < 0.01


## How fast the commander and the bearer ride, world metres a second.
func __pace() -> float:
	return __home.gallop * __bal("map3d_rite_ride_pace")


## Everyone is there: the banneret salutes first, and the commander answers.
func __do_part(block: Map3DPiece) -> void:
	__phase = Phase.PART
	__answers_at = __t
	__part_ends = __t + __bal("map3d_rite_pray_s" if __row.kind == BattleKingsRite.PRAY else "map3d_rite_part_s")
	if __man != null:
		__man.act(__t, "SALUTE")
		__answers_at += __man.clip_s("SALUTE")
		__part_ends += __man.clip_s("SALUTE")
	if __row.kind == BattleKingsRite.STRIKE:
		Map3DUnitSound.parley_call(__ctx.repo, __cam.camera, block.node(), "HORN")


## The commander does his part; the lines cheer a banneret and the banner.
func __answer() -> void:
	__answers_at = INF
	if __row.kind == BattleKingsRite.PRAY:
		return
	__lead.situation = Map3DSituations.COMMANDER_FIGHTING
	if __row.kind == BattleKingsRite.STRIKE:
		return
	for code in __row.line_codes:
		var piece: Map3DPiece = __pieces.get(code)
		if Map3DDuelShow.lined(piece):
			__cheer.add(__ctx.repo, piece, code, __t)
	Map3DUnitSound.parley_call(__ctx.repo, __cam.camera, (__pieces[__row.lead_code] as Map3DPiece).node(), "CHEER")


## Everyone rides back to where he came from.
func __go_back() -> void:
	var block: Map3DPiece = __pieces.get(__row.lead_code)
	if __phase == Phase.BACK or not Map3DDuelShow.lined(block):
		return
	__phase = Phase.BACK
	__answers_at = INF
	__send(__lead, block, __home.at, __home.yaw)
	if __bearer != null:
		__send(__bearer, block, __home.at + __aside, __home.yaw)
	if __man != null:
		__man.walks_at = INF
		var turned := __t + __bal("map3d_duel_turn_s")
		var home := __man.stops[0].xz
		var halt := __man.place(__t).xz
		__man.ride_to(turned, halt)
		__man.ride_to(turned + halt.distance_to(home) / maxf(__man.gallop, 0.0001), home)


## The show's figures stood and played as they are now.
func __pose() -> void:
	if __man != null:
		__man.play(__ctx.repo, __t, __man.stand(__ctx, __t))
	__stand(__lead)
	if __bearer != null:
		__stand(__bearer)


## `rider` stood where he is, playing what he does: his gallop, his part, or a halt.
func __stand(rider: Rider) -> void:
	rider.node.transform = Transform3D(Basis(Vector3.UP, rider.yaw).scaled(Vector3.ONE * rider.scale),
		Vector3(rider.at.x, __ctx.height_at(rider.at), rider.at.y))
	var situation := Map3DSituations.COMMANDER_STANDING
	if rider.moving:
		situation = Map3DSituations.COMMANDER_GALLOP
	elif rider.situation != "":
		situation = rider.situation
	if rider.anim == null or rider.plays == situation:
		return
	rider.plays = situation
	var row := Map3DAnimator.row_of(Map3DTables.all().animation, situation)
	var clip := Map3DAnimator.clip_named(rider.anim, row.action)
	if clip == "":
		return
	Map3DAnimator.play(rider.anim, clip, row.blend_s)
	rider.anim.speed_scale = __bal("map3d_rite_ride_pace") if rider.moving else 1.0


func __bal(key: String) -> float:
	return LookTables.number(key)
