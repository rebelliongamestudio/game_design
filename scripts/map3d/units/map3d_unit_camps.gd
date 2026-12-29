class_name Map3DUnitCamps
extends RefCounted
## Snapshot-only camp presentation. Facilities stay at the saved site and go up and come down with what the
## saved camp says stands. Where a camp may stand is the kernel's rule (CampSystem), so what it says stands is
## shown: each facility follows the slope it lies on with its posts plumb, on a gentle spot where there is one,
## and its men have felled the trees there (`clearings`, for Map3DUnitGround). It keeps off water and off what
## is built (Map3DCampGround). The first camp of a view has that ground worked out on a worker thread and is
## pitched once it is there.

const FACILITIES := ["CommandTent", "TentA", "TentB", "SupplyCart", "Stores", "Watch"]
const TENTS := ["CommandTent", "TentA", "TentB"]  ## these rise and sink as they go up and come down
## How many steps from its authored spot a facility is moved at most to find free ground.
const SEARCH_RINGS := 2
var camps: Dictionary = {}  ## code -> unowned runtime camp root
var empty: Dictionary[Vector2i, Node3D] = {}  ## where an abandoned camp stands, whole metres -> its root
var _snapshot := Map3DSnapshot.new()
var _ground: Map3DCampGround  ## what the camps keep off, null until it is worked out
var __changed := false  ## a facility stands or is gone since `take_changed` was asked


func apply_snapshot(snapshot: Map3DSnapshot) -> void:
	_snapshot = snapshot


static func asset_key(phase: String) -> String:
	return phase if phase in ["building", "camped", "packing"] else ""


## The share of the facilities that stands at the day's `share`: a camp goes up, and comes down, from the
## day's start on, a whole one in `work_days`; one that was told to only today begins tomorrow.
static func progress(camp: Map3DSnapshot.Camp, day: int, share: float, work_days: float) -> float:
	var stands := clampf(float(camp.stands.build_progress) / CampSystem.WHOLE, 0.0, 1.0)
	var worked := share / maxf(work_days, 0.001) if camp.stands.last_updated_day < day else 0.0
	match asset_key(camp.stands.phase):
		"camped":
			return 1.0
		"building":
			return minf(1.0, stands + (0.0 if camp.under_attack else worked))
		"packing":
			return maxf(0.0, stands - worked)
	return 0.0


static func facility_share(standing: float, index: int, count: int) -> float:
	return clampf(standing * count - index, 0.0, 1.0)


## The first free spot of a finite grid round `at`, ring by ring, null when every one is wet
## or occupied. Never fall back to the blocked authored location.
static func clear_site(at: Vector2, step: float, allowed: Callable) -> Variant:
	for ring: int in SEARCH_RINGS + 1:
		for z: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var candidate := at + Vector2(x, z) * step
				if bool(allowed.call(candidate)):
					return candidate
	return null


## How the land lies under `points` (world XZ), as the plane nearest to it: x and z are its rise a metre along
## each axis, y the height at `at` of that plane let down until it is nowhere above the land.
static func lie_of(points: PackedVector2Array, at: Vector2, height_at: Callable) -> Vector3:
	var middle := Vector2.ZERO
	var level := 0.0
	for p in points:
		middle += p / points.size()
		level += float(height_at.call(p)) / points.size()
	var across := Vector3.ZERO  # the sums of x x, z z and x z about the middle
	var rise := Vector2.ZERO  # and of x and z by the height over the level
	for p in points:
		var d := p - middle
		across += Vector3(d.x * d.x, d.y * d.y, d.x * d.y)
		rise += d * (float(height_at.call(p)) - level)
	var det := across.x * across.y - across.z * across.z
	var slope := Vector2.ZERO
	if det > 0.0001:
		slope = Vector2(rise.x * across.y - rise.y * across.z, rise.y * across.x - rise.x * across.z) / det
	var down := 0.0
	for p in points:
		down = minf(down, float(height_at.call(p)) - level - slope.dot(p - middle))
	return Vector3(slope.x, level + slope.dot(at - middle) + down, slope.y)


static func behind(xz: Vector2, yaw: float, d: float) -> Vector2:
	return xz + Vector2(sin(yaw), cos(yaw)) * d


func sync(layer: Node3D, ctx: Map3DContext, game: Map3DGameView, road_step: float, code: String, _piece: Map3DPiece, _xz: Vector2,
		_yaw: float, k: float, back_m: float) -> void:
	var camped: Map3DSnapshot.Camp = _snapshot.camps.get(code)
	var key := asset_key(camped.stands.phase) if camped != null and not code.begins_with(Sighting.GHOST_CODE) else ""
	if key == "" or camped.stands.site == null:
		_drop(code)
		return
	if not __finds_ground(ctx, road_step):
		return
	if not camps.has(code):
		var camp := __pitch(layer, key, "Camp_" + code.replace(":", "_"))
		if camp == null:
			return
		camps[code] = camp
	var node: Node3D = camps[code]
	__settle(ctx, node, camped.stands.site.at(), k, back_m)
	var share := 1.0 if _snapshot.day_committed else maxf(game.share_of(_snapshot.absolute_day), 0.0)
	var standing := progress(camped, _snapshot.absolute_day, share,
		ctx.repo.bal("army_camp_work_days"))
	__show(node, standing)


## The camps nobody lives in, whole, each where it was left.
func sync_empty(layer: Node3D, ctx: Map3DContext, road_step: float, k: float, back_m: float) -> void:
	for at: Vector2i in empty.keys():
		if not at in _snapshot.abandoned_camps:
			empty[at].queue_free()
			empty.erase(at)
			__changed = true
	if _snapshot.abandoned_camps.is_empty() or not __finds_ground(ctx, road_step):
		return
	for at in _snapshot.abandoned_camps:
		if not empty.has(at):
			var camp := __pitch(layer, asset_key("camped"), "EmptyCamp_%d_%d" % [at.x, at.y])
			if camp == null:
				return
			empty[at] = camp
		__settle(ctx, empty[at], at, k, back_m)
		__show(empty[at], 1.0)


## Whether the ground the camps keep off is worked out.
func __finds_ground(ctx: Map3DContext, road_step: float) -> bool:
	if _ground == null:
		_ground = ctx.clear_ground.find(ctx, road_step)
	return _ground != null


## A camp's model under `layer`, null where there is none.
func __pitch(layer: Node3D, key: String, called: String) -> Node3D:
	var path := GameArt.path(GameArt.CAMP_MODELS, key)
	var scene := Map3DAssetCache.scene(path) if path != "" else null
	if path != "" and scene == null:
		Map3DWorldLoader.warn_once("units:" + path, "map3d units: no model at " + path)
	var camp := scene.instantiate() as Node3D if scene != null else null
	if camp != null:
		camp.name = called
		layer.add_child(camp)  # no owner: never saved into the authored scene
	return camp


## Stands the camp `node` at `site`, whole metres, at the scale `k`. A turn by its regiment does not move it.
func __settle(ctx: Map3DContext, node: Node3D, site: Vector2i, k: float, back_m: float) -> void:
	var at := ctx.to_world(MapCoords.metres_to_pack(ctx.repo, site))
	var layout_key := [at, k]
	if node.get_meta("layout_key", []) == layout_key:
		return
	var anchor := behind(at, 0.0, back_m * k)
	node.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3(anchor.x, 0.0, anchor.y))
	_layout(ctx, node)
	node.set_meta("layout_key", layout_key)
	__changed = true


## Shows the share `standing` of the camp's facilities.
func __show(node: Node3D, standing: float) -> void:
	var facilities: Array = node.get_meta("facilities", [])
	for i: int in facilities.size():
		var f: Dictionary = facilities[i]
		var facility: Node3D = f["node"]
		var part := facility_share(standing, i, facilities.size())
		var stands := bool(f["placed"]) and part > 0.0
		if facility.visible != stands:
			facility.visible = stands
			__changed = true
		var basis: Basis = f["basis"]
		facility.basis = basis * Basis.from_scale(Vector3(1.0, maxf(part, 0.0001), 1.0)) \
			if String(facility.name) in TENTS else basis


## The ground the facilities standing for `code` cover, world XZ.
func covered(code: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not camps.has(code):
		return out
	for f: Dictionary in (camps[code] as Node3D).get_meta("facilities", []):
		if bool(f["placed"]):
			out.append(f["ground"])
	return out


## The ground each camp has cleared of trees: one box round what stands of it, its ragged edge
## `pad_share` of its highest facility.
func clearings(pad_share: float) -> Array[Map3DUnitGround.Box]:
	var out: Array[Map3DUnitGround.Box] = []
	for root: Node3D in camps.values() + empty.values():
		var ground := Rect2()
		var high := 0.0
		var y := 0.0
		for f: Dictionary in root.get_meta("facilities", []):
			if (f["node"] as Node3D).visible:
				ground = f["ground"] if high == 0.0 else ground.merge(f["ground"])
				high = maxf(high, f["high"])
				y = (f["node"] as Node3D).global_position.y
		if high > 0.0:
			out.append(Map3DUnitGround.Box.new(ground.get_center(), ground.size * 0.5, 0.0, high * pad_share, y))
	return out


## Whether what `clearings` gives has changed since this was last asked.
func take_changed() -> bool:
	var was := __changed
	__changed = false
	return was


func _drop(code: String) -> void:
	if camps.has(code):
		(camps[code] as Node3D).queue_free()
		camps.erase(code)
		__changed = true


func prune(pieces: Dictionary) -> void:
	for code: String in camps.keys():
		if not pieces.has(code):
			_drop(code)


## Full authored bounds in this node's frame, including nested GLB meshes.
static func authored_box(node: Node3D) -> AABB:
	var out := AABB()
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out = (node as MeshInstance3D).mesh.get_aabb()
	for child: Node in node.get_children():
		if child is Node3D:
			var b := (child as Node3D).transform * authored_box(child)
			if b.size != Vector3.ZERO:
				out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func _layout(ctx: Map3DContext, root: Node3D) -> void:
	var placed: Array = []
	var facilities: Array = []
	for name: String in FACILITIES:
		var node := root.get_node_or_null(NodePath(name)) as Node3D
		if node == null:
			continue
		var authored: Transform3D = node.get_meta("authored_transform", node.transform)
		node.set_meta("authored_transform", authored)
		node.transform = authored
		var box := authored_box(node)
		var scale := node.global_basis.get_scale().x
		var yaw := node.global_rotation.y
		var at := Vector2(node.global_position.x, node.global_position.z)
		var h := Map3DHouse.new("", at, scale, rad_to_deg(yaw))
		var step := maxf(box.size.x, box.size.z) * scale
		var steep: Array[Vector3] = []  # the free spots steeper than a camp's ground may be: how steep, x, z
		var found: Variant = clear_site(at, step, func(p: Vector2) -> bool:
			h.at = p
			if not _clear(ctx, h, box, placed):
				return false
			var under := __lie(ctx, h, box)
			var rises := Vector2(under.x, under.z).length()
			if rises > ctx.repo.bal("army_camp_max_slope") / 1000.0:
				steep.append(Vector3(rises, p.x, p.y))
				return false
			return true)
		if found == null and not steep.is_empty():
			steep.sort()
			found = Vector2(steep[0].y, steep[0].z)  # the gentlest
		if found != null:
			h.at = found
			var lie := __lie(ctx, h, box)
			# a shear and not a turn: what lies along the ground follows it, what stands on it stays plumb
			node.global_transform = Transform3D(
				Basis(Vector3(1.0, lie.x, 0.0), Vector3.UP, Vector3(0.0, lie.z, 1.0)) * node.global_basis,
				Vector3(found.x, lie.y + ctx.repo.bal("map3d_house_seat_clear_m") - box.position.y * scale, found.y))
			placed.append(Map3DHouseApron.corners(h, box, 0.0))
		facilities.append({"node": node, "basis": node.basis, "placed": found != null, "high": box.size.y * scale,
			"ground": MapGeometry.bounds(placed[-1]) if found != null else Rect2()})
	root.set_meta("facilities", facilities)


## How the land lies under a facility of bounds `box` at `h` (lie_of).
static func __lie(ctx: Map3DContext, h: Map3DHouse, box: AABB) -> Vector3:
	return lie_of(Map3DHouses.footprint_grid(h, box, ctx.repo.bal("map3d_house_ground_inset"),
		int(ctx.repo.bal("map3d_house_ground_samples"))), h.at, ctx.height_at)


## Whether a facility of bounds `box` may stand at `h`: off the ground's obstacles and the `placed`
## footprints, on dry land.
func _clear(ctx: Map3DContext, h: Map3DHouse, box: AABB, placed: Array) -> bool:
	var footprint := Map3DHouseApron.corners(h, box, 0.0)
	if not _ground.clear(footprint) or placed.any(func(other: PackedVector2Array) -> bool:
			return not Geometry2D.intersect_polygons(footprint, other).is_empty()):
		return false
	for p: Vector2 in Map3DHouses.footprint_grid(h, box, 1.0, int(ctx.repo.bal("map3d_house_ground_samples"))):
		if bool(_ground.at_sea.call(p)) or not MapEconomy.contains_land(ctx.repo, ctx.to_pack(p)):
			return false
	return true
