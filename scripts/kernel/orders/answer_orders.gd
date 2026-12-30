class_name AnswerOrders
extends RefCounted
## The army orders an answer to the council gives (Effect.Ordered): each is the king's own order,
## checked, paid for and carried as if he had given it on the map. Whoever answers an event for a reign
## answers by `answer` (Kernel, OrderPipeline, DevOrders).


## Answers the event that waits, and carries out what the answer orders. null when no such choice waits.
static func answer(events: EventSystem, actions: ActionSystem, state: GameState, choice_id: String) -> OrderOutcome.OfEvent:
	var out := events.apply_choice(choice_id, state, state.orders.is_resting(CouncilDebates.RULE, state.tick))
	if out != null:
		carry_out(actions, state, out)
	return out


## Gives the orders of `out` in their order. What each did stands behind the answer's own effects; one that
## cannot be given now does nothing and says why.
static func carry_out(actions: ActionSystem, state: GameState, out: OrderOutcome.OfEvent) -> void:
	for effect in out.effects.duplicate():
		var ordered := effect as Effect.Ordered
		if ordered == null or ordered.request == null:   # one read back from a save is long carried out
			continue
		var refused := actions.validate(ordered.request, state)
		if Msg.is_ok(refused):
			out.effects.append_array(actions.execute(ordered.request, state).effects)
		else:
			out.effects.append(Effect.Note.new("army", refused))
