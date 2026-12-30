@abstract
class_name MapPage
extends Control
## A page over the map that a bookmark of the bottom bar opens and shuts (LAWS, LEARNING, THE BOOKS;
## GameShell.pages_made). It holds no clock. While it is open it reads the state again after each change,
## once a frame, and Esc shuts it before it opens the pause menu. Its look is its scene's.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

signal closed

## What stands above the page (the pause menu, a report): while one shows, Esc is its, not the page's.
var above: Array[Control] = []
## A state change waits to be drawn (drained in _process, once a frame).
var __dirty := false


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	visibility_changed.connect(__on_shown)
	session.on(&"revision", __on_change)


## The page reads the state again: it was opened, or something changed while it is open.
@abstract func _refresh() -> void


## What the page forgets as it is shut.
func _put_away() -> void:
	pass


## What Esc does while the page is open.
func _step_back() -> void:
	close()


func open() -> void:
	visible = true


func close() -> void:
	if not visible:
		return
	_put_away()
	visible = false
	closed.emit()


func _process(_delta: float) -> void:
	if __dirty and visible:
		__dirty = false
		_refresh()


## A child's _unhandled_input runs before the flow's, so Esc shuts the page before it opens the menu.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	for c: Control in above:
		if c != null and c.visible:
			return
	_step_back()
	get_viewport().set_input_as_handled()


func __on_shown() -> void:
	if visible:
		__dirty = false
		_refresh()


func __on_change() -> void:
	__dirty = true
