class_name RaidBegun
extends RaidTold
## A host has begun to raid a manor. What it takes there each day is told to nobody.

var cell := -1


## `p_host` begins to live off manor `p_cell`, `p_place` being its name and `p_at` its place in metres.
static func _of(p_host: String, p_cell: int, p_place: Variant, p_at: Vector2i) -> RaidBegun:
	var out := RaidBegun.new()
	out._stand(p_host, p_place, p_at)
	out.cell = p_cell
	return out
