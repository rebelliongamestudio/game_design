class_name SpoilsPaid
extends RaidTold
## The crown has beaten a host that carried plunder, and has a part of it back. The place is the battle's.

var battle_id := -1
var spoils := 0
var plunder := 0   ## what it carried


## `p_host`, beaten in the battle `p_battle_id`, gave up `p_spoils` gold of the `p_plunder` it had.
static func _of(p_host: String, p_battle_id: int, p_spoils: int, p_plunder: int, p_place: Variant, p_at: Vector2i) -> SpoilsPaid:
	var out := SpoilsPaid.new()
	out._stand(p_host, p_place, p_at)
	out.battle_id = p_battle_id
	out.spoils = p_spoils
	out.plunder = p_plunder
	return out
