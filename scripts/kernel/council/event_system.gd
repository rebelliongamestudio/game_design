class_name EventSystem
extends RefCounted
## Rolls and resolves random events. The roll draws from the saved state.rng,
## so headless and UI runs match.

var data: DataRepository

func _init(d: DataRepository) -> void:
	data = d

## The event that waits, opened now when none did; null for none. A beat of the main story that is
## due never waits behind an ambient event nobody has heard: it takes that one's place, and the
## ambient one opens again in the first month that no beat is due.
## The months since the pool last brought one count on through those of the story, so the first empty month after a
## long silence brings one for certain (`event_pity_ticks`).
func roll(state: GameState) -> PendingEvent:
	withdraw_settled(state)
	var story := state.court.event_state_to_write()
	story.pity += 1
	var unheard := state.court.pending_event
	if unheard != null and StoryEvent.is_beat(data, unheard.event_id):
		return unheard
	# chains first: due scheduled events fire regardless of the random roll.
	var due := __take_due(state, unheard != null)
	if due != null:
		if __fire_due(due, state) != null:
			__put_off(unheard, state)
		return state.court.pending_event
	if unheard != null:
		return unheard
	return __draw(state, story.pity > int(data.bal("event_pity_ticks")))


## The same draw on a day inside the month, where the month's turn brought nothing, neither a scene nor an event that
## waited, and no day since brought one of the pool: a month has one at the most, as often as with a single draw.
func draw_in(state: GameState) -> void:
	if state.court.pending_event != null or (state.month_report != null and state.month_report.event != null) \
			or data.events.any(func(event: StoryEvent) -> bool:
				return state.court.event_state.cooldowns.get(event.event_id, EventState._NEVER) == state.tick + event.cooldown_ticks):
		return
	@warning_ignore("return_value_discarded")  # it lies before the king
	__draw(state, false)


## An event of the random pool, for certain or by chance; null for none. `event_base_chance` is what a month brings one
## with, all its draws together (happenings.csv says how many).
func __draw(state: GameState, for_certain: bool) -> PendingEvent:
	var draws := data.happenings["chance_event"].askings()
	var chance := data.bal("event_base_chance") if draws == 1 else 1.0 - pow(1.0 - data.bal("event_base_chance"), 1.0 / draws)
	if not for_certain and not state.rng.chance(chance):
		return null
	var pool := eligible(state)
	if pool.is_empty():
		return null
	var weights: Array = pool.map(func(event: StoryEvent) -> float: return event.weight)
	return _fire(pool[state.rng.pick_weighted(weights)].event_id, state)

## Opens the scheduled `event_id` today, before any other that is due and in the place of an ambient event
## that waits, which is put off. A scene of the main story that lies before the king is answered first.
func open_beat(state: GameState, event_id: String) -> void:
	var unheard := state.court.pending_event
	if unheard != null and StoryEvent.is_beat(data, unheard.event_id):
		return
	var scheduled := state.court.event_state_to_write().scheduled
	for i in scheduled.size():
		if scheduled[i].event_id == event_id:
			if __fire_due(scheduled.pop_at(i), state) != null:
				__put_off(unheard, state)
			return


## Opens the first beat laid since there were `waiting` of them (EventState.beats_waiting) that a council of this month may open.
func open_laid_since(state: GameState, waiting: int) -> void:
	for beat: EventState.Beat in state.court.event_state.scheduled.slice(waiting):
		if beat._is_due(state.tick):
			open_beat(state, beat.event_id)
			break


## Lays the prologue's beats, each for the month its row starts in: a new reign opens on the first council and not on
## whatever the dice pick.
static func lay_prologue(repo: DataRepository, state: GameState) -> void:
	for beat in repo.chapter_events:
		if beat.start_tick >= 0:
			state.court.event_state_to_write()._schedule(beat.event_id, beat.start_tick)


## Opens the beat that this day brings, as the day begins: the first laid of those whose day has come or
## whose awaited matter holds (StoryEvent.awaits). One a day, and `beat_gap_days` lie between two of them.
## A scene of the main story that lies before the king is answered first; an ambient event is put off.
func open_day(state: GameState) -> void:
	var unheard := state.court.pending_event
	if unheard != null and StoryEvent.is_beat(data, unheard.event_id) or FactionCourse.crown_is_lost(state):
		return
	var today := state.absolute_day()
	var last := state.court.event_state.last_day_beat
	if last > 0 and today - last < int(data.bal("beat_gap_days")):
		return
	var waiting := state.court.event_state.scheduled
	for i in waiting.size():
		if not __opens_on(waiting[i], today, state):
			continue
		if __fire_due(state.court.event_state_to_write().scheduled.pop_at(i), state) != null:
			state.court.event_state_to_write().last_day_beat = today
			__put_off(unheard, state)
		return


func __opens_on(beat: EventState.Beat, today: int, state: GameState) -> bool:
	if beat.due_day == 0 or not data.events_by_id.has(beat.event_id):
		return false
	if beat.due_day != EventState.Beat._NO_LAST_DAY and beat.due_day <= today:
		return true
	var awaits := data.events_by_id[beat.event_id].awaits
	return awaits != "" and TriggerDsl.evaluate(awaits, state, data)


## Takes back the ambient event that waits where its matter was settled before the king answered it, as a
## petition's is once its demand is met or its faction over (__scene_of). Asked each month and after every order.
func withdraw_settled(state: GameState) -> void:
	var waits := PendingEvent.id_of(state.court.pending_event)
	if waits != "" and not StoryEvent.is_beat(data, waits) and __scene_of(waits, state) == "":
		state.court.close_event()


## Opens `event_id` now, whatever its month and its trigger (DevOrders); null when none of its answers
## can be given. An event that waited opens again in its turn.
func open(event_id: String, state: GameState) -> PendingEvent:
	var unheard := state.court.pending_event
	var opened := _fire(event_id, state)
	if opened != null:
		__put_off(unheard, state)
	return opened


## An event that another took the place of, on the queue again; null for none.
func __put_off(unheard: PendingEvent, state: GameState) -> void:
	if unheard != null:
		state.court.event_state_to_write()._schedule(unheard.event_id, state.tick, unheard.note)


## Takes the beat to open this month off the queue, null when none is due; `only_story` leaves an
## ambient one where it is. Of those due the first by rank (__rank_of) opens, in queue order. A beat
## settled since it was scheduled leaves the queue.
func __take_due(state: GameState, only_story: bool) -> EventState.Beat:
	var remaining: Array[EventState.Beat] = []
	for beat in state.court.event_state.scheduled:
		if not data.events_by_id.has(beat.event_id):
			printerr("EventSystem: scheduled event %s not in events_by_id — dropped" % beat.event_id)
			continue
		if beat._is_due(state.tick) and __scene_of(beat.event_id, state) == "":
			continue
		remaining.append(beat)
	var pick := -1
	for i in remaining.size():
		var event_id := remaining[i].event_id
		if not remaining[i]._is_due(state.tick) or (only_story and not StoryEvent.is_beat(data, event_id)):
			continue
		if pick < 0 or __rank_of(event_id) < __rank_of(remaining[pick].event_id):
			pick = i
	var due: EventState.Beat = null
	if pick >= 0:
		due = remaining.pop_at(pick)
	state.court.event_state_to_write().scheduled = remaining
	return due


## Which of several due events has the council first: the prologue's month-exact chain (0), so that it
## never slips; then a beat the kernel fires off the war, a faction or an ended story (_yields, 1),
## which opens once the chain's is answered (__open_waiting_beat); an ambient event last (2).
func __rank_of(event_id: String) -> int:
	if _yields(event_id):
		return 1
	return 0 if StoryEvent.is_beat(data, event_id) else 2


## The ambient events that could fire this month, in the table's order: the
## trigger holds, the cooldown has run out and a `once` event is unspent.
func eligible(state: GameState) -> Array[StoryEvent]:
	var out: Array[StoryEvent] = []
	for event in data.events:
		var id := event.event_id
		if id in state.court.event_state.once:
			continue
		if state.court.event_state.cooldowns.get(id, EventState._NEVER) > state.tick:
			continue
		if TriggerDsl.evaluate(event.trigger, state, data):
			out.append(event)
	return out

## A beat that is not the chain's yields the council's first place to any other
## due beat: a war beat, a faction's demand (FactionSystem.is_beat), or the scene of an
## ended story (ChapterArcs._is_beat).
func _yields(event_id: String) -> bool:
	return event_id.begins_with(WarBeats._BEAT_PREFIX) or FactionSystem.is_beat(data, event_id) \
		or ChapterArcs._is_beat(data, event_id)

## Opens the next matter of the council that has just answered one: the beat its
## answer scheduled for this same month (`schedule:<id>:0`, or a branch whose rule
## has no delay), else a due beat that waited (_yields). Nothing follows the loss of the crown.
func __open_next(state: GameState, effects: Array[Effect]) -> void:
	if FactionCourse.crown_is_lost(state):
		return
	var scheduled := state.court.event_state_to_write().scheduled
	for effect in effects:
		var deed := effect as Effect.Deed
		if deed == null or deed.kind not in ["schedule", "branch"]:
			continue
		for i in scheduled.size():
			if scheduled[i].event_id == deed.about and scheduled[i]._is_due(state.tick):
				__fire_due(scheduled.pop_at(i), state)
				if state.court.pending_event != null:
					return
				break
	__open_waiting_beat(state)


## Opens the first due beat that yielded (_yields) in the council that has just answered its
## matter, so its news never waits for a month the chain leaves empty.
func __open_waiting_beat(state: GameState) -> void:
	var scheduled := state.court.event_state_to_write().scheduled
	for i in scheduled.size():
		var event_id := scheduled[i].event_id
		if _yields(event_id) and scheduled[i]._is_due(state.tick) and data.events_by_id.has(event_id):
			__fire_due(scheduled.pop_at(i), state)
			return

## Opens a scheduled beat, with the note it carries; null where nothing is left to open.
func __fire_due(due: EventState.Beat, state: GameState) -> PendingEvent:
	var scene := __scene_of(due.event_id, state)
	return _fire(scene, state, due.note) if scene != "" else null


## The scene that a due beat opens as: a branch of the beat's own name (chapter_branches.csv) is
## read as it opens, for what may change between the answer that scheduled it and its month. Its
## rule names the beat itself, another in its place, or nothing ("") for a matter settled since. A
## beat without such a branch opens as itself.
func __scene_of(event_id: String, state: GameState) -> String:
	for rule: BranchRule in data.chapter_branches.get(event_id, []):
		if TriggerDsl.evaluate(rule.requires, state, data):
			return rule.event_id
	return event_id


## Opens the event `event_id`; `note` is said before its scene.
func _fire(event_id: String, state: GameState, note := {}) -> PendingEvent:
	var opened := data.events_by_id[event_id]
	# Build choices FIRST to detect if any are eligible
	var event := PendingEvent._of(event_id, opened.title_key, opened.voice)
	event.note = note
	for c in data.event_choices_all():
		if c.event_id == event_id and _requires_met(c.requires, state):
			event.offer(c.choice_id, c.named())
	# If no eligible choices, return null without mutating state
	if event.choices.is_empty():
		printerr("EventSystem: event %s fired with no eligible choices — skipped" % event_id)
		return null
	# Now mutate state
	var story := state.court.event_state_to_write()
	if not StoryEvent.is_beat(data, event_id):
		story.pity = 0
	story.cooldowns[event_id] = state.tick + opened.cooldown_ticks
	if opened.once and not event_id in story.once:   # one put off for the main story opens twice
		story.once.append(event_id)
	state.court.open_event(event)
	return event

func _requires_met(requires: String, state: GameState) -> bool:
	if requires.strip_edges() == "":
		return true
	return TriggerDsl.evaluate(requires, state, data)

## The crown's purses and stores, and the lord's own: what an answer pays out of.
const POOLS := ["treasury", "grain", "strategic", "lord_gold", "lord_strategic", "lord_civil"]

## What one answer to an event (`costs`) or one order (ActionSystem.cost_of) would take.
class Cost extends RefCounted:
	## What each pool that would fall loses: pool -> whole amount, in the order of POOLS.
	var paid: Dictionary[String, int] = {}
	## The treasury it would leave, below 0 with the crown in debt.
	var treasury := 0
	## Whose opinion it costs by name (its `opinion` ops; how the council leans on its
	## politics is not told), in the ops' order.
	var minders: Array[String] = []

	## How far below nothing its own gold would leave the treasury, 0 when it does not.
	func short() -> int:
		return maxi(0, -treasury) if paid.has("treasury") else 0

	## The cost of what turned `before` into `after`, its copy, with these `effects`.
	static func between(before: GameState, after: GameState, effects: Array[Effect]) -> Cost:
		var cost := Cost.new()
		for pool: String in POOLS:
			var lost := roundi(before.realm.figure(pool) - after.realm.figure(pool))
			if lost > 0:
				cost.paid[pool] = lost
		cost.treasury = roundi(after.realm.treasury)
		for effect: Effect in effects:
			var opinion := effect as Change.OfOpinion
			if opinion != null and opinion.kind == "opinion" and opinion.delta < 0 \
					and not opinion.character_id in cost.minders:
				cost.minders.append(opinion.character_id)
		return cost


## What each choice of the pending event would take: choice id -> Cost. Each is answered
## on a copy of the state, so what is told is what apply_choice takes. The live state is
## untouched. `orders` carries out on the copy the orders an answer gives (AnswerOrders), taking the copy
## and the answer.
func costs(state: GameState, orders := Callable()) -> Dictionary[String, Cost]:
	var out: Dictionary[String, Cost] = {}
	if state.court.pending_event == null:
		return out
	for choice in state.court.pending_event.choices:
		var id := choice.choice_id
		var after := StateTx.trial(state)
		var answer := apply_choice(id, after)
		if answer == null:
			continue
		if orders.is_valid():
			orders.call(after, answer)
		out[id] = Cost.between(state, after, answer.effects)
	return out

## Answers the pending event and opens the council's next matter behind it
## (__open_next): `pending_event` may hold that beat when this returns. null when no
## such choice waits. `council_rests`: from its last debate, so that no other breaks out over this
## (CouncilDebates.open); whoever answers for a reign knows it (AnswerOrders.answer).
func apply_choice(choice_id: String, state: GameState, council_rests := false) -> OrderOutcome.OfEvent:
	if state.court.pending_event == null:
		return null
	var event_id := state.court.pending_event.event_id
	if not state.court.pending_event.offers(choice_id):
		return null
	for c in data.event_choices_all():
		if c.event_id == event_id and c.choice_id == choice_id:
			# The choice's own label is the effects' narration reason
			# (ConversationScene._on_event_choice narrates metric effects via
			# TemplateVoicer — see event_effects.gd) and what the log of a typed
			# answer says was done.
			ChapterArcs._before_answer(data, state)
			var answered := OrderOutcome.OfEvent.new("EVENT_CHOICE", c.named())
			answered.event_id = event_id
			answered.choice_id = choice_id
			answered.pose = c.pose
			answered.effects = EventEffects.apply(data.fill_realms(c.effects), state, data, c.named(), c.line_of("effects"))
			if c._leans():
				answered.drift = OpinionDrift.apply(data, state, c.leaning, c.named())
				CouncilDebates.open(data, state, council_rests, answered.action_code, c.named(), c.leaning, answered.drift)
			state.court.close_event()
			ChapterArcs._answered(data, state, event_id, choice_id)
			__open_next(state, answered.effects)
			StoryWatch.settle(data, state)
			return answered
	return null
