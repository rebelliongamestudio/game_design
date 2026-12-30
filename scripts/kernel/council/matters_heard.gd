class_name MattersHeard
extends RefCounted
## Whom the king has heard on the matters of the last month closed: the ministers one by one, or the whole council.


## Whether he has heard the whole council.
static func all_heard(state: GameState) -> bool:
	return state.court.heard_all


## Whether he has heard the minister `who`, alone or with the whole council.
static func was_heard(state: GameState, who: String) -> bool:
	return state.court.heard_all or who in state.court.heard_ids


## The ministers `ids` have been heard; with `all`, the whole council. Whether that is anything new.
static func hear(state: GameState, ids: Array, all: bool) -> bool:
	var fresh: Array[String] = []
	fresh.assign(ids.filter(func(id: Variant) -> bool: return not String(id) in state.court.heard_ids))
	if fresh.is_empty() and (state.court.heard_all or not all):
		return false
	state.court.hear(fresh, all)
	return true


## A new month's matters: nobody has been heard on them.
static func hear_anew(state: GameState) -> void:
	state.court.hear_anew()
