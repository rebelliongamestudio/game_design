class_name RegimentTold
extends News
## Something the Marshal hears of a regiment (RegimentNews): its food, its deserters, its plunder.
## MarshalNews posts it, for the letters alone (NewsRegister).

@export_group(_UNLESS_AT_REST)
var what: RegimentNews = null


static func of(p_what: RegimentNews) -> RegimentTold:
	var out := RegimentTold.new()
	out.what = p_what.clone() as RegimentNews
	return out


## What it tells is read into its kind's own class.
func read(d: Dictionary) -> void:
	what = RegimentNews.of_kind(String((d.get("what", {}) as Dictionary).get("type", "")))
	super(d)


func _new_part(_field: String) -> StateRecord:
	return RegimentNews.new()
