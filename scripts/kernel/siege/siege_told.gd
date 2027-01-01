class_name SiegeTold
extends News
## Something that happened at a town under siege or taken by arms (SiegeNews).

@export_group(_UNLESS_AT_REST)
var what: SiegeNews = null


## What the bus is told: the news `p_what` of a siege.
static func of(p_what: SiegeNews) -> SiegeTold:
	var out := SiegeTold.new()
	out.what = p_what.clone() as SiegeNews
	return out


## What it tells is read into its kind's own class.
func read(d: Dictionary) -> void:
	what = SiegeNews.of_kind(String((d.get("what", {}) as Dictionary).get("kind", "")))
	super(d)


func _new_part(_field: String) -> StateRecord:
	return SiegeNews.new()
