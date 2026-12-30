class_name Map3DSiegeTent
extends Map3DSiegeSign
## One tent behind a regiment before a besieged town (scenes/models/buildings/tent_<kind>.tscn). Its open end looks
## towards its -Z. Map3DSiegeTents says which stand, and where.

const PENNON := "camp_pennon"  ## the material that is in the realm's colour


## The tent of `kind`, not yet in the tree; null where there is none.
static func make(kind: String) -> Map3DSiegeTent:
	return of(kind) as Map3DSiegeTent


## Its pennon, if it flies one, in the colour `cloth`.
func fly(cloth: Color) -> void:
	for i in _worn.size():
		if _mesh.mesh.surface_get_material(i).resource_name == PENNON:
			_worn[i].set_shader_parameter("tint", cloth)


## Stands it at `place` (world XZ), `k` world metres to one of its own, open `towards` (a unit vector).
func lay(place: Vector2, towards: Vector2, k: float, height_at: Callable) -> void:
	_k = k
	var level := float(height_at.call(place))
	var turned := Basis(Vector3.UP, Map3DUnits.facing_yaw(towards))
	transform = Transform3D(turned.scaled(Vector3.ONE * k), Vector3(place.x, level, place.y))
	Map3DLaidGround.lay(_worn, _mesh, reach_m * 1.3, func(p: Vector2) -> float:
		var off := turned * Vector3(p.x, 0.0, p.y) * k
		return (float(height_at.call(place + Vector2(off.x, off.z))) - level) / k)
