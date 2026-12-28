class_name Learning
extends StateRecord
## What the king has chosen for his realm to learn at one tier of one axis: in the list
## GameState.learning. A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4), made with the order
## (Learnings.begin) and never written again: whether it is mastered is worked out from its days.

const ALWAYS: Array[String] = ["axis", "tier", "code", "begun", "days"]

var axis := ""   ## the development axis and the tier it was chosen at
var tier := 0
var code := ""   ## LearningRule.code
var begun := 0   ## the absolute day of the order
var days := 0    ## the days it takes, as they were with the order


## `rule`'s, ordered on the absolute day `today`.
static func of(rule: LearningRule, today: int) -> Learning:
	var made := Learning.new()
	made.axis = rule.axis
	made.tier = rule.tier
	made.code = rule.code
	made.begun = today
	made.days = rule.days
	return made


func _always() -> Array[String]:
	return ALWAYS


## A save before version 14 has it under "<axis>:<tier>", which the loading puts into `chosen_at`.
func read(row: Dictionary) -> void:
	var now := row.duplicate()
	if row.has("chosen_at"):
		now["axis"] = String(row["chosen_at"]).get_slice(":", 0)
		now["tier"] = int(String(row["chosen_at"]).get_slice(":", 1))
		now.erase("chosen_at")
	super(now)


## The absolute day from which it is mastered.
func ready_day() -> int:
	return begun + days


## The codes of all that the player's realm has mastered by today.
static func mastered(state: GameState) -> Array[String]:
	var out: Array[String] = []
	if state == null:
		return out
	for made in state.learning:
		if made.ready_day() <= state.absolute_day():
			out.append(made.code)
	return out
