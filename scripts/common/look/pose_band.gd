class_name PoseBand
extends RefCounted
## The pose a beat's change of opinion shows: a row of data/screens/ui/talk_pose_bands.csv.
## A row with a `trait_code` holds only for a person with that trait.

var pose := ""
var min_change := 0
var max_change := 0
var trait_code := ""


static func of(line: CsvLine) -> PoseBand:
	var out := PoseBand.new()
	out.pose = line.text("pose")
	out.min_change = line.whole("min_change")
	out.max_change = line.whole("max_change")
	out.trait_code = line.text("trait_code")
	return out
