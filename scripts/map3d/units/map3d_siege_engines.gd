class_name Map3DSiegeEngines
extends RefCounted
## The siege engines before the besieged towns the crown knows of (BattleMapView.Ring). One stands for each engine the
## besiegers have built, at most map3d_siege_engines_most to a town: they are signs, not a count. Each stands beyond the
## walls on the side where a besieger is drawn, on open ground clear of him, and throws at the town. It stays where it
## was set until it is worn out or the siege is over; the regiments may move round it.

const TURNS: Array[float] = [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6, 0.85, -0.85]  ## how far to a besieger's side one is set, radians: the nearest that will do
const STEPS := 8  ## how many steps of half its length outwards are tried on each side
const EDGE := 0.9  ## the share of the wall's pieces a town's radius holds: a tower that stands far out does not count

var engines: Dictionary[String, Map3DSiegeEngine] = {}  ## by key, "engine:<town>:<n>"
var __rings: Array[BattleMapView.Ring] = []
var __radius: Dictionary[String, float] = {}  ## by town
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
	for key: String in engines.keys():
		if not wanted.has(key):
			engines[key].queue_free()
			engines.erase(key)
			walk.leave_stand(key)
			__moved = true
	for key: String in __refused.keys():
		if not wanted.has(key):
			__refused.erase(key)
	__make_way(ctx, pieces)
	if k <= 0.0 or not walk.knows_ground():
		return
	for key in wanted:
		if not engines.has(key) and __set_up(layer, ctx, walk, key, wanted[key], k):
			return


## The world metres one metre of an engine's model takes: it has the measure of the figures it stands among.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView) -> float:
	return Map3DUnitCamps.scale_of(ctx, cam) * LookTables.number("map3d_camp_figure_m") / LookTables.number("map3d_siege_engine_figure_m")


## Sets the engine `key` before the town of `ring`; false while no besieger is drawn, or on no side is there ground for it.
func __set_up(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, key: String, ring: BattleMapView.Ring, k: float) -> bool:
	var town := ctx.to_world(ring.at_pack)
	var drawn := walk.shown_positions()
	var sides: Array[float] = []
	for code in ring.besiegers:
		if drawn.has(code) and (drawn[code] as Vector2) != town:
			sides.append((drawn[code] as Vector2 - town).angle())
	if sides.is_empty() or __refused.get(key, []) == sides:
		return false
	var first := int(key.get_slice(":", 2))
	var engine := Map3DSiegeEngine.make()
	if engine == null:
		__refused[key] = sides
		return false
	var room := engine.reach_m * k
	var radius := __radius_of(ctx, ring.town, town)
	for i in sides.size():
		for turn in TURNS:
			var way := Vector2.from_angle(sides[(first + i) % sides.size()] + turn)
			for out in STEPS:
				var at := town + way * (radius + room * (2.0 + out * 0.5))
				if Map3DSiegeEngine.slope_at(at, -way, room, ctx.height_at).length() > Map3DSiegeEngine.LEAN \
						or not walk.claim_stand(ctx, key, at, room):
					continue
				layer.add_child(engine)  # no owner: never saved into the authored scene
				engine.name = "Engine_%s_%d" % [ring.town, first]
				engine.lay(at, -way, k, ctx.height_at)
				engines[key] = engine
				__moved = true
				return true
	engine.free()
	__refused[key] = sides
	return false


## How far a town's walls stand from its `middle`, world metres; its houses, where it has no wall of its own.
func __radius_of(ctx: Map3DContext, town: String, middle: Vector2) -> float:
	if not __radius.has(town):
		var walls: Array[float] = []
		var houses: Array[float] = []
		for house: Map3DHouse in ctx.houses().get(town, []):
			(walls if house.type.contains("wall") else houses).append(house.at.distance_to(middle))
		var far := houses if walls.is_empty() else walls
		far.sort()
		__radius[town] = 0.0 if far.is_empty() else far[int((far.size() - 1) * EDGE)]
	return __radius[town]


## An engine is not drawn while a battle's block stands on its ground.
func __make_way(ctx: Map3DContext, pieces: Dictionary) -> void:
	for key in engines:
		var engine := engines[key]
		var free := true
		for piece: Map3DPiece in pieces.values():
			if piece.in_battle() and Map3DUnitCamps.places_of(ctx, piece).any(
					func(place: Vector2) -> bool: return place.distance_to(engine.at()) < engine.reach()):
				free = false
				break
		if engine.visible != free:
			engine.visible = free
			__moved = true


# --- What the rest of the map asks -------------------------------------------------------

## The ground the engines have cleared of trees, each one's ragged edge `pad_share` of its height.
func clearings(pad_share: float) -> Array[Map3DUnitGround.Box]:
	var out: Array[Map3DUnitGround.Box] = []
	for engine: Map3DSiegeEngine in engines.values():
		if engine.visible:
			out.append(Map3DUnitGround.Box.new(engine.at(), Vector2.ONE * engine.reach() * 0.75, 0.0, engine.high() * pad_share, engine.position.y))
	return out


## The engines' trodden ground, as the grass takes it (Map3DSwardBare).
func trodden() -> PackedVector3Array:
	var out := PackedVector3Array()
	for engine: Map3DSiegeEngine in engines.values():
		out.append_array(Map3DUnitCamps.disc(engine.at(), engine.reach() * 0.9))
	return out


## Whether an engine stands, is gone or was hidden since this was last asked.
func take_moved() -> bool:
	var was := __moved
	__moved = false
	return was
