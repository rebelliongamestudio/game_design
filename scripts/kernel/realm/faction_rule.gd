class_name FactionRule
extends WordedRow
## A faction there may be: a row of data/council/factions.csv. How it stands and who stands
## in it is the state's (Faction). One with an `axis` forms by itself, out of a grievance the king's
## decisions have given his ministers (FactionFounding); the story founds the others.

var faction_id := ""
var label := ""
var leader := ""           ## a person's id, "" where the reign decides who leads it (FactionSystem.leader_of)
var stage_cap := 0         ## the highest rank of a stage it may stand at
var forced_tick := 0       ## from this month on it takes up arms, however strong it is, once it has stood at `forced_from` or past it for `forced_after` months; 0 for never
var forced_until := 0      ## the last month the story makes it do so, 0 for no end
var forced_from := ""      ## a stage
var forced_after := 0      ## months, so that the king has been warned
var enforced_by := ""      ## TriggerDsl; while it holds, its houses pay their dues and read out the decrees
var bargain_after := ""    ## the stage whose beat tells the king what it wants; he can deal with it from then on
var axis := ""             ## what the grievance is about, one of AuthoredPerson.AXES; "" for one of the story's
var side := 0              ## and which way those lean who have it, 1 or -1
var least := 0             ## how heavy it has to be: points of a minister's opinion (Grievances._weight)


static func of(line: CsvLine) -> FactionRule:
	var out := FactionRule.new()
	out.faction_id = line.text("faction_id")
	out.label = line.text("label")
	out.leader = line.text("leader")
	out.stage_cap = line.whole("stage_cap")
	out.forced_tick = line.whole("forced_tick")
	out.forced_until = line.whole("forced_until")
	out.forced_from = line.text("forced_from")
	out.forced_after = line.whole("forced_after")
	out.enforced_by = line.text("enforced_by")
	out.bargain_after = line.text("bargain_after")
	out.axis = line.text("axis")
	out.side = line.whole("side") if out.axis != "" else 0
	out.least = line.whole("least") if out.axis != "" else 0
	return out


func forms_by_itself() -> bool:
	return axis != ""


func named() -> Variant:
	return said("label", label)
