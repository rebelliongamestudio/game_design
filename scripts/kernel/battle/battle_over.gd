class_name BattleOver
extends News
## A battle has ended, whatever ended it: a rout, a retreat, an agreement, the fall of the town it was fought for.
## Every battle ends in BattleSystem.close, which posts this. The battle's own book has the same end.

@export_group(_UNLESS_AT_REST)
var end: BattleNews.Over = null


static func _of(p_end: BattleNews.Over) -> BattleOver:
	var out := BattleOver.new()
	out.end = p_end.clone() as BattleNews.Over
	return out


func _new_part(_field: String) -> StateRecord:
	return BattleNews.of_kind(BattleNews.END)


## Whether it ended in the fighting. The others are called off as the town they were fought for falls, in the
## sieges' phase; no battle ends at any other time.
func in_the_fighting() -> bool:
	return step == DayResolution.PHASES.find("FIXED_TACTICAL_SUBSTEPS")
