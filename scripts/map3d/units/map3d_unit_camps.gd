class_name Map3DUnitCamps
extends RefCounted
## Snapshot-only camp presentation. Facilities stay at the saved site, stand
## plumb on their own ground, and go up and come down with what the saved camp says stands. The first camp of a view
## has its ground worked out on a worker thread (Map3DCampGround) and is pitched once that is there.

const FACILITIES := ["CommandTent", "TentA", "TentB", "SupplyCart", "Stores", "Watch"]
var camps: Dictionary = {}  ## code -> unowned runtime camp root
var empty: Dictionary[Vector2i, Node3D] = {}  ## where an abandoned camp stands, whole metres -> its root
var _snapshot := Map3DSnapshot.new()
var _ground: Map3DCampGround  ## what the camps keep off, null until it is worked out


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


## A finite neighbouring grid, returning no site when every candidate is wet
## or occupied. Never fall back to the blocked authored location.
static func clear_site(at: Vector2, step: float, allowed: Callable) -> Variant:
	if bool(allowed.call(at)):
		return at
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			if x == 0 and z == 0:
				continue
			var candidate := at + Vector2(x, z) * step
			if bool(allowed.call(candidate)):
				return candidate
	return null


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


## Shows the share `standing` of the camp's facilities.
func __show(node: Node3D, standing: float) -> void:
	var facilities: Array = node.get_meta("facilities", [])
	for i: int in facilities.size():
		var f: Dictionary = facilities[i]
		var facility: Node3D = f["node"]
		var part := facility_share(standing, i, facilities.size())
		facility.visible = bool(f["placed"]) and part > 0.0
		var size: Vector3 = f["scale"]
		facility.scale = Vector3(size.x, size.y * maxf(part, 0.0001), size.z) \
			if String(facility.name) in ["CommandTent", "TentA", "TentB"] else size


## The ground the facilities standing for `code` cover, world XZ.
func covered(code: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not camps.has(code):
		return out
	for f: Dictionary in (camps[code] as Node3D).get_meta("facilities", []):
		var node: Node3D = f["node"]
		if not bool(f["placed"]):
			continue
		var box := node.global_transform * authored_box(node)
		out.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return out


func _drop(code: String) -> void:
	if camps.has(code):
		(camps[code] as Node3D).queue_free()
		camps.erase(code)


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
		var original := node.scale
		var at := Vector2(node.global_position.x, node.global_position.z)
		var h := Map3DHouse.new("", at, scale, rad_to_deg(yaw))
		var step := maxf(box.size.x, box.size.z) * scale
		var found: Variant = clear_site(at, step, func(p: Vector2) -> bool:
			h.at = p
			return _clear(ctx, h, box, placed))
		if found != null:
			h.at = found
			var ground := Map3DHouses.ground_under(h, box, ctx.repo.bal("map3d_house_ground_inset"),
				int(ctx.repo.bal("map3d_house_ground_samples")), ctx.height_at)
			node.global_position = Vector3(found.x,
				ground.y + ctx.repo.bal("map3d_house_seat_clear_m") - box.position.y * scale, found.y)
			placed.append(Map3DHouseApron.corners(h, box, 0.0))
		facilities.append({"node": node, "scale": original, "placed": found != null})
	root.set_meta("facilities", facilities)


## Whether a facility of bounds `box` may stand at `h`: level enough, off
## the ground's obstacles and the `placed` footprints, on dry land with no trees.
func _clear(ctx: Map3DContext, h: Map3DHouse, box: AABB, placed: Array) -> bool:
	var footprint := Map3DHouseApron.corners(h, box, 0.0)
	if not _ground.clear(footprint) or placed.any(func(other: PackedVector2Array) -> bool:
			return not Geometry2D.intersect_polygons(footprint, other).is_empty()):
		return false
	var samples_a_side := int(ctx.repo.bal("map3d_house_ground_samples"))
	var ground := Map3DHouses.ground_under(h, box, ctx.repo.bal("map3d_house_ground_inset"), samples_a_side, ctx.height_at)
	if ground.y - ground.x > float(Map3DTables.all().bake["house_max_drop_m"]):
		return false
	var origin := Vector2(float(ctx.meta["pack_origin"][0]), float(ctx.meta["pack_origin"][1]))
	for p: Vector2 in Map3DHouses.footprint_grid(h, box, 1.0, samples_a_side):
		if _ground.wooded(p, origin) or bool(_ground.at_sea.call(p)) or not MapEconomy.contains_land(ctx.repo, ctx.to_pack(p)):
			return false
	return true
