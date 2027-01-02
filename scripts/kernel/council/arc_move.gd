class_name ArcMove
extends StateRecord
## Once that one of the chapter's stories moved: an answer or an order of the king's, a new stage, or
## an answer that brought one. A part of ChapterArc, made once and never written.


var tick := 0
@export_group(_UNLESS_AT_REST)
var event_id := ""            # the scene he answered, and what he said; "" where no answer moved it
var choice_id := ""
var stage := ""               # the stage it came to with this; "" where it stayed where it was
var reason: Dictionary = {}   # the message that says why, where no answer does


static func _by_answer(month: int, event: String, choice: String, to: String) -> ArcMove:
	var out := ArcMove.new()
	out.tick = month
	out.event_id = event
	out.choice_id = choice
	out.stage = to
	return out


static func _to_stage(month: int, to: String, why: Dictionary) -> ArcMove:
	var out := ArcMove.new()
	out.tick = month
	out.stage = to
	out.reason = why
	return out


## An order of the king's, told as `said`.
static func _by_order(month: int, said: Dictionary) -> ArcMove:
	return _to_stage(month, "", said)
