class_name Map3DSiegeWays
extends RefCounted
## The side of a besieged town its besiegers go at, for the layer that draws the wall (Map3DLayerWalls.assault): where its
## wall is breached, and where the ladders lean in a storm. It is a place beside a regiment (Map3DSiegePosts), clear
## of all of them and of the engines so that they do not hide it, and turned to the south as far as it may be, where the map as
## it opens shows the wall's face. Once chosen it stays while the breach or the storm does, wherever the regiments go,
## and when the siege is over; a breach first seen then opens to the south.

const TURN := 0.1  ## the steps it is sought in round the town, radians
const CLEAR := 0.45  ## how far from a regiment or an engine it is clear of them, radians
const FAR := 0.95  ## no farther from the nearest regiment than this
const PATIENCE := 90  ## the steps a choice waits for every besieger to have his post

var towns: Dictionary[String, Map3DTownAssault] = {}
var __rings: Array[BattleMapView.Ring] = []
var __waited: Dictionary[String, int] = {}  ## by town


## `breached`: the towns whose walls are still down after their siege, and where they are on the pack.
func apply_rings(rings: Array[BattleMapView.Ring], breached: Dictionary[String, Vector2] = {}) -> void:
	__rings = rings.duplicate()
	for town in breached:
		var ring := BattleMapView.Ring.new()
		ring.town = town
		ring.at_pack = breached[town]
		ring.breached = true
		__rings.append(ring)


## One frame, after the posts have their places; true when something changed.
func step(ctx: Map3DContext, walk: Map3DUnitWalk, engines: Dictionary[String, Map3DSiegeEngine]) -> bool:
	var now: Dictionary[String, Map3DTownAssault] = {}
	var changed := false
	for ring in __rings:
		if not ring.breached and not ring.scaled:
			continue
		var was: Map3DTownAssault = towns.get(ring.town)
		var way := was.way if was != null else __side_of(ctx, walk, engines, ring)
		if way == Vector2.ZERO:
			continue
		__waited.erase(ring.town)
		now[ring.town] = Map3DTownAssault.new(way, ring.breached, ring.scaled)
		changed = changed or not now[ring.town].same(was)
	changed = changed or now.size() != towns.size()
	towns = now
	return changed


## ZERO while it waits for their posts.
func __side_of(ctx: Map3DContext, walk: Map3DUnitWalk, engines: Dictionary[String, Map3DSiegeEngine], ring: BattleMapView.Ring) -> Vector2:
	var posts := walk.posts.before(ring.town)
	__waited[ring.town] = __waited.get(ring.town, 0) + 1
	if posts.size() < ring.besiegers.size() and __waited[ring.town] < PATIENCE:
		return Vector2.ZERO
	var town := ctx.to_world(ring.at_pack)
	var taken: Array[Vector2] = []
	for post: Map3DSiegePosts.Post in posts.values():
		taken.append(post.at - town)
	for key in engines:
		if key.get_slice(":", 1) == ring.town:
			taken.append(engines[key].at() - town)
	var best := Vector2.DOWN
	var most := -INF
	for i in ceili(TAU / TURN):
		var way := Vector2.DOWN.rotated(i * TURN)
		if not posts.is_empty() and not posts.values().any(func(p: Map3DSiegePosts.Post) -> bool: return absf(way.angle_to(p.at - town)) <= FAR):
			continue
		var clear := CLEAR
		for side in taken:
			clear = minf(clear, absf(way.angle_to(side)))
		var worth := way.y + clear / CLEAR
		if worth > most:
			most = worth
			best = way
	return best
