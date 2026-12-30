class_name Map3DLaidGround
extends RefCounted
## The land under a sign of many things that is one mesh, a camp or a siege engine, for its shader
## (scenes/map3d/materials/camp.gdshader) to lay the mesh on, point by point.

const TEXELS := 33  ## a side of the square of heights the shader reads


## Gives `worn`, the materials of `mesh`, the heights of the square of `half` metres either way round its middle, and
## `mesh` a box that holds it so laid. `lift_at` (Vector2, a spot of the mesh's own ground -> metres) is in the mesh's
## own measure. Returns the lowest and the highest of them.
static func lay(worn: Array[ShaderMaterial], mesh: MeshInstance3D, half: float, lift_at: Callable) -> Vector2:
	var heights := PackedFloat32Array()
	var low := 0.0
	var high := 0.0
	for z in TEXELS:
		for x in TEXELS:
			var lift: float = lift_at.call(Vector2(x, z) / (TEXELS - 1.0) * 2.0 * half - Vector2.ONE * half)
			heights.append(lift)
			low = minf(low, lift)
			high = maxf(high, lift)
	var image := Image.create_from_data(TEXELS, TEXELS, false, Image.FORMAT_RF, heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	var ground := ImageTexture.create_from_image(image)
	for material in worn:
		material.set_shader_parameter("ground", ground)
		material.set_shader_parameter("ground_half", half)
	var box := mesh.mesh.get_aabb()
	mesh.custom_aabb = AABB(box.position + Vector3.UP * low, box.size + Vector3.UP * (high - low))
	return Vector2(low, high)


## Copies of `materials` of its own for each part of `mesh`, each found by the name of the part's own material.
static func dress(mesh: MeshInstance3D, materials: Array[ShaderMaterial]) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for i in mesh.mesh.get_surface_count():
		var part := mesh.mesh.surface_get_material(i).resource_name
		out.append(materials[materials.find_custom(func(m: ShaderMaterial) -> bool: return m.resource_name == part)].duplicate())
		mesh.set_surface_override_material(i, out[i])
	return out
