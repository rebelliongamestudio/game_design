class_name GarrisonErrand
extends ColumnErrand
## ARMY_GARRISON: the regiment stands where it is.


func _obey(_local: bool) -> Delivery:
	_leave_tasks()
	ArmyRoute.set_garrison(data, state, courier.target)
	return null
