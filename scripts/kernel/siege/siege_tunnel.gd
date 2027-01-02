class_name SiegeTunnel
extends StateRecord
## What the danger in a siege's mine has come to: a Siege's `tunnel` (SiegeMine). The day it was last looked
## at stands whether or not it brought a question, so a day is never drawn twice; the question kept is the last.


var checked := -1   ## the day it was last looked at
@export_group(_UNLESS_AT_REST)
var token := ""     ## the last question's, "" while there was none
var day := -1       ## the day of the last question
var choice := ""    ## its answer, a BattleChoice.choice_id; "" while it waits


func clone() -> SiegeTunnel:
	return super() as SiegeTunnel


## The king was asked, and has not answered yet.
func waits() -> bool:
	return token != "" and choice == ""


# --- Writing ---------------------------------------------------------------------


func _look(today: int) -> void:
	touch()
	checked = today


func _ask(p_token: String, today: int) -> void:
	touch()
	token = p_token
	day = today
	choice = ""


func _answer(p_choice: String) -> void:
	touch()
	choice = p_choice
