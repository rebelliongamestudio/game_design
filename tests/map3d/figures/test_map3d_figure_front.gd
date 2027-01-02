extends GutTest
## Map3DFigureFront: a map figure is drawn over houses and woods by wearing a
## depth-pulled copy of its scene's own material; the scene's material (the WAR ROOM's) is untouched.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const SCENE := "res://scenes/models/units/infantry.tscn"


func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m != null:
			return m
	return null


func test_figure_wears_the_pulled_copy_of_its_own_material() -> void:
	var a := (load(SCENE) as PackedScene).instantiate()
	var b := (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(a)
	add_child_autofree(b)
	var own := _first_mesh(a).get_active_material(0) as StandardMaterial3D
	assert_not_null(own, "the scene's own glTF material")
	Map3DFigureFront.apply(a)
	Map3DFigureFront.apply(b)
	var fa := _first_mesh(a).get_active_material(0) as ShaderMaterial
	assert_not_null(fa, "the figure now wears a ShaderMaterial")
	assert_eq(fa.shader, Map3DFigureFront.FRONT.shader, "the figure_front shader")
	assert_eq(fa.get_shader_parameter("albedo_texture"), own.albedo_texture, "its own atlas")
	assert_eq(fa.get_shader_parameter("metallic_channel"), Vector4(0, 0, 1, 0), "metallic from blue")
	assert_eq(fa.get_shader_parameter("roughness_channel"), Vector4(0, 1, 0, 0), "roughness from green")
	assert_eq(Map3DFigureFront.source_of(fa), own, "the source is kept for the tunic's atlas check")
	assert_same(_first_mesh(b).get_active_material(0), fa, "one copy shared by every figure")
	var fresh := (load(SCENE) as PackedScene).instantiate()
	assert_true(_first_mesh(fresh).get_active_material(0) is StandardMaterial3D, "the scene is untouched")
	fresh.free()


## A foot soldier's mail is a repeating tile on his second map: the pulled copy lays it as his own material does.
func test_the_rings_of_the_mail_go_with_the_pulled_copy() -> void:
	for arm: String in ["infantry", "axemen"]:
		var fig := (load("res://scenes/models/units/%s.tscn" % arm) as PackedScene).instantiate()
		add_child_autofree(fig)
		var mesh := _first_mesh(fig)
		var own := mesh.get_active_material(0) as StandardMaterial3D
		assert_true(own.detail_enabled, "%s: the scene's material lays the rings" % arm)
		assert_true(mesh.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0, "%s: on the mesh's second map" % arm)
		var worn := Map3DFigureFront.front_of(own)
		assert_eq(worn.get_shader_parameter("detail_enabled"), true, arm)
		for map: String in ["detail_mask", "detail_albedo", "detail_normal"]:
			assert_not_null(own.get(map), "%s: %s" % [arm, map])
			assert_eq(worn.get_shader_parameter(map), own.get(map), "%s: %s" % [arm, map])
		assert_eq(worn.get_shader_parameter("detail_scale"), Vector2(own.uv2_scale.x, own.uv2_scale.y), "%s: as often a metre" % arm)
	assert_eq(Map3DFigureFront.front_of(StandardMaterial3D.new()).get_shader_parameter("detail_enabled"), false, "no other figure pays for it")


func test_next_passes_kept_and_overrides_left_alone() -> void:
	var own := StandardMaterial3D.new()
	var tint := ShaderMaterial.new()
	own.next_pass = tint
	assert_same(Map3DFigureFront.front_of(own).next_pass, tint, "the tint overlay chain stays")
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	var flag := ShaderMaterial.new()
	m.material_override = flag
	add_child_autofree(m)
	Map3DFigureFront.apply(m)
	assert_null(m.get_surface_override_material(0), "a mesh drawn by material_override is left alone")


func test_a_figure_right_before_the_camera_is_not_drawn_at_all() -> void:
	var nearest := LookTables.number("map3d_figure_nearest_m")
	assert_gt(nearest, LookTables.number("map3d_near_m"), "he is gone before the near plane cuts him open")
	assert_lt(nearest, LookTables.number("map3d_zoom_min_m"), "what the player looks at is always drawn")
	var fig := (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(fig)
	Map3DFigureFront.apply(fig, nearest)
	var m := _first_mesh(fig)
	assert_eq(m.visibility_range_begin, nearest)
	assert_eq(m.visibility_range_fade_mode, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED, "whole, never half clear")
	Map3DFigureFront.apply(fig)
	assert_eq(m.visibility_range_begin, 0.0, "outside the map he is drawn at any distance")


func test_pull_is_a_project_global_and_the_tint_pulls_alike() -> void:
	assert_gt(float(ProjectSettings.get_setting("shader_globals/figure_pull")["value"]), 0.0)
	var tint := (load("res://scenes/map3d/materials/unit_realm_tint.gdshader") as Shader).code
	assert_string_contains(tint, "POSITION = figure_front_position(")


## The tunic's overlay covers the figure's own surface, so a rim on one alone has holes.
func test_the_rim_is_a_project_global_worn_by_the_figure_and_his_tunic_alike() -> void:
	assert_gt(float(ProjectSettings.get_setting("shader_globals/figure_rim")["value"]), 0.0)
	for of: String in ["figure_front", "unit_realm_tint"]:
		var code := (load("res://scenes/map3d/materials/%s.gdshader" % of) as Shader).code
		assert_string_contains(code, "EMISSION = figure_rim_light(")


## The shipped mapping (figure_front.gdshaderinc, pulled_depth) at `d`, `near` and `pull`: its
## lines are read from the shader and worked out one after the other.
func _pulled(d: float, near: float, pull: float) -> float:
	var code := SourceCode.of("res://scenes/map3d/materials/figure_front.gdshaderinc")
	var names: Array[String] = ["d", "near", "pull", "PULL_WHOLE"]
	var values: Array[float] = [d, near, pull, _whole_from()]
	var body := code.substr(code.find("float pulled_depth("))
	body = body.substr(0, body.find("}"))
	for line: RegExMatch in RegEx.create_from_string("float (\\w+) = ([^;]+);").search_all(body):
		values.append(_worked(line.get_string(2), names, values))
		names.append(line.get_string(1))
	var last := RegEx.create_from_string("return (.+) \\? (.+) : (.+);").search(body)
	if last == null:
		return NAN
	var near_part := _worked(last.get_string(1), names, values) > 0.5
	return _worked(last.get_string(2 if near_part else 3), names, values)


func _worked(line: String, names: Array[String], values: Array[float]) -> float:
	var e := Expression.new()
	assert_eq(e.parse(line.replace("mix(", "lerp("), names), OK, line)
	return float(e.execute(values))


## The shader's own PULL_WHOLE: from here on a figure is pulled whole.
func _whole_from() -> float:
	var code := SourceCode.of("res://scenes/map3d/materials/figure_front.gdshaderinc")
	var found := RegEx.create_from_string("const float PULL_WHOLE = ([0-9.]+);").search(code)
	return found.get_string(1).to_float() if found != null else NAN


func test_a_near_figure_keeps_its_own_order_in_front_of_the_near_plane() -> void:
	var near := LookTables.number("map3d_near_m")
	var pull := float(ProjectSettings.get_setting("shader_globals/figure_pull")["value"])
	var last := near - 0.001
	var d := near
	while d < 400.0:
		var at := _pulled(d, near, pull)
		if not at > last:
			fail_test("at %.1f m the pulled depth is %f, not past %f" % [d, at, last])
			return
		last = at
		d += 0.5
	assert_almost_eq(_pulled(300.0, near, pull), 300.0 - pull, 0.001, "farther out, the whole pull")


## Two sheets lie one on the other, one of large triangles and one of small. The depth is set at the
## vertices and runs straight between them (in one over the depth), so the pull must send a
## straight line to a straight line, or the sheets change places in the middle of a large triangle.
func test_the_pull_keeps_a_large_triangle_flat() -> void:
	var near := LookTables.number("map3d_near_m")
	var pull := float(ProjectSettings.get_setting("shader_globals/figure_pull")["value"])
	const DEEP := 14.0  # metres, what a pavise's board spans going away from the eye at the most
	var d := 15.0
	while d < 300.0:
		var middle := 2.0 / (1.0 / d + 1.0 / (d + DEEP))
		var drawn := _pulled(middle, near, pull)
		var between := 2.0 / (1.0 / _pulled(d, near, pull) + 1.0 / _pulled(d + DEEP, near, pull))
		if absf(between - drawn) > 0.25:
			fail_test("%.0f to %.0f m: %.2f m off in the middle" % [d, d + DEEP, between - drawn])
			return
		d += 5.0
	pass_test("the middle of a large triangle lies where a small one's corner would")


## Steel mirrors the sky of the hour: the two globals it reads stand in the project, and follow the sun.
func test_the_steel_mirrors_the_sky_of_the_hour() -> void:
	for name: String in ["sky_above", "sky_below"]:
		assert_true(ProjectSettings.has_setting("shader_globals/" + name), name)
	var sky := Map3DEnvironment.make_environment()
	add_child_autofree(sky)
	assert_eq(ProjectSettings.get_setting("shader_globals/sky_above")["value"], sky.mirrored_above(40.0), "the project's own is the day's")
	assert_eq(ProjectSettings.get_setting("shader_globals/sky_below")["value"], sky.mirrored_below(40.0), "and the ground's")
	assert_lt(sky.mirrored_above(-40.0).a, sky.mirrored_above(40.0).a, "by night it mirrors less, or it would glow")
	assert_gt(sky.mirrored_above(-40.0).b, sky.mirrored_above(-40.0).r, "and blue")


## Every man's plates are marked as steel strongly enough for the shader to read them so.
func test_every_mans_atlas_marks_his_steel() -> void:
	var whole := 0.38  # steel.gdshaderinc, steel_from_to
	var army := load("res://assets/3D/units/army_models.tres") as ArtTable
	for model: String in army.art:
		var fig := (army.art[model] as PackedScene).instantiate()
		add_child_autofree(fig)
		var own := _first_mesh(fig).get_active_material(0) as StandardMaterial3D
		var map := own.metallic_texture.get_image()
		if map.is_compressed():
			map.decompress()
		map.resize(128, 128, Image.INTERPOLATE_NEAREST)
		var steel := 0
		for y in 128:
			for x in 128:
				steel += int(map.get_pixel(x, y).b >= whole)
		assert_gt(steel, 80, "%s: bare steel on his atlas" % model)
