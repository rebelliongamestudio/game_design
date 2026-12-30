class_name StoryHold
extends StateRecord
## Whom the story holds its hand over today, and which factions its officers have put down
## (GameState.story_hold): what the battles, the prisoners, the rosters and the money ask of the story,
## written down so that none of them asks it. StoryWatch alone writes it.

const ALWAYS: Array[String] = ["needed", "may_be_taken", "put_down"]

var needed: Array[String] = []        ## the people the story still needs (StoryPeople), sorted
var may_be_taken: Array[String] = []  ## whom of story_people.csv the king may take from the court all the same, sorted
var put_down: Array[String] = []      ## the factions whose `enforced_by` holds (factions.csv), sorted


func _always() -> Array[String]:
	return ALWAYS


## The hold of `state`, to be written (StateRecord.to_write).
static func edit_of(state: GameState) -> StoryHold:
	state.story_hold = state.story_hold.to_write() as StoryHold
	state.story_hold.touch()
	return state.story_hold
