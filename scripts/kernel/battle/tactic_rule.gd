class_name TacticRule
extends RefCounted
## What a unit does for the whole of a field battle: a row of data/battle/tactics.csv, with what it
## is worth against each other tactic (tactic_matchups.csv).

var tactic := ""
var arm := ""                  ## BattleTactics._FOOT, HORSE or ARCHERS, or SmallForce._ARM
var stance := ""               ## attack or hold
var attack_permille := 1000
var defence_permille := 1000
var flanked_permille := 1000   ## what is left of its strength while its flank or rear is struck
var min_men := 0               ## the fit men a unit needs to be offered it
var needs_axis := ""           ## the score of its realm, and the tier of it, that it needs besides; "" for none
var needs_tier := 0
var middle_permille := 0       ## the share of the men it brought with whose loss it goes on as a charge; 0: never
var rest_days := 0             ## after a ride at a foe who is not horse himself
var bold_lean := 0             ## how much a bold commander favours it
var against: Dictionary[String, int] = {}   ## the foe's tactic -> per mille of its attack; 1000 for one not here


## A row of data/battle/tactics.csv.
static func of(line: CsvLine) -> TacticRule:
	var out := TacticRule.new()
	out.tactic = line.text("tactic")
	out.arm = line.text("arm")
	out.stance = line.text("stance")
	out.attack_permille = line.whole("attack_permille")
	out.defence_permille = line.whole("defence_permille")
	out.flanked_permille = line.whole("flanked_permille")
	out.min_men = line.whole("min_men")
	out.needs_axis = line.text("needs_axis")
	out.needs_tier = line.whole("needs_tier")
	out.middle_permille = line.whole("middle_permille")
	out.rest_days = line.whole("rest_days")
	out.bold_lean = line.whole("bold_lean")
	return out
