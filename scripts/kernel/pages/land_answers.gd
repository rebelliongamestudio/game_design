class_name LandAnswers
extends RefCounted
## What the kernel answers about the land (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.land`. Who asks hands in
## neither the tables nor the state. Worked out when asked.

var __state_fn: Callable


## `state_fn` -> GameState, null where no reign runs.
func _init(state_fn: Callable) -> void:
	__state_fn = state_fn


## The cells of land laid waste, each with what is left of its fire, 1 to 1000 (ScorchedLand.burnt_permille).
func burnt_cells() -> Dictionary[int, int]:
	var state: GameState = __state_fn.call()
	var out: Dictionary[int, int] = {}
	if state == null:
		return out
	var left := ScorchedLand.burnt_permille(state)
	for province in left:
		for cell in state.hazards[ScorchedLand.hazard_of(province)].cells:
			out[cell] = left[province]
	return out
