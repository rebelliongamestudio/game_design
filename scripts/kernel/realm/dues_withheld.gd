class_name DuesWithheld
extends News
## What these houses owe of their dues has become worth the king's notice (HouseContract.tell_of_debts).

var families: Array[String] = []


static func _of(p_families: Array[String]) -> DuesWithheld:
	var out := DuesWithheld.new()
	out.families = p_families
	return out
