class_name RoyalPromise
extends Obligation
## An order the king has promised somebody he would give: an entry of CourtData.promises, in the
## order they were made. ActionSystem keeps it as he gives the order, the month (TickEngine) breaks
## it once its last month has passed. A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).

var order := ""  ## the order's code


func _init(p_to := "", p_order := "", p_from_tick := 0, p_due_tick := 0) -> void:
	to = p_to
	order = p_order
	from_tick = p_from_tick
	due_tick = p_due_tick
