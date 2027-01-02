class_name SpyErrand
extends Errand
## SPY_SEND: a spy, who reports what he sees at the place he was sent to (SpySystem).


func title() -> Dictionary:
	return Msg.make("courier.title.spy", {"place": MapManors.place_label(data, state, MapCoords.metres_to_pack(data, courier.aim()))})


func carried() -> Dictionary:
	return Msg.make("courier.card.spy_errand")


func _close() -> CourierRide:
	return SpySystem.observe(data, state, courier)
