class_name GuardPlace
extends RefCounted
## How the man at one place of a unit's ranks stands under a garrison order: a row of
## data/screens/map3d/guard_ranks.csv (Map3DFormation.draw_up, Map3DUnitGuard).

const LEFT := "left"
const MIDDLE := "middle"
const RIGHT := "right"

var rank := 0   ## 0 the front
var side := ""   ## which end of his rank he stands at; MIDDLE for neither, or for one alone in it
var kneels := false
var turn_deg := 0.0   ## how far he looks to the right of the way the unit looks


static func of(line: CsvLine) -> GuardPlace:
	var out := GuardPlace.new()
	out.rank = line.whole("rank")
	out.side = line.text("side")
	out.kneels = line.whole("kneels") == 1
	out.turn_deg = line.number("turn_deg")
	return out


## The end of a rank of `abreast` men at which the `file`th from the left stands.
static func side_of(file: int, abreast: int) -> String:
	if abreast < 2 or file > 0 and file < abreast - 1:
		return MIDDLE
	return LEFT if file == 0 else RIGHT
