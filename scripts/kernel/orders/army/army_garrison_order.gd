class_name ArmyGarrisonOrder
extends CrownOrder
## ARMY_GARRISON: a regiment halts and stands where it is (ArmyRoute.set_garrison). A column's order rides to it by
## courier; a fleet stands at once. A plan the WAR ROOM holds for it is set aside. params: regiment.


func refusal(_fee: float) -> Dictionary:
	return ActionValidators.regiment_refusal(data, state, request)


## Whose regiment: never the purse.
func place_refusal() -> Dictionary:
	return ActionValidators.regiment_refusal(data, state, request, false)


func carry_out() -> void:
	var code := String(params["regiment"])
	if state.war_drafts.erase(code):
		note("war_draft", Msg.make("outcome.army.draft_set_aside", {"regiment": code}))
	if CourierSystem.carries_orders(Units.row(data, code, state)):
		send(data, state, effects, code, CourierOrder.new("ARMY_GARRISON"), Msg.make("outcome.carry.stand"))
		return
	var was := ArmyRoute.order_of(data, state, code)
	ArmyRoute.set_garrison(data, state, code)
	note("army", Msg.make("outcome.army.halts" if was == ArmySystem.ORDER_MARCH else "outcome.army.stands", {"regiment": code}))
