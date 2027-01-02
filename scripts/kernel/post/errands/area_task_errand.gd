class_name AreaTaskErrand
extends ColumnErrand
## ARMY_TASK: one revision of an area task (ArmyTasks), or its recall. It and a march, a halt or a seat overtake each
## other: a regiment does what the newest courier brought.


func carried() -> Dictionary:
	var task := ArmyTask.find(state, __warrant().army_task_id)
	var given := __revision()
	if given != null and given.cancel:
		return Msg.make("courier.order.area_recall")
	return Msg.make("courier.order.area_task", {"kind": task.label(data) if task != null else ""})


func said() -> Dictionary:
	var given := __revision()
	return ArmyTasks.reached_words(data, given, __warrant().task_revision) if given != null else super()


func _arrive(_local: bool) -> Delivery:
	var got := ArmyTasks.receive(data, state, __warrant().army_task_id, __warrant().task_revision, courier.target)
	match got.status:
		ArmyTasks.Receipt.SUPERSEDED:
			return _stale()
		ArmyTasks.Receipt.RECEIVED, ArmyTasks.Receipt.CANCELLED:
			var entry := _entry()
			if entry != null and entry.order_id > courier.id:
				_leave_tasks()
				return _stale()
			_count()
			return Delivery.new(Delivery.DELIVERED, got.said)
	return Delivery.new(Delivery.LAPSED, got.said)


func _lapse(why: Dictionary) -> void:
	ArmyTasks.lapse(state, __warrant().army_task_id, __warrant().task_revision, courier.target, why)


func __warrant() -> CourierOrder.AreaWarrant:
	return order as CourierOrder.AreaWarrant


## The revision it brings; null when the task is gone.
func __revision() -> ArmyTask.Revision:
	var task := ArmyTask.find(state, __warrant().army_task_id)
	return task.numbered(__warrant().task_revision) if task != null else null
