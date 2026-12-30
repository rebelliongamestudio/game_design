class_name CourtHappenings
extends RefCounted
## What may happen at court on a day inside the month, by data/realm/happenings.csv (HappeningRule). As the month turns
## TickEngine asks about all of them in the same order, whatever the table says.

## The order in which they are asked about on one day.
const ORDER: Array[String] = ["debate_settles", "court_tie", "faction_ends", "faction_moves", "faction_forms", "story_moves",
	"chance_event"]


## The day `day` of the month has ended and is not its last. Nothing is kept of having asked: what comes once a month at
## the most finds in the state whether it has.
static func of_the_day(repo: DataRepository, state: GameState, events: EventSystem, day: int) -> void:
	for happening in ORDER:
		if repo.happenings[happening].comes_on(day) and not FactionCourse.crown_is_lost(state):
			var waiting := state.court.event_state.scheduled.size()
			__ask(repo, state, events, happening)
			for beat: EventState.Beat in state.court.event_state.scheduled.slice(waiting):   # its own scene waits for no council
				if beat.is_due(state.tick):
					events.open_beat(state, beat.event_id)
					break
			StoryWatch.settle(repo, state)   # the next one may ask what this one changed


static func __ask(repo: DataRepository, state: GameState, events: EventSystem, happening: String) -> void:
	match happening:
		"debate_settles":
			settle_debate(repo, state)
		"court_tie":
			CourtTies.look_in(repo, state)
		"faction_ends":
			FactionFounding.end_spent(repo, state)
		"faction_moves":
			FactionCourse.look_in(repo, state)
		"faction_forms":
			FactionFounding.settle_month(repo, state)
		"story_moves":
			ChapterArcs.look_in(repo, state)
		"chance_event":
			events.draw_in(state)


## A quarrel left alone settles itself, and the council then rests as after a ruling. The ties it moved.
static func settle_debate(repo: DataRepository, state: GameState) -> Array[Change.OfRelationship]:
	if CouncilDebates.is_unheard(state):
		state.orders.rest(CouncilDebates.RULE, state.tick + repo.actions[CouncilDebates.RULE].cooldown_ticks)
	return CouncilDebates.settle_month(repo, state)
