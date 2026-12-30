class_name Town
extends Place
## A town as the reign has it. `children` is its country, which goes with it when it joins another province; `near` is
## what may fall with it on the day it is taken, and is no part of its country: 100 manors at 90 towns of today's map
## lie near one town and belong to another. The map's own row of it is Burg.

@export_group(SAVED_BY_HAND)
var near: Array[int] = []     ## the manors within siege_capture_radius_km, its own first; the map's, never written


func clone() -> StateRecord:
	var out := super() as Town
	out.near = near           # nobody writes it
	return out
