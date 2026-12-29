extends RefCounted
## The empty 3D world the map's tests open: a bare Node3D carrying a build's
## `map3d_world` meta — no Terrain3D, no rivers, no layers of its own — saved
## in this run's own directory (tests/run_dir.gd). GameRoot's tests point
## every new view at it through Map3DView.world_override (a
## GameRoot that opens the pack's real build loads the whole Terrain3D and
## every house, seconds a test, for assertions about signals and panels).
##
## The suites of a run share one (`empty`), with its roads and trails baked beside it as a build's are
## (Map3DLayerBake): they, and the houses, are then worked out once and not for every map or suite. Nobody
## writes beside it. A suite that lays a file there, such as rivers.json, takes a world of its `own`.

const RunDir := preload("res://tests/run_dir.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const WORLD := {"m_per_px": 50.0, "pack_origin": [-64000.0, -23220.0],
	"pack_px": [2560, 929], "sea_y": 5.0}

static var _empty := ""


## The run's empty world, made the first time it is asked for; its path.
static func empty() -> String:
	if _empty == "":
		var path := own("empty_world")
		var repo := SuiteData.loaded()
		var row := Map3DQuality.row("high")   # the tier the suite runs at (tests/pre_run.gd)
		var dir := path.get_base_dir()
		var meshes := Map3DLayerBake.made(Map3DContext.new(repo, WORLD), dir, Map3DQualityView.new(repo, row))
		var saved := Map3DLayerBake.save(dir, row, Map3DLayerBake.key(repo, dir, row), meshes)
		if saved != OK:
			push_error("fixture_world: the empty world's layers are not saved (%s)" % error_string(saved))
		_empty = path
	return _empty


## An empty world in the directory `dir_name` of its own, with nothing baked; its path.
static func own(dir_name: String) -> String:
	var path := RunDir.dir(dir_name).path_join("world.tscn")
	var root := Node3D.new()
	root.name = "Fixture"
	root.set_meta("map3d_world", WORLD)
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, path)
	root.free()
	return path


## Every view made from now on opens the empty world.
static func open_in_views() -> void:
	Map3DView.world_override = empty()


## Views open the pack's build again, and the kept world is let go.
static func close_in_views() -> void:
	Map3DView.world_override = ""
	Map3DWorldCache.clear()
