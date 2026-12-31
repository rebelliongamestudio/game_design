class_name UnitRoster
extends StateRecord
## One unit's personnel roster: which cohorts serve in it and who commands it.
## `state.force.military_rosters` holds unit code -> UnitRoster; the save holds
## `to_dict()`. Fields are read directly and written only through
## the methods below (test_unit_roster.gd guards it), which the owners call:
## MilitaryRoster, MilitaryCommanders, MilitaryBootstrap.
##
## A roster is edited in place, so what keys a cache on the table adds StateRecord.revision_of.


var commander_id := ""
var cohort_ids: Array = []
@export_group(UNLESS_AT_REST)
## The cohort holding the commander's own place; "" with no commander.
var commander_cohort_id := ""
## The cap the unit was enlisted under (MilitaryRoster.mobilize).
var living_cap_men := 0
var appointments: Array[Appointment] = []


## A change of command.
class Appointment:
	extends StateRecord
	var day := 0
	var from := ""              ## who commanded before, "" for nobody
	var to := ""
	var reason: Variant = ""    ## a message


## The commander of unit `code`, "" for none or no roster.
static func commander_of(state: GameState, code: String) -> String:
	var roster: UnitRoster = state.force.military_rosters.get(code)
	return roster.commander_id if roster != null else ""


## The cohort ids of unit `code`, [] for no roster. Read only.
static func cohort_ids_of(state: GameState, code: String) -> Array:
	var roster: UnitRoster = state.force.military_rosters.get(code)
	return roster.cohort_ids if roster != null else []


func add_cohort(id: String) -> void:
	touch()
	cohort_ids.append(id)


func remove_cohort(id: String) -> void:
	touch()
	cohort_ids.erase(id)


func set_cohorts(ids: Array) -> void:
	touch()
	cohort_ids = ids.duplicate()


## Record a change of command (MilitaryCommanders): an appointment entry, then
## the new commander and his cohort ("" and "" for a vacancy).
func appoint(day: int, person: String, cohort_id: String, reason: Variant) -> void:
	touch()
	var change := Appointment.new()
	change.day = day
	change.from = commander_id
	change.to = person
	change.reason = reason
	appointments.append(change)
	commander_id = person
	commander_cohort_id = cohort_id
	_hold("commander_cohort_id")


## The commander's cohort, set without an appointment (an opening plan, an import).
func set_commander_cohort(cohort_id: String) -> void:
	touch()
	commander_cohort_id = cohort_id
	_hold("commander_cohort_id")


func set_living_cap(men: int) -> void:
	touch()
	living_cap_men = men
	_hold("living_cap_men")


static func from_dict(d: Dictionary) -> UnitRoster:
	var r := UnitRoster.new()
	r.read(d)
	return r


func clone() -> UnitRoster:
	return super() as UnitRoster
