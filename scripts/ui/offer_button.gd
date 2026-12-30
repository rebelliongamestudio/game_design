class_name OfferButton
extends Button
## One of the council's offers in the court's order bar (CourtScreen). Its hint is the trade-off
## and the whole price as it stands now. The kernel finds a price by running the order on a copy
## of the state (its query `order_cost`, several milliseconds, a law's most), so it is asked for
## when the hint is shown, never as the bar is laid. It is not asked for again until the state has
## moved: Godot asks for the hint at every move of the mouse over the button.

## This view's session, found as the view enters the tree (Session.of).
var session: Session
## The offer: a suggestion of the month's report as it can be proposed today (CourtAnswers.matters).
var offer: Dictionary
## What each purse pays, a message each (CourtWords.paid), and whether that is of the state as it is.
var __price: Array = []
var __priced := false


func _enter_tree() -> void:
	session = Session.of(self)
	session.on(&"state_changed", __on_state_changed)


func __on_state_changed() -> void:
	__priced = false


func _get_tooltip(_at_position: Vector2) -> String:
	var kernel := session.kernel
	if kernel.state == null:
		return ""
	if not __priced:
		__priced = true
		__price = CourtWords.paid(kernel.query(&"order_cost", [offer["request"]]))
	return "\n".join(Words.each(kernel.names, [offer["tradeoff"]] + __price))
