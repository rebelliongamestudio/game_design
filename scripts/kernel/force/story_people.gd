class_name StoryPeople
extends RefCounted
## The people the story still needs (data/council/story_people.csv): the council scenes speak of
## them as present. A commander among them can be wounded in war, as in a duel
## (BattleParley.is_story_cast), but neither killed nor taken. The story is done with a person as
## soon as one of their rows holds; somebody without a row it does not need. Who that is stands in
## GameState.story_hold, which the story keeps (StoryWatch): nothing here asks the story.


static func needed(state: GameState, person: String) -> bool:
	return person in state.story_hold.needed


## Whether the king may take somebody the story needs away from the court (Punishments): its scenes have by
## then a text without them.
static func may_be_taken(state: GameState, person: String) -> bool:
	return person in state.story_hold.may_be_taken


## Whether `move` moves somebody needed.
static func moves_needed(state: GameState, move: MenMove.OfCohort) -> bool:
	var cohort: MilitaryCohort = state.force.military_cohorts.get(move.cohort_id)
	return cohort != null and cohort.person_id != "" and needed(state, cohort.person_id)


## Edits the moves of a unit-wide transfer so that none
## of its deaths is somebody needed: another man of the same unit falls in their
## place, so the unit loses as many. The last man standing is wounded instead.
static func _spare_the_dead(state: GameState, moves: Array[MenMove.OfCohort]) -> void:
	for move: MenMove.OfCohort in moves.duplicate():
		if move.to != "dead" or not moves_needed(state, move):
			continue
		var other := __stand_in(state, moves, state.force.military_cohorts[move.cohort_id].unit_code, move.from)
		if other != "":
			move.take_from(other)
		elif move.from == "fit":
			move.spare()
		else:
			moves.erase(move)


## The nameless cohort of `code` with the most men in `from` whom `moves` leave there; "" for none.
static func __stand_in(state: GameState, moves: Array[MenMove.OfCohort], code: String, from: String) -> String:
	var left := {}
	for id: String in UnitRoster.cohort_ids_of(state, code):
		var cohort: MilitaryCohort = state.force.military_cohorts[id]
		if cohort.stage == "active" and cohort.person_id == "":
			left[id] = cohort.count_of(from)
	for move in moves:
		if move.from == from and left.has(move.cohort_id):
			left[move.cohort_id] -= move.count
	var ids := left.keys()
	ids.sort()
	var best := ""
	for id: String in ids:
		if int(left[id]) > (int(left[best]) if best != "" else 0):
			best = id
	return best
