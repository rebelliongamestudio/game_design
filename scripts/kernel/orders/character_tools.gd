class_name CharacterTools
extends RefCounted
## The "tools" a courtier can be called on to use, for the dossier's SKILLS
## tab. Two kinds, both read from the data CSVs:
## - kingdom tools: the seated minister's kingdom operations — their seat's
##   advises_on codes (council_seats.csv), shown only when the kernel carries
##   the order out (ActionRule.executes), so every listed tool is a real call
##   the game can make.
## - personal tools: person-to-person interactions available with any
##   courtier — court actions flagged personal=yes in
##   policy_actions_court_additions.csv.
## Labels are the CSVs' human-readable `label` column, as its mirrored cell (a
## message), never raw codes.

class Tool:
	var code := ""  ## the order's
	var label: Variant = ""  ## its name, a message

	func _init(p_code: String, p_label: Variant) -> void:
		code = p_code
		label = p_label


static func kingdom_tools(data: DataRepository, seat: String) -> Array[Tool]:
	var out: Array[Tool] = []
	if not data.seats.has(seat):
		return out
	for code in data.seats[seat].advises_on:
		if ActionRule.executes(data, code):
			var rule := data.actions[code]
			out.append(Tool.new(code, rule.named()))
	return out

## Same for every courtier; a code already listed among the character's
## kingdom tools is not repeated here.
static func personal_tools(data: DataRepository, seat: String) -> Array[Tool]:
	var out: Array[Tool] = []
	var taken := {}
	for t in kingdom_tools(data, seat):
		taken[t.code] = true
	for code in data.actions:
		var rule := data.actions[code]
		if rule.personal and not taken.has(code) and ActionRule.executes(data, code):
			out.append(Tool.new(code, rule.named()))
	return out
