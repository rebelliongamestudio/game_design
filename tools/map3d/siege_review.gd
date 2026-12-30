extends "res://tools/screens/snapshot_screen.gd"
## The army before a besieged town in a real window on the real map, on snapshot_screen's flags (--screen root
## --resolution WxH --zoom3d 260 are needed): the king besieges the walled enemy town of the tests' siege
## (tests/crown_siege.gd), or the enemy town --siege-town names ("port": a walled one on the sea), with two
## regiments, --siege-engines built (3) and --siege-ladders per cent of their ladders made (0); --siege-way "breach" has the
## wall down, "ladders" the storm at it and "after" the breach the state keeps once the siege is over, with nobody there. With --siege-host N or --siege-town the siege is staged instead: N regiments, nobody
## to fight. It shoots the town from three distances and then each engine that stands, near and from behind, into the folder --siege-out names.

const CrownSiege := preload("res://tests/crown_siege.gd")
const FIRST := 60
const WAIT := 150      ## frames a view stands before it is shot: the grass, the woods and the houses come
const PATIENCE := 900  ## frames the engines may take to stand
const FAR: Dictionary[String, float] = {"town_far": 2600.0, "town_play": 1500.0, "town_near": 900.0}

var __siege: CrownSiege
var __ring: BattleMapView.Ring  ## the staged siege's; null for one of the state's own
var __built := 3
var __host := 0
var __ladders := 0
var __way := ""
var __town := ""
var __settled := false
var __into := "user://siege_review"
var __shots: Array[Array] = []  ## [name, world XZ, distance, yaw] each
var __at := -1
var __next := 0


func _ready() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	for i: int in range(args.size() - 1):
		match args[i]:
			"--siege-engines": __built = int(args[i + 1])
			"--siege-ladders": __ladders = int(args[i + 1])
			"--siege-way": __way = args[i + 1]
			"--siege-host": __host = int(args[i + 1])
			"--siege-town": __town = args[i + 1]
			"--siege-out": __into = args[i + 1]
	_shot_frame = 1 << 30  # the last shot ends the run


func _process(delta: float) -> void:
	super(delta)
	if _root == null or _frames < FIRST or not _root.current_screen.has_method("map3d_view"):
		return
	var view: Map3DView = _root.current_screen.map3d_view()
	if __siege == null:
		__lay_siege(view)
		return
	__tell(view)
	if __ring != null and not __settled and view._units._walk.knows_ground():
		__settled = true  # the clock stands: they are put on their posts, they do not walk there
		view._units._walk.reset()
		view._units.refresh()
	var engines := view._units._engines.engines
	if __shots.is_empty():
		var due := mini(__built, int(LookTables.number("map3d_siege_engines_most"))) + int(__ladders > 0 and __way in ["", "breach"])
		if (engines.size() < due or __way != "" and view._units._ways.towns.is_empty()) and _frames < FIRST + PATIENCE:
			return
		__plan(view, engines.values())
		__turn_to(view)
		return
	if __next - _frames < 12:
		RenderingServer.force_draw(false)  # a covered window is not drawn by macOS
	if _frames < __next:
		return
	_save_shot(__into.path_join(String(__shots[__at][0]) + ".png"))
	if __at + 1 >= __shots.size():
		__report(view)
		Map3DWorldCache.clear()
		get_tree().quit()
		return
	__turn_to(view)


func __lay_siege(view: Map3DView) -> void:
	__siege = CrownSiege.new("walls", session.kernel.data)
	if __way == "after":
		__built = 0
		__siege.state.land.batter(WallDamage.new(__siege.town, 0, true))
		__show(view)
		return
	if __town != "" or __host > 0:
		if __town != "":
			__siege.before(__town if __town != "port" else __port())
		__stage(view)
		__show(view)
		return
	__siege.besiege([__siege.near, __siege.far])
	__siege.until_open()
	for i in 8:  # the farther one comes
		__siege.day()
	__siege.state.siege.siege_to_write(Siege.of_town(__siege.state, __siege.town)).engines_built = __built
	__show(view)


func __show(view: Map3DView) -> void:
	session.run(&"adopt_state", [__siege.state])
	_root.day.refresh_map()
	view.look_at_pack(session.kernel.data.burgs[__siege.town].at, FAR["town_play"])


## The first walled town on the sea, whoever holds it, that is no capital.
func __port() -> String:
	var repo := session.kernel.data
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		if repo.burgs[code].is_port and repo.burgs[code].features.has("walls") and not repo.burgs[code].is_capital:
			return code
	return __siege.town


## A siege staged for the look alone, with nobody to fight: --siege-host regiments stand to one side of the town, and the
## map is told they besiege it.
func __stage(view: Map3DView) -> void:
	var state := __siege.state
	state.foes.clear()
	Battle.take_off(state, Battle.ids(state))
	state.siege.sieges.clear()
	var at := MapManors.town_point_m(session.kernel.data, __siege.town)
	var codes := __siege.host(__host)
	for i in codes.size():
		CrownSiege.Play.place(session.kernel.data, state, codes[i], at + Vector2i(9000, 2500 * (i - 2)), ArmySystem.ORDER_GARRISON)
	__ring = BattleMapView.Ring.new()
	__ring.town = __siege.town
	__ring.at_pack = session.kernel.data.burgs[__siege.town].at
	__ring.engines = __built
	__ring.ladders = __ladders
	__ring.breached = __way == "breach"
	__ring.scaled = __way == "ladders"
	__ring.besiegers.assign(codes)


## The map is told of the staged siege again whenever the screen has told it of the state's.
func __tell(view: Map3DView) -> void:
	if __ring != null:
		var told := BattleMapView.new()
		told.sieges = [__ring] as Array[BattleMapView.Ring]
		view._units.apply_battle_snapshot(told)


func __report(view: Map3DView) -> void:
	var town := view._ctx.burg_xz(__siege.town)
	for code: String in view._units._walk.posts.before(__siege.town):
		var post: Map3DSiegePosts.Post = view._units._walk.posts.post_of(code)
		print("post %s: %.0f m out, bearing %.0f, %d tents" % [code, post.at.distance_to(town), rad_to_deg((post.at - town).angle()),
			view._units._tents.tents.keys().filter(func(k: String) -> bool: return k.contains(":%s:" % code)).size()])


func __plan(view: Map3DView, engines: Array) -> void:
	var town := view._ctx.burg_xz(__siege.town)
	for shot: String in FAR.keys().filter(func(k: String) -> bool: return __way == "" or k == "town_play"):
		__shots.append([shot, town, FAR[shot], 0.0])
	for i in engines.size() if __way == "" else 0:
		var engine: Map3DSiegeEngine = engines[i]
		print("engine %d: %.0f m from %s, %.0f m long, %.0f m high" % [i, engine.at().distance_to(town), __siege.town, engine.reach() * 2.0, engine.high()])
		__shots.append(["engine_%d_near" % i, engine.at(), 320.0, 0.0])
		__shots.append(["engine_%d_behind" % i, engine.at().lerp(town, 0.25), 620.0, rad_to_deg(atan2(engine.at().x - town.x, engine.at().y - town.y))])


	for code: String in view._units._ways.towns:
		var way := view._units._ways.towns[code].way
		var out := rad_to_deg(atan2(way.x, way.y))
		var wall := town + way * view._units._walk.posts.radius_of(view._ctx, code, town)
		__shots.append(["wall_play", wall, 700.0, 0.0])
		__shots.append(["wall_front", wall, 260.0, out])
		__shots.append(["wall_side", wall, 200.0, out + 55.0])


func __turn_to(view: Map3DView) -> void:
	__at += 1
	var shot := __shots[__at]
	view.look_at_pack(view._ctx.to_pack(shot[1]), shot[2])
	view._rig.place(view._ctx.cam.target, view._ctx.cam.distance, shot[3])
	__next = _frames + WAIT
