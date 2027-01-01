extends GutTest
## The town militia's figure as installed (tools/units3d/militia_cloth/) and as worn: a raised town militia's
## unit (its roster row's `figure`, TownMilitia._FIGURE) is drawn with scenes/models/units/militia.tscn while
## its piece stays its first arm's (Map3DFormation.figure_of).

const SuiteData := preload("res://tests/suite_data.gd")

const GLB := "res://assets/3D/units/militia/militia.glb"
const LOOPS: Array[String] = ["MARCH", "GARRISON", "STANDBY", "DEFEND"]
const STRIKES: Array[String] = ["ATTACK", "SLASH", "ATTACK_VAR1", "ATTACK_2", "SLASH_2", "SLASH_3"]
const FALLS: Array[String] = ["DEATH", "DEATH_2"]
const DUEL: Array[String] = ["BLOCK", "BLOCK_2", "BLOCK_3", "BLOCK_4", "HIT", "HIT_2", "HIT_3"]


func test_the_militia_figure_carries_the_infantrys_skeleton_and_clips() -> void:
	var node: Node = (load(GLB) as PackedScene).instantiate()
	autofree(node)
	assert_not_null(node.get_node_or_null("inf_rig"), "the armature is the infantry's")
	var player: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
	for clip in LOOPS:
		assert_true(player.has_animation(clip), clip)
		assert_eq(player.get_animation(clip).loop_mode, Animation.LOOP_LINEAR, clip + " loops (set in the .import)")
	for clip in STRIKES + DUEL + FALLS:
		assert_true(player.has_animation(clip), clip)
		assert_eq(player.get_animation(clip).loop_mode, Animation.LOOP_NONE, clip + " plays once")
	# 34 keyed frames at 30 a second: an export at the source scene's 24 would read 1.375 s
	assert_almost_eq(player.get_animation("MARCH").length, 1.1, 0.001, "MARCH is timed at 30 frames a second")
	var skeleton: Skeleton3D = node.find_child("Skeleton3D", true, false)
	var infantry: Node = (load("res://assets/3D/units/infantry/infantry.glb") as PackedScene).instantiate()
	autofree(infantry)
	var theirs: Skeleton3D = infantry.find_child("Skeleton3D", true, false)
	assert_eq(skeleton.get_bone_count(), theirs.get_bone_count(), "no bone of his own")
	for i in skeleton.get_bone_count():
		assert_eq(skeleton.get_bone_name(i), theirs.get_bone_name(i))
		assert_true(skeleton.get_bone_rest(i).is_equal_approx(theirs.get_bone_rest(i)), skeleton.get_bone_name(i))
	var clips: AnimationPlayer = infantry.find_child("AnimationPlayer", true, false)
	for clip in clips.get_animation_list():
		assert_true(player.has_animation(clip), clip + ": none falls back to another")
	assert_gte(skeleton.find_bone("cc_weapon.r"), 0, "the sword's socket")
	assert_gte(skeleton.find_bone("cc_weapon.l"), 0, "the shield's socket")
	var meshes := Map3DUnits.meshes(node)
	assert_eq(meshes.size(), 1, "one skinned mesh")
	assert_eq(String(meshes[0].name), "militia")
	assert_eq(meshes[0].mesh.get_surface_count(), 1, "one material on one atlas")
	var mat := meshes[0].mesh.surface_get_material(0) as BaseMaterial3D
	assert_eq(mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "the coat is open underneath: drawn two-sided")


func test_the_militia_is_recorded_within_budget() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/3D/units/units3d.json"))
	var row: Dictionary = info["militia"]
	assert_between(int(row["tris"]), 15000, 20000, "the infantry figure's budget")
	assert_eq(int(row["bones"]), 70)
	assert_eq(int(row["fps"]), 30)
	assert_eq(float(row["stride_m"]), float((info["infantry"] as Dictionary)["stride_m"]), "the infantry's MARCH")
	for clip: String in LOOPS + STRIKES + DUEL + FALLS:
		assert_true((row["actions"] as Dictionary).has(clip), clip)


func test_the_realm_tints_mask_covers_the_dyed_cloth_only() -> void:
	var mask := load("res://assets/3D/units/militia/militia_tunic_mask.png") as Texture2D
	var atlas := load("res://assets/3D/units/militia/militia_militia_atlas.jpg") as Texture2D
	assert_not_null(mask, "exported with the atlases (tools/units3d/militia_cloth/game_files.py)")
	assert_eq(mask.get_size(), atlas.get_size(), "in the atlas's frame")
	var img := Image.load_from_file(ProjectSettings.globalize_path(mask.resource_path))  # the import is compressed
	img.convert(Image.FORMAT_L8)
	var set_texels := 0
	for byte in img.get_data():
		if byte > 127:
			set_texels += 1
	var share := float(set_texels) / float(img.get_width() * img.get_height())
	assert_between(share, 0.05, 0.12, "the coat and its sleeves, not the whole body")
	# the sword's and the shield's strip (the right-hand quarter) carries no cloth
	var gear := img.get_region(Rect2i(img.get_width() * 3 / 4, 0, img.get_width() / 4, img.get_height()))
	var stray := 0
	for byte in gear.get_data():
		if byte > 127:
			stray += 1
	assert_eq(stray, 0, "nothing of the mask on the gear")


## The hood is 130 texels wide on the atlas, too few for a ring: the scene lays the foot's tile of rings on it, in metres.
func test_the_hoods_mail_is_the_tile_of_rings() -> void:
	var node: Node = (load("res://scenes/models/units/militia.tscn") as PackedScene).instantiate()
	autofree(node)
	var mesh: MeshInstance3D = Map3DUnits.meshes(node)[0]
	var mat := mesh.get_active_material(0) as StandardMaterial3D
	var his := load("res://scenes/models/units/mail_soldier.tres") as StandardMaterial3D
	assert_true(mat.detail_enabled)
	assert_eq(mat.detail_albedo, his.detail_albedo, "the mail soldier's rings")
	assert_eq(mat.detail_normal, his.detail_normal)
	assert_eq(mat.uv2_scale, his.uv2_scale, "as large as his")
	assert_eq(mat.detail_uv_layer, BaseMaterial3D.DETAIL_UV_2)
	assert_eq(mat.detail_mask.get_size(), mat.albedo_texture.get_size(), "in the atlas's frame")
	var arrays := mesh.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var on_map: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var laid := 0.0
	var true_size := 0.0
	for i in range(0, corners.size(), 3):
		var flat := absf((on_map[corners[i + 1]] - on_map[corners[i]]).cross(on_map[corners[i + 2]] - on_map[corners[i]]))
		if flat > 1e-9:
			laid += flat
			true_size += (at[corners[i + 1]] - at[corners[i]]).cross(at[corners[i + 2]] - at[corners[i]]).length()
	assert_gt(true_size, 0.3, "the hood is laid out, twice its m2")
	assert_between(laid / true_size, 0.8, 1.25, "in metres, so a ring is as large as the mail soldier's")


## The kettle hat reaches well out over the face and the ears, which the archers' helmet does not: it tells the two apart.
func test_he_wears_a_broad_brimmed_hat_that_goes_with_the_head() -> void:
	var node: Node = (load(GLB) as PackedScene).instantiate()
	autofree(node)
	var mesh: MeshInstance3D = Map3DUnits.meshes(node)[0]
	var skin := mesh.skin
	var head := -1
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == &"head":
			head = i
	assert_gte(head, 0)
	var arrays := mesh.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / at.size()
	var box := AABB()
	var found := false
	for i in at.size():
		if bones[i * per] == head and shares[i * per] > 0.99:
			var place := skin.get_bind_pose(head) * at[i]
			box = box.expand(place) if found else AABB(place, Vector3.ZERO)
			found = true
	assert_true(found)
	assert_between(box.size.x, 0.28, 0.33, "the brim from side to side")


## A militia's roster row as TownMilitia.raise writes it, and an ordinary unit of the same arm.
func _rows() -> Dictionary:
	var plain := Unit.from_row({"regiment_code": "x", "organization_arm": "infantry", "is_royal": false, "is_naval": false})
	var militia := plain.clone()
	militia.regiment_code = "militia:s1"
	militia.figure = TownMilitia._FIGURE
	return {"plain": plain, "militia": militia}


func test_a_militia_wears_its_own_figure_and_no_other_unit_of_its_arm_does() -> void:
	var repo: DataRepository = SuiteData.repo()
	var rows := _rows()
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, rows.militia)), "militia")
	assert_eq(Units.piece_of(repo, rows.militia), "infantry", "card, footprint and bodies stay the arm's")
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, rows.plain)), "infantry")
	var unknown: Unit = rows.plain.clone()
	unknown.figure = "no_such_figure"
	assert_eq(Map3DFormation.figure_of(UnitSign.of(repo, unknown)), "infantry", "a figure with no army_art.csv row falls back to the piece")
	var built := Map3DFormation.of_regiment(UnitSign.of(repo, rows.militia), 1, 1.6)
	autofree(built.build.node)
	assert_eq(String(built.build.model), "militia")
	assert_eq(String(built.build.footprint), "infantry", "the battle rows close up by the engine bodies' footprint")
	assert_not_null((built.build.figs[0] as Node).find_child("militia", true, false), "the militia scene stands")
	var other := Map3DFormation.of_regiment(UnitSign.of(repo, rows.plain), 1, 1.6)
	autofree(other.build.node)
	assert_null((other.build.figs[0] as Node).find_child("militia", true, false), "the infantry keeps its figure")
	assert_eq(float(built.build.stride_m), float(other.build.stride_m), "the infantry's MARCH")
	# a size draws the rest box (helmet to sole) at one map height: 0.62, so his head stands level with the heavy
	# infantry's; the infantry's own size counts the point of its helmet
	assert_eq(float(built.build.size), 0.62)
	assert_almost_eq(float(built.build.height_m), 1.6257, 0.001)


## The front-rank duel and the falls, and its
## pivot pair.
func test_the_militia_duels_and_falls() -> void:
	var art: FigureArt = LookTables.all().army_art["militia"]
	var node: Node = (load(GameArt.path(GameArt.ARMY_MODELS, "militia")) as PackedScene).instantiate()
	autofree(node)
	var player: AnimationPlayer = node.find_child("AnimationPlayer", true, false)
	assert_eq(art.chains.get("ATTACK"), STRIKES, "in the ranks it strikes its six clips by turns")
	for clip in STRIKES + DUEL + FALLS:
		assert_ne(Map3DAnimator.clip_named(player, clip), "", clip)
	assert_true(Map3DDuel.duels(art, player), "its STRIKE, BLOCK and HIT clips are installed, each with a contact share")
	var duel := art.duel
	assert_eq(duel.get("BLOCK"), ["BLOCK", "BLOCK_2", "BLOCK_3", "BLOCK_4"])
	assert_eq(duel.get("HIT"), ["HIT", "HIT_2", "HIT_3"])
	assert_eq(duel.get("DEATH"), FALLS, "a loss falls (Map3DDuelDriver.fall) instead of being freed at once")
	for clip: String in ["PIVOT_LEFT", "PIVOT_RIGHT"]:
		assert_ne(Map3DAnimator.clip_named(player, clip), "", clip + ": the arm's locomotion pivots")
	var tint := GameArt.table(GameArt.UNIT_REALM_TINT).of("militia") as ShaderMaterial
	assert_not_null(tint, "its coat wears the realm's colour")
	assert_eq((tint.get_shader_parameter("tunic_mask") as Texture2D).resource_path,
		"res://assets/3D/units/militia/militia_tunic_mask.png", "by its own mask")
	# the median linear luminance of the cloth that is seen (black parts of the atlas under the mask do not count)
	assert_almost_eq(float(tint.get_shader_parameter("tunic_luminance")), 0.135, 0.004)
