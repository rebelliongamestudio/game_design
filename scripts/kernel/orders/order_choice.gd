class_name OrderChoice
extends RefCounted
## One line that tells the model what it may name in an order it proposes (CrownOrder.choices): codes, and what it needs to
## choose among them. It is the prompt's text, in English, and no player reads it (docs/design/I18N.md, §10).

var text := ""
## What stands after the text in the player's language, a message; Msg.ok() for nothing.
var worded := Msg.ok()


func _init(p_text := "", p_worded := Msg.ok()) -> void:
	text = p_text
	worded = p_worded
