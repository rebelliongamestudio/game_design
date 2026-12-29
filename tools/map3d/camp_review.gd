extends "res://tools/screens/snapshot_screen.gd"
## The camps in a real window on the real map, on snapshot_screen's flags (--screen root --resolution WxH
## --hold-line 1 --zoom3d 260 are needed). For each kind of ground it finds a spot in the realm where the
## kernel lets a camp stand, and shoots there the camp a regiment lives in and the empty one it leaves,
## near and at the play zoom, into the folder --camp-out names. --camp-ground a,b shoots only those of
## GROUNDS; --camp-share S has the camp going up, S of it done. Only the saved scenario is seeded: the
## pictures are the game's own path (GameRoot, CampMapBridge).

const GROUNDS: Array[String] = ["field", "wood", "rough", "steep", "water"]
const ZOOMS := {"near": 260.0, "play": 1000.0}
## How many frames a camp stands in the view before it is shot, so that the grass, the woods and the men have
## come, and how many it may take the map to hear of it (its snapshot waits for a share of a frame).
const WAIT := 40
const PATIENCE := 600
const FIRST := 60
## The camp's ground, world metres: half its width and depth, and its middle past its site.
const HALF := Vector2(80.0, 52.0)
const MIDDLE := Vector2(-10.0, 100.0)

## The canopy map is soft at a wood's edge and faint round a hedge: a wood is where it is over this.
const DENSE := 0.7

var _shots: Array[Dictionary] = []  ## {ground, empty, zoom} each
var _staged := -1  ## the shot that is staged, by its place in _shots
var _stood := 0  ## frames its camp has been in the map's snapshot
var _waited := 0
var _camp_out := "user://camp_review"
var _camp_share := 1.0
var _spots: Dictionary = {}  ## ground -> its spot, pack px; INF where the realm has none


func _ready() -> void:
	super()
	var grounds := GROUNDS.duplicate()
	var args := OS.get_cmdline_user_args()
	for i: int in range(args.size() - 1):
		match args[i]:
			"--camp-out": _camp_out = args[i + 1]
			"--camp-share": _camp_share = float(args[i + 1])
			"--camp-ground": grounds.assign(args[i + 1].split(","))
	for ground: String in grounds:
		for empty: bool in [false, true]:
			for zoom: String in ZOOMS:
				_shots.append({"ground": ground, "empty": empty, "zoom": zoom})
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
	if _stood > WAIT - 8:
		RenderingServer.force_draw()  # a covered window is not drawn by macOS
	if _stood == WAIT:
		_save_shot(_camp_out.path_join("%s_%s_%s.png" % [shot.ground, "empty" if shot.empty else "lived", shot.zoom]))
		_tell(shot)
	elif _waited > PATIENCE:
		push_error("camp %s: the map never heard of it" % shot)
	else:
		return
	__next()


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
	var known: Map3DSnapshot = (_root.current_screen.map3d_view() as Map3DView)._units._camps._snapshot
	var site := MapCoords.pack_to_metres(session.kernel.data, _spots[shot.ground])
	var held: Map3DSnapshot.Camp = known.camps.get(String(_war_spread_codes[0]))
	if shot.empty:
		return site in known.abandoned_camps
	return held != null and held.stands.site != null and held.stands.site.at() == site and known.abandoned_camps.is_empty()


## The regiment lives in its camp on the shot's ground, or has left it there and stands far off.
func _stage(shot: Dictionary) -> void:
	var view: Map3DView = _root.current_screen.map3d_view()
	if not _spots.has(shot.ground):
		_spots[shot.ground] = _spot(view._ctx, shot.ground)
		print("camp ground=%s spot=%s" % [shot.ground, _spots[shot.ground]])
	if _spots[shot.ground] == Vector2.INF:
		return
	var site := MapCoords.pack_to_metres(session.kernel.data, _spots[shot.ground])
	var away := MapCoords.pack_to_metres(session.kernel.data, (_spots[shot.ground] as Vector2) + Vector2(12, 12))
	session.fixture(func(st: GameState) -> void:
		var e := Regiment.edit_of(st, String(_war_spread_codes[0]))
		var stands := away if shot.empty else site
		e.x_m = stands.x
		e.y_m = stands.y
		e.dest_x_m = stands.x
		e.dest_y_m = stands.y
		e.camp_town = ""
		e.camp_state = Regiment.Camp.new()
		st.abandoned_camps = [] as Array[AbandonedCamp]
		if shot.empty:
			AbandonedCamps.leave(st, site)
			return
		e.camp_state.phase = CampSystem.CAMPED if _camp_share >= 1.0 else CampSystem.BUILDING
		e.camp_state.build_progress = int(CampSystem.WHOLE * _camp_share)
		e.camp_state.last_updated_day = st.absolute_day()
		e.camp_state.site = Regiment.Site.new(site))
	view._units._walk.reset()
	view._units.refresh()
	_root.day.refresh_map()
	_at3d = view._ctx.to_pack(view._ctx.to_world(_spots[shot.ground]) + MIDDLE * 0.6)
	_zoom3d = ZOOMS[shot.zoom]
	frame_camera(view)


## What stands of the camp that was shot.
func _tell(shot: Dictionary) -> void:
	var camps: Map3DUnitCamps = (_root.current_screen.map3d_view() as Map3DView)._units._camps
	for camp: Node3D in (camps.empty if shot.empty else camps.camps).values():
		var seen := (camp.get_meta("facilities", []) as Array).filter(func(f: Dictionary) -> bool: return (f["node"] as Node3D).visible)
		print("camp %s empty=%s: %d of %d facilities seen" % [shot.ground, shot.empty, seen.size(), Map3DUnitCamps.FACILITIES.size()])


## The spot nearest the regiment whose ground is of that kind; INF when there is none.
func _spot(ctx: Map3DContext, kind: String) -> Vector2:
	var repo := ctx.repo
	var origin := MapCoords.metres_to_pack(repo, Regiment.of(session.kernel.state, String(_war_spread_codes[0])).at())
	var woods := Image.load_from_file(repo.map3d_dir().path_join("bake/woods.png"))
	var sea := Map3DLayerRoads.sea_test(ctx)
	ctx.clear_ground.find(ctx, Map3DQualityView.new(repo).road_step())
	ctx.clear_ground.finish()
	var built := ctx.clear_ground.find(ctx, Map3DQualityView.new(repo).road_step())
	var others: Array[Vector2] = []
	for code: String in session.kernel.state.regiments:
		if code != String(_war_spread_codes[0]):
			others.append(MapCoords.metres_to_pack(repo, Regiment.of(session.kernel.state, code).at()))
	var spots: Array[Vector2] = []
	for y in range(-60, 61):
		for x in range(-60, 61):
			spots.append(origin + Vector2(x, y) * 1.5)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	for at in spots:
		if not MapEconomy.contains_land(repo, at) or CampSystem.too_steep(repo, MapCoords.pack_to_metres(repo, at)) \
				or repo.burgs.values().any(func(burg: Burg) -> bool: return at.distance_to(burg.at) < 7.0) \
				or others.any(func(other: Vector2) -> bool: return at.distance_to(other) < 8.0):
			continue
		var middle := ctx.to_world(at) + MIDDLE
		var trees := 0
		var wet := 0
		var low := INF
		var high := -INF
		for i in 25:
			@warning_ignore("integer_division")
			var p := middle + HALF * Vector2(i % 5 - 2, i / 5 - 2) * 0.5
			var texel := Vector2i(((p - ctx.bounds.position) / Map3DLayerThemes.FIELD_MAP_M_PER_TEXEL).floor())
			trees += int(Rect2i(Vector2i.ZERO, woods.get_size()).has_point(texel) and woods.get_pixelv(texel).r > DENSE)
			wet += int(bool(sea.call(p)) or not MapEconomy.contains_land(repo, ctx.to_pack(p)))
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
