class_name Suggestion
extends RefCounted
## An order that a minister proposes this month (SuggestionGenerator).

const _OF_A_CONCERN := "concern"  ## a concern of the month raised it
const STANDING := "standing"  ## it is of the menu for a month in which nothing presses

var seat := ""  ## who proposes it
var request: ActionRequest
var pitch_key := ""  ## the minister's line for it in templates.csv, without `pitch_`
var tradeoff: Variant = ""  ## what it gives and takes, a message
var source := ""


func _init(p_seat := "", p_request: ActionRequest = null, p_pitch_key := "", p_tradeoff: Variant = "", p_source := _OF_A_CONCERN) -> void:
	seat = p_seat
	request = p_request
	pitch_key = p_pitch_key
	tradeoff = p_tradeoff
	source = p_source


## The same proposal as `p_seat` makes it for a concern.
func _from_seat(p_seat: String) -> Suggestion:
	return Suggestion.new(p_seat, request, pitch_key, tradeoff)


func to_dict() -> Dictionary:
	return {"seat": seat, "request": request.to_dict(), "pitch_key": pitch_key, "tradeoff": tradeoff, "source": source}


## A hash of what the save holds of it (StateRecord.fingerprint).
func fingerprint() -> int:
	return hash([seat, request.fingerprint(), pitch_key, tradeoff, source])


static func from_dict(d: Dictionary) -> Suggestion:
	return Suggestion.new(d["seat"], ActionRequest._from_dict(d["request"]), d["pitch_key"], d["tradeoff"], d.get("source", _OF_A_CONCERN))
