class_name SavesPage
extends Control
## The saved reigns (scenes/screens/saves_page.tscn), the one written last on top: to go on with one of them, or to save
## the reign as a new one or over one of them, and to rename or delete one. It touches no file: it signals (GameRoot).

const ROW := preload("res://scenes/screens/saves_row.tscn")

signal load_asked(head: SaveHead)
signal save_asked(given_name: String)   ## as a new one
signal save_over_asked(head: SaveHead)
signal rename_asked(head: SaveHead, given_name: String)
signal delete_asked(head: SaveHead)
signal closed

var __to_save := false
var __asks_to_load := false


func _ready() -> void:
	%Back.pressed.connect(close)
	%New.pressed.connect(__save_new)
	%Name.text_submitted.connect(func(_text: String) -> void: __save_new())


## To go on with one of `saves`. `would_lose`: the reign that is played holds what no save does, and a load asks first.
func open_to_load(saves: Array[SaveHead], would_lose: bool) -> void:
	__open(saves, false, would_lose)


## To save the reign as a new one, or over one of `saves`.
func open_to_save(saves: Array[SaveHead]) -> void:
	__open(saves, true, false)
	%Name.text = ""
	%Name.grab_focus()


## The list anew, as after one was deleted: with it the reign that is played may have lost its save.
func show_saves(saves: Array[SaveHead], would_lose: bool) -> void:
	__asks_to_load = would_lose
	for row in %Rows.get_children():
		%Rows.remove_child(row)
		row.queue_free()
	for head in saves:
		__add(head)
	%None.visible = saves.is_empty()
	%Scroll.visible = not saves.is_empty()
	# a list with more than fits stops in the middle of a row, so that it is seen to go on
	%Scroll.custom_minimum_size.y = minf((%Rows as Control).get_combined_minimum_size().y, 392.0)


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func __open(saves: Array[SaveHead], to_save: bool, would_lose: bool) -> void:
	__to_save = to_save
	%NewLine.visible = to_save
	__reword()
	visible = true
	show_saves(saves, would_lose)


func __add(head: SaveHead) -> void:
	var row: SavesRow = ROW.instantiate()
	%Rows.add_child(row)
	if __to_save:
		row.show_save(head, "ui.saves.over", "ui.saves.ask_over", true)
		row.chosen.connect(func() -> void: save_over_asked.emit(head))
	else:
		row.show_save(head, "ui.saves.load", "ui.menu.unsaved_load" if __asks_to_load else "", false)
		row.chosen.connect(func() -> void: load_asked.emit(head))
	row.thrown_away.connect(func() -> void: delete_asked.emit(head))
	row.named.connect(func(given_name: String) -> void: rename_asked.emit(head, given_name))
	row.opened.connect(__close_others.bind(row))


## One row asks at a time.
func __close_others(asking: SavesRow) -> void:
	for row: SavesRow in %Rows.get_children():
		if row != asking:
			row.step_back()


func __save_new() -> void:
	save_asked.emit(%Name.text.strip_edges())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__reword()


func __reword() -> void:
	%Title.text = Words.say(null, "ui.saves.title_save" if __to_save else "ui.saves.title_load")
	%Name.placeholder_text = Words.say(null, "ui.saves.name")
	%New.text = Words.say(null, "ui.saves.new")
	%None.text = Words.say(null, "ui.saves.none")
	%Back.text = Words.say(null, "ui.saves.back")


## Esc takes back the question of a row, and closes the page where none asks. No other key reaches what is under the
## page; a name is written with them.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.is_action_pressed("ui_cancel"):
		if not %Rows.get_children().any(func(row: SavesRow) -> bool: return row.step_back()):
			close()
	elif get_viewport().gui_get_focus_owner() is LineEdit:
		return
	get_viewport().set_input_as_handled()
