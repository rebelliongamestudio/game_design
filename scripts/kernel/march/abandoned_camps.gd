class_name AbandonedCamps
extends RefCounted
## The camps left standing (MarchData.abandoned_camps; docs/design/GAME_RULES.md, "Camps"): one is left
## when its regiment marches out or is gone from it, whoever halts there lives in it, and one that nobody
## has come to falls down after army_camp_abandoned_days.


## Those that stand, in the order they were left; to read.
static func standing(state: GameState) -> Array[AbandonedCamp]:
	return state.march.abandoned_camps


## Moves with every camp left, moved into or fallen: a change key (KERNEL_INTERFACE.md §6.3).
static func key(state: GameState) -> int:
	return StateRecord.revision_of_list(state.march.abandoned_camps)


## A camp at `at` is left today. One left on the same spot before it is the same camp.
static func _leave(state: GameState, at: Vector2i) -> void:
	__forget(state, at)
	state.march.leave_camp(AbandonedCamp.new(at, state.absolute_day()))


## Whether one stands within army_camp_move_in_m of `at`.
static func _near(repo: DataRepository, state: GameState, at: Vector2i) -> bool:
	var reach := int(repo.bal("army_camp_move_in_m"))
	return state.march.abandoned_camps.any(func(camp: AbandonedCamp) -> bool: return MapCoords.within_m(at, camp.at(), reach))


## The day's end: each camp goes to the nearest of `halted` (codes, in the order that breaks a tie) within
## army_camp_move_in_m of it, in the order they were left. Returns who has one now.
static func _move_in(repo: DataRepository, state: GameState, halted: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var reach := int(repo.bal("army_camp_move_in_m"))
	for camp: AbandonedCamp in state.march.abandoned_camps.duplicate():
		var nearest := ""
		var least := 0
		for code in halted:
			var here := Regiment.of(state, code).at()
			var off := here - camp.at()
			var apart := off.x * off.x + off.y * off.y
			if not code in out and MapCoords.within_m(here, camp.at(), reach) and (nearest == "" or apart < least):
				nearest = code
				least = apart
		if nearest != "":
			out.append(nearest)
			__forget(state, camp.at())
	return out


## The day's end: those that have stood empty too long fall down.
static func _fall(repo: DataRepository, state: GameState) -> void:
	var stands := state.absolute_day() - int(repo.bal("army_camp_abandoned_days"))
	state.march.forget_camps(func(camp: AbandonedCamp) -> bool: return camp.left_day <= stands)


static func __forget(state: GameState, at: Vector2i) -> void:
	state.march.forget_camps(func(camp: AbandonedCamp) -> bool: return camp.at() == at)
