@abstract
class_name RaidTold
extends News
## Something of the raids that is told: where it happened, and which host it is about.

var host := ""
var place: Variant = ""   ## its name, a message
## Whole metres.
var place_x_m := 0
var place_y_m := 0


## Where it was, in metres.
func at() -> Vector2i:
	return Vector2i(place_x_m, place_y_m)


func _stand(p_host: String, p_place: Variant, p_at: Vector2i) -> void:
	host = p_host
	place = p_place
	place_x_m = p_at.x
	place_y_m = p_at.y
