class_name ChapterCard
extends Control
## A card over the whole window (scenes/screens/chapter_card.tscn): a picture, a title, a
## line and one way on. One screen for every card of the chapter: a row of
## data/story/chapter_cards.csv (ChapterCards) gives the words and the picture.
## The card that ends the reign has two ways instead, to the saved reign and to the title, and no key passes it.
## ShellCards opens it and hears its signals.

## The player went on from the card.
signal passed(card: String)
## From the end of the reign: the saved reign, or the title.
signal load_asked
signal title_asked

const ART_DIR := "res://assets/2D/"

## What may stand over the card (the pause menu): while one of these shows, the keys are its.
var above: Array[Control] = []
var __shown: TitleCard
var __data: DataRepository
var __said := Msg.ok()


func _ready() -> void:
	%Continue.pressed.connect(__go_on)
	%Load.pressed.connect(load_asked.emit)
	%ToTitle.pressed.connect(title_asked.emit)


## `can_load`: whether there is a saved reign to go back to.
func open(data: DataRepository, card: TitleCard, can_load := false) -> void:
	__data = data
	__shown = card
	%Picture.texture = UiPalette.load_art(ART_DIR + card.picture) if card.picture != "" else null
	%Continue.visible = not card.ends
	%Ends.visible = card.ends
	%Load.visible = can_load
	say(Msg.ok())
	__reword()
	visible = true


func close() -> void:
	visible = false


## The card that stands, or stood last, by its row of chapter_cards.csv; "" before the first.
func code() -> String:
	return __shown.card_id if __shown != null else ""


## A line under the ways on: why the saved reign would not open.
func say(said: Dictionary) -> void:
	__said = said
	%Status.visible = not Msg.is_ok(said)
	__reword()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__reword()


func __reword() -> void:
	if __shown == null:
		return
	%Title.text = Words.text(__data, null, __shown.titled())
	%Line.text = Words.text(__data, null, __shown.told())
	%Status.text = Words.text(__data, null, __said)


func __go_on() -> void:
	if not visible or __shown.ends:
		return
	close()
	passed.emit(__shown.card_id)


## Space and Enter go on, but not from the end of the reign. Esc opens the pause menu over the card; no other
## key reaches what lies under it (Space runs the clock).
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or event.is_action("ui_cancel"):
		return
	for c: Control in above:
		if c != null and c.visible:
			return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_accept"):
		__go_on()
