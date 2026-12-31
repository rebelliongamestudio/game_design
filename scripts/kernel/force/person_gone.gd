class_name PersonGone
extends News
## Somebody is dead, on the field or off it (MilitaryIndex.is_dead), or has left the court by the story. Posted when it is
## done. One the king locks up or sends away is PunishOrder's, and who goes over to rebels stands with them still.

var who := ""


static func of(p_who: String) -> PersonGone:
	var out := PersonGone.new()
	out.who = p_who
	return out
