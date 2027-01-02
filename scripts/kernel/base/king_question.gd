class_name KingQuestion
extends StateRecord
## A question the day waits on until the king answers it (DayResolution.pending_decision): a battle's, or a
## siege's. It says what is asked and which answers there are; its window's words are a DecisionView.

var token := ""
var kind := ""   ## "encounter", or the KIND of the class that asks it
var choices: Array[String] = []
@export_group(_UNLESS_AT_REST)
var battle_id := -1
var siege := ""   ## the id of the siege it is about, "" for none
var step := ""    ## which step of a parley it is (BattleParley), and `called` who or what opened that step
var called := ""


static func of(p_kind: String, p_token: String, p_choices: Array[String]) -> KingQuestion:
	var question := KingQuestion.new()
	question.kind = p_kind
	question.token = p_token
	question.choices = p_choices
	return question


static func of_battle(p_kind: String, p_token: String, p_choices: Array[String], p_battle_id: int) -> KingQuestion:
	var question := of(p_kind, p_token, p_choices)
	question.battle_id = p_battle_id
	return question


static func of_siege(p_kind: String, p_token: String, p_choices: Array[String], p_siege: String) -> KingQuestion:
	var question := of(p_kind, p_token, p_choices)
	question.siege = p_siege
	return question
