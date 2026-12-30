class_name BattleApproach
extends RefCounted
## How near two foes come before they face each other. Where one of them comes on toward the other
## over open ground, they draw up as soon as they see each other (`battle_sight_km`): both halt, and
## the stand-off's lines are laid between them. All others meet at `battle_contact_km`: a garrison,
## which waits at its town; whoever is on his way out or home, and whoever rides after him; two who
## both stand where they are; and foes with closed ground between them. One who has lost the will to fight
## seeks no battle at any distance (begins).


## How far apart two foes may draw up, whole metres. With no stand-off there is nothing to draw up for.
static func sight_m(repo: DataRepository) -> int:
	if int(repo.bal("battle_standoff_days")) <= 0:
		return _contact_m(repo)
	return maxi(_contact_m(repo), roundi(repo.bal("battle_sight_km") * 1000.0))


static func _contact_m(repo: DataRepository) -> int:
	return roundi(repo.bal("battle_contact_km") * 1000.0)


## Whether the crown's `own` and the foe `foe`, farther apart than contact, draw up against each other
## where they stand.
static func _faces(repo: DataRepository, state: GameState, own: String, foe: String) -> bool:
	return __faces_from(repo, state, own, foe, Units.at_m(repo, state, own), _way_of(state, own),
		Units.at_m(repo, state, foe), _way_of(state, foe))


## `faces` for `own` at `at` going `way` (ZERO: it stands), and `foe` at `there` going `his_way`.
static func __faces_from(repo: DataRepository, state: GameState, own: String, foe: String, at: Vector2i,
		way: Vector2, there: Vector2i, his_way: Vector2) -> bool:
	if not MapCoords.within_m(at, there, sight_m(repo)) \
			or not (__comes_on(repo, state, own, way, at, there) or __comes_on(repo, state, foe, his_way, there, at)) \
			or not __draws_up(state, own) or not __draws_up(state, foe) \
			or ArmyGround.garrison_town(repo, state, own) != "":
		return false
	var grid := MarchPath.of_pack(repo)
	return grid == null or grid.clear(at, there, [grid.cell_of(at), grid.cell_of(there)])


## Whether `code`, going `way` from `at`, marches on `there`: both the stretch it walks and the end of its
## march lie toward him. A road that only bends his way, round a camp or by the lie of the land, does not.
static func __comes_on(repo: DataRepository, state: GameState, code: String, way: Vector2, at: Vector2i, there: Vector2i) -> bool:
	if not __toward(repo, way, at, there):
		return false
	var entry := __today_of(state, code)
	return __toward(repo, Vector2(Vector2i(entry.dest_x_m, entry.dest_y_m) - at), at, there)


## Whether `way` from `at` lies within `battle_sight_ahead_deg` of the straight way to `there`; ZERO leads nowhere.
static func __toward(repo: DataRepository, way: Vector2, at: Vector2i, there: Vector2i) -> bool:
	return way != Vector2.ZERO and at != there \
		and absf(way.angle_to(Vector2(there - at))) <= deg_to_rad(repo.bal("battle_sight_ahead_deg"))


## The march `code` is on. While the day runs it is the one it set out on (DayColumn): one sent another
## way walks that from tomorrow.
static func __today_of(state: GameState, code: String) -> Regiment:
	if state.day_resolution != null and state.day_resolution.march_entries.has(code):
		return state.day_resolution.march_entries[code]
	return Units.record(state, code)


## The way `code` goes today, along the next stretch of its road; ZERO for one that stands or packs.
static func _way_of(state: GameState, code: String) -> Vector2:
	var entry := __today_of(state, code)
	if entry == null or entry.order != ArmySystem.ORDER_MARCH \
			or not CampSystem.can_march(state, code, state.absolute_day()):
		return Vector2.ZERO
	for point: Vector2i in ArmyRoute.path_of(entry):
		if point != entry.at():
			return Vector2(point - entry.at())
	return Vector2.ZERO


## Whether `code` would go to a line of battle in the open: it is not on its way out of a battle or
## home, keeps no town, and fights for none.
static func __draws_up(state: GameState, code: String) -> bool:
	var entry := Units.record(state, code)
	if entry == null or entry.tie.battle_retreat or entry.tie.disengaging != 0 or entry.garrison_of != "":
		return false
	if entry.host != "" and state.force.hosts.has(entry.host):
		var mode := EnemyHost.of(state, entry.host).mode
		if mode in EnemyHost.HOMEWARD or mode == EnemyHost.MODE_HOLD:
			return false
	var battle := Battle.of(state, code)
	return battle == null or battle.town == ""


## Whether two foes near enough to fight, neither in a battle yet, begin one. One too worn to stand in a
## battle (MilitaryQuality.worn) seeks none: he is fought only by a foe who goes for him, and the two stand or
## pass by each other until then.
static func _begins(repo: DataRepository, state: GameState, own: String, foe: String) -> bool:
	return __goes_for(repo, state, own, foe) or __goes_for(repo, state, foe, own) \
		or not (MilitaryQuality.worn(repo, state, own) or MilitaryQuality.worn(repo, state, foe))


## Whether `code` goes for `other`: on the king's order to attack him, however worn; else on any march
## that brings it to him, or halted before him on one.
static func __goes_for(repo: DataRepository, state: GameState, code: String, other: String) -> bool:
	if ArmyAttack.foe_of(state, code) == other:
		return true
	return not MilitaryQuality.worn(repo, state, code) \
		and (_way_of(state, code) != Vector2.ZERO or Units.record(state, code).march.halted_by == other)


## The field battle in sight of `own` or `foe` that they join instead of opening one beside it: the
## earliest with a unit of either side's line that near; null for none.
static func _battle_in_sight(repo: DataRepository, state: GameState, own: String, foe: String) -> Battle:
	var reach := sight_m(repo)
	var here: Array[Vector2i] = [Units.at_m(repo, state, own), Units.at_m(repo, state, foe)]
	var out: Battle = null
	for battle: Battle in state.battle.battles:
		if battle.town != "" or (out != null and battle.id > out.id):
			continue
		if (battle.att.units + battle.def.units).any(func(code: String) -> bool:
				return __draws_up(state, code) and here.any(func(at: Vector2i) -> bool:
					return MapCoords.within_m(at, Units.at_m(repo, state, code), reach))):
			out = battle
	return out


## How much of the day goes by, 0 to 1, before `own` draws up against, or runs into, one of the `foes`:
## the same tactical steps as the day itself takes.
static func share_before_foes(repo: DataRepository, state: GameState, own: MarchDay, foes: Array[MarchDay]) -> float:
	if foes.is_empty() or Battle.of(state, own.code) != null or not Units.can_fight(repo, state, own.code):
		return 1.0
	var comers := foes
	if MilitaryQuality.worn(repo, state, own.code):   # it runs into those alone who go for it (begins)
		comers = foes.filter(func(foe: MarchDay) -> bool:
			return foe.moves() or ArmyAttack.foe_of(state, own.code) == foe.code)
	var steps := int(repo.bal("battle_substeps"))
	var contact := _contact_m(repo)
	for step: int in range(1, steps):
		var share := float(step) / steps
		var before := float(step - 1) / steps
		var at := own.at(share)
		for foe: MarchDay in comers:
			var there := foe.at(share)
			if MapCoords.within_m(Vector2i(at.round()), Vector2i(there.round()), contact) \
					or __faces_from(repo, state, own.code, foe.code, Vector2i(at.round()), at - own.at(before),
						Vector2i(there.round()), there - foe.at(before)):
				return share
	return 1.0
