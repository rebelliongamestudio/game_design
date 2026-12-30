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


## The king promises `p_to` that he will give the order `p_order` by the month `due`.
static func give(state: GameState, p_to: String, p_order: String, due: int) -> void:
	state.court.promise(RoyalPromise.new(p_to, p_order, state.tick, due))


## He gives the order `code`, to `target` or with "" to nobody by name: the open promises that keeps, in the order he made them.
static func keep_by_order(state: GameState, code: String, target: String) -> Array[RoyalPromise]:
	return __settle(state, KEPT, func(promise: RoyalPromise) -> bool:
		return promise.order == code and (target == "" or target == promise.to))


## The open promises whose last month has passed, broken now.
static func break_overdue(state: GameState) -> Array[RoyalPromise]:
	return __settle(state, BROKEN, func(promise: RoyalPromise) -> bool: return promise.months_left(state) < 0)


static func __settle(state: GameState, how: String, which: Callable) -> Array[RoyalPromise]:
	var out: Array[RoyalPromise] = []
	for at in state.court.promises.size():
		if state.court.promises[at].is_open() and which.call(state.court.promises[at]):
			out.append(state.court.settle_promise(at, how))
	return out
