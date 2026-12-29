class_name LearningAnswers
extends KernelAnswers
## What the kernel answers about the realm's development and what the king has it learn
## (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.learning`. The realm is always the player's; the
## rules are DevelopmentSystem's and Learnings'. Worked out when asked.

## How a thing stands with the king.
enum Stand {
	SHUT,      ## the score has not come so far
	OPEN,      ## he may choose it
	AT_WORK,   ## he chose it, and the realm is learning it
	MASTERED,
	CLOSED,    ## he chose another of the same tier
}


## What the king chose at one tier of an axis.
class Choice:
	var code := ""      ## LearningRule.code
	var begun := 0      ## the absolute day of the order
	var ready_day := 0  ## the absolute day from which it is mastered


## The realm's score on `axis`.
func score(axis: String) -> int:
	return DevelopmentSystem.score(_state(), _repo.resolve_realm("player_realm"), axis)


## The months until the score comes to `aim` under the laws as they are; -1 when it never does.
func months_to(axis: String, aim: int) -> int:
	return DevelopmentSystem.months_to(_repo, _state(), axis, aim)


## The points a month that each law moves the score by, without those that do not.
func points_by_law(axis: String) -> Dictionary[String, int]:
	return DevelopmentSystem.points_by_law(_repo, _state(), axis)


## How many choices wait for the king.
func waiting() -> int:
	return Learnings.waiting(_repo, _state())


## What he chose at `tier` of `axis`; null while he has not.
func chosen(axis: String, tier: int) -> Choice:
	var made := Learnings.chosen(_state(), axis, tier)
	if made == null:
		return null
	var out := Choice.new()
	out.code = made.code
	out.begun = made.begun
	out.ready_day = made.ready_day()
	return out


## How the thing `code` (LearningRule.code) stands with him; SHUT for no such thing.
func stand_of(code: String) -> Stand:
	var state := _state()
	if not _repo.learnings.has(code):
		return Stand.SHUT
	var rule := _repo.learnings[code]
	var made := Learnings.chosen(state, rule.axis, rule.tier)
	if made == null:
		return Stand.OPEN if Msg.is_ok(Learnings.refusal(_repo, state, code)) else Stand.SHUT
	if made.code != code:
		return Stand.CLOSED
	return Stand.MASTERED if made.ready_day() <= state.absolute_day() else Stand.AT_WORK
