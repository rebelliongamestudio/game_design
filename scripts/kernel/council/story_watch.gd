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


## Writes down who is needed, who may be taken, which factions are put down and which hosts stay home, where that has changed. While nothing
## the conditions ask has moved since the table that stands was written, there is nothing to do.
static func settle(repo: DataRepository, state: GameState) -> void:
	var kept := StateCache.of(state, &"story_watch")
	var key := __asked(repo, state)
	if is_same(kept.get("hold"), state.story_hold) and kept["key"] == key:
		return
	__write(repo, state)
	kept["hold"] = state.story_hold
	kept["key"] = key


## All that the conditions of the two tables ask (test_story_watch.gd holds the tables to it): the month, the flags, each
## faction's stage and whether it stands, the revolt, and the events that wait.
static func __asked(repo: DataRepository, state: GameState) -> Array:
	var key: Array = [repo.get_instance_id(), repo.story_needs.hash(), state.tick, state.court.event_state.flags.hash(),
		PendingEvent.id_of(state.court.pending_event)]
	if state.realm.revolt != null:
		key.append([state.realm.revolt.faction, state.realm.revolt.verdict])
	for faction: String in state.realm.factions:
		var f := state.realm.factions[faction]
		key.append(faction)
		key.append(f.stage if f.stands() else "")
	for beat in state.court.event_state.scheduled:
		key.append(beat.event_id)
	return key


static func __write(repo: DataRepository, state: GameState) -> void:
	var needed := __people(repo, func(need: Array[StoryNeed]) -> bool: return __is_needed(repo, state, need))
	var may_be_taken := __people(repo, func(need: Array[StoryNeed]) -> bool: return __may_be_taken(repo, state, need))
	var put_down: Array[String] = []
	for faction: String in repo.factions:
		if TriggerDsl.evaluate(repo.factions[faction].enforced_by, state, repo):
			put_down.append(faction)
	put_down.sort()
	var kept_home: Array[String] = []
	for row in repo.raid_hosts:
		if row.stays_if_flag != "" and row.stays_if_flag in state.court.event_state.flags:
			kept_home.append(row.host_code)
	kept_home.sort()
	var hold := state.story_hold
	if hold.needed == needed and hold.may_be_taken == may_be_taken and hold.put_down == put_down and hold.kept_home == kept_home:
		return
	hold = StoryHold.edit_of(state)
	hold.needed = needed
	hold.may_be_taken = may_be_taken
	hold.put_down = put_down
	hold.kept_home = kept_home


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
