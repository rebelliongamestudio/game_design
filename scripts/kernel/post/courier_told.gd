class_name CourierTold
extends News
## A courier was held up on the day's road, or has done with his errand (CourierArrivals.ride_day).

@export_group(_UNLESS_AT_REST)
var ride: CourierRide = null


## The news of `p_ride`.
static func _of(p_ride: CourierRide) -> CourierTold:
	var out := CourierTold.new()
	out.ride = p_ride.clone() as CourierRide
	return out


## His ride is read into the class of what he rode for.
func read(d: Dictionary) -> void:
	ride = CourierRide._for_row(d.get("ride", {}))
	super(d)


func _new_part(_field: String) -> StateRecord:
	return CourierRide.new()
