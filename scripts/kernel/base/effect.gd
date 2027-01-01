@abstract
class_name Effect
extends StateRecord
## Something an order, an event or a month did, and why: one line of its list, in the order it
## happened. A Change moved a number; the kinds here moved none. A saved row
## tells its kind by its keys: a new kind has its case in OrderOutcome.effects_of.
##
## The kinds name their saved fields in lists (`_always`, `_sometimes`): a kind's own field stands before the
## `reason` it has from here, and the order in a save stays as it is.

## A message (Msg), or a text a table holds.
var reason: Variant = ""


## Whether the crown lost by it (OrderCosts).
func is_loss(_data: DataRepository) -> bool:
	return false


## Its line in the ledger, a message; "" where the ledger says nothing of it.
func line(_data: DataRepository) -> Variant:
	return ""


## The ledger's words for a number that moved.
static func numbered(what: Variant, delta: float, why: Variant, pool := "") -> Dictionary:
	var num: Variant = GoodsFigure.change(pool, roundi(delta))
	if num == null:
		num = (("%+d" % roundi(delta)) if delta == floorf(delta) else ("%+.1f" % delta)).replace("-", "−")
	return Msg.make("court.effect", {"what": what, "num": num}) if Msg.is_blank(why) \
		else Msg.make("court.effect_reason", {"what": what, "num": num, "reason": why})


## Something said under a word of its own: "army" that a courier rides, "law" what was decreed.
class Note:
	extends Effect
	const ALWAYS: Array[String] = ["metric", "reason"]

	## The word it stands under. A save holds it where a change has its metric.
	var metric := ""
	@export_group(_SAVED_BY_HAND)
	## The save writes a delta of 0 with a note, a whole number in an army's order.
	var whole := false


	func _init(p_metric := "", p_reason: Variant = "") -> void:
		metric = p_metric
		reason = p_reason


	func _always() -> Array[String]:
		return ALWAYS


	func to_dict() -> Dictionary:
		var row := super()   # its keys in a change's order: one that moved by 0 reads back as a note
		return {"metric": metric, "delta": 0 if whole else 0.0, "reason": row["reason"]}.merged(row)


	func read(row: Dictionary) -> void:
		var plain := row.duplicate()
		plain.erase("delta")
		super(plain)
		whole = row.get("delta") is int


	func clone() -> StateRecord:
		var note: Note = super()
		note.whole = whole
		return note


	func fingerprint() -> int:
		return hash([super(), whole])


	## What is said of a law names the law and its value.
	func line(data: DataRepository) -> Variant:
		return reason if metric == "law" else numbered(Msg.make("court.effect_what.field",
			{"field_lower": WorldField.label_of(data, "metrics." + metric)}), 0.0, reason)


## The men a surrender gave up, unit by unit (BattleOrders).
class OfMen:
	extends Effect
	const ALWAYS: Array[String] = ["kind", "metric", "reason", "units", "personnel"]

	var kind := "personnel"
	var metric := "army"
	var units: Variant = null
	var personnel: Variant = null


	func _always() -> Array[String]:
		return ALWAYS


## What an operation did besides moving a number: a flag set, a person gone from the court, a
## beat to come. `kind` is the operation's name.
class Deed:
	extends Effect
	const ALWAYS: Array[String] = ["kind"]
	const SOMETIMES: Array[String] = ["about", "character_id", "manor", "reason"]

	var kind := ""
	## The code of what it was done to or with: the flag, the event, the hazard, the building, the
	## fact, the faction, the seat left empty, the answer to a lender.
	var about := ""
	## Whom it befell.
	var character_id := ""
	## The manor it was done at, or to show; -1 for none.
	var manor := -1


	func _init(p_kind := "", p_about := "", p_character_id := "", p_reason: Variant = "", p_manor := -1) -> void:
		kind = p_kind
		about = p_about
		character_id = p_character_id
		reason = p_reason
		manor = p_manor


	func _always() -> Array[String]:
		return ALWAYS


	func _sometimes() -> Array[String]:
		return SOMETIMES


	## Of these the ledger names only what became of a loan, who was bought out of a faction, who
	## took a seat at the council, whom the king sent away, locked up or let go, and which house
	## left a revolt.
	func line(_data: DataRepository) -> Variant:
		if kind == "revolt_go_home":
			return Msg.make("court.effect_house_home", {"house": about})
		return reason if kind in ["loan", "departure", "seated", "exiled", "imprisoned", "freed"] else ""


## A law that an operation changed for the whole realm at once, or that the council decreed: then
## couriers ride with it.
class LawSet:
	extends Effect
	const ALWAYS: Array[String] = ["law", "was", "value", "reason"]
	const SOMETIMES: Array[String] = ["decreed", "couriers", "days"]

	var law := ""
	var was := ""
	var value := ""
	## The council decreed it: so many couriers ride, the last for so many days.
	var decreed := false
	var couriers := 0
	var days := 0


	func _init(p_law := "", p_was := "", p_value := "", p_reason: Variant = "") -> void:
		law = p_law
		was = p_was
		value = p_value
		reason = p_reason


	func _always() -> Array[String]:
		return ALWAYS


	func _sometimes() -> Array[String]:
		return SOMETIMES


	## A decree is told by the scene, not by the ledger.
	func line(_data: DataRepository) -> Variant:
		if decreed:
			return ""
		var words := {"law_label": law, "was": was, "value": value, "reason": reason}
		return Msg.make("court.effect_law", words) if Msg.is_blank(reason) else Msg.make("court.effect_law_reason", words)


	## A game before #2191 read it back as a Deed and saved it so, with an empty kind. One before #1291 said
	## by its kind that the council decreed it.
	func read(row: Dictionary) -> void:
		super(row)
		if row.get("kind") == "decree":
			decreed = true
		extra.erase("kind")


## An army order the king gives by his answer: whoever takes the answer carries it out (AnswerOrders).
class Ordered:
	extends Effect
	const ALWAYS: Array[String] = ["action_code", "reason"]

	var action_code := ""
	@export_group(_SAVED_BY_HAND)
	## What is ordered. No save holds it: it is carried out before the answer's outcome is told, and
	## null in one read back.
	var request: ActionRequest


	func _init(p_request: ActionRequest = null) -> void:
		request = p_request
		action_code = p_request.action_code if p_request != null else ""


	func _always() -> Array[String]:
		return ALWAYS


	## As a law's: an empty kind is no word of its own.
	func read(row: Dictionary) -> void:
		super(row)
		extra.erase("kind")


	func clone() -> StateRecord:
		var ordered: Ordered = super()
		ordered.request = request
		return ordered
