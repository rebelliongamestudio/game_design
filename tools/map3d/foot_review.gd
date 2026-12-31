extends "res://tools/screens/snapshot_screen.gd"
## The infantry's clips for foot against foot (tools/units3d/infantry_arp/passing.py) looked at on the real map, from the
## distance a battle is watched at: two units of twelve go through each other once, the men drawn, dyed and spaced as the
## map does it. A stage for the look alone: no battle is fought, the rules are not asked, and what the map lays over a
## clash (dust, sparks, sound) is not here.
##
##   Godot --path . --fixed-fps 30 res://scenes/tools/map3d/foot_review.tscn -- --screen root --resolution 1920x1080 \
##     --zoom3d 350 --at3d X,Y --foot-out DIR [--foot-pairs charge-charge,charge-flanks,…] [--foot-from 350,700]
##     [--foot-frames N] [--foot-at X,Y;X,Y…]
##
## A pair is `ours-theirs`, each one of charge, flanks, turtle. Every frame goes to DIR as <pair>_<distance>_<frame>.jpg;
## --foot-frames stops each after N, --foot-at shoots one pair on several grounds (<place>_<pair>_…). The map's other units are not drawn.

const FootMan := preload("res://tools/map3d/foot_man.gd")
const FootClash := preload("res://tools/map3d/foot_clash.gd")
const FIRST := 90
const WAIT := 150        ## frames a view stands before it is shot: the grass and the woods come
const BLOCK := 0.0366    ## a unit with men walking sideways goes at their pace
const GAP := 13.0        ## metres between the two fronts at the start
const RUN_FROM := 8.5    ## how far apart the fronts are when a charge breaks into its run
const ROOM := 1.5        ## metres between two files, wide enough for a foe to go through
const CLOSED := 1.2      ## the same in the closed formation
const MEET := 1.2        ## metres between two men, along the road, when a blow lands
const FPS := 30.0        ## frames a second of the film
const LEAD := 2          ## frames a burst takes to be seen
const ASIDE := 2.6       ## metres a clash with roads of its own is set off the middle, for both formations to stand in the picture after it
const BLOW: Dictionary[String, int] = {"CHARGE": 9, "ADVANCE": 15, "LOW": 15, "ROOF": 15}

var __pairs := PackedStringArray(["charge-charge", "charge-flanks", "charge-turtle", "flanks-turtle"])
var __from := PackedFloat64Array([350.0, 700.0])
var __into := "user://foot_review"
var __shots: Array[Array] = []  ## [pair, distance, the picture's name, where]
var __grounds: Array[Vector2] = []
var __most := 1 << 20
var __at := -1
var __f := 0
var __last := 0
var __next := 0
var __pieces: Array[Map3DPiece] = []
var __men: Array[FootMan] = []
var __events: Array[Array] = []     ## what the clash shows and sounds (foot_clash.gd)
var __bursts: Map3DImpactBursts
var __k := 1.0
var __pitch := Vector2.ONE  ## a man's room in model metres: across, and back


func _ready() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	for i: int in range(args.size() - 1):
		match args[i]:
			"--foot-out": __into = args[i + 1]
			"--foot-pairs": __pairs = args[i + 1].split(",")
			"--foot-from": __from = args[i + 1].split_floats(",")
			"--foot-frames": __most = int(args[i + 1])
			"--foot-at":
				for at in args[i + 1].split(";"):
					__grounds.append(Vector2(at.get_slice(",", 0).to_float(), at.get_slice(",", 1).to_float()))
	if __grounds.is_empty():
		__grounds.append(_at3d)
	for i in __grounds.size():
		for pair in __pairs:
			for from in __from:
				__shots.append([pair, from, ("%d_" % i if __grounds.size() > 1 else "") + "%s_%d" % [pair, from], __grounds[i]])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(__into))
	_shot_frame = 1 << 30  # the last picture ends the run


func _process(delta: float) -> void:
	super(delta)
	if _root == null or _frames < FIRST or not _root.current_screen.has_method("map3d_view"):
		return
	var view: Map3DView = _root.current_screen.map3d_view()
	__alone(view)
	if __at < 0 or __f > mini(__last, __most - 1) and _frames >= __next:
		__at += 1
		if __at >= __shots.size():
			Map3DWorldCache.clear()
			get_tree().quit()
			return
		_at3d = __shots[__at][3]
		get_window().unresizable = true  # what is done at the machine meanwhile is not in the film
		get_viewport().set_disable_input(true)
		__stage(view, String(__shots[__at][0]).split("-"))
		view.look_at_pack(_at3d, __shots[__at][1])
		view._rig.place(view._ctx.cam.target, view._ctx.cam.distance, 62.0)
		__f = 0
		__next = _frames + WAIT
		__pose(view, 0)
	if _frames < __next:
		RenderingServer.render_loop_enabled = true
		__pose(view, 0)
		return
	__pose(view, __f)
	__burst(view, __f)
	# drawn here and by nobody else: a covered window is not drawn by macOS, and the sparks burn by the drawn frames' time
	RenderingServer.render_loop_enabled = false
	RenderingServer.force_draw(false, 1.0 / FPS)
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [__into, __shots[__at][2], __f], 0.93)
	__f += 1


## The map's own units and the sign of the stopped clock are not drawn.
func __alone(view: Map3DView) -> void:
	var mine := __pieces.map(func(p: Map3DPiece) -> Node3D: return p.build.node)
	for child in view._units.get_children():
		if child is Node3D and child not in mine:
			(child as Node3D).visible = false
	for sign in view.find_children("*", "Map3DPauseCompass", true, false):
		(sign as CanvasItem).visible = false


## Two units of the pair, drawn up GAP apart.
func __stage(view: Map3DView, pair: PackedStringArray) -> void:
	for piece in __pieces:
		piece.build.node.queue_free()
	__pieces.clear()
	__men.clear()
	var realms := ["player_realm", "raider_realm"]
	var scene := Map3DAssetCache.scene(GameArt.path(GameArt.ARMY_MODELS, "infantry"))
	var art := LookTables.all().figure_art("infantry")
	for s in 2:
		var piece := Map3DFormation.piece(scene, art, "foot_review_%d" % s, 12, view._units._build.formation_gap)
		piece.build.model = "infantry"
		view._units.add_child(piece.build.node)
		__pieces.append(piece)
		var b := piece.build
		__k = Map3DUnitWalk.scale_of(view._ctx, view._ctx.cam, piece) / LookTables.number("map3d_piece_size")
		var shape := Map3DBlock.shape_of(session.kernel.data, b, art, __k, Map3DBattleGroups.lane_m(view._ctx), 0.0, true)
		__pitch = shape.pitch / __k
		Map3DUnitDress.paint(piece, Map3DUnitDress.tint_of(session.kernel.data, session.kernel.data.resolve_realm(realms[s])), GameArt.table(GameArt.UNIT_REALM_TINT))
		Map3DFigureFront.apply(b.node, LookTables.number("map3d_figure_nearest_m"))
		Map3DUnitGround.shade(piece)
		__draw_up(piece, pair[s], 1.0 if s == 0 else -1.0)
	print("%s: a man %.1f m high, his room %s model metres, his scale %.1f" % ["-".join(pair), __pieces[0].build.height_m * __k, __pitch, __k])
	__break_into_run()
	if "charge" in pair and "turtle" in pair:
		var clash := FootClash.new(__men)
		clash.run()
		__events = clash.events
		for event in __events:
			print("event %d %s" % [event[0], event[4]])
	else:
		__give_blows()
	__last = 0
	for man in __men:
		if man.road != null:
			__last = maxi(__last, man.road.now() - 1)
			continue
		while __last < 700 and man.side * man.at(__last) > -2.5:
			__last += 1


func __draw_up(piece: Map3DPiece, way: String, side: float) -> void:
	var b := piece.build
	for i in b.figs.size():
		var man := FootMan.new()
		@warning_ignore("integer_division")
		man.takes_part(way, side, i / 4, i % 4)
		man.fig = b.figs[i]
		man.anim = b.anims[i]
		Map3DAnimator.by_hand(man.anim, true)  # a frame of the film is a frame of the clip
		var room := Vector2(ROOM, maxf(__pitch.y, 1.4)) if way != "turtle" else Vector2(CLOSED, __pitch.y * 0.72)
		var stagger := Map3DMarchLag.unit("foot|%s|%d" % [side, i]) - 0.5 if way == "charge" else 0.0
		if way != "charge":
			man.pace = BLOCK
		# theirs stand half a file over, so that every man goes by his foe on the left
		man.x = side * ((man.file - 1.5) * room.x + stagger * 0.2 * room.x + 0.25 * ROOM)
		man.z = side * (GAP / 2.0 + man.rank * room.y + stagger * 0.8 * room.y)
		__men.append(man)


## A charge runs the last stretch, each man at his own moment.
func __break_into_run() -> void:
	for side: float in [1.0, -1.0]:
		var f := 0
		while f < 900 and __front(1.0, f) - __front(-1.0, f) > RUN_FROM:
			f += 1
		for man in __men:
			if man.side == side and man.blow == "CHARGE":
				man.runs_at = f + int(8.0 * Map3DMarchLag.unit("foot run|%s|%f" % [side, man.x]))


func __front(side: float, f: int) -> float:
	var out := INF
	for man in __men:
		if man.side == side:
			out = minf(out, side * man.at(f))
	return side * out


## Every man strikes or takes a blow as a foe goes by on his left, whenever both are free for it.
func __give_blows() -> void:
	var meets: Array[Array] = []
	for a in __men.filter(func(m: FootMan) -> bool: return m.side > 0.0 and m.blow != ""):
		for b in __men.filter(func(m: FootMan) -> bool: return m.side < 0.0 and m.blow != ""):
			var over: float = a.x - b.x  # ours look to -Z, so their left is -X
			if over < 0.35 or over > 0.8 * ROOM:
				continue
			var f := 0
			while f < 900 and a.at(f) - b.at(f) > MEET:
				f += 1
			meets.append([f, a, b])
	meets.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for i in meets.size():
		var men: Array[FootMan] = [meets[i][1], meets[i][2]]
		var f: int = meets[i][0]
		if men.any(func(m: FootMan) -> bool: return f - BLOW[m.blow] < m.free):
			continue
		var striker := i % 2
		var parried := Map3DMarchLag.unit("foot blow|%d" % i) < 0.5 or men[1 - striker].blow == "LOW"
		if men[1 - striker].blow == "ROOF":
			striker = 1 - striker
			parried = men[1 - striker].blow == "LOW" or parried
		for j in 2:
			if men[j].blow == "ROOF" and j != striker:
				continue
			var clip: String = men[j].blow + ("_STRIKE" if j == striker else ("_PARRY" if parried else "_STRUCK"))
			men[j].acts.append([f - BLOW[men[j].blow], clip])
			men[j].free = f - BLOW[men[j].blow] + int(men[j].anim.get_animation(Map3DAnimator.clip_named(men[j].anim, clip)).length * FootMan.FPS)


func __pose(view: Map3DView, f: int) -> void:
	var centre := view._ctx.to_world(_at3d)
	if __men[0].road != null:
		centre.y -= ASIDE * __k
	for piece in __pieces:
		piece.build.node.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * __k), Vector3(centre.x, view._ctx.height_at(centre), centre.y))
	for man in __men:
		if man.road != null:
			man.road.show(f)
			continue
		man.fig.position = Vector3(man.across(f), 0.0, man.at(f))
		man.fig.rotation.y = deg_to_rad(man.turned(f) + (0.0 if man.side > 0.0 else 180.0))
		__play(man, f)
		if f > 0:
			Map3DAnimator.advance(man.anim, 1.0 / FootMan.FPS)
	for piece in __pieces:
		Map3DUnitRig.plant(view._ctx.height_at, piece)


## The sparks and the earth of frame `f`, as the map's own blows have them.
func __burst(view: Map3DView, f: int) -> void:
	if __bursts == null:
		__bursts = Map3DImpactBursts.new(view._units.get_parent() as Node3D, GameArt.table(GameArt.IMPACT_BURSTS), int(LookTables.number("map3d_impact_burst_max")))
		__bursts.near_m = LookTables.number("map3d_impact_near_m")
		__bursts.full_m = LookTables.number("map3d_impact_full_m")
	__bursts.eye = view._ctx.cam.camera.global_position
	for event in __events:
		if event[2] != "" and event[0] - LEAD == f:
			var piece := __pieces[0]
			var h := piece.build.height_m * __k
			var at := piece.build.node.global_transform * (event[1] as Vector3)
			at.y = view._ctx.height_at(Vector2(at.x, at.z)) + (event[1] as Vector3).y * __k
			if event[2] == "BLOCK":  # on the near side: the men would hide it
				at += at.direction_to(__bursts.eye) * h * 0.8
			__bursts.burst(event[2], at, h * float(event[3]))


## The clip he is in on frame `f`, taken up at the footfall his road has brought him to.
func __play(man: FootMan, f: int) -> void:
	var want := "STANDBY" if man.gone(f) <= 0.0 and man.loop in ["MARCH", "SIDE_LEFT", "SIDE_RIGHT"] else man.loop
	if man.running(f):
		want = "CHARGE"
	var since: float = man.gone(f) / float(FootMan.PACE.get(want, FootMan.WALK)) + 40.0 * Map3DMarchLag.unit("foot step|%f|%f" % [man.x, man.z])
	var blend := 0.2
	var begun := man.acts.filter(func(act: Array) -> bool: return f >= act[0])
	if not begun.is_empty():
		var act: Array = begun[-1]
		if f - act[0] < man.frames(act[1]) or String(act[1]).contains("_FALL_"):  # he lies till he gets up
			since = f - act[0]
			want = act[1]
			blend = 0.1
	if want == "STANDBY":
		since = f + 40.0 * Map3DMarchLag.unit("foot stand|%f|%f" % [man.x, man.z])
	if want == man.clip:
		return
	man.clip = want
	var clip := Map3DAnimator.clip_named(man.anim, want)
	var length := man.anim.get_animation(clip).length
	man.anim.speed_scale = man.speed(want)
	Map3DAnimator.play_at(man.anim, clip, blend, fmod(since / FootMan.FPS, length))
