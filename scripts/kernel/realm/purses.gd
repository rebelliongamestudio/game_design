class_name Purses
extends RefCounted
## The crown's three purses and the king's house's three. This is the only writer of their
## figures in GameState.metrics, so that none moves without a line that says why: each move is
## counted in RealmData.purse_month until the month closes (KERNEL_INTERNALS.md §4). The founding
## of a campaign (WorldLedger.seed_metrics) is no move.

const ALL: Array[String] = ["treasury", "strategic", "grain", "lord_gold", "lord_strategic", "lord_civil"]
const OWN_WOULD_DO := "order.refused.own_purse_would_do"


## Moves a metric by `delta`; a purse's move is counted. `by_king`: his own order or answer moved
## it, and the month did not.
static func move(state: GameState, metric: String, delta: float, reason: Variant, by_king := false) -> void:
	state.metrics[metric] = float(state.metrics.get(metric, 0.0)) + delta
	__count(state, metric, delta, reason, by_king)


## Sets a metric to `value`; a purse's difference is counted.
static func put(state: GameState, metric: String, value: float, reason: Variant, by_king := false) -> void:
	var delta := value - float(state.metrics.get(metric, 0.0))
	state.metrics[metric] = value
	__count(state, metric, delta, reason, by_king)


## The month's lines, purse by purse; the count begins again.
static func close_month(state: GameState) -> Dictionary[String, PurseMonth]:
	return state.realm.take_purse_months()


static func __count(state: GameState, metric: String, delta: float, reason: Variant, by_king: bool) -> void:
	if delta == 0.0 or not metric in ALL:
		return
	state.realm.month_of(metric).count(metric, delta, reason, by_king)


## Keeps `gold` of the treasury for `purpose`: nobody else may spend it until it is let go.
static func set_aside(state: GameState, purpose: String, gold: int) -> void:
	state.realm.set_gold_aside(purpose, gold)


## What is kept for `purpose`.
static func kept_for(state: GameState, purpose: String) -> int:
	return state.realm.gold_set_aside.get(purpose, 0)


## What was kept for `purpose` is free again.
static func let_go(state: GameState, purpose: String) -> void:
	state.realm.set_gold_aside(purpose, 0)


## The crown's gold less what is set aside.
static func available_gold(state: GameState) -> int:
	var gold := int(state.metrics.get("treasury", 0))
	for purpose in state.realm.gold_set_aside:
		gold -= state.realm.gold_set_aside[purpose]
	return gold


## An order the treasury cannot pay is refused: `said`, and the king's own purse with it when giving the treasury
## some of that (TREASURY_GIFT) would pay the `needs`. Every such refusal goes through here.
static func too_dear(state: GameState, needs: float, said: Dictionary) -> Dictionary:
	var own := int(state.metrics.get("lord_gold", 0.0))
	if available_gold(state) + own < needs:
		return said
	return Msg.make(OWN_WOULD_DO, {"refused": said, "own_gold": Msg.grouped(own)})


## Whether the refusal names the king's own purse: a screen then offers the way to it.
static func own_would_do(refusal: Variant) -> bool:
	return Msg.key_of(refusal) == OWN_WOULD_DO
