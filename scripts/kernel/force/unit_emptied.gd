class_name UnitEmptied
extends News
## Nobody is left in a unit: its last fit or wounded man is dead, taken, or gone home. Its records stay, and the men the
## foe holds stay his prisoners. It is not gone for good: a levy with an officer of its own may raise it anew where it
## stands (RecruitmentSystem), and begins without an order: what the king told it has lapsed (OrdersLapsed). MilitaryRoster, through which every man leaves a unit, posts it.

var code := ""


static func _of(p_code: String) -> UnitEmptied:
	var out := UnitEmptied.new()
	out.code = p_code
	return out
