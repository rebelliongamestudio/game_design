class_name OrderOffer
extends RefCounted
## An order the kernel offers the player, on a card, a house's or a realm's
## page or in a letter: the request it would send, its words, and why the crown
## may not give it now.

var request: ActionRequest
var label: Dictionary        ## what the order says, a message
var short: Dictionary        ## the same for a narrow button, a message; the label where it has no shorter one
var hint := {}               ## what is worth knowing before it is given, a message; {} for nothing
var changes := {}            ## what it changes, said under its words on a card's button, a message; {} for nothing
var loses := {}              ## what it throws away for good, a message: such an order is asked for twice; {} for nothing
var sheet := ""              ## the kind of the sheet a card's button opens, on which the order is chosen and given (OrderSheet); "" for none
var error := Msg.ok()        ## why it is refused now, Msg.ok() when it may be given (ActionSystem.check_offers)


func _init(p_request: ActionRequest, p_label: Dictionary) -> void:
	request = p_request
	label = p_label
	short = p_label


static func make(code: String, params: Dictionary, p_label: Dictionary) -> OrderOffer:
	return OrderOffer.new(ActionRequest.make(code, params), p_label)


## One of its own to check, of an offer that others hold.
func copy() -> OrderOffer:
	var one := make(request.action_code, request.params.duplicate(true), label.duplicate(true))
	one.hint = hint.duplicate(true)
	one.changes = changes.duplicate(true)
	one.loses = loses.duplicate(true)
	one.sheet = sheet
	return one


func allowed() -> bool:
	return Msg.is_ok(error)


## A letter keeps the request and the words: whether it may be given is asked, and what else is said of it
## worked out, when the letter is read.
func to_dict() -> Dictionary:
	return {"action_code": request.action_code, "params": request.params.duplicate(true), "label": label.duplicate(true)}


## A hash of what the save holds of it (StateRecord.fingerprint).
func fingerprint() -> int:
	return hash([request.fingerprint(), label])


static func from_dict(d: Dictionary) -> OrderOffer:
	return make(String(d["action_code"]), (d["params"] as Dictionary).duplicate(true), d["label"])
