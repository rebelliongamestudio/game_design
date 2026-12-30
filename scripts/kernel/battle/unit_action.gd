class_name UnitAction
extends StateRecord
## What a unit does in its battle today: its side's action, or what its task asks
## (BattleRounds.unit_action). A planned round keeps one per unit, so that a retry applies the
## same actions. A StateRecord.


var kind := ""               ## hold, attack or retreat
var reason: Variant = ""     ## why, a message
var task_id := ""            ## the task it carries out, "" for its side's action
@export_group(UNLESS_AT_REST)
var living_hold := false     ## left behind to hold the living
var standoff := false        ## the lines stand off: nobody strikes yet
var close_defence := false   ## a shooter that defends itself instead of attacking
@export_group(FLAT_PARTS)
var pursuit: Pursuit = null  ## its chase, null when it chases nobody


## Whom a unit is ordered to run down and where.
class Pursuit:
	extends StateRecord
	var pursuit_target := ""   ## the foe the order names, "" for any who leaves
	var pursuit_region := ""   ## the provinces it keeps to, "" for no bound


func _new_part(_field: String) -> StateRecord:
	return Pursuit.new()


static func make(of_kind: String, why: Variant, task := "") -> UnitAction:
	var a := UnitAction.new()
	a.kind = of_kind
	a.reason = why
	a.task_id = task
	return a


static func from_dict(d: Dictionary) -> UnitAction:
	var a := UnitAction.new()
	a.read(d)
	return a


## Stands where it is, for `why`.
func stand(why: Variant) -> void:
	touch()
	kind = "hold"
	reason = why


## The foe its chase names, "" for none or no chase.
func named_quarry() -> String:
	return pursuit.pursuit_target if pursuit != null else ""
