extends "res://tools/screens/snapshot_screen.gd"
## The camps in a real window on the real map, on snapshot_screen's flags (--screen root --resolution WxH
## --hold-line 1 --zoom3d 260 are needed). For each kind of ground it finds a spot in the realm where the
## kernel lets a camp stand, and shoots there each of the camps asked for, near and at the play zoom, into the
## folder --camp-out names. Lists, each with a comma between: --camp-ground of GROUNDS; --camp-size of small,
## medium and large (a regiment who lives in such a one is taken); --camp-do of DOINGS, the first two if none is
## given; --camp-zoom of ZOOMS. Only the saved scenario is seeded: the pictures are the game's own path (GameRoot,
## CampMapBridge), and the click is a real one on the map.

const GROUNDS: Array[String] = ["field", "wood", "rough", "steep", "water"]
const ZOOMS := {"near": 260.0, "play": 1000.0}
## A regiment lives in it; nobody does; it goes up, half of it done; it comes down, half of it left; its regiment
## is chosen, by a click on the camp, and its menu open; the regiment fights a field battle beside it, on the
## battle's own ground (BattleStage): ask for that one alone, last.
const DOINGS: Array[String] = ["lived", "empty", "building", "packing", "clicked", "fought"]
## How many frames a camp stands in the view before it is shot, so that the grass, the woods and the men have
## come, and how many it may take the map to hear of it (its snapshot waits for a share of a frame).
const WAIT := 40
const PATIENCE := 600
const FIRST := 60
## The camp's ground, world metres: half its width and depth.
const HALF := Vector2(64.0, 64.0)

## The canopy map is soft at a wood's edge and faint round a hedge: a wood is where it is over this.
const DENSE := 0.7

var _shots: Array[Dictionary] = []  ## {ground, size, doing, zoom} each
var _staged := -1  ## the shot that is staged, by its place in _shots
var _stood := 0  ## frames its camp has been in the map's snapshot
var _waited := 0
var _camp_out := "user://camp_review"
var _code := ""  ## the regiment whose camp it is
var _stood_at := Vector2i.ZERO  ## where he stood before
var _spots: Dictionary = {}  ## ground -> its spot, pack px; INF where the realm has none


func _ready() -> void:
	super()
	var grounds := GROUNDS.duplicate()
	var sizes: Array[String] = [""]
	var doings: Array[String] = ["lived", "empty"]
	var zooms: Array[String] = []
	zooms.assign(ZOOMS.keys())
	var args := OS.get_cmdline_user_args()
	for i: int in range(args.size() - 1):
		match args[i]:
			"--camp-out": _camp_out = args[i + 1]
			"--camp-size": sizes.assign(args[i + 1].split(","))
			"--camp-do": doings.assign(args[i + 1].split(","))
			"--camp-zoom": zooms.assign(args[i + 1].split(","))
			"--camp-ground": grounds.assign(args[i + 1].split(","))
	for ground: String in grounds:
		for size in sizes:
			for doing in doings:
				for zoom in zooms:
					_shots.append({"ground": ground, "size": size, "doing": doing, "zoom": zoom})
	_shot_frame = 1 << 30  # the last shot ends the run


func _process(delta: float) -> void:
	super(delta)
	if _root == null or _frames < FIRST or not _root.current_screen.has_method("map3d_view"):
		return
	if _staged < 0:
		__next()
	if _staged >= _shots.size():
		return
	var shot := _shots[_staged]
	_waited += 1
	_stood = _stood + 1 if __is_drawn(shot) else 0
	if shot.doing == "fought":
		if _waited == WAIT * 3:
			var view: Map3DView = _root.current_screen.map3d_view()
			var line: Vector2 = view._units.shown_positions()[_code]
			for camp: Map3DCamp in view._units._camps.camps.values():
				if camp.at().distance_to(line) < camp.reach() * 8.0:
					line = (line + camp.at()) * 0.5
			_at3d = view._ctx.to_pack(line)
			print("camp fought: %s at %s" % [_code, _at3d])
			frame_camera(view)
		if _waited < WAIT * 6:
			_stood = 0
	if _stood > WAIT - 8:
		RenderingServer.force_draw()  # a covered window is not drawn by macOS
	if _stood == WAIT - 12 and shot.doing == "clicked":
		__click()
	if _stood == WAIT:
		var path := _camp_out.path_join("%s.png" % "_".join([shot.ground, shot.size, shot.doing, shot.zoom].filter(func(part: String) -> bool: return part != "")))
		if shot.doing == "fought":  # the map alone: the contact's window waits over it
			(_root.current_screen.map3d_view().get_node("Viewport") as SubViewport).get_texture().get_image().save_png(path)
		else:
			_save_shot(path)
		_tell(shot)
	elif _waited > PATIENCE:
		push_error("camp %s: the map never heard of it" % shot)
	else:
		return
	__next()


## The first land regiment who lives in a camp of the size asked for, one of the king's if there is one: he may
## order it. The line's first when none is asked.
func __regiment(size: String) -> String:
	var data := session.kernel.data
	var st := session.kernel.state
	var fits := st.force.regiments.keys().filter(func(code: String) -> bool:
		return size != "" and not Units.is_naval(data, code, st) and Regiment.militia_town_of(st, code) == "" \
			and Map3DUnitCamps.size_for(ArmySystem.fit_count(data, st, code)) == size)
	for code: String in fits:
		if HouseMen.is_kings(data, st, code):
			return code
	return String(_war_spread_codes[0]) if fits.is_empty() else String(fits[0])


## Who was shot before stands where he stood, with no camp; nobody is chosen and no menu is open.
func __clear_away() -> void:
	var view: Map3DView = _root.current_screen.map3d_view()
	for menu: Node in get_tree().root.find_children("*", "PopupMenu", true, false):
		(menu as PopupMenu).hide()
	view.select_armies([])
	if _code == "":
		return
	session.fixture(func(st: GameState) -> void:
		var e := Regiment.edit_of(st, _code)
		e.x_m = _stood_at.x
		e.y_m = _stood_at.y
		e.dest_x_m = _stood_at.x
		e.dest_y_m = _stood_at.y
		e.camp_state = Regiment.Camp.new())


## A regiment of the king's foot, who lives in a camp, meets a foe beside it.
func __fight(ground: String) -> void:
	_code = BattleStage.stage(session, "foot")
	session.fixture(func(st: GameState) -> void:
		var e := Regiment.edit_of(st, _code)
		e.camp_state = Regiment.Camp.new()
		e.camp_state.phase = CampSystem.CAMPED
		e.camp_state.build_progress = CampSystem.WHOLE
		e.camp_state.last_updated_day = st.absolute_day()
		e.camp_state.site = Regiment.Site.new(e.at()))
	_stood_at = Regiment.of(session.kernel.state, _code).at()
	_spots[ground] = MapCoords.metres_to_pack(session.kernel.data, _stood_at)
	var view: Map3DView = _root.current_screen.map3d_view()
	view._units.refresh()
	_root.day.refresh_map()


## A left click in the middle of the camp, as the player's.
func __click() -> void:
	var view: Map3DView = _root.current_screen.map3d_view()
	var box: Rect2 = view._units.screen_rects().get(_code, Rect2())
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = view.get_global_transform_with_canvas() * box.get_center()
		click.global_position = click.position
		get_viewport().push_input(click)
	print("camp clicked: chosen %s" % [view.selected_armies()])


## Stages the next shot on a ground the realm has; ends the run after the last.
func __next() -> void:
	_staged += 1
	_stood = 0
	_waited = 0
	if _staged >= _shots.size():
		_shot_frame = _frames + 1
		return
	_stage(_shots[_staged])
	if _spots[_shots[_staged].ground] == Vector2.INF:
		__next()


## Whether the map knows of the shot's camp, and of no other the regiment had.
func __is_drawn(shot: Dictionary) -> bool:
	var known: Map3DSnapshot = (_root.current_screen.map3d_view() as Map3DView)._units._camps.snapshot()
	var site := MapCoords.pack_to_metres(session.kernel.data, _spots[shot.ground])
	var held: Map3DSnapshot.Camp = known.camps.get(_code)
	if shot.doing == "empty":
		return site in known.abandoned_camps
	return held != null and held.stands.site != null and held.stands.site.at() == site and known.abandoned_camps.is_empty()


## The regiment lives in its camp on the shot's ground, or has left it there and stands far off.
func _stage(shot: Dictionary) -> void:
	var view: Map3DView = _root.current_screen.map3d_view()
	__clear_away()
	if shot.doing == "fought":
		__fight(shot.ground)
		_at3d = _spots[shot.ground]
		_zoom3d = ZOOMS[shot.zoom] * 1.6
		frame_camera(view)
		return
	_code = __regiment(shot.size)
	_stood_at = Regiment.of(session.kernel.state, _code).at()
	if not _spots.has(shot.ground):
		_spots[shot.ground] = _spot(view._ctx, shot.ground)
		print("camp ground=%s spot=%s" % [shot.ground, _spots[shot.ground]])
	if _spots[shot.ground] == Vector2.INF:
		return
	var site := MapCoords.pack_to_metres(session.kernel.data, _spots[shot.ground])
	var away := MapCoords.pack_to_metres(session.kernel.data, (_spots[shot.ground] as Vector2) + Vector2(12, 12))
	session.fixture(func(st: GameState) -> void:
		var e := Regiment.edit_of(st, _code)
		var stands := away if shot.doing == "empty" else site
		e.x_m = stands.x
		e.y_m = stands.y
		e.dest_x_m = stands.x
		e.dest_y_m = stands.y
		e.camp_town = ""
		e.camp_state = Regiment.Camp.new()
		st.march.abandoned_camps = [] as Array[AbandonedCamp]
		if shot.doing == "empty":
			AbandonedCamps._leave(st, site)
			return
		var works: bool = shot.doing in ["building", "packing"]
		e.camp_state.phase = shot.doing if works else CampSystem.CAMPED
		@warning_ignore("integer_division")
		e.camp_state.build_progress = CampSystem.WHOLE / 2 if works else CampSystem.WHOLE
		e.camp_state.last_updated_day = st.absolute_day()
		e.camp_state.site = Regiment.Site.new(site))
	view._units._walk.reset()
	view._units.refresh()
	_root.day.refresh_map()
	_at3d = view._ctx.to_pack(view._ctx.to_world(_spots[shot.ground]))
	_zoom3d = ZOOMS[shot.zoom]
	frame_camera(view)


## What stands of the camp that was shot, and how far from its site.
func _tell(shot: Dictionary) -> void:
	var view: Map3DView = _root.current_screen.map3d_view()
	for camp: Map3DCamp in view._units._camps.camps.values():
		print("camp %s %s: %s, %.2f of it, %d men, %.0f m wide, %.0f m from its site" % [shot.ground, shot.doing, camp.size,
			camp.standing(), camp.men(), camp.reach() * 2.0, camp.at().distance_to(view._ctx.to_world(_spots[shot.ground]))])


## The spot nearest the regiment whose ground is of that kind; INF when there is none.
func _spot(ctx: Map3DContext, kind: String) -> Vector2:
	var repo := ctx.repo
	var origin := MapCoords.metres_to_pack(repo, Regiment.of(session.kernel.state, _code).at())
	var woods := Image.load_from_file(repo.map3d_dir().path_join("bake/woods.png"))
	var sea := Map3DLayerRoads.sea_of(ctx)
	ctx.clear_ground.find(ctx, Map3DQualityView.new(repo).road_step())
	ctx.clear_ground.finish()
	var built := ctx.clear_ground.find(ctx, Map3DQualityView.new(repo).road_step())
	var others: Array[Vector2] = []
	for code: String in session.kernel.state.force.regiments:
		if code != _code:
			others.append(MapCoords.metres_to_pack(repo, Regiment.of(session.kernel.state, code).at()))
	var spots: Array[Vector2] = []
	for y in range(-60, 61):
		for x in range(-60, 61):
			spots.append(origin + Vector2(x, y) * 1.5)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	for at in spots:
		if not MapEconomy.contains_land(repo, at) or CampSystem._too_steep(repo, MapCoords.pack_to_metres(repo, at)) \
				or repo.burgs.values().any(func(burg: Burg) -> bool: return at.distance_to(burg.at) < 7.0) \
				or others.any(func(other: Vector2) -> bool: return at.distance_to(other) < 8.0):
			continue
		var middle := ctx.to_world(at)
		var trees := 0
		var wet := 0
		var low := INF
		var high := -INF
		for i in 25:
			@warning_ignore("integer_division")
			var p := middle + HALF * Vector2(i % 5 - 2, i / 5 - 2) * 0.5
			var texel := Vector2i(((p - ctx.bounds.position) / Map3DLayerThemes.FIELD_MAP_M_PER_TEXEL).floor())
			trees += int(Rect2i(Vector2i.ZERO, woods.get_size()).has_point(texel) and woods.get_pixelv(texel).r > DENSE)
			wet += int(sea.has(p) or not MapEconomy.contains_land(repo, ctx.to_pack(p)))
			low = minf(low, ctx.height_at(p))
			high = maxf(high, ctx.height_at(p))
		var c := [middle - HALF, middle + Vector2(HALF.x, -HALF.y), middle + HALF, middle + Vector2(-HALF.x, HALF.y)]
		var free := built.clear(PackedVector2Array(c))
		var fits := false
		match kind:
			"field": fits = free and wet == 0 and trees == 0 and high - low < 3.0
			"wood": fits = free and wet == 0 and trees == 25 and high - low < 12.0
			"rough": fits = free and wet == 0 and trees == 0 and high - low > 22.0
			"steep": fits = free and wet == 0 and high - low > 45.0
			"water": fits = wet > 2 and wet < 10 and trees == 0
		if fits:
			print("camp ground=%s rises %.1f m, %d of 25 in the wood" % [kind, high - low, trees])
			return at
	return Vector2.INF
