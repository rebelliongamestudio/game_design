class_name Map3DFoeMarks
extends Node3D
## The foes a unit may be set to face, while the player chooses one in the stand-off's panel: a ring of
## light on the ground round each one's block, the chosen one's brighter and broader. It also answers
## which of them stands at a point of the ground. View-only; `Map3DLayerUnits` owns the one there is.

const MATERIAL := preload("res://scenes/map3d/materials/foe_mark.tres")

var __foes: Array[String] = []
var __chosen := ""
var __marks: Dictionary[String, MeshInstance3D] = {}
var __ovals: Dictionary[String, Map3DUnitGlow.Oval] = {}  ## the ground each ring runs round
var __keys: Dictionary = {}  ## code -> what its ring was last laid for


func _init() -> void:
	name = "FoeMarks"


## The candidates to mark, [] for none, and the one of them chosen, "" for none.
func aim(foes: Array[String], chosen: String) -> void:
	__foes = foes.duplicate()
	__chosen = chosen
	for code: String in __marks.keys():
		if not code in __foes:
			__drop(code)


## The codes that may be picked now.
func foes() -> Array[String]:
	return __foes.duplicate()


## The ring of `code`, null while it has none.
func mark_of(code: String) -> MeshInstance3D:
	return __marks.get(code)


## The ground `code`'s ring runs round, null while it has none.
func oval_of(code: String) -> Map3DUnitGlow.Oval:
	return __ovals.get(code)


## Lays the rings round the blocks as they stand now; one whose block has not moved is left as it is.
func lay(ctx: Map3DContext, pieces: Dictionary) -> void:
	for code: String in __foes:
		var piece: Map3DPiece = pieces.get(code)
		var oval := Map3DUnitGlow.oval_of(piece) if piece != null and piece.in_battle() else null
		if oval == null:
			__drop(code)
			continue
		__ovals[code] = oval
		var chosen := code == __chosen
		var key := [oval.lie, oval.half, chosen]
		if __marks.has(code) and __keys[code] == key:
			continue
		__keys[code] = key
		var mark := __mark_of_new(code)
		var half := oval.half * LookTables.number("map3d_foe_mark_ratio")
		mark.transform = oval.lie
		mark.mesh = Map3DUnitGlow.draped(ctx.height_at, oval.lie, half,
			oval.height * LookTables.number("map3d_unit_glow_lift"))
		var look := "map3d_foe_mark_chosen_" if chosen else "map3d_foe_mark_"
		mark.set_instance_shader_parameter("half_m", half)
		for part: String in ["inner", "peak", "fill"]:
			mark.set_instance_shader_parameter(part, LookTables.number(look + part))
		mark.set_instance_shader_parameter("dim", LookTables.number(look + "light"))


## The candidate whose ring holds the ground at `xz` (world), the one it is deepest inside; "" for none.
func foe_on(xz: Vector2) -> String:
	var best := ""
	var best_d := 1.0
	for code: String in __ovals:
		var oval := __ovals[code]
		var local := oval.lie.affine_inverse() * Vector3(xz.x, 0.0, xz.y)
		var half := oval.half * LookTables.number("map3d_foe_mark_ratio")
		var d := Vector2(local.x / half.x, local.z / half.y).length_squared()
		if d <= best_d:
			best = code
			best_d = d
	return best


func __mark_of_new(code: String) -> MeshInstance3D:
	if not __marks.has(code):
		var mark := MeshInstance3D.new()
		mark.name = "Foe_" + code.validate_node_name()
		mark.material_override = MATERIAL
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)  # no owner: never saved into the authored scene
		__marks[code] = mark
	return __marks[code]


func __drop(code: String) -> void:
	if __marks.has(code):
		__marks[code].queue_free()
		remove_child(__marks[code])
		__marks.erase(code)
	__ovals.erase(code)
	__keys.erase(code)
