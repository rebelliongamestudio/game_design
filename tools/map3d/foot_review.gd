extends "res://tools/screens/snapshot_screen.gd"
## The infantry's clips for foot against foot (tools/units3d/infantry_arp/passing.py) looked at on the real map, from the
## distance a battle is watched at: two units of twelve go through each other, there and back, the men drawn and dyed as the
## map does it, with the map's sparks. A stage for the look alone: no battle is fought and the rules are not asked. What
## each man does is made in foot_clash.gd; its events are printed, for the sound to be laid on them.
##
##   Godot --path . --fixed-fps 30 res://scenes/tools/map3d/foot_review.tscn -- --screen root --resolution 1920x1080 \
##     --zoom3d 350 --at3d X,Y --foot-out DIR [--foot-pairs charge-charge,charge-flanks,…] [--foot-from 350,700]
##     [--foot-frames N] [--foot-step N] [--foot-at X,Y;X,Y…]
##
## A pair is `ours-theirs`, each one of charge, flanks, turtle. Every frame goes to DIR as <pair>_<distance>_<frame>.jpg;
## --foot-frames stops each after N, --foot-step draws every Nth only, for a quick look, --foot-at shoots one pair on several grounds (<place>_<pair>_…). The map's other units are not drawn.

const FootMan := preload("res://tools/map3d/foot_man.gd")
const FootClash := preload("res://tools/map3d/foot_clash.gd")
const FIRST := 90
const WAIT := 150        ## frames a view stands before it is shot: the grass and the woods come
const FPS := 30.0        ## frames a second of the film
const LEAD := 2          ## frames a burst takes to be seen

var __pairs := PackedStringArray(["charge-charge", "charge-flanks", "charge-turtle", "flanks-turtle"])
var __from := PackedFloat64Array([350.0, 700.0])
var __into := "user://foot_review"
var __shots: Array[Array] = []  ## [pair, distance, the picture's name, where]
var __grounds: Array[Vector2] = []
var __most := 1 << 20
var __step := 1
var __at := -1
var __f := 0
var __last := 0
var __next := 0
var __pieces: Array[Map3DPiece] = []
var __men: Array[FootMan] = []
var __events: Array[Array] = []     ## what the clash shows and sounds (foot_clash.gd)
var __bursts: Map3DImpactBursts
var __k := 1.0
var __middle := 0.0    ## metres the clash is set off the middle of the picture


func _ready() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	for i: int in range(args.size() - 1):
		match args[i]:
			"--foot-out": __into = args[i + 1]
			"--foot-pairs": __pairs = args[i + 1].split(",")
			"--foot-from": __from = args[i + 1].split_floats(",")
			"--foot-frames": __most = int(args[i + 1])
			"--foot-step": __step = int(args[i + 1])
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
	while __f % __step != 0:
		__pose(view, __f)
		__f += 1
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
		Map3DUnitDress.paint(piece, Map3DUnitDress.tint_of(session.kernel.data, session.kernel.data.resolve_realm(realms[s])), GameArt.table(GameArt.UNIT_REALM_TINT))
		Map3DFigureFront.apply(b.node, LookTables.number("map3d_figure_nearest_m"))
		Map3DUnitGround.shade(piece)
		__draw_up(piece, pair[s], 1.0 if s == 0 else -1.0)
	print("%s: a man %.1f m high, his scale %.1f" % ["-".join(pair), __pieces[0].build.height_m * __k, __k])
	var clash := FootClash.new(__men)
	clash.run()
	__middle = clash.middle
	__events = clash.events
	for event in __events:
		print("event %d %s" % [event[0], event[4]])
	__last = __men[0].road.now() - 1


func __draw_up(piece: Map3DPiece, way: String, side: float) -> void:
	var b := piece.build
	for i in b.figs.size():
		var man := FootMan.new()
		@warning_ignore("integer_division")
		man.takes_part(way, side, i / 4, i % 4)
		man.fig = b.figs[i]
		man.anim = b.anims[i]
		Map3DAnimator.by_hand(man.anim, true)  # a frame of the film is a frame of the clip
		__men.append(man)


func __pose(view: Map3DView, f: int) -> void:
	var centre := view._ctx.to_world(_at3d)
	centre.y -= __middle * __k
	for piece in __pieces:
		piece.build.node.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * __k), Vector3(centre.x, view._ctx.height_at(centre), centre.y))
	for man in __men:
		man.road.show(f)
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
