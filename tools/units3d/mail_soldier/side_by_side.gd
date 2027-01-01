extends SceneTree
## Men on the infantry's skeleton side by side on every clip, drawn by the engine, as pictures for a film; or single
## pictures of one man, for a review.
##
##   Godot --path PROJECT -s tools/units3d/mail_soldier/side_by_side.gd -- OUT_FOLDER GEAR.glb LABEL=MAN.glb ... [--rings FOLDER] [--clips A,B]
##   ... --shots SHOTS.json
##   ... --close CLIP:FRAME,CLIP:FRAME
## GEAR.glb is a file with the infantry's sword and shield on its sockets: a man without them gets these. A man whose file
## has a `_mail_mask.png` beside it gets the scene's tile of rings from the folder `--rings`. PROJECT may be an empty one:
## nothing is read from it. Each clip runs once seen from the front and once from behind; a long one (over 3 s) once, from
## the front. Then: ffmpeg -framerate 30 -i OUT_FOLDER/%05d.jpg FILM.mp4
## SHOTS.json is a list of {"out", "man": his place in the row, "clip", "time": seconds, "at": a bone or a point, "from": the
## direction towards the eye as he faces +Z, his left at +X, "wide": metres the picture's height shows}.
## It also writes `joints.json`: of each picture, where the bones stand.
## `--close` draws the last man of the row alone: whole from six sides (`CLIP_FRAME_body.jpg`) and each hand with its forearm
## from three (`CLIP_FRAME_hands.jpg`, left hand above, right hand below).

const FPS := 30.0
const SIZE := Vector2i(1600, 900)
const APART := 2.0
const SHOT := Vector2i(800, 800)
const LONG := 3.0
const WIDE := 6.1               # metres the film's picture shows at the men's place
const NAMES := {"MARCH": "行军", "GARRISON": "驻守", "STANDBY": "待命", "DEFEND": "防御", "ATTACK": "攻击", "SLASH": "挥砍",
	"BLOCK": "格挡", "HIT": "中招", "DEATH": "阵亡", "CHEER": "欢呼", "CROUCH_IN": "跪下", "BRACE": "跪守", "CROUCH_OUT": "起身",
	"FALL_BACK": "向后倒", "FALL_SIDE": "向侧倒", "RISE_BACK": "仰面爬起", "RISE_SIDE": "侧身爬起", "PIVOT_RIGHT": "右转", "PIVOT_LEFT": "左转"}

var players: Array[AnimationPlayer] = []
var camera := Camera3D.new()
var label: Label
var layer := CanvasLayer.new()
var font := SystemFont.new()
var frame := 0
var out := ""


func _initialize() -> void:
	__film.call_deferred()


func __film() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var rings := ""
	var clips := PackedStringArray()
	var shots := ""
	var stills := PackedStringArray()
	var row: Array[PackedStringArray] = []
	var i := 2
	while i < args.size():
		match args[i]:
			"--rings": rings = args[i + 1]
			"--clips": clips = args[i + 1].split(",")
			"--shots": shots = args[i + 1]
			"--close": stills = args[i + 1].split(",")
			_:
				row.append(args[i].split("=", true, 1))
				i -= 1
		i += 2
	root.size = SHOT if shots else SIZE
	__stage()
	var gear := __load(args[1])
	for k in row.size():
		var man := __man(row[k][1], rings, (k - (row.size() - 1) / 2.0) * APART)
		if not __armed(man):
			__arm(man, gear)
		if not shots:
			__text(row[k][0], 0.5 + man.position.x / WIDE, 800)
	if stills:
		for p in players:
			(p.get_parent() as Node3D).visible = p == players[-1]
		await __close(players[-1].get_parent(), stills)
	elif shots:
		await __picture(JSON.parse_string(FileAccess.get_file_as_string(shots)) as Array)
	else:
		await __play(clips if clips else players[0].get_animation_list())
	gear.free()
	print("FILMED %d pictures" % frame)
	quit()


func __play(clips: PackedStringArray) -> void:
	for clip: String in clips:
		if clip == "RESET":
			continue
		var length := players[0].get_animation(clip).length
		label.text = "%s  %s  %.2f 秒" % [__title(clip), clip, length]
		__at_rest()
		for behind: bool in ([false] if length > LONG else [false, true]):
			__look(behind)
			for i in int(round(length * FPS)) + 1:
				for p in players:
					assert(is_equal_approx(length, p.get_animation(clip).length))
					p.play(clip)
					p.seek(minf(i / FPS, length), true)
				await __draw("%05d.jpg" % frame)


func __draw(name: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)                      # the system stops drawing a window that others cover
	root.get_texture().get_image().save_jpg(out + "/" + name, 0.92)
	frame += 1


func __picture(shots: Array) -> void:
	var joints := {}
	label.hide()
	camera.fov = 12.0
	for shot: Dictionary in shots:
		var player := players[int(shot["man"])]
		var man: Node3D = player.get_parent()
		for p in players:
			(p.get_parent() as Node3D).visible = p == player
		man.position = Vector3.ZERO
		man.rotation = Vector3(0, PI, 0)
		__at_rest()
		player.play(String(shot["clip"]))
		player.seek(float(shot["time"]), true)
		await process_frame
		var skeleton: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
		var at := {}
		for i in skeleton.get_bone_count():
			var place := skeleton.global_transform * skeleton.get_bone_global_pose(i)
			at[skeleton.get_bone_name(i)] = [place.origin, place.basis.x, place.basis.y, place.basis.z].map(
				func(v: Vector3) -> Array: return [v.x, v.y, v.z])
		joints[shot["out"]] = at
		var mid := __vector(at[shot["at"]][0] if shot["at"] is String else shot["at"])
		var way := __vector(shot["from"]).normalized()
		camera.position = mid + way * float(shot["wide"]) / (2.0 * tan(deg_to_rad(camera.fov / 2.0)))
		camera.look_at(mid, Vector3.UP if absf(way.y) < 0.98 else Vector3.FORWARD)
		await __draw(String(shot["out"]) + ".jpg")
	FileAccess.open(out + "/joints.json", FileAccess.WRITE).store_string(JSON.stringify(joints))


func __vector(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


func __close(man: Node3D, stills: PackedStringArray) -> void:
	layer.visible = false
	man.position = Vector3.ZERO
	man.rotation_degrees.y = 180.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	var body := __body(man)
	var skeleton: Skeleton3D = body.get_node(body.skeleton)
	for still: String in stills:
		var clip := still.get_slice(":", 0)
		var at := still.get_slice(":", 1).to_float() / FPS
		var player := players[-1]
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
	for i in players.size():                               # behind, each man keeps his place in the picture
		(players[i].get_parent() as Node3D).position.x = (i - (players.size() - 1) / 2.0) * APART * side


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
	font.font_names = PackedStringArray(["PingFang SC", "Heiti SC"])
	root.add_child(layer)
	label = __text("", 0.5, 30)


func __text(words: String, across: float, down: float) -> Label:
	var text := Label.new()
	text.text = words
	text.add_theme_font_override("font", font)
	text.add_theme_font_size_override("font_size", 34)
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	text.add_theme_constant_override("outline_size", 8)
	text.size = Vector2(800, 50)
	text.position = Vector2(SIZE.x * across - 400.0, down)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(text)
	return text


func __load(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var failed := doc.append_from_file(path, state, 8)     # 8: tangents, as the game's import makes them
	assert(failed == OK, path)
	return doc.generate_scene(state, FPS)


func __man(path: String, rings: String, x: float) -> Node3D:
	var man := __load(path)
	man.position.x = x
	man.rotation_degrees.y = 180.0 + 28.0
	root.add_child(man)
	var skin: StandardMaterial3D = __body(man).mesh.surface_get_material(0)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mask := path.get_basename() + "_mail_mask.png"
	if rings and FileAccess.file_exists(mask):             # as scenes/models/units/mail_soldier.tres sets it
		skin.detail_enabled = true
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


func __bind_name(body: MeshInstance3D, skeleton: Skeleton3D, i: int) -> String:
	var bone := String(body.skin.get_bind_name(i))             # a file read at run time names the bone by its number
	return bone if bone else String(skeleton.get_bone_name(body.skin.get_bind_bone(i)))


## The places of a man's two weapon sockets among the binds of his skin.
func __sockets(body: MeshInstance3D) -> Array[int]:
	var sockets: Array[int] = []
	var skeleton: Skeleton3D = body.get_node(body.skeleton)
	for i in body.skin.get_bind_count():
		if __bind_name(body, skeleton, i).begins_with("cc_weapon"):
			sockets.append(i)
	assert(sockets.size() == 2)
	return sockets


## The triangles that hang on the sockets: weapon and shield.
func __gear(body: MeshInstance3D) -> PackedInt32Array:
	var arrays := body.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var wide := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var sockets := __sockets(body)
	var kept := PackedInt32Array()
	var all: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, all.size(), 3):
		if bones[all[i] * wide] in sockets:
			kept.append_array(all.slice(i, i + 3))
	return kept


func __armed(man: Node3D) -> bool:
	return not __gear(__body(man)).is_empty()


## The infantry's sword and shield, cut out of his mesh, on another man's sockets.
func __arm(man: Node3D, infantry: Node3D) -> void:
	var from := __body(infantry)
	var arrays := from.mesh.surface_get_arrays(0)
	arrays[Mesh.ARRAY_INDEX] = __gear(from)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, from.mesh.surface_get_material(0))
	var gear := MeshInstance3D.new()
	gear.mesh = mesh
	var held := Skin.new()                                     # by name: the man may have bones of his own besides
	var skeleton: Skeleton3D = from.get_node(from.skeleton)
	for i in from.skin.get_bind_count():
		held.add_named_bind(__bind_name(from, skeleton, i), from.skin.get_bind_pose(i))
	gear.skin = held
	var body := __body(man)
	body.get_parent().add_child(gear)
	gear.skeleton = body.skeleton
