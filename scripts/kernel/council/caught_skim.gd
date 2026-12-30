class_name CaughtSkim
extends StateRecord
## Once that an audit caught a man skimming: an entry of CourtData.caught.
## One man's stand in the order he was caught; across men their order means nothing, for the save
## keeps them by man. Made once and never written. A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4).


var who := ""
var flow := ""  ## the flow whose books were read (Governance)
var day := 0
var amount := 0  ## whole gold


func _init(p_who := "", p_flow := "", p_day := 0, p_amount := 0) -> void:
	who = p_who
	flow = p_flow
	day = p_day
	amount = p_amount


## Every time a man was caught.
static func all(state: GameState) -> Array[CaughtSkim]:
	return state.court.caught


## The man `p_who` is caught today: of `p_flow` he skimmed `p_amount`.
static func note(state: GameState, p_who: String, p_flow: String, p_amount: int) -> void:
	state.court.note_caught(CaughtSkim.new(p_who, p_flow, state.absolute_day(), p_amount))


## As the save keeps them: man -> [{flow, day, amount}].
static func _save(list: Array[CaughtSkim]) -> Dictionary:
	var out := {}
	for once in list:
		var row := once.to_dict()
		row.erase("who")
		(out.get_or_add(once.who, []) as Array).append(row)
	return out


static func _load_saved(saved: Dictionary, list: Array[CaughtSkim]) -> void:
	for man: String in saved:
		for row: Dictionary in saved[man]:
			var once := CaughtSkim.new(man)
			once.read(row)
			list.append(once)
