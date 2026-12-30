class_name UnitLeft
extends News
## A unit has left a battle, which goes on without it or ends that day: it got away, went home, or broke up where it
## stood. Told once for each unit. One still in a battle as it ends has not left it (BattleOver).

var battle_id := -1
var code := ""
## The side it left, "att" or "def".
var side := ""
## Why, as the battle's own news has it (BattleNews.Leaver).
var why := ""
## Where the battle is fought: its town, "" in the open, and whole metres.
var town := ""
var place_x_m := 0
var place_y_m := 0


static func _of(battle: Battle, gone: BattleNews.Leaver) -> UnitLeft:
	return _at(battle.id, BattleNews.Field.at_place(battle.town, battle.at()), gone)


static func _at(p_battle_id: int, field: BattleNews.Field, gone: BattleNews.Leaver) -> UnitLeft:
	var out := UnitLeft.new()
	out.battle_id = p_battle_id
	out.code = gone.code
	out.side = gone.side
	out.why = gone.why
	out.town = field.town
	out.place_x_m = field.place_x_m
	out.place_y_m = field.place_y_m
	return out


## Those of `news`, battle by battle, each in the order it came.
static func by_battle(news: Array[UnitLeft]) -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	for gone in news:
		out.get_or_add(gone.battle_id, []).append(gone)
	return out
