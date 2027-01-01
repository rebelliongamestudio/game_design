class_name SiegeErrand
extends Errand
## An order for the king's siege, given to the commander there (SiegeOrders).


func _arrive(local: bool) -> Delivery:
	var why := _take()
	return super(local) if Msg.is_ok(why) else Delivery.new(Delivery.LAPSED, why)


## The commander takes it: Msg.ok(), or why he cannot.
func _take() -> Dictionary:
	return Msg.ok()


## The town besieged.
func _town() -> String:
	return ""
