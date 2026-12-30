class_name Faction
extends StateRecord
## One faction founded this reign: the stage it stands at, who stands in it and how
## far each will go. `state.factions` holds faction_id -> Faction; whoever writes one takes it
## with `edit_of`, FactionSystem and FactionCourse alone. A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4). Its power and its cohesion are worked out when they
## are asked for (FactionCourse.power_of).


## A person who stands in a faction.
class Member extends StateRecord:
	var commitment := 0        # how far he will go for it, 0..100
	var hidden := false        # the king does not see him in it
	var joined_tick := 0


## A line of a faction's log: who joined, left and was found out, the king's answers that moved a member's
## commitment, the stages, the end. The monthly drift of commitment is not in it. Never written again once it
## stands in the log.
class Line extends StateRecord:
	const JOIN := "join"      ## `delta`: how far he will go for it
	const COMMIT := "commit"
	const LEAVE := "leave"
	const FOUND := "found"
	const STAGE := "stage"    ## `delta`: so many ranks up or down
	const OVER := "over"      ## `who` led it
	var tick := 0
	var kind := ""            ## one of these
	var reason: Variant = ""  ## a message
	@export_group(UNLESS_AT_REST)
	var who := ""
	var delta := 0
	var hidden := false       ## the king did not see him in it then


var leader := ""               # who leads it: whom its row names, else who founded it
var stage := ""                # a stage_code of faction_escalation.csv
var stage_tick := 0            # the month it came to it
var told := ""                 # the stage the king has last been told of
## A stage, or an ending's branch -> the month its beat went before the council; CapitalGuard.SAID -> the month
## the council warned of the empty capital.
var heard: Dictionary[String, int] = {}
var over_tick := -1            # the month it ended, -1 while it stands
var members: Dictionary[String, Member] = {}   # character id -> Member; the leader is one
var left: Array[String] = []   # who left by the story's word, and is not drawn in again
var log: Array[Line] = []      # the oldest first


## The faction to write.
static func edit_of(state: GameState, faction: String) -> Faction:
	var f: Faction = StateRecord.edit(state.factions, faction)
	f.touch()
	return f


func stands() -> bool:
	return over_tick < 0


## The ids of the members, sorted.
func member_ids() -> Array[String]:
	var ids: Array[String] = members.keys()
	ids.sort()
	return ids
