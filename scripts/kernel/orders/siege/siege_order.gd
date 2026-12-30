@abstract
class_name SiegeOrder
extends CrownOrder
## An order to the commander of the king's own siege of a town (SiegeOrders; docs/design/GAME_RULES.md, "Sieges"). The siege
## goes on while the courier rides, so what it asks of the siege is asked again on the day it arrives, and stands in
## SiegeOrders. It names no target; params: town.


## Why the siege does not admit it now; Msg.ok() when it does.
@abstract func siege_refusal(town: String) -> Dictionary


## The order the courier carries to the camp before `town`.
@abstract func carried(town: String) -> CourierOrder


## What he carries, in words.
@abstract func said(town: String) -> Dictionary


## Then the chancery must afford its filing and the courier to the commander there.
func refusal(_fee: float) -> Dictionary:
	if request.target != "":
		return Msg.make("order.refused.task_bad_params")
	var town := str(params.get("town", ""))
	var why := siege_refusal(town)
	if not Msg.is_ok(why):
		return why
	var lead := SiegeOrders.commander(data, state, town)
	var ride := OrderCost.gold_of(data, request.action_code) + float(ActionValidators.fee_for(data, state, lead))
	if Purses.available_gold(state) < ride:
		return Purses.too_dear(state, ride, Msg.make("order.refused.courier_fee", {"regiment": lead}))
	return Msg.ok()


func carry_out() -> void:
	var town := String(params["town"])
	send(data, state, effects, SiegeOrders.commander(data, state, town), carried(town), said(town))
