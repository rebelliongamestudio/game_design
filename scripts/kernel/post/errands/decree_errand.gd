class_name DecreeErrand
extends Errand
## LAW_SET: a law's new value for the place or regiment he rides to (LawDecrees). It touches no order of the regiment's.


func title() -> Dictionary:
	return Msg.make("courier.title.decree", {"place": LawDecrees.place_label(data, state, courier.target)})


## "Decree: <law> → <value>".
func carried() -> Dictionary:
	var decree := order as CourierOrder.Decree
	return Msg.make("courier.decree", {"law_label": decree.law, "value_word": decree.value})


func _close() -> CourierRide:
	return LawDecrees.deliver(data, state, courier, paid)
