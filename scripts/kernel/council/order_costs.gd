class_name OrderCosts
extends RefCounted
## Every order carries a cost. A cost is a metric moved
## against its good direction, an opinion / relationship / attribute loss, or
## a world field moved against its good direction. Tone deltas and the kept
## promise pseudo-effect do not count. When an order carried none of its own,
## the action's row in data/realm/order_costs.csv is charged. Kernel-pure.

## What everybody thinks of the king now, by person: `has_cost` holds the order's end against it.
static func snapshot_opinions(state: GameState) -> Dictionary:
	var out: Dictionary = {}
	for id: String in state.people.characters:
		out[id] = (state.people.characters[id] as Character).opinion
	return out

## True when anything in the order was a loss for the crown.
static func has_cost(data: DataRepository, state: GameState, effects: Array[Effect], drift: Array[Change.OfOpinion],
		opinions_before: Dictionary) -> bool:
	for effect in effects:
		if effect.is_loss(data):
			return true
	for opinion in drift:
		if opinion.is_loss(data):
			return true
	for id in opinions_before:
		if state.people.characters.has(id) \
				and (state.people.characters[id] as Character).opinion < int(opinions_before[id]):
			return true
	return false

## Whether the action's row is charged every time, beside the action's own costs.
static func __always(data: DataRepository, action_code: String) -> bool:
	var row: OrderCost = data.order_costs.get(action_code)
	return row != null and row.always

## Apply the action's cost row; `target` replaces the literal "target" in an
## op so CHARACTER_PUNISH can charge the punished. [] for exempt actions.
static func charge(data: DataRepository, state: GameState, action_code: String,
		target: String, adviser := "") -> Array[Effect]:
	var row: OrderCost = data.order_costs.get(action_code)
	if row == null or row.cost == "":
		return []
	return EventEffects.apply(row._ops_for(target), state, data, "", row.line_of("cost"), adviser)

## Every order carries a cost: a row marked always=1 is charged every time, another only when nothing in the order cost
## anything. What is charged is appended to `effects`, so narration prints it like any other effect.
static func ensure(data: DataRepository, state: GameState, effects: Array[Effect], drift: Array[Change.OfOpinion],
		opinions_before: Dictionary, action_code: String, target: String, adviser := "") -> Array[Effect]:
	if not __always(data, action_code) and has_cost(data, state, effects, drift, opinions_before):
		return []
	var charged := charge(data, state, action_code, target, adviser)
	effects.append_array(charged)
	return charged
