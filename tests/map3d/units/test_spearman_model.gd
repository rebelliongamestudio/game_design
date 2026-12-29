extends GutTest
## The spearman's figure as installed (tools/units3d/spearman/game_export.py) and as worn: the spearman arm's
## units are drawn with scenes/models/units/spearman.tscn, and a unit of another arm whose roster row names him
## as its `figure` is too, while its piece stays its arm's (Map3DFormation.figure_of).

const SuiteData := preload("res://tests/suite_data.gd")

const GLB := "res://assets/3D/units/spearman/spearman.glb"
## The clips the map plays for him.
const PLAYED_LOOPS: Array[String] = ["MARCH", "WALK", "GARRISON", "STANDBY", "DEFEND"]
const STRIKES: Array[String] = ["ATTACK", "ATTACK_2"]
const DUEL: Array[String] = ["BLOCK", "BLOCK_2", "HIT", "HIT_2"]
const FALLS: Array[String] = ["DEATH", "DEATH_2"]
## The clips shipped for the hooks that are not written yet.
const WAITING_LOOPS: Array[String] = ["TURTLE", "BRACE", "BRACE_L", "BRACE_R"]
const WAITING_ONCE: Array[String] = ["WALL_HIT", "CROUCH_IN", "CROUCH_OUT", "KNEEL"]


func test_the_spearman_carries_his_clips_and_his_gear() -> void:
	var node: Node = (load(GLB) as PackedScene).instantiate()
	autofree(node)
	assert_not_null(node.get_node_or_null("inf_rig"), "the armature is the foot soldiers' inf_rig")
	var player: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
	for clip in PLAYED_LOOPS + WAITING_LOOPS:
		assert_true(player.has_animation(clip), clip)
		assert_eq(player.get_animation(clip).loop_mode, Animation.LOOP_LINEAR, clip + " loops (set in the .import)")
	for clip in STRIKES + DUEL + FALLS + ["CHEER"] + WAITING_ONCE:
		assert_true(player.has_animation(clip), clip)
		assert_eq(player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
	# 36 keyed frames at 30 a second
	assert_almost_eq(player.get_animation("MARCH").length, 35.0 / 30.0, 0.001, "MARCH is timed at 30 frames a second")
	var skeleton: Skeleton3D = node.find_child("Skeleton3D", true, false)
	assert_eq(skeleton.get_bone_count(), 70, "the deform bones and the two sockets")
	assert_gte(skeleton.find_bone("cc_weapon.r"), 0, "the spear's socket")
	assert_gte(skeleton.find_bone("cc_weapon.l"), 0, "the pavise's socket")
	var meshes := Map3DUnits.meshes(node)
	assert_eq(meshes.size(), 1, "one skinned mesh")
	assert_eq(String(meshes[0].name), "spearman")
	assert_eq(meshes[0].mesh.get_surface_count(), 1, "one material on one atlas")


## An action's clip is the first whose name ends with it, so WALL_HIT must never answer for HIT.
func test_each_action_the_map_asks_for_finds_its_own_clip() -> void:
	var node: Node = (load(GameArt.path(GameArt.ARMY_MODELS, "spearman")) as PackedScene).instantiate()
	autofree(node)
	var player := Map3DUnits.find_anim(node)
	for clip in PLAYED_LOOPS + STRIKES + DUEL + FALLS + ["CHEER", "PIVOT_LEFT", "PIVOT_RIGHT"]:
		assert_eq(Map3DAnimator.clip_named(player, clip), clip, clip)
	var mat := Map3DUnits.meshes(node)[0].get_surface_override_material(0) as BaseMaterial3D
	assert_not_null(mat, "the scene's own material on the atlas")
	assert_eq(mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "the coat's skirt is open underneath: drawn two-sided")


## A fall drops the spear and the pavise: their sockets leave the fists, so each fall keys them.
func test_the_falls_carry_the_gear_to_the_ground() -> void:
	var node := (load(GLB) as PackedScene).instantiate() as Node3D
	add_child_autofree(node)
	var player: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
	var skeleton: Skeleton3D = node.find_child("Skeleton3D", true, false)
	var spear := skeleton.find_bone("cc_weapon.r")
	var fist := skeleton.find_bone("hand.r")
	assert_gte(fist, 0, "the right hand")
	for clip in FALLS:
		player.play(clip)
		player.seek(0.0, true)
		var held := skeleton.get_bone_global_pose(spear).origin.distance_to(skeleton.get_bone_global_pose(fist).origin)
		player.seek(player.get_animation(clip).length, true)
		var dropped := skeleton.get_bone_global_pose(spear).origin.distance_to(skeleton.get_bone_global_pose(fist).origin)
		assert_lt(held, 0.25, clip + " starts with the spear in the fist")
		assert_gt(dropped, 0.5, clip + " ends with the spear out of the fist (%.2f m)" % dropped)


func test_the_spearman_is_recorded_within_budget() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/3D/units/units3d.json"))
	var row: Dictionary = info["spearman"]
	assert_between(int(row["tris"]), 15000, 20000, "the foot figure's budget")
	assert_eq(int(row["bones"]), 70)
	assert_eq(int(row["fps"]), 30)
	assert_gt(float(row["stride_m"]), 0.0, "measured off his own MARCH")
	for clip: String in PLAYED_LOOPS + STRIKES + DUEL + FALLS + ["CHEER"] + WAITING_LOOPS + WAITING_ONCE:
		assert_true((row["actions"] as Dictionary).has(clip), clip)


func test_the_realm_tints_mask_covers_the_coat_and_the_pavise() -> void:
	var mask := load("res://assets/3D/units/spearman/spearman_tunic_mask.png") as Texture2D
	var atlas := load("res://assets/3D/units/spearman/spearman_spearman_atlas.jpg") as Texture2D
	assert_not_null(mask, "exported with the atlases (tools/units3d/spearman/game_export.py)")
	assert_eq(mask.get_size(), atlas.get_size(), "in the atlas's frame")
	var img := Image.load_from_file(ProjectSettings.globalize_path(mask.resource_path))  # the import is compressed
	img.convert(Image.FORMAT_L8)
	var share := func(region: Rect2i) -> float:
		var set_texels := 0
		for byte in img.get_region(region).get_data():
			if byte > 127:
				set_texels += 1
		return float(set_texels) / float(region.size.x * region.size.y)
	var w := img.get_width()
	var h := img.get_height()
	# the exporter reports 0.2308 of the atlas: the wool of the coat, and the painted field of the pavise
	assert_between(share.call(Rect2i(0, 0, w, h)), 0.2, 0.26, "the coat's wool and the pavise's paint")
	# the body's three quarters hold the coat; the pavise's front fills the top of the right-hand quarter
	assert_gt(share.call(Rect2i(0, 0, w * 3 / 4, h * 3 / 4)), 0.05, "the coat")
	assert_gt(share.call(Rect2i(w * 3 / 4, 0, w / 4 - w / 32, h * 7 / 16)), 0.5, "the pavise's painted front")
	var tint := GameArt.table(GameArt.UNIT_REALM_TINT).of("spearman") as ShaderMaterial
	assert_not_null(tint, "his coat and his pavise wear the realm's colour")
	assert_eq((tint.get_shader_parameter("tunic_mask") as Texture2D).resource_path,
		"res://assets/3D/units/spearman/spearman_tunic_mask.png", "by his own mask")
	# the wool's mean linear luminance under the mask, the pavise's paint levelled to it (the exporter reports 0.04)
	assert_almost_eq(float(tint.get_shader_parameter("tunic_luminance")), 0.04, 0.002)


func test_his_arm_wears_him_and_a_unit_named_to_and_no_other() -> void:
	var repo: DataRepository = SuiteData.repo()
	var plain := Unit.from_row({"regiment_code": "x", "organization_arm": "infantry", "is_royal": false, "is_naval": false})
	var named := plain.clone()
	named.regiment_code = "y"
	named.figure = "spearman"
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, named)), "spearman")
	assert_eq(Units.piece_of(repo, named), "infantry", "card, footprint and bodies stay the arm's")
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, plain)), "infantry", "the infantry keeps its own")
	var own := Unit.from_row({"regiment_code": "z", "organization_arm": "spearman", "is_royal": false, "is_naval": false})
	assert_eq(Units.piece_of(repo, own), "spearman")
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, own)), "spearman", "his arm wears him")
	var built := Map3DFormation.of_regiment(repo, UnitSign.of(repo, named), 1, 1.6)
	autofree(built.build.node)
	assert_eq(String(built.build.model), "spearman")
	assert_almost_eq(float(built.build.stride_m), 1.7408, 1e-9, "his own MARCH's stride (the lock's planted-sole speed x 35 frames)")
	assert_almost_eq(built.build.loop_m(), 1.5356, 1e-9, "in a battle he steps with his WALK")
	assert_almost_eq(built.build.loop_s(), 1.1, 0.001, "33 frames of it")
	var other := Map3DFormation.of_regiment(repo, UnitSign.of(repo, plain), 1, 1.6)
	autofree(other.build.node)
	assert_eq([other.build.loop_m(), other.build.loop_s()], [other.build.stride_m, other.build.clip_s], "the infantry with its MARCH")
	# a size draws the REST box at one map height, and his rest holds the spear upright (2.4988 m against
	# the infantry's 1.6357 m): his size is the infantry's times that ratio, so a metre of him is a metre of them
	assert_almost_eq(float(built.build.height_m), 2.4988, 0.001)
	assert_almost_eq(float(built.build.size) / float(built.build.height_m),
		float(other.build.size) / float(other.build.height_m), 0.0005, "drawn at the infantry's scale in the metre")


## The ground a loop of each walk covers is what its planted toe travels back a frame, over the loop.
func test_each_walk_covers_its_own_stride() -> void:
	var node := (load(GLB) as PackedScene).instantiate() as Node3D
	add_child_autofree(node)
	var player: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
	var skeleton: Skeleton3D = node.find_child("Skeleton3D", true, false)
	var toe := skeleton.find_bone("toes_01.l")
	var art: FigureArt = LookTables.all().army_art["spearman"]
	for spec: Array in [["MARCH", art.stride_m], ["WALK", art.step_stride_m]]:
		var frames := roundi(player.get_animation(spec[0]).length * 30.0)
		var at := func(frame: int) -> Vector3:
			player.play(spec[0])
			player.seek(frame / 30.0, true)
			return skeleton.get_bone_global_pose(toe).origin
		var travel := (at.call(24) as Vector3).distance_to(at.call(16)) / 8.0  # the left foot's stance in both
		assert_almost_eq(travel * frames, float(spec[1]), 0.02, "%s's stride" % spec[0])


func test_the_spearman_strikes_duels_and_falls() -> void:
	var art: FigureArt = LookTables.all().army_art["spearman"]
	var node: Node = (load(GameArt.path(GameArt.ARMY_MODELS, "spearman")) as PackedScene).instantiate()
	autofree(node)
	var player := Map3DUnits.find_anim(node)
	assert_eq(art.chains.get("ATTACK"), STRIKES, "in the ranks he thrusts low and high by turns")
	assert_true(Map3DDuel.duels(art, player), "his STRIKE, BLOCK and HIT clips are installed, each with a contact share")
	assert_eq(art.duel.get("STRIKE"), STRIKES)
	assert_eq(art.duel.get("BLOCK"), ["BLOCK", "BLOCK_2"])
	assert_eq(art.duel.get("HIT"), ["HIT", "HIT_2"])
	assert_eq(art.duel.get("DEATH"), FALLS, "a loss falls (Map3DDuelDriver.fall) instead of being freed at once")
	assert_eq(art.duel.get("CHEER"), ["CHEER"])
	for clip: String in WAITING_LOOPS + WAITING_ONCE:
		assert_false(art.contact.has(clip), clip + " waits for its hook: no row plays it")
