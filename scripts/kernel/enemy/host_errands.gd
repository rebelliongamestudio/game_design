class_name HostErrands
extends RefCounted
## The columns of a host that go about its food instead of its war: a party that opens the road again where the crown
## has cut it (HostRoad.cut), and foragers once it is hungry (HostHunger). A fight comes before either
## (EnemyAnswer._called), either before the host's target (EnemyAi.march_host).
##
## The column its wagons go to never leaves, nor do those that keep the town the host lies before or holds. Nothing of it
## is saved: who goes is worked out from where everybody stands, by code and distance alone, so the same
## columns are on it from one day to the next. No random number.


## Where each column of `host` that is on an errand marches today, in metres.
static func _of_day(repo: DataRepository, state: GameState, host: String) -> Dictionary[String, Vector2i]:
	var out: Dictionary[String, Vector2i] = {}
	var record := EnemyHost.of(state, host)
	if record == null or not record.mode in EnemyHost.TARGETING or not HostRoad.has_one(repo, state, host):
		return out
	for code in _road_party(repo, state, host):
		out[code] = state.force.regiments[state.enemy.mind_of(host).cut.by].at()
	if record.hunger != "":
		var ground := _foraging_ground(repo, state, host)
		for code in _foragers(repo, state, host):
			if ground != CampSlots.NONE and not out.has(code):
				out[code] = ground
	return out


## Whether `code` has come to where its errand sends it: it stands, in contact with that place or in the province it is
## to live off.
static func _is_there(repo: DataRepository, state: GameState, code: String, to: Vector2i) -> bool:
	var column := state.force.foes[code]
	if column.order == ArmySystem.ORDER_MARCH:
		return false
	if MapCoords.within_m(column.at(), to, int(repo.bal("battle_contact_km") * 1000.0)):
		return true
	var cut := state.enemy.mind_of(column.host).cut
	return (cut == null or not state.force.regiments.has(cut.by) or state.force.regiments[cut.by].at() != to) \
		and ArmyTerrain.province_of(repo, state, Units.row(repo, code, state)) == __province_at(repo, state, to)


## The columns that go for the regiments that cut the road of `host`: the nearest to them first, as few as its commander
## would take the fight with (EnemyAnswer._engages). None where all it can spare would not do, on half rations, and none
## against men behind a town's walls: that is a siege, not an errand. Once its men are at them the party has gone, and
## whom they still need the fight calls (EnemyAnswer._called). Its carters have told him who stands there.
static func _road_party(repo: DataRepository, state: GameState, host: String) -> Array[String]:
	var out: Array[String] = []
	var cut := state.enemy.mind_of(host).cut
	if cut == null or EnemyHost.of(state, host).is_weak() or not state.force.regiments.has(cut.by):
		return out
	var foes := __on_the_road(repo, state, cut.by)
	if foes.is_empty() or __at_blows(state, host, foes):
		return out
	var at := state.force.regiments[cut.by].at()
	var free := __free(repo, state, host)
	var far := {}
	for code: String in free:
		far[code] = MapCoords.dist2(state.force.foes[code].at(), at)
	free.sort_custom(func(a: String, b: String) -> bool: return a < b if far[a] == far[b] else far[a] < far[b])
	for code: String in free:
		out.append(code)
		if EnemyAnswer._engages(repo, state, host, out, foes):
			return out
	return []


## Half the columns `host` can spare, in code order.
static func _foragers(repo: DataRepository, state: GameState, host: String) -> Array[String]:
	var free := __free(repo, state, host)
	free.sort()
	var out: Array[String] = []
	@warning_ignore("integer_division")  # whole columns
	out.assign(free.slice(0, free.size() / 2))
	return out


## Where its foragers go, in metres: of the `host_forage_provinces` of the crown's nearest to the column its wagons go to,
## not counting the one that column stands in and eats bare itself, the one with the most to give, and there the manor
## nearest to it that no town reaches. CampSlots.NONE where there is none.
static func _foraging_ground(repo: DataRepository, state: GameState, host: String) -> Vector2i:
	var lead := HostRoad.lead_of(repo, state, host)
	if lead == "":
		return CampSlots.NONE
	var here := state.force.foes[lead].at()
	# the search goes over every manor of the realm, and a host is sent on several times a day
	var kept := StateCache.of(state, &"host_errands")
	var key := [repo.get_instance_id(), here, state.absolute_day(), state.land.forage_revision,
		state.land.tree_revision]
	if kept.get("key") != key:
		kept["key"] = key
		kept["ground"] = __search(repo, state, lead, here)
	return kept["ground"]


# --- inside ----------------------------------------------------------------------

static func __search(repo: DataRepository, state: GameState, lead: String, here: Vector2i) -> Vector2i:
	var own := ArmyTerrain.province_of(repo, state, Units.row(repo, lead, state))
	var ranked: Array = []
	for province: String in repo.provinces:
		if province != own and Forage.land_kind(repo, state, province) == Forage.HOME:
			var manor := __nearest_manor(repo, state, province, here)
			if manor != CampSlots.NONE:
				ranked.append([MapCoords.dist2(manor, here), province, manor])
	ranked.sort()
	var best := CampSlots.NONE
	var most := -1
	for row: Array in ranked.slice(0, int(repo.bal("host_forage_provinces"))):
		var yields := Forage.stripped_capacity(repo, state, row[1])
		if yields > most:
			most = yields
			best = row[2]
	return best


## The crown's regiments in the field within supply_cut_reach_m of `by`, itself among them; none when `by` holds a town.
static func __on_the_road(repo: DataRepository, state: GameState, by: String) -> Array[String]:
	var out: Array[String] = []
	if ArmyGround.garrison_town(repo, state, by) != "":
		return out
	var at := state.force.regiments[by].at()
	var reach := int(repo.bal("supply_cut_reach_m"))
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		if MapCoords.within_m(state.force.regiments[code].at(), at, reach) and not state.force.regiments[code].tie.captured \
				and Units.can_fight(repo, state, code) and ArmyGround.garrison_town(repo, state, code) == "":
			out.append(code)
	return out


## Whether a column of `host` is in a battle with any of `foes`.
static func __at_blows(state: GameState, host: String, foes: Array[String]) -> bool:
	return EnemyHost.regiments_of(state, host).any(func(code: String) -> bool:
		var battle := Battle.of(state, code)
		return battle != null and foes.any(func(foe: String) -> bool: return foe in battle.att.units or foe in battle.def.units))


static func __province_at(repo: DataRepository, state: GameState, at: Vector2i) -> String:
	return state.land.province_of(MapEconomy.cell_at(repo, MapCoords.metres_to_pack(repo, at)))


static func __free(repo: DataRepository, state: GameState, host: String) -> Array:
	var lead := HostRoad.lead_of(repo, state, host)
	return EnemyAnswer._spared(repo, state, host).filter(func(code: String) -> bool: return code != lead)


## The point of the manor of `province` nearest to `here` that lies outside every town's reach.
static func __nearest_manor(repo: DataRepository, state: GameState, province: String, here: Vector2i) -> Vector2i:
	var best := CampSlots.NONE
	for cell: int in state.land.manors_of(province):
		var at := MapManors.target_point_m(repo, EnemyHost.KIND_MANOR, str(cell))
		if (best == CampSlots.NONE or MapCoords.dist2(at, here) < MapCoords.dist2(best, here)) \
				and ArmyTerrain.town_at(repo, MapCoords.metres_to_pack(repo, at)) == "":
			best = at
	return best
