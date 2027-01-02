extends SceneTree
## Every soldier of the 3D map side by side in the map's own sun and sky, as the map draws him
## (Map3DFigureFront, his realm's dye), at one hour of the day: how his steel, cloth and leather read.
##
##   Godot --path . -s tools/units3d/armour_review.gd -- OUT_FOLDER [--hours 10,18.5,0.5] [--men infantry,cavalry]
##       [--yaw 205] [--from 30] [--dye 2b4a8c]
##
## `--yaw`: how he is turned; 205 shows his face, 25 his back. `--dye`: his realm's colour.
## Of each hour it writes HOUR_MAN.png (one man, `--from` degrees from above) and HOUR_row.png (all of them).

const ReviewStage := preload("res://tools/units3d/helpers/review_stage.gd")
const SIZE := Vector2i(900, 900)
const ROW := Vector2i(2400, 700)
## As large as a man stands on the map, about: his dye is drawn a centimetre before him, which on a man of his
## true height would lay it over the mail on his chest.
const LARGE := 20.0
const APART := 4.0 * LARGE
## Men who are not in the army's table.
const OTHERS: Dictionary[String, String] = {"commander": "res://scenes/models/units/commander.tscn",
	"courier": "res://scenes/models/units/courier.tscn"}

var out := ""
var hours := PackedStringArray(["10", "18.5", "0.5"])
var men := PackedStringArray()
var yaw := 205.0
var from := 30.0
var realm := Color(0.42, 0.10, 0.09)


func _initialize() -> void:
	__review.call_deferred()


func __review() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	for i in range(1, args.size() - 1, 2):
		match args[i]:
			"--hours": hours = args[i + 1].split(",")
			"--men": men = args[i + 1].split(",")
			"--yaw": yaw = float(args[i + 1])
			"--from": from = float(args[i + 1])
			"--dye": realm = Color(args[i + 1])
	var world := Node3D.new()
	root.add_child(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0) * LARGE
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.30, 0.34, 0.20)
	grass.roughness = 1.0
	ground.material_override = grass
	world.add_child(ground)
	var sky := Map3DEnvironment.make_environment()
	world.add_child(sky)
	sky.environment.fog_enabled = false
	sky.environment.ssao_radius = 0.3 * LARGE
	var sun := Map3DEnvironment.make_sun()
	world.add_child(sun)
	sun.directional_shadow_max_distance = 60.0 * LARGE
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.make_current()
	cam.far = 4000.0
	RenderingServer.global_shader_parameter_set(&"figure_pull", 0.0)
	var figures := __figures(world)
	var light := Map3DDaylight.new()
	for hour in hours:
		Map3DDaylight.set_hour(float(hour))
		light.show(sun, sky)
		root.size = ROW
		cam.fov = 22.0
		__look(cam, Vector3(0.0, LARGE, 0.0), APART * figures.size() / 1.35 * ROW.y / ROW.x / tan(deg_to_rad(11.0)) * 0.72)
		await ReviewStage.shoot(self, out.path_join("%s_row.png" % hour))
		root.size = SIZE
		for man: String in figures:
			var fig := figures[man]
			var tall := (2.9 if fig.get_meta("rides") else 1.75) * LARGE
			__look(cam, fig.position + Vector3(0.0, tall * 0.5, 0.0), tall * 0.62 / tan(deg_to_rad(11.0)))
			await ReviewStage.shoot(self, out.path_join("%s_%s.png" % [hour, man]))
	quit()


func __look(cam: Camera3D, at: Vector3, away: float) -> void:
	var up := deg_to_rad(from)
	cam.position = at + Vector3(0.0, sin(up), cos(up)) * away
	cam.look_at(at)


func __figures(world: Node3D) -> Dictionary[String, Node3D]:
	var scenes: Dictionary[String, PackedScene] = {}
	var army := load("res://assets/3D/units/army_models.tres") as ArtTable
	for model: String in army.art:
		scenes[model] = army.art[model] as PackedScene
	for model in OTHERS:
		scenes[model] = load(OTHERS[model]) as PackedScene
	var dyes := GameArt.table(GameArt.UNIT_REALM_TINT)
	var figures: Dictionary[String, Node3D] = {}
	for model in scenes:
		if not men.is_empty() and not model in men:
			continue
		var fig := scenes[model].instantiate() as Node3D
		world.add_child(fig)
		fig.rotation_degrees.y = yaw
		fig.scale = Vector3.ONE * LARGE
		fig.set_meta("rides", model in ["cavalry", "royal", "commander", "courier"])
		var clips := Map3DUnits.find_anim(fig).get_animation_list()
		ReviewStage.pose(fig, "STANDBY" if "STANDBY" in clips else clips[0], 0.2)
		var dye := dyes.of(model) as ShaderMaterial
		for mesh: MeshInstance3D in fig.find_children("*", "MeshInstance3D", true, false):
			var own := mesh.get_active_material(0) as BaseMaterial3D
			# as Map3DUnitDress: only what is drawn from the picture the dye's mask is painted on
			if dye != null and own != null and own.albedo_texture == dye.get_shader_parameter("albedo_atlas"):
				mesh.material_overlay = Map3DUnitDress.dyed(dye, realm)
		Map3DFigureFront.apply(fig)
		figures[model] = fig
	var k := 0
	for model in figures:
		figures[model].position.x = (k - (figures.size() - 1) * 0.5) * APART
		k += 1
	return figures
