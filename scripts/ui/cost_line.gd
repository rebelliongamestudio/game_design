class_name CostLine
extends Label
## The small line under a choice, read before it is taken: what it costs, and whatever else is said of it there,
## parted by dots. An answer of the talk (ConversationScene) and an advice of the council (OfferButton) have one
## each. Its look is TalkCost of the theme it stands in: ink on the talk's paper, light on the council's leather.

## What it says, messages.
var __said: Array = []


func _init() -> void:
	name = "Cost"
	theme_type_variation = &"TalkCost"
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Says `said` in place of what stood there; with nothing to say it takes no room.
func say(names: NameAnswers, said: Array) -> void:
	__said = said
	visible = not said.is_empty()
	reword(names)


## The same in the current language.
func reword(names: NameAnswers) -> void:
	text = " · ".join(Words.each(names, __said))
