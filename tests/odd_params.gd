extends RefCounted
## What a model may write where an order asks for something else.

## A value of every kind, what is written for nothing, and lists and records with nothing in them.
const ODD: Array = [3, 2.5, true, null, [], [3], [null], [[null, null]], {}, {"a": 1}, {"a": null}, "", "x"]


## `given` once for each thing in it, however deep, and each odd value put in that thing's place.
static func each_odd(given: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: Variant in given:
		for other: Variant in __odd_for(given[key]):
			var params := given.duplicate(true)
			params[key] = other
			out.append(params)
	return out


static func __odd_for(value: Variant) -> Array:
	var out := ODD.duplicate(true)
	if value is Dictionary:
		out.append_array(each_odd(value))
	elif value is Array:
		for at in (value as Array).size():
			for other: Variant in __odd_for(value[at]):
				var list: Array = (value as Array).duplicate(true)
				list[at] = other
				out.append(list)
	return out
