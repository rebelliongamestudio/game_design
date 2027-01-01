extends SceneTree
## An arm's present man and the new one side by side on every clip, drawn by the engine, as pictures for a film.
##
##   Godot --path PROJECT -s tools/units3d/mail_soldier/side_by_side.gd -- OLD_FOLDER HIS_FOLDER OUT_FOLDER [--names=OLD,NEW] [CLIP ...]
## Each folder holds one `.glb` (and, for mail, its `_mail_mask.png` and the old man's tile of rings). Each clip runs once
## seen from the front and once from behind; a long one (over 3 s) once, from the front. The new man wears the old one's
## sword and shield on the same two sockets. With `--close` every argument is CLIP:FRAME, and the pictures are the new man
## alone: whole from six sides (`CLIP_FRAME_body.jpg`) and each hand with its forearm from three (`CLIP_FRAME_hands.jpg`,
## left hand above, right hand below). PROJECT may be an empty one: nothing is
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
var captions: CanvasLayer
var out := ""


func _initialize() -> void:
	__film.call_deferred()


func __film() -> void:
	var args: Array[String] = []
	var names := PackedStringArray(["现在的步兵", "链甲兵"])
	var close := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--names="):
			names = arg.trim_prefix("--names=").split(",")
		elif arg == "--close":
			close = true
		else:
			args.append(arg)
	out = args[2]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = SIZE
	__stage(names)
	var old := __man(args[0], args[0], -APART)
	var new := __man(args[1], args[0], APART)
	__arm(new, old)
	var clips := PackedStringArray(args.slice(3))
	if close:
		old.visible = false
		await __close(new, clips)
		quit()
		return
	if clips.is_empty():
		clips = players[0].get_animation_list()
	for clip: String in clips:
		if clip == "RESET":
			continue
		var length := players[0].get_animation(clip).length
		assert(is_equal_approx(length, players[1].get_animation(clip).length))
		label.text = "%s  %s  %.2f 秒" % [__title(clip), clip, length]
		__at_rest()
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


func __close(man: Node3D, stills: PackedStringArray) -> void:
	captions.visible = false
	man.position = Vector3.ZERO
	man.rotation_degrees.y = 180.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	var body := __body(man)
	var skeleton: Skeleton3D = body.get_node(body.skeleton)
	for still: String in stills:
		var clip := still.get_slice(":", 0)
		var at := still.get_slice(":", 1).to_float() / FPS
		var player := players[1]
		__at_rest()
		player.play(clip)
		player.seek(minf(at, player.get_animation(clip).length), true)
		await process_frame
		var hips := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("root.x")).origin
		var shots: Array[Image] = []
		camera.size = 2.15
		for turn: float in [0.0, 60.0, 120.0, 180.0, 240.0, 300.0]:
			var way := Vector3(sin(deg_to_rad(turn)), 0.35, cos(deg_to_rad(turn))).normalized()
			shots.append(await __shot(Vector3(hips.x, 0.85, hips.z), way * 6.0, Vector2i(600, 640)))
		__sheet(shots, 3).save_jpg("%s/%s_body.jpg" % [out, still.replace(":", "_")], 0.92)
		shots.clear()
		camera.size = 0.42
		for side: String in [".l", ".r"]:
			var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand" + side))
			var elbow := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("forearm_stretch" + side)).origin
			var along := (hand.origin - elbow).normalized()
			var middle := hand.origin + along * 0.01
			for axis: Vector3 in [hand.basis.x, hand.basis.z, -hand.basis.x]:
				var way := (axis - along * axis.dot(along)).normalized()
				shots.append(await __shot(middle, way * 0.24, Vector2i(620, 620), along))
		__sheet(shots, 3).save_jpg("%s/%s_hands.jpg" % [out, still.replace(":", "_")], 0.92)
		print("CLOSE ", still)


## A bone that does not move in a clip has no track of its own after the import and keeps the last clip's place.
func __at_rest() -> void:
	for player in players:
		for skeleton: Skeleton3D in player.get_parent().find_children("*", "Skeleton3D", true, false):
			skeleton.reset_bone_poses()


func __shot(at: Vector3, away: Vector3, size: Vector2i, up := Vector3.UP) -> Image:
	root.size = size
	camera.position = at + away
	camera.look_at(at, up)
	await process_frame
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()


func __sheet(shots: Array[Image], across: int) -> Image:
	var one := shots[0].get_size()
	var sheet := Image.create(one.x * across, one.y * ceili(shots.size() / float(across)), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, one), Vector2i(one.x * (i % across), one.y * (i / across)))
	return sheet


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


func __stage(names: PackedStringArray) -> void:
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
	for spec: Array in [[label, "", 0.5, 30], [Label.new(), names[0], 0.27, 800], [Label.new(), names[1], 0.73, 800]]:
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
	captions = layer


func __man(folder: String, rings: String, x: float) -> Node3D:
	var path := ""
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".glb") and not file.ends_with("_parts.glb"):
			path = folder + "/" + file
	var mask := path.trim_suffix(".glb") + "_mail_mask.png"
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
	if FileAccess.file_exists(mask):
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
	var held := Skin.new()                                     # by name: the new man may have bones of his own besides
	for i in from.skin.get_bind_count():
		var bone := String(from.skin.get_bind_name(i))         # a file read at run time names the bone by its number
		if bone == "":
			bone = skeleton.get_bone_name(from.skin.get_bind_bone(i))
		held.add_named_bind(bone, from.skin.get_bind_pose(i))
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
	gear.skin = held
	var body := __body(mail)
	body.get_parent().add_child(gear)
	gear.skeleton = body.skeleton
