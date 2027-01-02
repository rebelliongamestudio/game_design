extends GutTest
## The scale soldier as installed (tools/units3d/scale_soldier/install.py), worn by the scale infantry: the heavy
## infantry's skeleton, sword, shield and clip lengths, 24 bones more for his skirt, in his own material and dye.

const DIR := "res://assets/3D/units/scale_infantry/scale_infantry"
const SKIRT_BONES := 24


func _man(arm: String) -> Node3D:
	var node := (GameArt.table(GameArt.ARMY_MODELS).of(arm) as PackedScene).instantiate() as Node3D
	add_child_autofree(node)
	return node


func _skeleton(man: Node3D) -> Skeleton3D:
	return man.find_child("Skeleton3D", true, false) as Skeleton3D


func test_he_has_the_heavy_infantrys_clips_in_length_and_loop() -> void:
	var his := Map3DUnits.find_anim(_man("scale_infantry"))
	var theirs := Map3DUnits.find_anim(_man("heavy_infantry"))
	assert_eq(his.get_animation_list(), theirs.get_animation_list())
	for clip: String in theirs.get_animation_list():
		assert_almost_eq(his.get_animation(clip).length, theirs.get_animation(clip).length, 0.001, clip)
		assert_eq(his.get_animation(clip).loop_mode, theirs.get_animation(clip).loop_mode, clip)


func test_his_skeleton_is_the_heavy_infantrys_and_the_skirts_bones() -> void:
	var his := _skeleton(_man("scale_infantry"))
	var theirs := _skeleton(_man("heavy_infantry"))
	assert_eq(his.get_bone_count(), theirs.get_bone_count() + SKIRT_BONES)
	for i in theirs.get_bone_count():
		var at := his.find_bone(theirs.get_bone_name(i))
		assert_gte(at, 0, theirs.get_bone_name(i))
		assert_true(his.get_bone_rest(at).is_equal_approx(theirs.get_bone_rest(i)), theirs.get_bone_name(i))


## The skirt falls by gravity (tools/units3d/scale_soldier/drape.py): on the march its bones move against the hips.
func test_the_skirt_moves_of_itself_on_the_march() -> void:
	var man := _man("scale_infantry")
	var skeleton := _skeleton(man)
	var player := Map3DUnits.find_anim(man)
	var bones := range(skeleton.get_bone_count()).filter(func(i: int) -> bool: return skeleton.get_bone_name(i).begins_with("skirt_"))
	assert_eq(bones.size(), SKIRT_BONES)
	player.play("MARCH")
	var turned := 0.0
	var first: Array[Quaternion] = []
	for share: float in [0.0, 0.25, 0.5, 0.75]:
		player.seek(player.get_animation("MARCH").length * share, true)
		for k in bones.size():
			var pose := skeleton.get_bone_pose_rotation(bones[k])
			if first.size() < bones.size():
				first.append(pose)
			turned = maxf(turned, pose.angle_to(first[k]))
	assert_gt(turned, deg_to_rad(5.0))


func test_one_mesh_in_his_own_material_and_dye() -> void:
	var meshes := Map3DUnits.meshes(_man("scale_infantry"))
	assert_eq(meshes.size(), 1)
	assert_eq(String(meshes[0].name), "scale_infantry")
	var mat := meshes[0].get_active_material(0) as BaseMaterial3D
	assert_eq(mat.albedo_texture.resource_path, DIR + "_atlas.jpg")
	assert_eq(mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "the skirt is open underneath: drawn two-sided")
	var tint := GameArt.table(GameArt.UNIT_REALM_TINT).of("scale_infantry") as ShaderMaterial
	assert_same(tint.get_shader_parameter("albedo_atlas"), mat.albedo_texture, "the dye reads the atlas he wears")
	assert_eq((tint.get_shader_parameter("tunic_mask") as Texture2D).get_size(), mat.albedo_texture.get_size())


## FarCloth, made at the import: small on the screen he wears the same clips, and his skirt stands still in them.
func test_his_far_clips_are_his_own_without_the_skirt() -> void:
	var man := _man("scale_infantry")
	var cloth := FarCloth.of(man.find_children("*", "AnimationPlayer", true, false)[0])
	assert_not_null(cloth)
	assert_eq(cloth.bones.size(), 24)
	assert_eq(cloth.clips.get_animation_list(), cloth.own.get_animation_list())
	for clip in cloth.own.get_animation_list():
		var whole := cloth.own.get_animation(clip)
		var bare := cloth.clips.get_animation(clip)
		assert_eq([bare.length, bare.loop_mode], [whole.length, whole.loop_mode], clip)
		var body := range(whole.get_track_count()).map(func(t: int) -> String: return str(whole.track_get_path(t))).filter(
			func(path: String) -> bool: return not ":skirt_" in path)
		assert_eq(range(bare.get_track_count()).map(func(t: int) -> String: return str(bare.track_get_path(t))), body, clip)


func test_recorded_within_budget() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/3D/units/units3d.json"))
	var row: Dictionary = info["scale_infantry"]
	assert_between(int(row["tris"]), 15000, 20000, "the foot figure's budget")
	assert_eq(int(row["bones"]), _skeleton(_man("scale_infantry")).get_bone_count())


## `size` is the height drawn of the rest box, his raised visor included.
func test_a_metre_of_him_is_drawn_as_long_as_a_metre_of_the_infantry() -> void:
	var drawn := func(arm: String) -> float: return LookTables.all().army_art[arm].size / Map3DUnits.model_size(_man(arm)).y
	assert_almost_eq(drawn.call("scale_infantry"), drawn.call("infantry"), 0.0002)
