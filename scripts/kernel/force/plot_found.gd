class_name PlotFound
extends News
## The Spymaster has found out that a kingdom paid a house of the realm (ForeignCourts).

var kingdom := ""
var family := ""
var gold := 0


static func _of(p_kingdom: String, p_family: String, p_gold: int) -> PlotFound:
	var out := PlotFound.new()
	out.kingdom = p_kingdom
	out.family = p_family
	out.gold = p_gold
	return out
