class_name SiegeGround
extends RefCounted
## Who sits before a town: the hosts and the crown's columns, and which of them stand close enough to
## count. Read only; what a siege does is SiegeSystem's.


static func _active(repo: DataRepository, state: GameState, host: String) -> bool:
	var record := EnemyHost.of(state, host)
	if record == null or record.mode != EnemyHost.MODE_SIEGE or record.deployment == null or not record.deployment.complete:
		return false
	var town := record.target_id
	if record.target_kind != EnemyHost.KIND_TOWN or town.is_empty():
		return false
	for c: String in ArmySystem.live_regiments(repo, state, host):
		if deployed_at(repo, state, c, town):
			return true
	return false


## True while any host sits in SIEGE before `town`.
static func besieged(repo: DataRepository, state: GameState, town: String) -> bool:
	for h: Variant in state.force.hosts:
		if __sits_before(repo, state, String(h), town):
			return true
	return false


## The hosts in SIEGE before `town`, in code order.
static func _besiegers(repo: DataRepository, state: GameState, town: String) -> Array:
	var out: Array = []
	for h: String in EnemyHost.host_codes(state):
		if __sits_before(repo, state, String(h), town):
			out.append(h)
	return out


## The host that keeps a town's siege: the first non-reserve host before it
## (code order), else the first; "" when none sits there.
static func lead_of(repo: DataRepository, state: GameState, town: String) -> String:
	var hosts := _besiegers(repo, state, town)
	for h: String in hosts:
		if EnemyHost.role_of(repo, state, h) != RaidHost.ROLE_RESERVE:
			return h
	return "" if hosts.is_empty() else String(hosts[0])


static func __sits_before(repo: DataRepository, state: GameState, host: String, town: String) -> bool:
	return state.force.hosts[host].target_id == town and _active(repo, state, host)


## Whether the crown has units before a town anywhere.
static func crown_besieges(state: GameState) -> bool:
	for id in state.siege.sieges:
		if not state.siege.sieges[id].units.is_empty():
			return true
	return false


## The towns the crown lies before, by the realm that defends them, the first begun of each.
static func besieged_by_the_crown(repo: DataRepository, state: GameState) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for id in Siege.ids(state):
		var rec := Siege.by_id(state, id)
		if rec.attacker == repo.resolve_realm("player_realm") and not out.has(rec.defender):
			out[rec.defender] = rec.town
	return out


## The crown's record a unit of the crown's besieges in, null for none. Read only.
static func crown_record_of(state: GameState, code: String) -> Siege:
	for id in state.siege.sieges:   # asked of every unit, many times a day
		if code in state.siege.sieges[id].units:
			return state.siege.sieges[id]
	return null


## Only a column actually stationed here contributes to investment or assault.
static func deployed_at(repo: DataRepository, state: GameState, code: String, town: String) -> bool:
	var e := Units.record(state, code)
	return e != null and e.order == ArmySystem.ORDER_GARRISON and e.tie.disengaging == 0 \
		and at_town(repo, state, code, town)


## How far from a town's point, in whole metres, a column stands at the town: within battle_contact_km
## or within its reach (data/army/army_town_reach.csv) — the ring arrival uses —
## or, with the clearance on, within army_spread_reach_m: a host's columns are
## spread round their target on the camp lattice (ArmyMarch._spread_foe), the
## outer rings further than the contact, and the whole host is at the town.
static func reach_m(repo: DataRepository, town: String) -> int:
	var reach := maxi(int(round(repo.bal("battle_contact_km") * 1000.0)),
		int(round(CampSlots.town_reach_m(repo, town))))
	return maxi(reach, int(repo.bal("army_spread_reach_m"))) if CampSlots.clearance_on(repo) else reach


## True when a foe stands at the town (reach_m).
static func at_town(repo: DataRepository, state: GameState, code: String, town: String) -> bool:
	if Units.record(state, code) == null:
		return false
	return MapCoords.within_m(Units.at_m(repo, state, code), MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town), reach_m(repo, town))


## Whether the column stands at any town of the map (at_town). A town farther off
## than the widest reach is passed over before the exact test.
static func at_any_town(repo: DataRepository, state: GameState, code: String) -> bool:
	if Units.record(state, code) == null:
		return false
	var widest_km := maxf(repo.bal("battle_contact_km"), repo.bal("army_spread_reach_m") / 1000.0)
	for group: String in repo.army_town_reach:
		widest_km = maxf(widest_km, float(repo.army_town_reach[group]))
	var here := MapCoords.metres_to_pack(repo, Units.at_m(repo, state, code))
	var far := widest_km * 1000.0 / MapCoords.metres_per_pack_px(repo) + 1.0   # a pixel over: positions are whole metres
	for town: String in repo.burgs:
		var off := repo.burgs[town].at - here
		if absf(off.x) <= far and absf(off.y) <= far \
				and at_town(repo, state, code, town):
			return true
	return false


## The town a unit of the crown's besieges (a record's `units`), "" for none. It meets the town's
## defenders only in the storm the king orders (SiegeStorm), the mirror of BattleContacts.__siege_town_of.
static func investing(state: GameState, code: String) -> String:
	var rec := crown_record_of(state, code)
	return rec.town if rec != null else ""


## The record's besieging units stationed at its town (deployed_at, fit men):
## the hosts' live columns, then its own `units`, in code order each.
static func stationed(repo: DataRepository, state: GameState, id: String) -> Array:
	var rec := Siege.by_id(state, id)
	if rec == null:
		return []
	var town := rec.town
	var out: Array = []
	for h: String in _besiegers(repo, state, town):
		for c: String in ArmySystem.live_regiments(repo, state, h):
			if deployed_at(repo, state, c, town):
				out.append(c)
	for c: String in rec.units:
		if state.force.regiments.has(c) and ArmySystem.fit_count(repo, state, c) > 0 and deployed_at(repo, state, c, town):
			out.append(c)
	return out


## The unit whose commander leads the siege, whom its orders reach: of those stationed at the town the
## one with the most fit men, ties in code order. "" for no siege.
static func commander(repo: DataRepository, state: GameState, town: String) -> String:
	var lead := ""
	var most := 0
	for code: String in stationed(repo, state, Siege.of_town(state, town)):
		var men := ArmySystem.fit_count(repo, state, code)
		if men > most:
			lead = code
			most = men
	return lead
