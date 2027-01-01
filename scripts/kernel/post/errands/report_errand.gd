class_name ReportErrand
extends Errand
## KING_REPORT: a letter to the king, which he has from the day it arrives.


func title() -> Dictionary:
	return super() if Msg.is_blank(courier.report_place()) \
		else Msg.make("courier.title.report", {"place": courier.report_place()})


func carried() -> Dictionary:
	return Msg.make("courier.order.siege_letter", {"town": (order as CourierOrder.Report).letter.subject.code})


func _close() -> CourierRide:
	var written := (order as CourierOrder.Report).letter.clone()
	written.day = state.absolute_day()
	MissiveLog.add(data, state, written)
	return CourierSystem.event_of(CourierRide.DELIVERED, courier)
