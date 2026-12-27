class_name Learning
extends StateRecord
## What the king has chosen for his realm to learn at one tier of one axis: GameState.learning, by
## key_of(axis, tier). A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4), made with the order
## (Learnings.begin) and never written again: whether it is mastered is worked out from its days.

const ALWAYS: Array[String] = ["code", "begun", "days"]

var code := ""   ## LearningRule.code
var begun := 0   ## the absolute day of the order
var days := 0    ## the days it takes, as they were with the order


func _init(p_code := "", p_begun := 0, p_days := 0) -> void:
	code = p_code
	begun = p_begun
	days = p_days


func _always() -> Array[String]:
	return ALWAYS


static func key_of(axis: String, tier: int) -> String:
	return "%s:%d" % [axis, tier]


## The absolute day from which it is mastered.
func ready_day() -> int:
	return begun + days


## The codes of all that the player's realm has mastered by today.
static func mastered(state: GameState) -> Array[String]:
	var out: Array[String] = []
	if state == null:
		return out
	for key in state.learning:
		if state.learning[key].ready_day() <= state.absolute_day():
			out.append(state.learning[key].code)
	return out
