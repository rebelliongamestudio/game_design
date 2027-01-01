class_name PendingEvent
extends StateRecord
## The event that waits before the crown (CourtData.pending_event), with the answers it was
## opened with. EventSystem opens it and takes it off the table; between the two it is not written.


var event_id := ""
var title_key := ""
var voice := ""
var choices: Array[Choice] = []
@export_group(_UNLESS_AT_REST)
var note := {}   ## a message said before its scene (what decided an ending); {} for none


## One answer the crown may give.
class Choice extends StateRecord:
	var choice_id := ""
	var label: Variant = ""   ## the table's line, or a message (WordedRow.said)


static func _of(p_event_id: String, p_title_key := "", p_voice := "") -> PendingEvent:
	var event := PendingEvent.new()
	event.event_id = p_event_id
	event.title_key = p_title_key
	event.voice = p_voice
	return event


## The event that waits before the crown, null for none.
static func waiting(state: GameState) -> PendingEvent:
	return state.court.pending_event


## The id of `event`, "" when none waits.
static func id_of(event: PendingEvent) -> String:
	return event.event_id if event != null else ""


## Adds an answer, while the event is being opened.
func offer(choice_id: String, label: Variant = "") -> void:
	touch()
	var choice := Choice.new()
	choice.choice_id = choice_id
	choice.label = label
	choices.append(choice)


## Whether `choice_id` is one of its answers.
func offers(choice_id: String) -> bool:
	return choices.any(func(choice: Choice) -> bool: return choice.choice_id == choice_id)
