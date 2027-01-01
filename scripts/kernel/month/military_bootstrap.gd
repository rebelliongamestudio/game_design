class_name MilitaryBootstrap
extends RefCounted
## Build the complete opening personnel ledger before deploying any army.
## Opening station is an explicit origin policy, not invented ancestry.
const __Roster := preload("res://scripts/kernel/force/military_roster.gd")
const __Commanders := preload("res://scripts/kernel/force/military_commanders.gd")
const __Population := preload("res://scripts/kernel/force/military_population.gd")
const __RATE_SCALE := 1_000_000
const _INITIAL_EVENT := "military:initial"


## The opening's people and officers.
class Plan:
	extends Answer

	var recruits: Array[MilitaryCohort] = []
	## Unit code -> the officer who commands it.
	var appointments: Dictionary[String, String] = {}


	static func none(why: Variant) -> Plan:
		var plan := Plan.new()
		plan.error = why
		return plan


## Where a unit's people come from.
class Origins:
	extends Answer

	var places: Array[Origin] = []


	static func unknown(why: Dictionary) -> Origins:
		var origins := Origins.new()
		origins.error = why
		return origins


## So many people of one population field of one province.
class Origin:
	extends RefCounted

	var province := ""
	var field := ""
	var count := 0


	func _init(p_province: String, p_field: String) -> void:
		province = p_province
		field = p_field


## Enlists the army a campaign opens with; one that has its people is looked over instead (_integrity_error).
static func _initialize(repo: DataRepository, state: GameState) -> Answer:
	if not state.force.military_rosters.is_empty() or not state.force.military_cohorts.is_empty() or not state.force.military_events.is_empty():
		var integrity: Variant = _integrity_error(repo, state)
		return Answer.new() if Msg.is_blank(integrity) else Answer.refused(integrity)
	if state.force.army_roster.is_empty():
		return Answer.refused(Msg.diag("military_bootstrap.military_initialization_needs_actual_army"))
	var plan := _plan(repo, state)
	if not plan.is_ok():
		return plan
	# Mobilization and every appointment succeed on a private candidate first.
	# No failed late appointment leaves an earlier origin reserved in live state.
	var tx := StateTx.begin(state)
	var candidate := tx.work
	# the plan is divided first, and only the parts are enlisted, through the ordinary ledger
	var host := OpeningDivision.Host.new()
	for cohort in plan.recruits:
		host.people[cohort.id] = cohort
	host.officers = plan.appointments
	var divided := OpeningDivision.divide(repo, candidate, host)
	if not divided.is_ok():
		return divided
	var recruits: Array[MilitaryCohort] = []
	recruits.assign(host.people.values().filter(func(cohort: MilitaryCohort) -> bool: return cohort.initial > 0))
	var result := __Roster.mobilize(repo, candidate, _INITIAL_EVENT, recruits, Msg.make("army.personnel.opening_service"))
	if not result.is_ok():
		return result
	for code in plan.appointments:
		result = __Roster.assign_commander(repo, candidate, code, plan.appointments[code], Msg.make("army.personnel.opening_command"))
		if not result.is_ok():
			return result
	tx.commit([])
	return Answer.new()

static func _integrity_error(repo: DataRepository, state: GameState) -> Variant:
	var pending := RecruitmentSystem.pending_new_units(repo, state)
	if not pending.is_ok():
		return pending.error
	for code: String in state.force.army_roster:
		if not state.force.military_rosters.has(code):
			return Msg.diag("military_bootstrap.initialized_unit_no_personnel_roster", {"detail": code})
	var referenced: Dictionary = {}
	for code: String in state.force.military_rosters:
		if not state.force.army_roster.has(code) and not pending.units.has(code):
			return Msg.diag("military_bootstrap.personnel_roster_no_saved_equipment", {"detail": code})
		var ids: Array = state.force.military_rosters[code].cohort_ids
		if ids.is_empty():
			return Msg.diag("military_bootstrap.initialized_unit_no_personnel_cohorts", {"detail": code})
		for id: String in ids:
			if referenced.has(id) or not state.force.military_cohorts.has(id):
				return Msg.diag("military_bootstrap.missing_duplicated_initialized_cohort", {"detail": id})
			if state.force.military_cohorts[id].unit_code != code:
				return Msg.diag("military_bootstrap.initialized_cohort_belongs_different_unit", {"detail": id})
			referenced[id] = true
	if referenced.size() != state.force.military_cohorts.size():
		return Msg.diag("military_bootstrap.initialized_personnel_contains_unassigned_cohort")
	return ""

static func _plan(repo: DataRepository, state: GameState) -> Plan:
	var plan := Plan.new()
	var assigned: Dictionary = {}
	var codes := state.force.army_roster.keys()
	codes.sort()
	for code: String in codes:
		var unit: Unit = state.force.army_roster[code]
		var origins := _origins(repo, state, unit)
		if not origins.is_ok():
			return Plan.none(origins.error)
		var weights: Array = []
		var total := 0
		for origin in origins.places:
			weights.append(origin.count)
			total += origin.count
		if total != __Roster.unit_capacity(repo, unit):
			return Plan.none(Msg.diag("military_bootstrap.equipment_source_personnel_disagree", {"detail": code}))
		var composition := __Roster.composition(total, int(repo.bal("army_noble_start_permille")), int(repo.bal("army_noble_cap_permille")))
		if not Msg.is_ok(composition.error):
			return Plan.none(code + ": " + Msg.key_of(composition.error))
		var person := __Commanders.pick(repo, state, unit.kingdom_code, Units.arm_of(repo, unit), assigned)
		if person.is_empty():
			return Plan.none(Msg.diag("military_bootstrap.no_eligible_unassigned_commander", {"detail": code}))
		assigned[person] = true
		plan.appointments[code] = person
		var family := (state.people.characters[person] as Character).family_name
		var nobles := MilitaryRoster.apportion(weights, composition.nobles())
		var officer_placed := false
		for i: int in origins.places.size():
			var origin := origins.places[i]
			var noble_count := int(nobles[i])
			var commoners := origin.count - noble_count
			if commoners > 0:
				plan.recruits.append(__opening_cohort(code, origin, "commoner", commoners, ""))
			if noble_count > 0 and not officer_placed:
				plan.recruits.append(MilitaryCohort.of("initial:" + code + ":commander", code, origin.province, origin.field,
					"noble", 1, "active", family, person))
				officer_placed = true
				noble_count -= 1
			if noble_count > 0:
				plan.recruits.append(__opening_cohort(code, origin, "noble", noble_count, family))
	return plan

static func _origins(repo: DataRepository, state: GameState, unit: Unit) -> Origins:
	var parts := unit.source_parts
	if parts.is_empty():
		return Origins.unknown(Msg.diag("military_bootstrap.opening_personnel_need_equipment_provenance"))
	var totals: Dictionary[String, Origin] = {}
	for part: Unit.Part in parts:
		var province := part.province_code
		var arm := part.arm
		var count := part.equipment_count
		var crew := part.crew_per_element
		if not repo.provinces.has(province) or not repo.arms.has(arm) or count <= 0 or crew <= 0:
			return Origins.unknown(Msg.diag("military_bootstrap.invalid_opening_equipment_origin"))
		var weights: Array = []
		for field: String in WorldField.PEOPLE:
			var people: Variant = WorldFigures.value_of(repo, state, WorldField.people_path(province, field))
			if people == null or int(people) < 0:
				return Origins.unknown(Msg.diag("military_bootstrap.invalid_opening_population"))
			weights.append(int(people) * roundi(repo.arms[arm].rate_of(field) * __RATE_SCALE))
		if int(weights[0]) + int(weights[1]) == 0:
			return Origins.unknown(Msg.diag("military_bootstrap.no_supported_population_origin", {"detail": arm + " in " + province}))
		var shares := MilitaryRoster.apportion(weights, count * crew)
		for i: int in WorldField.PEOPLE.size():
			if int(shares[i]) <= 0:
				continue
			var field := WorldField.PEOPLE[i]
			var key := WorldField.people_path(province, field)
			if not totals.has(key):
				totals[key] = Origin.new(province, field)
			totals[key].count += int(shares[i])
	var keys := totals.keys()
	keys.sort()
	var origins := Origins.new()
	for key: String in keys:
		origins.places.append(totals[key])
	return origins

static func __opening_cohort(code: String, origin: Origin, identity: String, count: int, family: String) -> MilitaryCohort:
	return MilitaryCohort.of("initial:%s:%s:%s:%s" % [code, origin.province, origin.field, identity],
		code, origin.province, origin.field, identity, count, "active", family)

## Whether the army of a save that is loaded holds together, and its day under way can be gone on with.
static func check_loaded(repo: DataRepository, state: GameState) -> Answer:
	if state.day_resolution != null:
		var refusal: Variant = state.day_resolution.refusal()
		if not Msg.is_blank(refusal):
			return Answer.refused(refusal)
	var error: Variant = __ledger_error(repo, state)
	return Answer.new() if Msg.is_blank(error) else Answer.refused(error)

static func __ledger_error(repo: DataRepository, state: GameState) -> Variant:
	var integrity: Variant = _integrity_error(repo, state)
	if not Msg.is_blank(integrity):
		return integrity
	if state.force.military_cohorts.is_empty():
		return Msg.diag("military_bootstrap.military_marker_no_personnel_ledger")
	var named: Dictionary = {}
	for id: String in state.force.military_cohorts:
		var cohort: MilitaryCohort = state.force.military_cohorts[id]
		if cohort.id != id or not repo.provinces.has(cohort.source_province) \
				or not cohort.source_population_field in WorldField.PEOPLE \
				or not cohort.identity in ["commoner", "noble"] \
				or not cohort.stage in ["active", "assembling"]:
			return Msg.diag("military_bootstrap.invalid_personnel_identity_origin", {"detail": id})
		var total := 0
		for status: String in __Roster.PERSONNEL_STATES:
			if cohort.count_of(status) < 0:
				return Msg.diag("military_bootstrap.invalid_personnel_status_count", {"detail": id})
			total += cohort.count_of(status)
		if cohort.initial < 0 or total != cohort.initial:
			return Msg.diag("military_bootstrap.personnel_conservation_failed", {"detail": id})
		var person := cohort.person_id
		if person != "":
			if total != 1 or not state.people.characters.has(person) or cohort.identity != "noble":
				return Msg.diag("military_bootstrap.invalid_named_personnel_record", {"detail": id})
			if cohort.released != 1:
				if named.has(person):
					return Msg.diag("military_bootstrap.duplicate_serving_named_person", {"detail": person})
				named[person] = true
	var commanders: Dictionary = {}
	for code: String in state.force.military_rosters:
		var roster: UnitRoster = state.force.military_rosters[code]
		var person := roster.commander_id
		if person.is_empty():
			continue
		var cohort_id := roster.commander_cohort_id
		var cohort: MilitaryCohort = state.force.military_cohorts.get(cohort_id)
		var unit: Unit = state.force.army_roster.get(code)
		if commanders.has(person) or cohort == null or cohort.person_id != person \
				or cohort.unit_code != code or cohort.fit != 1 \
				or cohort.stage != "active" \
				or not Msg.is_ok(__Commanders.command_error(repo, state, person, unit.kingdom_code)) \
				or not Units.arm_of(repo, unit) in repo.commissions[person].arms:
			return Msg.diag("military_bootstrap.invalid_saved_commander_appointment", {"detail": code})
		commanders[person] = true
	return ""
