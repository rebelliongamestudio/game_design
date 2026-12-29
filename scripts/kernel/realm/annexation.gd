class_name Annexation
extends RefCounted
## Land that joins another province (GameState.manor_province): a manor bought across the border, or what goes with a
## town a realm has won for good (TownPasses). The people go with their land. No RNG.


## The provinces of `realm` that touch `cells`, the richest in gold first (the most tax a month, RealmEconomy), a tie to
## the code that sorts first.
static func provinces_beside(repo: DataRepository, state: GameState, cells: Array, realm: String) -> Array[String]:
	var tax: Dictionary[String, int] = {}
	for cell: int in cells:
		for n: int in ((repo.cells.get(cell, {}) as Dictionary).get("neighbor_ids", PackedInt32Array()) as PackedInt32Array):
			var province := MapManors.province_of(repo, n, state) if MapManors.is_manor(repo, n) else ""
			if province != "" and not tax.has(province) and MapOwnership.owner_of(repo, state, province) == realm:
				tax[province] = RealmEconomy.province(repo, state, province).tax
	var out: Array[String] = tax.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return tax[a] > tax[b] or (tax[a] == tax[b] and a < b))
	return out


## Moves the manors `cells`, all of one province, into `province`, with their people. Refuses an unknown manor or
## province, the province they are already in, and an empty reason; logs {tick, cell, annexed_from, annexed_to, reason}
## a manor. Moving one back to its pack province drops its entry, so the state holds only what moved.
static func join(repo: DataRepository, state: GameState, cells: Array, province: String, reason: Variant) -> bool:
	if cells.is_empty() or not repo.provinces.has(province) or MapManors.no_reason(reason):
		return false
	var from := MapManors.province_of(repo, cells[0], state)
	if from == province or not cells.all(func(cell: int) -> bool: return MapManors.is_manor(repo, cell) and MapManors.province_of(repo, cell, state) == from):
		return false
	var people := MapManors.people_by_field(repo, state, from)
	for cell: int in cells:
		if province == MapManors.province_of(repo, cell):
			state.manor_province.erase(str(cell))
		else:
			state.manor_province[str(cell)] = province
		ChangeLog.add(state.manor_log, Change.Entry.of(state.tick, str(cell), ChangeLog.ANNEXED, reason).between(from, province))
	for field: String in people:
		var gone: int = cells.reduce(func(sum: int, cell: int) -> int: return sum + int(people[field].get(cell, 0)), 0)
		__move_people(repo, state, from, province, field, gone, reason)
	return true


## Those who serve are counted where they were raised, and stay in that count.
static func __move_people(repo: DataRepository, state: GameState, from: String, to: String, field: String, people: int, reason: Variant) -> void:
	var here := WorldFigures.whole(repo, state, WorldField.people_path(from, field))
	var go := mini(people, here - MilitaryCohort.held_from(state, from, field))
	if go > 0:
		WorldLedger.apply(repo, state, WorldField.people_path(from, field), -float(go), reason, "province:" + to)
		WorldLedger.apply(repo, state, WorldField.people_path(to, field), float(go), reason, "province:" + from)
