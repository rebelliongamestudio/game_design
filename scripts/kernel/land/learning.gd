class_name Learning
extends StateRecord
## What the king has chosen for his realm to learn at one tier of one axis: in the list
## CountryData.learning. A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4), made with the order
## (Learnings.begin) and never written again: whether it is mastered is worked out from its days.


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


## The absolute day from which it is mastered.
func ready_day() -> int:
	return begun + days


## The codes of all that the player's realm has mastered by today.
static func mastered(state: GameState) -> Array[String]:
	var out: Array[String] = []
	if state == null:
		return out
	for made in state.country.learning:
		if made.ready_day() <= state.absolute_day():
			out.append(made.code)
	return out
