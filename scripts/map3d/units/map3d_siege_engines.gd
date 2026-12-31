class_name Map3DSiegeEngines
extends RefCounted
## The siege engines before the besieged towns the crown knows of (BattleMapView.Ring). One stands for each engine the
## besiegers have built, at most map3d_siege_engines_most to a town: they are signs, not a count. So does the trestle
## with their ladders, from the first day's work on them, full once they are ready; during a storm over the walls the
## ladders are at the wall (Map3DWallLadders) and the trestle is gone. And the mouth of their mine, from the first
## day it is dug until it falls in, is given up or the siege is over: it opens away from the town, and so on the
## southernmost side there is ground on, where the map as it opens looks into it. Each stands beyond the
## walls beside a besieger's post (Map3DSiegePosts), on open ground clear of him, and throws at the town. An
## engine stands to the east or the west of the town if it may, where the map as it opens shows it from the side and its
## arm is seen. A path is trodden to each from behind the nearest regiment, where no road or river cuts it off. It stays where it
## was set until it is worn out or the siege is over; the regiments may move round it.

const TURNS: Array[float] = [0.35, -0.35, 0.45, -0.45, 0.6, -0.6, 0.8, -0.8]  ## how far round the ring from a besieger one is set, radians: beside his men, not before them
const STEPS := 8  ## how many steps of half its length outwards are tried on each side

const LADDERS := "ladders:%s:%d"
const BEHIND := 1.4  ## how far behind a regiment's middle its path to an engine begins, in its own room
const BEFORE := 1.5  ## how far before the mouth of a mine the ground is kept open, in half its length

const LADDERS_SIDE := 2  ## the trestle looks for its ground after the engines: from the third side on
const MINE := "mine:%s:0"

var engines: Dictionary[String, Map3DSiegeEngine] = {}  ## by key, "engine:<town>:<n>", LADDERS or MINE
var __rings: Array[BattleMapView.Ring] = []
var __refused: Dictionary[String, Array] = {}  ## key -> the besiegers' sides no ground was found on
var __moved := false


func apply_rings(rings: Array[BattleMapView.Ring]) -> void:
	__rings = rings


## One frame, after the pieces and the camps have their places; one more engine is set a call. `k` is the world metres
## one metre of its model takes.
func step(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, pieces: Dictionary, k: float) -> void:
	var wanted: Dictionary[String, BattleMapView.Ring] = {}
	for ring in __rings:
		for i in mini(ring.engines, int(LookTables.number("map3d_siege_engines_most"))):
			wanted["engine:%s:%d" % [ring.town, i]] = ring
		if ring.ladders > 0 and not ring.scaled:
			wanted[LADDERS % [ring.town, LADDERS_SIDE]] = ring
		if ring.mined:
			wanted[MINE % ring.town] = ring
	for key: String in engines.keys():
		if not wanted.has(key):
			engines[key].queue_free()
			engines.erase(key)
			walk.leave_stand(key)
			__moved = true
	for key: String in __refused.keys():
		if not wanted.has(key):
			__refused.erase(key)
	if Map3DSiegeSign.make_way(ctx, pieces, __signs()):
		__moved = true
	if k <= 0.0 or not walk.knows_ground():
		return
	for key in wanted:
		if engines.has(key) and engines[key].kind != __kind_of(key, wanted[key]):
			__change(layer, ctx, key, __kind_of(key, wanted[key]), k)
			return
		if not engines.has(key) and __set_up(layer, ctx, walk, key, wanted[key], k):
			return


## The world metres one metre of an engine's model takes: it has the measure of the figures it stands among.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView) -> float:
	return Map3DUnitCamps.scale_of(ctx, cam) * LookTables.number("map3d_camp_figure_m") / LookTables.number("map3d_siege_engine_figure_m")


## Sets the engine `key` before the town of `ring`; false while no besieger has his post, or on no side is there ground for it.
func __set_up(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, key: String, ring: BattleMapView.Ring, k: float) -> bool:
	var town := ctx.to_world(ring.at_pack)
	var sides: Array[float] = []
	for post: Map3DSiegePosts.Post in walk.posts.before(ring.town).values():
		sides.append((post.at - town).angle())
	if sides.is_empty() or __refused.get(key, []) == sides:
		return false
	var first := int(key.get_slice(":", 2))
	var engine := Map3DSiegeEngine.make(__kind_of(key, ring))
	if engine == null:
		__refused[key] = sides
		return false
	var room := engine.reach_m * k
	var radius := walk.posts.radius_of(ctx, ring.town, town)
	var tried := sides.duplicate()
	var mine := key == MINE % ring.town
	if mine:
		tried.sort_custom(func(a: float, b: float) -> bool: return sin(a) > sin(b))
	elif engine.kind == Map3DSiegeEngine.KIND:
		tried.sort_custom(func(a: float, b: float) -> bool: return absf(cos(a)) > absf(cos(b)))
	for i in sides.size():
		for turn in TURNS:
			var way := Vector2.from_angle(tried[(first + i) % tried.size()] + turn)
			for out in STEPS:
				var at := town + way * (radius + room * (2.0 + out * 0.5))
				if Map3DSiegeEngine.slope_at(at, -way, room, ctx.height_at).length() > Map3DSiegeEngine.LEAN \
						or not (walk.claim_stands(ctx, key, PackedVector2Array([at, at + way * room * BEFORE]), PackedFloat64Array([room, room * 0.7])) if mine else walk.claim_stand(ctx, key, at, room)):
					continue
				layer.add_child(engine)  # no owner: never saved into the authored scene
				engine.name = key.replace(":", "_")
				engine.lay(at, -way, k, ctx.height_at)
				__tread(ctx, walk, engine, ring.town)
				engines[key] = engine
				__moved = true
				return true
	engine.free()
	__refused[key] = sides
	return false


## The path to `engine` from behind the regiment nearest to it.
static func __tread(ctx: Map3DContext, walk: Map3DUnitWalk, engine: Map3DSiegeEngine, town: String) -> void:
	var near: Map3DSiegePosts.Post = null
	for post: Map3DSiegePosts.Post in walk.posts.before(town).values():
		if near == null or post.at.distance_to(engine.at()) < near.at.distance_to(engine.at()):
			near = post
	var from := near.at + (near.at - near.middle).normalized() * near.rooms[0] * BEHIND
	if walk.open_way(from, engine.at()):
		engine.tread(from, ctx.height_at)


## What stands for `key`, a key of the art table.
static func __kind_of(key: String, ring: BattleMapView.Ring) -> String:
	if key.begins_with("engine:"):
		return Map3DSiegeEngine.KIND
	if key.begins_with("mine:"):
		return "mine_mouth"
	return "ladders_ready" if ring.ladders >= 100 else "ladders_begun"


## The one of `kind` takes the place of the one that stands for `key`: the ladders are ready.
func __change(layer: Node3D, ctx: Map3DContext, key: String, kind: String, k: float) -> void:
	var next := Map3DSiegeEngine.make(kind)
	if next == null:
		return
	var old := engines[key]
	layer.add_child(next)  # no owner: never saved into the authored scene
	next.lay(old.at(), old.towards, k, ctx.height_at)
	if old.trod != Vector2.INF:
		next.tread(old.trod, ctx.height_at)
	next.visible = old.visible
	old.queue_free()
	engines[key] = next


# --- What the rest of the map asks -------------------------------------------------------

## The ground the engines have cleared of trees, each one's ragged edge `pad_share` of its height.
func clearings(pad_share: float) -> Array[Map3DUnitGround.Box]:
	return Map3DSiegeSign.clearings_of(__signs(), 0.75, pad_share)


## The engines' trodden ground, as the grass takes it (Map3DSwardBare).
func trodden() -> PackedVector3Array:
	var out := Map3DSiegeSign.trodden_by(__signs(), 0.9)
	for engine: Map3DSiegeEngine in engines.values():
		out.append_array(engine.path_trodden())
	return out


func __signs() -> Array[Map3DSiegeSign]:
	var out: Array[Map3DSiegeSign] = []
	out.assign(engines.values())
	return out


## Whether an engine stands, is gone or was hidden since this was last asked.
func take_moved() -> bool:
	var was := __moved
	__moved = false
	return was
