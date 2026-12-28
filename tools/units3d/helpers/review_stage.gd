extends RefCounted
## What the look checks of installed figures share (commander_arp/review.gd, spearman/review.gd): the
## stage they stand on, a figure held at one share of a clip, and the shot of the window.


## Grass-dark ground, the 3D map's environment and its sun's angle, energy and colour; the camera to place.
## The sun's shadow is drawn out to `shadow_far` metres: the nearer, the finer its edge. The ground is
## `ground_m` metres across.
static func stage(world: Node3D, shadow_far := 80.0, ground_m := 80.0) -> Camera3D:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ground_m, ground_m)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.34, 0.20)
	mat.roughness = 1.0
	ground.material_override = mat
	world.add_child(ground)
	var env := WorldEnvironment.new()
	env.environment = load("res://scenes/map3d/world_environment.tres")
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	sun.light_energy = 1.55
	sun.light_specular = 0.5
	sun.light_color = Color(1.0, 0.96, 0.89)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.5
	sun.directional_shadow_max_distance = shadow_far
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.make_current()
	return cam


## Holds `fig` at `share` (0..1) of `clip`.
static func pose(fig: Node3D, clip: String, share: float) -> void:
	var anim := Map3DUnits.find_anim(fig)
	anim.speed_scale = 0.0
	anim.play(clip)
	anim.seek(share * anim.current_animation_length, true)


## Saves the window as `path` once the poses just set are drawn.
static func shoot(tree: SceneTree, path: String) -> void:
	for i in 4:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
