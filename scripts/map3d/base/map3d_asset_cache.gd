class_name Map3DAssetCache
extends RefCounted
## What every 3D view loads and none of them changes, kept between views,
## as Map3DWorldCache keeps the world: a screen switch frees its
## view, and the next one would load it all again — the regiments' and couriers'
## .glb models (~0.5 s), the house meshes (~1.1 s),
## the bake's houses.csv (~0.26 s), the ground a camp keeps off (~1.3 s) and the woods' clumps (Map3DLayerTrees,
## ~0.5 s; kept there, by its own inputs) — ~2.4 s a swap, measured.
##
## Only what is read-only is kept: a view still makes its OWN nodes and its
## own materials (the house tints, the weather's uniforms on them), so two
## views never share a material the other one writes.

static var _scenes: Dictionary = {}   # path -> PackedScene, null when missing
static var _models: Dictionary[String, HouseModel] = {}   # by path, null when missing
static var _houses_key := ""
static var _houses_ground := ""  # the ground the kept rows are seated on (__ground_of)
static var _houses: Dictionary = {}
static var _farms: Dictionary = {}
static var _streets_key := ""
static var _streets: Dictionary[String, Array] = {}
static var _quays_key := ""
static var _quays: Dictionary[String, Array] = {}
static var _walls: Dictionary[bool, Dictionary] = {}  # carved -> settlement -> KeptWall, the longest unasked first
static var _clear_ground: Map3DCampGround
static var _clear_ground_of: Array = []  # what it was worked out of (__clear_ground_key)


## The PackedScene at `path`, loaded once; null when there is none.
static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	return _scenes[path]


## What is drawn of a house type's scene: its first MeshInstance3D's mesh, and the material each
## surface wears there (its override, edited in the scene, else the mesh's own).
class HouseModel:
	var mesh: Mesh
	var materials: Array[Material] = []

	func _init(shown: MeshInstance3D) -> void:
		mesh = shown.mesh
		for i in mesh.get_surface_count():
			materials.append(shown.get_active_material(i))


## The model of a house type's scene at `path` (its <type>.tscn, which inherits the .glb), loaded
## once; null when there is none.
static func house_model(path: String) -> HouseModel:
	if not _models.has(path):
		var packed := scene(path)
		var out: HouseModel
		if packed != null:
			var node := packed.instantiate()
			var shown := Map3DHouses.first_mesh_instance(node)
			if shown != null:
				out = HouseModel.new(shown)
			node.free()
		_models[path] = out
	return _models[path]


## The settlements' houses at `csv_path` (Map3DHouses.load_csv), parsed once per
## file version and ground. Each house keeps its seat on `world`'s ground
## (Map3DHouse.seat), so another ground gets
## a parse of its own: a seat sampled on one world's terrain is never read on
## another's. The same scene opened again is the same ground. One ground is kept,
## like Map3DWorldCache's one world, and no untouched copy beside it: they are tens of thousands,
## a parse a quarter of a second, and another world is far slower to
## open than that.
static func houses(csv_path: String, world: Node3D) -> Dictionary:
	var key := "%s@%d" % [csv_path, FileAccess.get_modified_time(csv_path)]
	var ground := __ground_of(world)
	if key != _houses_key or ground != _houses_ground:
		_houses_key = key
		_houses_ground = ground
		_walls.clear()  # built of the old rows, on the old ground
		var all := Map3DHouses.load_csv(csv_path)
		_houses = Map3DHouses.only(all, false)
		_farms = Map3DHouses.only(all, true)
	return _houses


## Whose ground `world` is: its scene's, so every copy opened from one scene shares it; its own
## when it was not opened from a scene.
static func __ground_of(world: Node3D) -> String:
	if world == null:
		return ""
	return world.scene_file_path if world.scene_file_path != "" else str(world.get_instance_id())


## The farmsteads and mills of the same file (Map3DHouses.LONE), kept with its settlements.
static func farms(csv_path: String, world: Node3D) -> Dictionary:
	houses(csv_path, world)
	return _farms


## The bake's streets at `csv_path` (Map3DStreets.load_csv), parsed once per file version.
static func streets(csv_path: String, place: Callable) -> Dictionary[String, Array]:
	var key := "%s@%d" % [csv_path, FileAccess.get_modified_time(csv_path)]
	if key != _streets_key:
		_streets_key = key
		_streets = Map3DStreets.load_csv(csv_path, place)
	return _streets


## The bake's quays at `csv_path` (Map3DQuays.load_csv), parsed once per file version.
static func quays(csv_path: String, place: Callable) -> Dictionary[String, Array]:
	var key := "%s@%d" % [csv_path, FileAccess.get_modified_time(csv_path)]
	if key != _quays_key:
		_quays_key = key
		_quays = Map3DQuays.load_csv(csv_path, place)
	return _quays


## The ground of `ctx`'s world that a camp and a town's fire keep off, as a view before worked it out; null
## when none did, or it was made of something else. It is read only.
static func clear_ground(ctx: Map3DContext, road_step: float) -> Map3DCampGround:
	return _clear_ground if _clear_ground != null and _clear_ground_of == __clear_ground_key(ctx, road_step) else null


## Keeps `ground`, worked out of `ctx`'s world (Map3DCampGround.of), for the next view.
static func keep_clear_ground(ctx: Map3DContext, road_step: float, ground: Map3DCampGround) -> void:
	var key := __clear_ground_key(ctx, road_step)
	if not key.is_empty():
		_clear_ground = ground
		_clear_ground_of = key


## All that Map3DCampGround.of reads. The houses and the streets go by their files: where they lie is the
## file's, and only their seats, which it does not read, are the ground's. [] when `ctx`'s are not the kept ones.
static func __clear_ground_key(ctx: Map3DContext, road_step: float) -> Array:
	if not is_same(ctx.houses(), _houses) or not is_same(ctx.farms(), _farms) or not is_same(ctx.streets(), _streets):
		return []
	var rivers := ctx.repo.map3d_dir().path_join("rivers.json")
	return [_houses_key, _streets_key, ctx.repo.map3d_dir(), ctx.meta.duplicate(true), road_step, ctx.repo.routes.hash(),
		FileAccess.get_modified_time(rivers) if FileAccess.file_exists(rivers) else 0,
		LookTables.number("map3d_road_width_m"), LookTables.number("map3d_trail_width_m"),
		LookTables.number("map3d_river_split_rise_m"), LookTables.number("map_route_smoothing_steps")]


## How many settlements' masonry is kept, plain and carved: what the opening view of a reign shows, and no more,
## since all of a map's would be half a gigabyte plain and three times that carved.
const WALLS_KEPT := {false: 24, true: 2}


## A settlement's masonry (Map3DLayerWalls) between views. The mesh is shared and only read: it wears no material,
## each view lays its own on its node.
class KeptWall:
	var mesh: ArrayMesh
	var looks := PackedInt32Array()  ## by surface, which of Map3DWallMasonry's it is
	var origin := Vector3.ZERO
	var fires: Array[Map3DTownFires.Fire] = []


## The masonry of settlement `code`, null when none is kept or it is not of these `houses` (houses(), which are
## other rows on another ground).
static func wall(houses_of: Dictionary, code: String, carved: bool) -> KeptWall:
	var kept: Dictionary = _walls.get(carved, {})
	if not is_same(houses_of, _houses) or not kept.has(code):
		return null
	var out: KeptWall = kept[code]
	kept.erase(code)
	kept[code] = out   # the last asked for is the last to go
	return out


static func keep_wall(houses_of: Dictionary, code: String, carved: bool, built: KeptWall) -> void:
	if not is_same(houses_of, _houses):
		return
	var kept: Dictionary = _walls.get_or_add(carved, {})
	kept.erase(code)
	kept[code] = built
	while kept.size() > int(WALLS_KEPT[carved]):
		kept.erase(kept.keys()[0])


## The next view works the clear ground out itself, as the first one does (a test of how it waits for it).
static func forget_clear_ground() -> void:
	_clear_ground = null
	_clear_ground_of = []


## Forget everything (a test that rebuilds an asset in place).
static func clear() -> void:
	forget_clear_ground()
	_scenes.clear()
	_models.clear()
	_houses_key = ""
	_houses_ground = ""
	_houses = {}
	_farms = {}
	_walls.clear()
	_streets_key = ""
	_streets = {}
	_quays_key = ""
	_quays = {}
