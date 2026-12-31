extends GutTest
## The mail soldier in the game (tools/units3d/mail_soldier/README.md, "In the game"): the infantry's man and the
## axemen's are one body in one material and one realm tint, each with his own arm's weapon and clips.

const ARMS: Array[String] = ["infantry", "axemen"]
const WALL: Array[String] = ["WALL_HIT", "WALL_CHOP", "TURTLE", "KNEEL"]


func _man(arm: String) -> Node3D:
	return autofree((GameArt.table(GameArt.ARMY_MODELS).of(arm) as PackedScene).instantiate()) as Node3D


func _mesh(man: Node3D) -> MeshInstance3D:
	return Map3DUnits.meshes(man)[0]


func test_both_arms_are_one_body_in_one_material_and_tint() -> void:
	var worn := _mesh(_man("infantry")).get_active_material(0) as StandardMaterial3D
	assert_same(_mesh(_man("axemen")).get_active_material(0), worn, "one material, so one atlas in memory")
	var tints := GameArt.table(GameArt.UNIT_REALM_TINT)
	assert_same(tints.of("axemen"), tints.of("infantry"))
	assert_same((tints.of("infantry") as ShaderMaterial).get_shader_parameter("albedo_atlas"), worn.albedo_texture,
		"the tint reads the atlas he wears, or he would go undyed")


func test_each_arm_keeps_its_own_clips() -> void:
	for arm in ARMS:
		var anim := _man(arm).find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for clip in WALL:
			assert_eq(anim.has_animation(clip), arm == "axemen", "%s: %s" % [arm, clip])


## `size` is the height drawn of the rest box, his helmet's point included; the old man's 0.62 for 1.6356 m is the scale of the foot.
func test_a_metre_of_him_is_drawn_as_long_as_before() -> void:
	for arm in ARMS:
		assert_almost_eq(LookTables.all().army_art[arm].size / Map3DUnits.model_size(_man(arm)).y, 0.62 / 1.6356, 0.0002, arm)
