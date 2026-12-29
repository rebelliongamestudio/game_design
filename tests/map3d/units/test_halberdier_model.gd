extends GutTest
## The halberdier's figure as installed (tools/units3d/halberdier/game_export.py): the spearman's body, clips
## and pavise (test_spearman_model.gd) with a halberd on the right hand's socket, worn by the halberdier arm.

const SuiteData := preload("res://tests/suite_data.gd")

const GLB := "res://assets/3D/units/%s/%s.glb"


func _model(arm: String) -> Node3D:
	var node := (load(GLB % [arm, arm]) as PackedScene).instantiate() as Node3D
	add_child_autofree(node)
	return node


func test_he_has_the_spearmans_clips_key_for_key_in_length_and_loop() -> void:
	var his := Map3DUnits.find_anim(_model("halberdier"))
	var spearman := Map3DUnits.find_anim(_model("spearman"))
	var clips := spearman.get_animation_list()
	assert_eq(his.get_animation_list(), clips)
	for clip: String in clips:
		assert_almost_eq(his.get_animation(clip).length, spearman.get_animation(clip).length, 0.001, clip)
		assert_eq(his.get_animation(clip).loop_mode, spearman.get_animation(clip).loop_mode, clip)


func test_one_mesh_on_the_foot_soldiers_rig_in_his_own_material() -> void:
	var node := (load(GameArt.path(GameArt.ARMY_MODELS, "halberdier")) as PackedScene).instantiate() as Node3D
	autofree(node)
	assert_not_null(node.get_node_or_null("inf_rig"), "the foot soldiers' inf_rig")
	assert_eq((node.find_child("Skeleton3D", true, false) as Skeleton3D).get_bone_count(), 70)
	var meshes := Map3DUnits.meshes(node)
	assert_eq(meshes.size(), 1)
	assert_eq(String(meshes[0].name), "halberdier")
	var mat := meshes[0].get_surface_override_material(0) as BaseMaterial3D
	assert_eq(mat.albedo_texture.resource_path, "res://assets/3D/units/halberdier/halberdier_halberdier_atlas.jpg")
	assert_eq(mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "the coat's skirt is open underneath: drawn two-sided")


## The blade is keyed on the weapon's socket alone: the hand and the foot are where the spearman's are, in every clip.
func test_the_blade_turns_in_the_fist_and_the_hand_stays_the_spearmans() -> void:
	var his := _model("halberdier")
	var spearman := _model("spearman")
	var a := his.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := spearman.find_child("Skeleton3D", true, false) as Skeleton3D
	var turned := 0.0
	for clip: String in ["MARCH", "WALK", "ATTACK", "DEFEND", "DEATH"]:
		for player: AnimationPlayer in [Map3DUnits.find_anim(his), Map3DUnits.find_anim(spearman)]:
			player.play(clip)
			player.seek(player.get_animation(clip).length * 0.4, true)
		for bone: String in ["hand.r", "hand.l", "head", "foot.l", "foot.r"]:
			var at := a.get_bone_global_pose(a.find_bone(bone)).origin
			assert_almost_eq(at.distance_to(b.get_bone_global_pose(b.find_bone(bone)).origin), 0.0, 0.002, "%s %s" % [clip, bone])
		var mine := a.get_bone_global_pose(a.find_bone("cc_weapon.r")).basis.get_rotation_quaternion()
		turned = maxf(turned, mine.angle_to(b.get_bone_global_pose(b.find_bone("cc_weapon.r")).basis.get_rotation_quaternion()))
	assert_gt(turned, deg_to_rad(15.0), "the export carries the blade's turn")


func test_recorded_within_budget() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/3D/units/units3d.json"))
	var row: Dictionary = info["halberdier"]
	assert_between(int(row["tris"]), 15000, 20000, "the foot figure's budget")
	assert_eq(row["actions"], (info["spearman"] as Dictionary)["actions"])


func test_his_arm_wears_him_at_the_spearmans_scale_and_dye() -> void:
	var repo: DataRepository = SuiteData.repo()
	var built: Array[float] = []
	for arm: String in ["halberdier", "spearman"]:
		var unit := Unit.from_row({"regiment_code": arm, "organization_arm": arm, "is_royal": false, "is_naval": false})
		assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, unit)), arm)
		var piece := Map3DFormation.of_regiment(repo, UnitSign.of(repo, unit), 1, 1.6)
		autofree(piece.build.node)
		built.append(float(piece.build.size) / float(piece.build.height_m))
		assert_almost_eq(piece.build.loop_m(), 1.5356, 1e-9, "%s: in a battle he steps with his WALK, at its stride" % arm)
		assert_almost_eq(piece.build.loop_s(), 1.1, 0.001, "%s: 33 frames of it" % arm)
	assert_almost_eq(built[0], built[1], 0.0005, "a metre of him is drawn as long as a metre of the spearman")
	var tint := GameArt.table(GameArt.UNIT_REALM_TINT).of("halberdier") as ShaderMaterial
	assert_eq((tint.get_shader_parameter("albedo_atlas") as Texture2D).resource_path, "res://assets/3D/units/halberdier/halberdier_halberdier_atlas.jpg",
		"the dye reads his own atlas")
	assert_eq((tint.get_shader_parameter("tunic_mask") as Texture2D).resource_path, "res://assets/3D/units/spearman/spearman_tunic_mask.png",
		"by the spearman's mask, which is his texel for texel")
