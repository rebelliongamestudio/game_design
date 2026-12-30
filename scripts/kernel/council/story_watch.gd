class_name StoryWatch
extends RefCounted
## Keeps GameState.story_hold as the story's conditions stand (story_people.csv, `enforced_by` of
## factions.csv). They change with the month, with the story's flags, with a faction's stage, with a revolt
## that opens or ends and with the scenes that wait, so it is settled wherever one of those may have moved: as
## a reign begins; after every command that changed the state (Kernel.step); as a day begins, after each of
## its phases, as the month turns and once that night's factions and stories are settled (TickEngine); and
## inside a command, before each further effect of one line (EventEffects.apply), once an event is answered
## (EventSystem.apply_choice) and once an order is carried out (ActionSystem.execute), since what follows in the
## same command may ask.


## Writes down who is needed, who may be taken and which factions are put down, where that has changed.
static func settle(repo: DataRepository, state: GameState) -> void:
	var needed := __people(repo, func(need: Array[StoryNeed]) -> bool: return __is_needed(repo, state, need))
	var may_be_taken := __people(repo, func(need: Array[StoryNeed]) -> bool: return __may_be_taken(repo, state, need))
	var put_down: Array[String] = []
	for faction: String in repo.factions:
		if TriggerDsl.evaluate(repo.factions[faction].enforced_by, state, repo):
			put_down.append(faction)
	put_down.sort()
	var hold := state.story_hold
	if hold.needed == needed and hold.may_be_taken == may_be_taken and hold.put_down == put_down:
		return
	hold = StoryHold.edit_of(state)
	hold.needed = needed
	hold.may_be_taken = may_be_taken
	hold.put_down = put_down


## The people of story_people.csv whose rows `hold`, sorted.
static func __people(repo: DataRepository, hold: Callable) -> Array[String]:
	var out: Array[String] = []
	for person: String in repo.story_needs:
		if hold.call(repo.story_needs[person]):
			out.append(person)
	out.sort()
	return out


## The story is done with a person as soon as one of their rows holds.
static func __is_needed(repo: DataRepository, state: GameState, rows: Array[StoryNeed]) -> bool:
	return not rows.any(func(need: StoryNeed) -> bool:
		return state.tick >= need.from_tick and TriggerDsl.evaluate(need.done_when, state, repo))


static func __may_be_taken(repo: DataRepository, state: GameState, rows: Array[StoryNeed]) -> bool:
	return rows.any(func(need: StoryNeed) -> bool:
		return need.taken_when != "" and TriggerDsl.evaluate(need.taken_when, state, repo))
