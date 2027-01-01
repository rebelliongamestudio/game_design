class_name BattleFormation
extends RefCounted
## How a side of a battle was drawn up, as the battle's report tells it.

const __DEFAULT := "double_rank"

## Gives each side of `battle` that has none its first formation.
static func _ensure(battle: Battle) -> void:
	for side: String in Battle.SIDES:
		if battle.side(side).formation == null:
			battle.side(side).formation = Battle.Formation.first(__DEFAULT, Msg.make("battle.reason.first_deployment"))


static func __of_unit(state: GameState, code: String) -> String:
	var battle := Battle.of(state, code)
	if battle == null:
		return ""
	for side: String in Battle.SIDES:
		if code in battle.side(side).units:
			var drawn := __deployment(battle, side, code)
			return drawn.current if drawn != null and drawn.holds("current") else __DEFAULT
	return ""


static func __deployment(battle: Battle, side: String, unit := "") -> Battle.Formation:
	return battle.conduct.unit_formations.get(unit, battle.side(side).formation)


## A unit has no internal tactical formation, so no formation order is
## ever accepted and no deployment changes a battle's odds. Saved formation
## records stay readable. The key of the refusal every formation order gets
## (a Msg with no params).
const _RETIRED := "order.refused.formation_retired"


static func _refusal(repo: DataRepository, state: GameState, battle_id: int, side: String, _formation: String, unit := "") -> Dictionary:
	var battle := Battle.by_id(state, battle_id)
	if battle == null or not side in Battle.SIDES or (battle.side(side).units as Array).is_empty():
		return Msg.make("order.refused.formation_army_left")
	if unit != "" and (not unit in battle.side(side).units or not Units.can_fight(repo, state, unit)
			or Units.record(state, unit).tie.captured):
		return Msg.make("order.refused.formation_unit_gone")
	return Msg.make(_RETIRED)

