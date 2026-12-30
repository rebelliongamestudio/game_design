class_name RevoltEnd
extends RefCounted
## A line at which a revolt is over by itself: a row of data/council/revolt_ends.csv (Revolts), asked
## in the file's order.

var end_code := ""   ## why, for the player: the message `revolt.reason.<end_code>`
var verdict := ""    ## Revolt.WON or LOST
var requires := ""   ## TriggerDsl


## The days it has to last (`rebels_hold>=8:30`), 0 for none.
func days() -> int:
	return int(requires.get_slice(":", 1)) if ":" in requires else 0


## How many it asks for (`rebels_hold>=8:30`), 0 for none.
func count() -> int:
	return int(requires.get_slice(">=", 1).get_slice(":", 0)) if ">=" in requires else 0


func _asks_for_seat() -> bool:
	return "crown_holds=seat" in requires


func _asks_for_chief_towns() -> bool:
	return "crown_holds=chief_towns" in requires


static func of(line: CsvLine) -> RevoltEnd:
	var out := RevoltEnd.new()
	out.end_code = line.text("end_code")
	out.verdict = line.text("verdict")
	out.requires = line.text("requires")
	return out
