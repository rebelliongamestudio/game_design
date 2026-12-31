extends RefCounted
## The pause menu's Save Game and Load Game as the player presses them, through the list of saves.


## Saves the reign as a new one. The pause menu is open.
static func save(root: GameRoot, given_name := "") -> void:
	_pause(root, "SaveGame")
	_part(root, "Name").text = given_name
	_part(root, "New").pressed.emit()
	await root.get_tree().process_frame
	await root.get_tree().process_frame


## Opens the list and presses the button of the save at `index`, from the newest; a question it asks is left standing.
static func choose(root: GameRoot, index := 0) -> void:
	_pause(root, "LoadGame")
	rows(root)[index].get_node("%Act").pressed.emit()


## Goes on with the save at `index`, and says yes where the row asks.
static func go_on_with(root: GameRoot, index := 0) -> void:
	choose(root, index)
	if rows(root)[index].get_node("%Asking").visible:
		rows(root)[index].get_node("%Yes").pressed.emit()
	await root.get_tree().process_frame
	await root.get_tree().process_frame


static func rows(root: GameRoot) -> Array[SavesRow]:
	var found: Array[SavesRow] = []
	found.assign(root.saves_page().get_node("%Rows").get_children())
	return found


static func _pause(root: GameRoot, row: String) -> void:
	(root.pause_menu().get_node("Panel/Col/" + row) as Button).pressed.emit()


static func _part(root: GameRoot, part: String) -> Control:
	return root.saves_page().get_node("%" + part)
