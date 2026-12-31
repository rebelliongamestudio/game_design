extends SceneTree
## The present infantry and the mail soldier side by side on every clip, drawn by the engine, as pictures for a film.
##
##   Godot --path PROJECT -s tools/units3d/mail_soldier/side_by_side.gd -- INFANTRY_FOLDER HIS_FOLDER OUT_FOLDER [CLIP ...]
## Each clip runs once seen from the front and once from behind; a long one (over 3 s) once, from the front. The mail
## soldier wears the infantry's sword and shield on the same two sockets. PROJECT may be an empty one: nothing is
## read from it. Then: ffmpeg -framerate 30 -i OUT_FOLDER/%05d.jpg FILM.mp4

const FPS := 30.0
const SIZE := Vector2i(1600, 900)
const APART := 1.4
const LONG := 3.0
const NAMES := {"MARCH": "行军", "GARRISON": "驻守", "STANDBY": "待命", "DEFEND": "防御", "ATTACK": "攻击", "SLASH": "挥砍",
	"BLOCK": "格挡", "HIT": "中招", "DEATH": "阵亡", "CHEER": "欢呼", "CROUCH_IN": "跪下", "BRACE": "跪守", "CROUCH_OUT": "起身",
	"FALL_BACK": "向后倒", "FALL_SIDE": "向侧倒", "RISE_BACK": "仰面爬起", "RISE_SIDE": "侧身爬起", "PIVOT_RIGHT": "右转", "PIVOT_LEFT": "左转"}

var players: Array[AnimationPlayer] = []
var camera := Camera3D.new()
var label := Label.new()
var frame := 0
var out := ""


func _initialize() -> void:
	__film.call_deferred()


func __film() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = SIZE
	__stage()
	var infantry := __man(args[0] + "/infantry.glb", args[0] + "/infantry_mail_mask.png", args[0], -APART)
	var mail := __man(args[1] + "/mail_soldier.glb", args[1] + "/mail_soldier_mail_mask.png", args[0], APART)
	__arm(mail, infantry)
	var clips: PackedStringArray = args.slice(3)
	if clips.is_empty():
		clips = players[0].get_animation_list()
	for clip: String in clips:
		if clip == "RESET":
			continue
		var length := players[0].get_animation(clip).length
		assert(is_equal_approx(length, players[1].get_animation(clip).length))
		label.text = "%s  %s  %.2f 秒" % [__title(clip), clip, length]
		for behind: bool in ([false] if length > LONG else [false, true]):
			__look(behind)
			for i in int(round(length * FPS)) + 1:
				for p in players:
					p.play(clip)
					p.seek(minf(i / FPS, length), true)
				await process_frame
				RenderingServer.force_draw(false)          # the system stops drawing a window that others cover
				root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [out, frame], 0.92)
				frame += 1
	print("FILMED %d pictures" % frame)
	quit()


func __title(clip: String) -> String:
	var best := ""
	for key: String in NAMES:
		if clip.contains(key) and (key.contains("_") or best == ""):
			best = key
	return NAMES.get(best, "")


func __look(behind: bool) -> void:
	var side := -1.0 if behind else 1.0
	camera.position = Vector3(0.0, 4.6, 24.0 * side)
	camera.look_at(Vector3(0.0, 0.88, 0.0))
	for p in players:
		# seen half from the side; behind, each man keeps his side of the picture
		var man: Node3D = p.get_parent()
		man.position.x = absf(man.position.x) * side * (-1.0 if p == players[0] else 1.0)


func __stage() -> void:
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.46, 0.46)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	for spec: Array in [[Vector3(-48, 35, 0), 1.3, true], [Vector3(-35, -145, 0), 0.7, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = spec[0]
		sun.light_energy = spec[1]
		sun.shadow_enabled = spec[2]
		sun.directional_shadow_max_distance = 40.0
		root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.20, 0.21, 0.18)
	earth.roughness = 1.0
	plane.material = earth
	ground.mesh = plane
	root.add_child(ground)
	camera.fov = 8.2                                      # from afar, so both are seen from the same side
	root.msaa_3d = Viewport.MSAA_4X
	root.add_child(camera)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Heiti SC"])
	var layer := CanvasLayer.new()
	root.add_child(layer)
	for spec: Array in [[label, "", 0.5, 30], [Label.new(), "现在的步兵", 0.27, 800], [Label.new(), "链甲兵", 0.73, 800]]:
		var text: Label = spec[0]
		text.text = spec[1]
		text.add_theme_font_override("font", font)
		text.add_theme_font_size_override("font_size", 34)
		text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		text.add_theme_constant_override("outline_size", 8)
		text.size = Vector2(800, 50)
		text.position = Vector2(SIZE.x * float(spec[2]) - 400.0, spec[3])
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layer.add_child(text)


func __man(path: String, mask: String, rings: String, x: float) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var failed := doc.append_from_file(path, state, 8)     # 8: tangents, as the game's import makes them
	assert(failed == OK, path)
	var man: Node3D = doc.generate_scene(state, FPS)
	man.position.x = x
	man.rotation_degrees.y = 180.0 + 28.0
	root.add_child(man)
	var body := __body(man)
	var skin: StandardMaterial3D = body.mesh.surface_get_material(0)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.detail_enabled = true                             # as scenes/models/units/infantry.tscn sets it
	skin.detail_mask = __texture(mask)
	skin.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	skin.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	skin.detail_albedo = __texture(rings + "/infantry_mail_rings.png")
	skin.detail_normal = __texture(rings + "/infantry_mail_rings_n.png")
	skin.uv2_scale = Vector3(6.4516, 6.4516, 1)
	var player: AnimationPlayer = man.find_children("*", "AnimationPlayer", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	players.append(player)
	return man


func __body(man: Node3D) -> MeshInstance3D:
	return man.find_children("*", "MeshInstance3D", true, false)[0]


func __texture(path: String) -> ImageTexture:
	var image := Image.load_from_file(path)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## The infantry's sword and shield, cut out of his mesh, on the mail soldier's sockets.
func __arm(mail: Node3D, infantry: Node3D) -> void:
	var from := __body(infantry)
	var arrays := from.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var wide := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var sockets: Array[int] = []
	var skeleton: Skeleton3D = from.get_node(from.skeleton)
	for i in from.skin.get_bind_count():
		var bone := String(from.skin.get_bind_name(i))         # a file read at run time names the bone by its number
		if bone == "":
			bone = skeleton.get_bone_name(from.skin.get_bind_bone(i))
		if bone.begins_with("cc_weapon"):
			sockets.append(i)
	assert(sockets.size() == 2)
	var kept := PackedInt32Array()
	var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, all.size(), 3):
		if bones[all[i] * wide] in sockets:
			kept.append_array(all.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, from.mesh.surface_get_material(0))
	var gear := MeshInstance3D.new()
	gear.mesh = mesh
	gear.skin = from.skin
	var body := __body(mail)
	body.get_parent().add_child(gear)
	gear.skeleton = body.skeleton
