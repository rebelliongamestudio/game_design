class_name ColumnErrand
extends Errand
## An order that says where a regiment goes or stands. Of these a regiment does the newest, told by the courier's number
## (Regiment.order_id); an area task counts among them (AreaTaskErrand). This class is the order that says no more than to
## stand.


func said() -> Dictionary:
	return Msg.make("letter.order.stand")


func _arrive(local: bool) -> Delivery:
	var entry := _entry()
	if entry != null and entry.order_id > courier.id:
		return _stale()
	var not_done := _obey(local)
	if not_done != null:
		return not_done
	_count()
	return super(local)


## The regiment does it. Null, or what came of it when it could not.
func _obey(_local: bool) -> Delivery:
	return null


## The regiment it is for, read only; null for one that has no record.
func _entry() -> Regiment:
	return state.force.regiments.get(courier.target)


## It is the newest the regiment has.
func _count() -> void:
	if _entry() != null:
		ArmyRoute.count_order(Regiment.edit_of(state, courier.target), courier.id)


## It ends the area tasks the regiment is under.
func _leave_tasks() -> void:
	ArmyTasks.release(state, courier.target, Msg.make("army.task.newer_order"))
