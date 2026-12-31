class_name DevOrders
extends RefCounted
## What DEV MODE may do to a reign beside showing it, and all of it: run on to a month, give the
## treasury gold, open a story event, set a number (DevNumbers). Each is a command of the kernel (`dev_run_on`,
## `dev_gold`, `dev_event`, `dev_set`), refused while DEV MODE is off, so the save made afterwards is of a reign that was
## played. They are no action codes: no minister proposes one and the model never sees them.

## The months ahead that may be run on to: past the last of the prologue's.
const MONTHS_AHEAD := 60


## Why none of them is taken now; Msg.ok() when they are.
static func refusal(state: GameState) -> Dictionary:
	if not DevMode.on:
		return Msg.make("dev.refused.off")
	if state == null or state.tick < 1:
		return Msg.make("dev.refused.no_reign")
	return Msg.ok()


static func run_refusal(state: GameState, tick: int) -> Dictionary:
	var refused := refusal(state)
	if not Msg.is_ok(refused):
		return refused
	return Msg.ok() if tick > state.tick else Msg.make("dev.refused.month_past")


## Gold out of nowhere, and the purse's month says so.
static func give_gold(state: GameState, gold: int) -> Dictionary:
	var refused := refusal(state)
	if not Msg.is_ok(refused):
		return refused
	if gold <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	Purses.move(state, "treasury", float(gold), Msg.make("dev.reason.gold"))
	return Msg.ok()


## Sets the number at `path` (DevNumbers) to `value`.
static func set_number(repo: DataRepository, state: GameState, path: String, value: Variant) -> Dictionary:
	var refused := refusal(state)
	return DevNumbers.set_to(repo, state, path, value) if Msg.is_ok(refused) else refused


## Opens the event `id` whatever its month and its trigger.
static func open_event(events: EventSystem, state: GameState, id: String) -> Dictionary:
	var refused := refusal(state)
	if not Msg.is_ok(refused):
		return refused
	if not events.data.events_by_id.has(id):
		return Msg.make("dev.refused.no_event", {"code": id})
	if PendingEvent.id_of(PendingEvent.waiting(state)) != id and events.open(id, state) == null:
		return Msg.make("dev.refused.no_answers", {"code": id})
	return Msg.ok()


## Answers every event that waits with the first of its answers, so that the reign goes on.
static func answer_events(events: EventSystem, actions: ActionSystem, state: GameState) -> void:
	while PendingEvent.waiting(state) != null:
		if AnswerOrders.answer(events, actions, state, PendingEvent.waiting(state).choices[0].choice_id) == null:
			push_error("DevOrders: event %s takes none of its answers" % PendingEvent.waiting(state).event_id)
			return


## The answer a reign with nobody giving orders gives `decision`, the day's pending one: a face-off goes
## on, a parley and a battle's event are answered as the crown's commander would, each unit fights as
## its commander picks.
static func unattended_choice(repo: DataRepository, state: GameState, decision: Dictionary) -> String:
	match String(decision.get("kind", "")):
		"encounter":
			return "continue"
		BattleParley.KIND:
			return BattleParley.commander_choice(repo, state, Battle.by_id(state, int(decision["battle_id"])), decision)
		BattleTacticChoice.KIND:
			return BattleTacticChoice.AS_PICKED
		BattleEvent.KIND:
			return BattleEvents.commander_choice(repo, state, BattleEvent.find(state, String(decision["token"])))
		SiegeTerms.KIND:
			var id := String(decision["siege"])
			if Siege.by_id(state, id).terms.stands():
				return SiegeTerms.ON
			return SiegeTerms.ACCEPT if Msg.is_ok(SiegeTerms.objection(repo, state, id, Siege.by_id(state, id).terms)) else SiegeTerms.REFUSE
		SiegeMine.KIND:
			return SiegeMine.commander_choice(repo, state, String(decision["siege"]))
	return ""
