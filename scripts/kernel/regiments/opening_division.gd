class_name OpeningDivision
extends RefCounted
## The regiments a campaign opens with, divided until none has more people than `army_living_cap_men`: in halves, and
## those in halves again (ArmySplit.halves). The first part keeps the regiment's code, its officer and its ground; each
## other camps beside it and takes an officer of its own from its own people. Nobody is added.
## Done once, by MilitaryBootstrap, before anybody is enlisted: nobody comes over the cap after that
## (MilitaryRoster.capacity_error).
const __Commanders := preload("res://scripts/kernel/force/military_commanders.gd")


## The people a campaign opens with and the units they make up, to be divided.
class Host:
	extends RefCounted

	## Cohort id -> the cohort, each in the unit it is of.
	var people: Dictionary[String, MilitaryCohort] = {}
	## Unit code -> the officer who commands it.
	var officers: Dictionary[String, String] = {}


	## The cohorts of `code` with anybody in them, by id.
	func _ids_of(code: String) -> Array[String]:
		var out: Array[String] = []
		for id in people:
			if people[id].unit_code == code and people[id].initial > 0:
				out.append(id)
		out.sort()
		return out


	func put(id: String, code: String, like: MilitaryCohort, count: int) -> void:
		people[id] = MilitaryCohort.of(id, code, like.source_province, like.source_population_field, like.identity, count,
			like.stage, like.family_name, like.person_id)


## Divides the units of `state` whose people `host` holds, and those people with them. `state` is a candidate of the
## caller's: a refusal leaves it half done.
static func divide(repo: DataRepository, state: GameState, host: Host) -> Answer:
	var cap := int(repo.bal("army_living_cap_men"))
	if cap <= 0:
		return Answer.refused(Msg.diag("opening_division.cap_not_positive"))
	var men: Dictionary[String, int] = {}
	for cohort: MilitaryCohort in host.people.values():
		men[cohort.unit_code] = men.get(cohort.unit_code, 0) + cohort.initial
	var spoken_for := {}
	for person: String in host.officers.values():
		spoken_for[person] = true
	var taken: CampSlots.Taken = null   # the ground held, found at the first division and kept up by each
	var codes := state.force.army_roster.keys()
	codes.sort()
	for code: String in codes:
		var living: int = men.get(code, 0)
		if living <= cap:
			continue
		if taken == null:
			taken = ArmyGround.held_taken(repo, state, "")
		var sizes := ArmySplit.halves(living, cap)
		var suffixes := ArmySplit.suffixes(living, cap)
		var parts: Array[String] = []
		for suffix in suffixes:
			if suffix != "" and state.force.army_roster.has(code + suffix):
				return Answer.refused(Msg.diag("opening_division.unit_exists", {"detail": code + suffix}))
			parts.append(code + suffix)
		var camped := __units(repo, state, code, parts, sizes, taken)
		if not camped.is_ok():
			return camped
		__people(host, code, parts, suffixes, sizes)
		__officers(repo, state, host, parts, spoken_for)
	return Answer.new()


## The units the regiment `code` becomes: its equipment and where that came from shared out by `sizes`, each with its
## ground.
static func __units(repo: DataRepository, state: GameState, code: String, parts: Array[String], sizes: Array[int],
		taken: CampSlots.Taken) -> Answer:
	var parent: Unit = state.force.army_roster[code]
	var arm := "fleet" if parent.is_naval else Units.arm_of(repo, parent)
	var at := MapCoords.pack_to_metres(repo, Units.position_of(repo, state, parent))
	var town := ArmySeats.camped_by(repo, state, code)
	var centre := MapManors.town_point_m(repo, town) if town != "" else at
	var units: Array[Unit] = []
	for i: int in parts.size():
		var unit := parent.clone() as Unit
		unit.regiment_code = parts[i]
		unit.label = ArmySplit.part_label(parent.label, i)
		unit.organization_parent = code
		unit.organization_reason = Msg.diag("military_reorganization.partitioned_by_living_personnel")
		unit.organization_arm = arm
		unit.set_parts([] as Array[Unit.Part])
		if i > 0:
			unit.is_royal = false
			var point := at
			if not parent.is_naval:
				point = CampSlots.free_slot(repo, centre, arm, taken, town)
				if point == CampSlots.NONE:
					return Answer.refused(Msg.diag("opening_division.no_camp", {"detail": parts[i]}))
				CampSlots.take(taken, point, CampSlots.arm_radius(repo, arm))
			ArmySplit.put(repo, unit, point)
			unit.camp_town = town
		units.append(unit)
	for kind: String in repo.arms:
		var amounts := MilitaryRoster.apportion(sizes, parent.men(kind))
		for i: int in units.size():
			units[i].set_men(kind, int(amounts[i]))
	for part in parent.source_parts:
		var left := part.equipment_count
		for unit in units:
			var held: int = unit.source_parts.reduce(func(sum: int, its: Unit.Part) -> int:
				return sum + (its.equipment_count if its.arm == part.arm else 0), 0)
			var take := mini(left, unit.men(part.arm) - held)
			if take > 0:
				var piece := part.clone() as Unit.Part
				piece.equipment_count = take
				unit.source_parts.append(piece)
				left -= take
		if left != 0:
			return Answer.refused(Msg.diag("opening_division.equipment_left_over", {"detail": code}))
	for i: int in parts.size():
		state.force.put_unit(parts[i], units[i])
	return Answer.new()


## The people of `code` shared out among `parts`: its officer to the first, then its cohorts in the order of their ids,
## each part filled before the next.
static func __people(host: Host, code: String, parts: Array[String], suffixes: Array[String], sizes: Array[int]) -> void:
	var room := sizes.duplicate()
	var nameless: Array[String] = []
	for id in host._ids_of(code):
		if host.people[id].has_person():
			room[0] -= host.people[id].initial
		else:
			nameless.append(id)
	for id in nameless:
		var whole := host.people[id]
		var left := whole.initial
		for i: int in parts.size():
			var take := mini(left, room[i])
			room[i] -= take
			left -= take
			if i == 0 or take > 0:
				host.put(id + suffixes[i], parts[i], whole, take)


## Each part but the first takes a free officer of its realm who may lead its arm (MilitaryCommanders.pick): a noble's
## place before a commoner's is his. With no officer free it has none. `spoken_for`: those who serve; he joins them.
static func __officers(repo: DataRepository, state: GameState, host: Host, parts: Array[String], spoken_for: Dictionary) -> void:
	for part: String in parts.slice(1):
		var ids := host._ids_of(part)
		var nobles := ids.filter(func(id: String) -> bool: return host.people[id].identity == "noble")
		var place: String = (nobles if not nobles.is_empty() else ids)[0]
		var unit := state.force.army_roster[part]
		var person := __Commanders.pick(repo, state, unit.kingdom_code, Units.arm_of(repo, unit), spoken_for)
		if person == "":
			continue
		var from := host.people[place]
		var id := "living:v2:commander:" + part
		host.people[id] = MilitaryCohort.of(id, part, from.source_province, from.source_population_field, "noble", 1,
			from.stage, (state.people.characters[person] as Character).family_name, person)
		host.put(place, part, from, from.initial - 1)
		host.officers[part] = person
		spoken_for[person] = true
