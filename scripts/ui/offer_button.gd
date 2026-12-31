class_name OfferButton
extends Button
## One of the council's offers in the court's order bar (CourtScreen). The small line under it (`under`) tells
## who advises it, the whole price and the effect; its hint keeps the trade-off and the price a line each.
## The kernel finds a price by running the order on a copy of the state (its query `order_cost`, several
## milliseconds, a law's most), so it is asked for only while the offer can be seen, or its hint is shown, and
## again only once the state has moved. An order that was given keeps the price it had.

## This view's session, found as the view enters the tree (Session.of).
var session: Session
## The offer: a suggestion of the month's report as it can be proposed today (CourtAnswers.matters).
var offer: Dictionary
## Its small line; whoever lays the offer lays this under it.
var under := CostLine.new()
## What each purse pays, a message each (CourtWords.paid), and whether that is of the state as it is.
var __price: Array = []
var __priced := false
var __price_later := FrameWork.new(FrameWork.For.NOW, __price_step)


func _enter_tree() -> void:
	session = Session.of(self)
	session.on(&"state_changed", __on_state_changed)


func _ready() -> void:
	visibility_changed.connect(__price_soon)


func __on_state_changed() -> void:
	__priced = false
	__price_soon()


## The price for the small line, in what is left of the next frames; the line stands as it was meanwhile.
func __price_soon() -> void:
	if is_visible_in_tree() and not __priced and not disabled:
		FrameShare.soon(session.frame_share, __price_later)


func __price_step() -> bool:
	if is_visible_in_tree():
		__read_price()
	return true


func __read_price() -> void:
	if __priced or disabled or not session.kernel.has_reign():
		return
	__priced = true
	__price = CourtWords.paid(session.kernel.query(&"order_cost", [offer["request"]]))
	tell()


## Writes the small line, in the current language.
func tell() -> void:
	var kernel := session.kernel
	var said: Array = []
	var who := kernel.court.spokesman_for(String(offer["seat"]))
	if who != "":
		said.append(Msg.make("ui.court.adviser", {"character": who, "seat": kernel.people.seat_of(who)}))
	said.append_array(__price)
	if not Msg.is_blank(offer["tradeoff"]):
		said.append(offer["tradeoff"])
	under.say(kernel.names, said)


func _get_tooltip(_at_position: Vector2) -> String:
	if not session.kernel.has_reign():
		return ""
	__read_price()
	return "\n".join(Words.each(session.kernel.names, [offer["tradeoff"]] + __price))
