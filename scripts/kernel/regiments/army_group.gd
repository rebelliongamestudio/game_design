class_name ArmyGroup
extends StateRecord
## An army of the crown's, a selection group (ArmyGroups): in the list `state.army_groups`.

const ALWAYS: Array[String] = ["id", "name", "members", "formed_tick", "formed_day"]

var id := ""  ## a number, in words
var name := ""
## The regiments' codes, in the order they were given.
var members: Array[String] = []
var formed_tick := 0
var formed_day := 0


func _always() -> Array[String]:
	return ALWAYS


## The group `of_id`, null for none.
static func find(state: GameState, of_id: String) -> ArmyGroup:
	for group in state.army_groups:
		if group.id == of_id:
			return group
	return null


## The same, to write.
static func edit_of(state: GameState, of_id: String) -> ArmyGroup:
	return edit_in(state.army_groups, find(state, of_id))


func lose(code: String) -> void:
	touch()
	members.erase(code)
