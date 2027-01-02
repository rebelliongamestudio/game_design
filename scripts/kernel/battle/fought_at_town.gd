class_name FoughtAtTown
extends News
## A round has been fought at a town, or a battle there was fought out: who was in it on each side, those who left the
## field in it among them. BattleSystem posts it. A battle called off as its town falls was not fought out.

var town := ""
var att: Array[String] = []
var def: Array[String] = []
var tier := ""     ## how the round went, a tier of battle_outcomes.csv; "" for the end
var winner := ""   ## the side that kept the field, "att" or "def"; "" for a round, and where neither did


## `fought`: a BattleNews.Round or BattleNews.Over.
static func _of(fought: BattleNews) -> FoughtAtTown:
	var out := FoughtAtTown.new()
	out.town = fought.field.town
	out.att = fought.with_leavers("att")
	out.def = fought.with_leavers("def")
	if fought is BattleNews.Round:
		out.tier = (fought as BattleNews.Round).tier
	else:
		out.winner = (fought as BattleNews.Over).winner
	return out
