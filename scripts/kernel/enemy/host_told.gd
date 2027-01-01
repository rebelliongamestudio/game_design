class_name HostTold
extends News
## Something a host of the enemy's did, or that is learnt of its food (HostNews).

@export_group(_UNLESS_AT_REST)
var what: HostNews = null


## What the bus is told: the news `p_what` of a host.
static func of(p_what: HostNews) -> HostTold:
	var out := HostTold.new()
	out.what = p_what.clone() as HostNews
	return out


## What it tells is read into its kind's own class.
func read(d: Dictionary) -> void:
	what = HostNews.of_kind(String((d.get("what", {}) as Dictionary).get("type", "")))
	super(d)


func _new_part(_field: String) -> StateRecord:
	return HostNews.new()
