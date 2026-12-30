class_name Map3DSiegePosts
extends RefCounted
## Where the regiments that besiege a town the crown knows of are drawn (BattleMapView.Ring): not at their place in the
## kernel but drawn up beyond the walls, facing the town. Each takes the open ground nearest the side the kernel has it
## on and keeps ROOM_ROUND of the ring clear on either hand, so one or two stand on the ways in they came for, and the
## more there are, the fuller the ring; on the sea there is no ground, so nobody stands there. How far out each stands and how it is
## turned differ a little, by its code alone. It keeps its post until the kernel has it elsewhere or the siege is over. View-only.

const ROOM_ROUND := 0.85  ## how far apart along the ring two posts stand, radians, while there is ground for it
const TURN := 0.12  ## the steps a search takes round the ring, radians
const OUTWARDS := 5  ## how many steps of half its room outwards are tried on each bearing
const NEAR := 0.6  ## the ground left between the wall and the foremost of a regiment, its commander, in its own room
const LOOSE := 0.9  ## how much farther some stand, in their own room
const ASKEW := 0.15  ## the most one is turned off the town, radians
const EDGE := 0.9  ## the share of the wall's pieces a town's radius holds: a tower that stands far out does not count


class Post:
	var town := ""
	var middle := Vector2.ZERO  ## the town's, world XZ
	var here := Vector2.INF  ## the kernel's place it was chosen for, world XZ
	var rooms := PackedFloat64Array()  ## its men's and its commander's
	var at := Vector2.INF  ## INF while none is chosen
	var facing := Vector2.ZERO


var __posts: Dictionary[String, Post] = {}
var __radius: Dictionary[String, float] = {}  ## by town


## The sieges the crown knows of; the regiments that came to one or left one.
func apply_rings(ctx: Map3DContext, rings: Array[BattleMapView.Ring]) -> Array[String]:
	var was := __posts
	__posts = {}
	var changed: Array[String] = []
	for ring in rings:
		for code in ring.besiegers:
			var post: Post = was.get(code)
			if post == null or post.town != ring.town:
				post = Post.new()
				post.town = ring.town
				post.middle = ctx.to_world(ring.at_pack)
				changed.append(code)
			__posts[code] = post
	for code in was:
		if not __posts.has(code):
			changed.append(code)
	return changed


func besieges(code: String) -> bool: return __posts.has(code)
## `code`'s post; null for one that besieges nothing or has none yet.
func post_of(code: String) -> Post:
	var post: Post = __posts.get(code)
	return post if post != null and post.at != Vector2.INF else null


## The posts before `town`, by regiment.
func before(town: String) -> Dictionary[String, Post]:
	var out: Dictionary[String, Post] = {}
	for code in __posts:
		if __posts[code].town == town and __posts[code].at != Vector2.INF:
			out[code] = __posts[code]
	return out


## It goes away from its post, and takes one anew when it comes back.
func leave(code: String) -> void:
	if __posts.has(code):
		__posts[code].at = Vector2.INF


## Where the besieger `code` stands, `here` being the kernel's place of it and `shown` where it is drawn: `room` world
## metres round its men, and with a commander `lead` before them (0: none) `lead_room` round him. With no ground for it
## anywhere round the town it stands by its place as any regiment does: INF.
func stand(ctx: Map3DContext, stands: Map3DUnitStands, code: String, here: Vector2, shown: Vector2, room: float, lead: float, lead_room: float) -> Vector2:
	var post := __posts[code]
	var rooms := PackedFloat64Array([room, lead_room]) if lead > 0.0 else PackedFloat64Array([room])
	if post.at != Vector2.INF and post.here == here and post.rooms == rooms:
		return post.at
	stands.forget(code)
	post.at = Vector2.INF
	post.here = here
	post.rooms = rooms
	var radius := radius_of(ctx, post.town, post.middle)
	var from := shown if here.distance_to(post.middle) < radius * 0.5 else here  # it came to the town's very middle: the way it came
	var side := (from - post.middle).angle() if from != post.middle else 0.0
	var chance := RandomNumberGenerator.new()
	chance.seed = code.hash()
	var near := radius + maxf(room, lead + lead_room) + room * (NEAR + LOOSE * chance.randf())
	var askew := chance.randf_range(-ASKEW, ASKEW)
	var others: Array[float] = []
	for other: Post in before(post.town).values():
		others.append((other.at - post.middle).angle())
	for apart: float in [ROOM_ROUND, ROOM_ROUND * 0.5, 0.0]:
		for i in ceili(TAU / TURN):
			var bearing := side + TURN * ceilf(i * 0.5) * (1.0 if i % 2 == 0 else -1.0)
			if others.any(func(o: float) -> bool: return absf(angle_difference(o, bearing)) < apart):
				continue
			var way := Vector2.from_angle(bearing)
			for out in OUTWARDS:
				var at := post.middle + way * (near + room * 0.5 * out)
				var spots := PackedVector2Array([at, at - way * lead]) if lead > 0.0 else PackedVector2Array([at])
				if stands.claim_all(ctx, code, spots, rooms):
					post.at = at
					post.facing = (-way).rotated(askew)
					return at
	return Vector2.INF


## How far a town's walls stand from its `middle`, world metres; its houses, where it has no wall of its own.
func radius_of(ctx: Map3DContext, town: String, middle: Vector2) -> float:
	if not __radius.has(town):
		var walls: Array[float] = []
		var houses: Array[float] = []
		for house: Map3DHouse in ctx.houses().get(town, []):
			(walls if house.type.contains("wall") else houses).append(house.at.distance_to(middle))
		var far := houses if walls.is_empty() else walls
		far.sort()
		__radius[town] = 0.0 if far.is_empty() else far[int((far.size() - 1) * EDGE)]
	return __radius[town]
