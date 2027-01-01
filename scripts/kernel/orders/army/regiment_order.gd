@abstract
class_name RegimentOrder
extends CrownOrder
## An order to one regiment that names no place and rides to it by courier: to take its town's seat, to make or strike a
## camp. A pencil on the war map asks the same but for the purse. params: regiment.


## Why the regiment itself cannot do it, whatever the purse holds; Msg.ok() when it can.
@abstract func unfit(reg: Unit) -> Dictionary


func refusal(_fee: float) -> Dictionary:
	return __refusal(true)


func _place_refusal() -> Dictionary:
	return __refusal(false)


func __refusal(check_purse: bool) -> Dictionary:
	var why := ActionValidators._regiment_refusal(data, state, request, check_purse)
	return why if not Msg.is_ok(why) else unfit(Units.row(data, String(params["regiment"]), state))
