class_name ArcAnswers
extends RefCounted
## The king's answers, and his orders, that move a story of the chapter: a row of data/story/arc_moves.csv.

var arc_id := ""
var events: Array[String] = []    ## one scene's texts, any of which may come
var choices: Array[String] = []   ## the answers that move the story; every one where there is none
var orders: Array[String] = []    ## the orders that do, by their action code


static func of(line: CsvLine) -> ArcAnswers:
	var out := ArcAnswers.new()
	out.arc_id = line.text("arc_id")
	out.events = line.parts("events")
	out.choices = line.parts("choices")
	out.orders = line.parts("orders")
	return out


## Whether the answer `choice_id` to the scene `event_id` is one of them.
func has(event_id: String, choice_id: String) -> bool:
	return event_id in events and (choices.is_empty() or choice_id in choices)
