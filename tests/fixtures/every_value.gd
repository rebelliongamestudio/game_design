extends RefCounted
## A saved row changed in one value at a time, for a test that no value of it is lost.


## The way to every single value of a row.
static func ways(at: Variant, way: Array = []) -> Array[Array]:
	var out: Array[Array] = []
	if at is Dictionary and not at.is_empty():
		for key: Variant in at:
			out.append_array(ways(at[key], way + [key]))
	elif at is Array and not at.is_empty():
		for i in at.size():
			out.append_array(ways(at[i], way + [i]))
	elif not (at is Dictionary or at is Array):
		out.append(way)
	return out


## Changes the value of `row` at the end of `way`.
static func spoil(row: Dictionary, way: Array) -> void:
	var at: Variant = row
	for step: Variant in way.slice(0, -1):
		at = at[step]
	var was: Variant = at[way[-1]]
	at[way[-1]] = not was if was is bool else was + "x" if was is String else was + 1
