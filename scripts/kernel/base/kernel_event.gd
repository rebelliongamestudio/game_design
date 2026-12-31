class_name KernelEvent
extends RefCounted
## What has happened in the reign, as the kernel tells it on its outbound queue
## (docs/architecture/KERNEL_INTERFACE.md §2.4): a class for each kind of thing. One holds codes, ids and
## messages, never a record of the state: what more the listener wants he asks of the kernel's answers.

## The kinds a day brings, told once it is over (DayEvents).
const OF_A_DAY: Array[StringName] = [&"work_finished", &"work_advanced", &"attack_ended", &"courier_news", &"column_arrived", &"battle_ended",
	&"town_besieged", &"storm_repulsed", &"siege_lifted", &"town_lost", &"town_freed", &"town_taken", &"town_given_up", &"town_passed",
	&"raid_began", &"raid_spoils", &"column_fed", &"supply_barred", &"supply_open_again", &"building_idle", &"hazard_news"]

## What it is registered under (Session.on).
var kind: StringName
## The day it happened on, counted from the reign's first.
var day := 0


func _init(p_kind: StringName) -> void:
	kind = p_kind


class LetterCame:
	extends KernelEvent
	var id := 0  ## kernel.letters.letter; gone where newer letters have pushed it out since

	func _init(p_id: int) -> void:
		super(&"letter_came")
		id = p_id


class WorkFinished:
	extends KernelEvent
	var cell := -1
	var building := ""

	func _init(p_cell: int, p_building: String) -> void:
		super(&"work_finished")
		cell = p_cell
		building = p_building


## A building's work has passed a share that is news (`news_build_milestone_1` and `_2`).
class WorkAdvanced:
	extends KernelEvent
	var cell := -1
	var building := ""
	var percent := 0

	func _init(p_cell: int, p_building: String, p_percent: int) -> void:
		super(&"work_advanced")
		cell = p_cell
		building = p_building
		percent = p_percent


## A regiment has come to rest at its road's end, or before what bars it.
class ColumnArrived:
	extends KernelEvent
	var regiment := ""

	func _init(p_regiment: String) -> void:
		super(&"column_arrived")
		regiment = p_regiment


## An order to attack a foe, or to burn his camp, has come to its end.
class AttackEnded:
	extends KernelEvent
	var said := {}  ## how, a message

	func _init(p_said: Dictionary) -> void:
		super(&"attack_ended")
		said = p_said


## A turn of a courier's errand: `courier_set_out` as he leaves, `courier_news` for any other.
class OfCourier:
	extends KernelEvent
	var ride: CourierRide  ## a copy of its own

	func _init(p_ride: CourierRide) -> void:
		super(&"courier_set_out" if p_ride.what == CourierRide.SET_OUT else &"courier_news")
		ride = p_ride


class BattleEnded:
	extends KernelEvent
	var battle_id := -1
	var town := ""    ## it was fought at, "" for a battle in the field
	var winner := ""  ## the side that won (Battle.SIDES), "" for neither

	func _init(p_battle_id: int, p_town: String, p_winner: String) -> void:
		super(&"battle_ended")
		battle_id = p_battle_id
		town = p_town
		winner = p_winner


## What the war brought a town: one class for each turn below.
class OfTown:
	extends KernelEvent
	var town := ""
	var host := ""  ## the enemy host that leads there, "" for the crown's own siege

	func _init(p_kind: StringName, p_town: String, p_host: String) -> void:
		super(p_kind)
		town = p_town
		host = p_host


## An enemy has sat down before it.
class TownBesieged:
	extends OfTown

	func _init(p_town: String, p_host: String) -> void:
		super(&"town_besieged", p_town, p_host)


## The enemy's storm was thrown back.
class StormRepulsed:
	extends OfTown

	func _init(p_town: String, p_host: String) -> void:
		super(&"storm_repulsed", p_town, p_host)


## The enemy has left it.
class SiegeLifted:
	extends OfTown

	func _init(p_town: String, p_host: String) -> void:
		super(&"siege_lifted", p_town, p_host)


## The enemy holds it.
class TownLost:
	extends OfTown
	var won_back_by := ""  ## the realm whose own it is; "" where it was taken from its own

	func _init(p_town: String, p_host: String, p_won_back_by := "") -> void:
		super(&"town_lost", p_town, p_host)
		won_back_by = p_won_back_by


## The enemy who held it is gone.
class TownFreed:
	extends OfTown

	func _init(p_town: String, p_host: String) -> void:
		super(&"town_freed", p_town, p_host)


## The crown has taken it.
class TownTaken:
	extends OfTown
	var won_back := false  ## it is the crown's own

	func _init(p_town: String, p_host: String, p_won_back := false) -> void:
		super(&"town_taken", p_town, p_host)
		won_back = p_won_back


## Held for so long that it is of its holder's realm from now on.
class TownPassed:
	extends OfTown
	var to := ""  ## that realm

	func _init(p_town: String, p_to: String) -> void:
		super(&"town_passed", p_town, "")
		to = p_to


## One the crown had taken is the crown's to hold no more.
class TownGivenUp:
	extends OfTown

	func _init(p_town: String, p_host: String) -> void:
		super(&"town_given_up", p_town, p_host)


## An enemy host has begun to plunder a place.
class RaidBegan:
	extends KernelEvent
	var place: Variant = ""  ## a message

	func _init(p_place: Variant) -> void:
		super(&"raid_began")
		place = p_place


## What a beaten raider had taken comes into the crown's stores.
class RaidSpoils:
	extends KernelEvent
	var place: Variant = ""  ## a message
	var spoils := 0

	func _init(p_place: Variant, p_spoils: int) -> void:
		super(&"raid_spoils")
		place = p_place
		spoils = p_spoils


## A town on its way gave a regiment food.
class ColumnFed:
	extends KernelEvent
	var regiment := ""
	var town := ""
	var units := 0  ## supply units

	func _init(p_regiment: String, p_town: String, p_units: int) -> void:
		super(&"column_fed")
		regiment = p_regiment
		town = p_town
		units = p_units


## A regiment's wagons cannot reach it: the town that supplies it lies ahead of it now.
class SupplyBarred:
	extends KernelEvent
	var regiment := ""
	var town := ""

	func _init(p_regiment: String, p_town: String) -> void:
		super(&"supply_barred")
		regiment = p_regiment
		town = p_town


## They reach it again.
class SupplyOpenAgain:
	extends KernelEvent
	var regiment := ""
	var town := ""

	func _init(p_regiment: String, p_town: String) -> void:
		super(&"supply_open_again")
		regiment = p_regiment
		town = p_town


## A building stands idle since the month's end for want of inputs.
class BuildingIdle:
	extends KernelEvent
	var cell := -1
	var building := ""
	var missing: Array = []  ## the goods it lacks

	func _init(p_cell: int, p_building: String, p_missing: Array) -> void:
		super(&"building_idle")
		cell = p_cell
		building = p_building
		missing = p_missing


## A hazard's toll at the month's end, or its end.
class HazardNews:
	extends KernelEvent
	var said := {}  ## a message

	func _init(p_said: Dictionary) -> void:
		super(&"hazard_news")
		said = p_said
