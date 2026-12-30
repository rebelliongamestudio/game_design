class_name Map3DSiegeTents
extends RefCounted
## The tents behind the regiments drawn up before a besieged town (Map3DSiegePosts): three to five to a regiment, one of
## them its commander's round one, in an uneven group on the side away from the town, on open ground with no river
## or road between it and them. They stand as long as the regiment keeps its post.

const LEAST := 3
const MOST := 5
const ROUND := "tent_round"
const KINDS: Array[String] = ["tent_long", "tent_short"]
const TRIES := 40  ## spots tried for a tent
const APART := 0.85  ## the share of a tent's reach that is kept clear round it: their ropes may cross

var tents: Dictionary[String, Map3DSiegeTent] = {}  ## by key, "tent:<regiment>:<n>"
var __of: Dictionary[String, Vector2] = {}  ## regiment -> the post its tents are set for
var __due: Array[String] = []  ## the keys still to be set
var __moved := false


## One frame, after the pieces have their places; one more tent is set a call. `k` is the world metres one metre of its
## model takes, `cloth_of` gives a regiment's colour.
func step(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, pieces: Dictionary, k: float, cloth_of: Callable) -> void:
	for code: String in __of.keys():
		var post := walk.posts.post_of(code)
		if post == null or post.at != __of[code] or not pieces.has(code):
			__strike(walk, code)
	if Map3DSiegeSign.make_way(ctx, pieces, __signs()):
		__moved = true
	if k <= 0.0 or not walk.knows_ground():
		return
	for code: String in pieces:
		var post := walk.posts.post_of(code)
		if post != null and not __of.has(code):
			__of[code] = post.at
			for i in LEAST + absi(code.hash()) % (MOST - LEAST + 1):
				__due.append("tent:%s:%d" % [code, i])
	while not __due.is_empty():
		var key: String = __due.pop_front()
		var n := int(key.get_slice(":", key.get_slice_count(":") - 1))
		var code := key.trim_prefix("tent:").trim_suffix(":%d" % n)
		if __pitch(layer, ctx, walk, key, code, n, k, cloth_of):
			return


## The world metres one metre of a tent's model takes: it has the measure of the figures it stands among.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView) -> float:
	return Map3DUnitCamps.scale_of(ctx, cam) * LookTables.number("map3d_camp_figure_m") / LookTables.number("map3d_siege_tent_figure_m")


## Sets tent `n` of `code`; false where it finds no ground: the regiment has one fewer.
func __pitch(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, key: String, code: String, n: int, k: float, cloth_of: Callable) -> bool:
	var post := walk.posts.post_of(code)
	var chance := RandomNumberGenerator.new()
	chance.seed = key.hash()
	var tent := Map3DSiegeTent.make(ROUND if n == 0 else KINDS[chance.randi() % KINDS.size()])
	if tent == null:
		return false
	var back := (post.at - post.middle).normalized()
	var across := Vector2(-back.y, back.x)
	var room := tent.reach_m * k
	for i in TRIES:
		var wide := room * (1.2 + i * 0.08)
		var at := post.at + back * (post.rooms[0] + room * chance.randf_range(1.1, 2.0 + i * 0.05)) + across * wide * chance.randf_range(-1.0, 1.0)
		if not walk.open_way(post.at, at) or not walk.claim_stand(ctx, key, at, room * APART):
			continue
		layer.add_child(tent)  # no owner: never saved into the authored scene
		tent.fly(cloth_of.call(code))
		tent.lay(at, (-back).rotated(chance.randf_range(-1.1, 1.1)), k, ctx.height_at)
		tents[key] = tent
		__moved = true
		return true
	tent.free()
	return false


func __strike(walk: Map3DUnitWalk, code: String) -> void:
	__of.erase(code)
	for i in MOST:
		var key := "tent:%s:%d" % [code, i]
		__due.erase(key)
		if tents.has(key):
			tents[key].queue_free()
			tents.erase(key)
			walk.leave_stand(key)
			__moved = true


# --- What the rest of the map asks -------------------------------------------------------

## The ground the tents have cleared of trees, each one's ragged edge `pad_share` of its height.
func clearings(pad_share: float) -> Array[Map3DUnitGround.Box]:
	return Map3DSiegeSign.clearings_of(__signs(), 0.7, pad_share)


## The tents' trodden ground, as the grass takes it (Map3DSwardBare).
func trodden() -> PackedVector3Array:
	return Map3DSiegeSign.trodden_by(__signs(), 0.8)


func __signs() -> Array[Map3DSiegeSign]:
	var out: Array[Map3DSiegeSign] = []
	out.assign(tents.values())
	return out


## Whether a tent stands, is gone or was hidden since this was last asked.
func take_moved() -> bool:
	var was := __moved
	__moved = false
	return was
