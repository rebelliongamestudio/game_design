class_name DayJournal
extends StateRecord
## What happened in a day, by the phase that wrote it: a part of the day under way
## (DayResolution), and the news of one that ended (TickEngine.Day). A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4).

## The kind of the rows an older save keeps under `reports`.
const ATTACK_ENDED := "attack_ended"

var works: Array = []  ## finished: {cell, building}
var arrivals: Array = []  ## codes, as ArmyMarch.untold_arrivals tells them
var couriers: Array[CourierRide] = []  ## CourierArrivals.ride_day's
var battles: Array[BattleNews] = []  ## each with the `substep_index` it came in
var sieges: Array[WarNews] = []  ## HostSieges.settle_day's
var raids: Array[WarNews] = []  ## RaidSystem.settle_day's
var supply: Array[RegimentNews] = []  ## SupplyLines' of the day
var conduct: Array[RegimentNews] = []  ## ArmyConduct.day_step's
@export_group(UNLESS_AT_REST)
var start: DayStart = null  ## null in a day an older save began
var attacks_ended: Array = []  ## why each march after a foe ended (ArmyAttack.follow_day), or to an enemy camp (CampBurning.day_step)


func _new_part(_field: String) -> StateRecord:
	return DayStart.new()


## An older save has the marches that ended in one list, `reports`.
func read(d: Dictionary) -> void:
	var row := d.duplicate()
	row.erase("missive_start")   # says what `start` says
	for gone: String in ["king_state", "king_advanced"]:   # the king's place and his way, in older saves
		row.erase(gone)
	for report: Dictionary in d.get("reports", []):
		if String(report.get("kind", "")) == ATTACK_ENDED:
			(row.get_or_add("attacks_ended", []) as Array).append(report["said"])
	row.erase("reports")
	super(row)


func has_battle_token(token: String) -> bool:
	return battles.any(func(news: BattleNews) -> bool: return news.answers(token))
