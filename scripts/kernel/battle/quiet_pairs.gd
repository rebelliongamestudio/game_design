class_name QuietPairs
extends RefCounted
## The pairs of foes the last contact scan (BattleContacts._detect) passed over, so that the next one,
## a tactical substep later, looks only at those with a unit that has stirred since. A pair is passed
## over when neither meets the other: too far apart, or a besieged garrison and its besieger. What
## that reads is kept as it was read and compared whole:
##
## - of each unit (`__standing`): its row, where it stands, its order, the town it camps by, its host.
##   One on the march, or with a march begun today, is not remembered: it is looked at in every scan.
## - of all of them (`__grounds`): the crown, the distances, who holds each town (its province's owner,
##   its manor's province, its occupier), who sits in each seat, and what each host is about.
##
## Who may fight at all is asked in every scan. A scan that started or joined a battle, and one while
## the crown besieges a town, remembers nothing. It lives in the state's cache: never saved, and a
## scan without it finds the same contacts.

var __common: Array = []
## Unit code -> what was read of it.
var __stood: Dictionary[String, Array] = {}
## The crown's units among them -> the town each garrisons, "" for none.
var __towns: Dictionary[String, String] = {}
## What this scan reads of the units that stand, till `keep`.
var __now: Dictionary[String, Array] = {}


## What the last scan of `state` passed over, held against its units `codes` as they stand now.
static func _recall(repo: DataRepository, state: GameState, codes: Array) -> QuietPairs:
	var kept := StateCache.of(state, &"quiet_pairs")
	if not kept.has("pairs"):
		kept["pairs"] = QuietPairs.new()
	var out: QuietPairs = kept["pairs"]
	out.__read(repo, state, codes)
	return out


## Whether the scan must look at `code`: it moves, it is new, or what was read of it has changed.
func _has_stirred(code: String) -> bool:
	return not __stood.has(code)


## The town a unit of the crown's that has not stirred garrisons.
func town_of(code: String) -> String:
	return __towns[code]


## The scan is over: every pair of its units was passed over but those of the foes in `met`. `towns`: the
## town each of the crown's garrisons.
func keep(towns: Dictionary, met: Dictionary) -> void:
	__stood = __now
	__now = {}
	for foe: String in met:
		__stood.erase(foe)
	__towns.assign(towns)


func forget() -> void:
	__stood = {}
	__now = {}
	__towns = {}


func __read(repo: DataRepository, state: GameState, codes: Array) -> void:
	var common := __grounds(repo, state)
	if common != __common:
		__common = common.duplicate(true)
		forget()
	__now = {}
	var roster := ArmySystem.roster(repo, state)
	for code: String in codes:
		var entry := Units.record(state, code)
		if entry.order == ArmySystem.ORDER_MARCH \
				or (state.day_resolution != null and state.day_resolution.march_entries.has(code)):
			continue
		__now[code] = __standing(roster[code], entry)
	for code: String in __stood.keys():
		if not __now.has(code) or __now[code] != __stood[code]:
			__stood.erase(code)


static func __standing(row: Unit, entry: Regiment) -> Array:
	return [row, row.revision, entry.x_m, entry.y_m, entry.order, entry.camp_town, entry.host]


static func __grounds(repo: DataRepository, state: GameState) -> Array:
	var occupiers := {}
	for town in state.land.occupied_towns():
		occupiers[town] = state.land.occupation_of(town).occupier
	var minds := {}
	for host in state.force.hosts:
		var record := EnemyHost.of(state, host)
		minds[host] = [record.mode, record.target_id]
	var seats := ArmySeats.in_play(repo, state)
	var roster := ArmySystem.roster(repo, state)
	var seated: Array = []   # a seat's unit is touched at its arm's radius
	for town: String in seats:
		var row: Unit = roster.get(seats[town])
		seated.append(row)
		seated.append(row.revision if row != null else 0)
	return [repo.get_instance_id(), repo.resolve_realm("player_realm"), BattleApproach._contact_m(repo),
		BattleApproach.sight_m(repo), CampSlots.max_radius(repo), int(repo.bal("army_clearance_touch_m")),
		state.land.tree_revision, occupiers, seats, seated, minds]
