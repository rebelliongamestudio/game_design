class_name HostRoad
extends RefCounted
## The road an enemy host eats by, the mirror of the crown's supply lines (SupplyLines): from the depot at its camp
## (HostDepots) to where most of its men stand, through the town it took if it took one, whose stores feed it too
## (Occupation.stores). It is the courier's road, loses to its length and its robbers what a line of the crown's
## loses, and is cut on any day a regiment of the crown's stands within supply_cut_reach_m of it. Then the wagons
## stop: beyond a cut before the town only the town feeds the host, beyond one behind the town nothing does. A host in
## the camps of the town it holds is not cut off from it, whoever stands near: the way there lies within its own lines.
##
## Its wagons bring each column within host_ration_reach_m of the lead its day's food, and up to the heaviest load a line
## of the crown's can have (SupplyLines.RATES) while the column carries less than it set out with; what the wagons lose on the way
## is loaded besides. The road is worked out from where everybody stands; only the cut is saved (HostMind.cut).
##
## A garrison the host left in a town has the same road as far as that town. The rebels have no depot: only a town they
## took feeds them beyond their own land. A foray has no road.

## Where the road is cut (`cut_leg`): before the town, or between it and the host. A road through no town is all CAMP.
const CAMP := "camp"
const TOWN := "town"

## The column the road leads to.
var lead := ""
## The town it goes through, "" for none.
var town := ""
## From the camp to the town, or to the host when there is no town; empty for the rebels. PACK px.
var camp_leg := PackedVector2Array()
## From the town to the host, PACK px.
var town_leg := PackedVector2Array()
## The first of the crown's regiments on it from the camp outward that stops all beyond it, null while it is open.
var cut: SupplyLines.OnRoad = null
var cut_leg := ""


## Whether `host`'s doctrine lets it live off a road at all: the invasion's hosts and the rebels, not a foray.
static func has_one(repo: DataRepository, state: GameState, host: String) -> bool:
	return HostDepots.has_one(repo, state, HostMind.parent_of(state, host)) or HostMind.is_rebels(state, host)


## The road of `host` today; null at its camp, for one that has none, and with nothing at the other end of it.
## `foes`: what can cut it (`blockers`), for a caller that asks for more than one.
static func of(repo: DataRepository, state: GameState, host: String, foes: SupplyLines.Foes = null) -> HostRoad:
	var mind := HostMind.of(state, host)
	if mind == null or mind.mode == HostMind.MODE_ASSEMBLE or not has_one(repo, state, host):
		return null
	var leads_to := lead_of(repo, state, host)
	if leads_to == "":
		return null
	var occ := Occupation.behind(state, host)
	var out := along(repo, state, host, occ.town if occ != null else "", MapCoords.metres_to_pack(repo, state.foes[leads_to].at()), foes)
	if out != null:
		out.lead = leads_to
	return out


## The road of `host` to the point `to` (PACK px) through the town `taken`, "" for none; null where it has neither a camp nor a
## town to eat from. It has no `lead`.
static func along(repo: DataRepository, state: GameState, host: String, taken: String, to: Vector2,
		foes: SupplyLines.Foes = null) -> HostRoad:
	var out := HostRoad.new()
	out.town = taken
	var from_camp := HostDepots.has_one(repo, state, HostMind.parent_of(state, host))
	if out.town == "" and not from_camp:
		return null
	var through := MapManors.burg_px(repo, out.town) if out.town != "" else to
	if from_camp:
		out.camp_leg = __leg(repo, state, HostMind.row_of(repo, state, host).start_px, through)
	if out.town != "":
		out.town_leg = __leg(repo, state, through, to)
	var held: Occupation = state.occupations.get(taken)
	var in_its_town := held != null and held.host == host and MapCoords.within_m(MapCoords.pack_to_metres(repo, to),
		MapManors.target_point_m(repo, HostMind.KIND_TOWN, taken), SiegeGround.reach_m(repo, taken))
	out.__find_cut(repo, foes if foes != null else blockers(repo, state), in_its_town)
	return out


## The column of `host` its wagons go to: the one with the most fit men, a tie to the earlier code; "" for none.
static func lead_of(repo: DataRepository, state: GameState, host: String) -> String:
	var best := ""
	var most := 0
	for code: String in ArmySystem.live_regiments(repo, state, host):
		var men := ArmySystem.fit_count(repo, state, code)
		if men > most:
			best = code
			most = men
	return best


## The crown's regiments that can cut a host's road, the mirror of SupplyLines.hostiles: every land unit with men fit
## to fight, but no town's militia, no captive, and none of those a host shuts up in a town.
static func blockers(repo: DataRepository, state: GameState) -> SupplyLines.Foes:
	var out := SupplyLines.Foes.new()
	var shut := __shut_in(repo, state)
	var realm := repo.resolve_realm("player_realm")
	var codes: Array = state.regiments.keys()
	codes.sort()
	for code: String in codes:
		if not shut.has(code) and not state.regiments[code].tie.captured and Regiment.militia_town_of(state, code) == "" \
				and Units.can_fight(repo, state, code):
			out.regiments.append([MapCoords.metres_to_pack(repo, state.regiments[code].at()), realm, code])
	return out


## The whole of it, from the camp (or the rebels' town) to the host, PACK px.
func route() -> PackedVector2Array:
	if camp_leg.is_empty():
		return town_leg
	var out := camp_leg.duplicate()
	for i in range(1, town_leg.size()):   # it starts where the other ends
		out.append(town_leg[i])
	return out


## Today's wagons for `host`: the town's stores first, then the depot, each as far as its road is open. A cut begun or
## ended is noted on its mind. The columns that were brought their day's whole ration, code -> true.
static func deliver_day(repo: DataRepository, state: GameState, host: String, foes: SupplyLines.Foes) -> Dictionary[String, bool]:
	var fed: Dictionary[String, bool] = {}
	var road := of(repo, state, host, foes)
	__note_cut(repo, state, host, road)
	if road == null:
		return fed
	var columns := __within_reach(repo, state, host, road.lead)
	var wants: Array = columns.map(func(code: String) -> int: return __wants(repo, state, code))
	var need: int = wants.reduce(func(sum: int, units: int) -> int: return sum + units, 0)
	var came := 0
	if road.town != "" and road.cut_leg != TOWN:
		var loss := __loss(repo, state, road.lead, road.town_leg)
		var stores := state.occupations[road.town].stores
		var sent := mini(__to_send(need, loss), stores)
		if sent > 0:
			Occupation.edit_of(state, road.town).put_stores(stores - sent)
			came = mini(need, __through(sent, loss))
	if came < need and not road.camp_leg.is_empty() and road.cut == null:
		var loss := __loss(repo, state, road.lead, road.route())
		var sent := HostDepots.draw(state, HostMind.parent_of(state, host), __to_send(need - came, loss))
		came += mini(need - came, __through(sent, loss))
	var shares := MilitaryRoster.apportion(wants, came)
	for i in columns.size():
		if int(shares[i]) > 0:
			Regiment.edit_of(state, columns[i]).supplies += int(shares[i])
		var ration := ArmyStores.day_bite(ArmyStores.supply_use(repo, Units.row(repo, columns[i], state), state), state.day)
		if int(shares[i]) >= mini(ration, int(wants[i])):
			fed[columns[i]] = true
	return fed


# --- inside ----------------------------------------------------------------------

## A leg of the road, kept while neither end moves.
static func __leg(repo: DataRepository, state: GameState, from: Vector2, to: Vector2) -> PackedVector2Array:
	if from == to:
		return PackedVector2Array([from])
	var kept := StateCache.of(state, &"host_road")
	var key := [repo.get_instance_id(), from, to]
	if not kept.has(key):
		if kept.size() > 32:
			kept.clear()
		kept[key] = SupplyLines.road_from_px(repo, from, to)
	return kept[key]


## Beyond a cut behind the town nothing comes, so that one is told; else the one before it. A host `in_its_town` has none behind it.
func __find_cut(repo: DataRepository, foes: SupplyLines.Foes, in_its_town: bool) -> void:
	for leg: Array in [[CAMP, camp_leg]] if in_its_town else [[TOWN, town_leg], [CAMP, camp_leg]]:
		var on := SupplyLines.on_road(repo, leg[1], foes)
		if not on.is_empty():
			cut = on[0]
			cut_leg = leg[0]
			return


static func __note_cut(repo: DataRepository, state: GameState, host: String, road: HostRoad) -> void:
	var was := HostMind.of(state, host).cut
	if road == null or road.cut == null:
		if was != null:
			HostMind.edit_of(state, host).road_open()
		return
	var at := MapCoords.pack_to_metres(repo, road.cut.at)
	if was == null or was.at() != at or was.by != road.cut.unit:
		HostMind.edit_of(state, host).road_cut(at, road.cut.unit)


## The crown's garrisons a host has come before, unit -> true: from the day its first column stands there, not from the
## day the siege is laid, or every host would cut its own road as it arrives.
static func __shut_in(repo: DataRepository, state: GameState) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for host: String in state.ai_hosts:
		var mind: HostMind = state.ai_hosts[host]
		if mind.mode in [HostMind.MODE_DEPLOYING, HostMind.MODE_SIEGE] and mind.target_kind == HostMind.KIND_TOWN:
			for code: String in ArmyGround.defenders_of(repo, state, mind.target_id):
				out[code] = true
	return out


static func __within_reach(repo: DataRepository, state: GameState, host: String, to: String) -> Array:
	var at := state.foes[to].at()
	var reach := int(repo.bal("host_ration_reach_m"))
	return ArmySystem.live_regiments(repo, state, host).filter(func(code: String) -> bool:
		return MapCoords.within_m(state.foes[code].at(), at, reach))


## The units the wagons should bring a column today.
static func __wants(repo: DataRepository, state: GameState, code: String) -> int:
	var use := ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	var held := state.foes[code].supplies
	var bite := ArmyStores.day_bite(use, state.day)
	var short := ArmyStores.days_in_hand(held, use) < int(repo.bal("army_start_supply_days"))
	@warning_ignore("integer_division")  # whole units, rounded up
	var load := (bite * int(SupplyLines.RATES.max()) + 999) / 1000 if short else bite
	return clampi(ArmyStores.max_units(repo, use) + bite - held, 0, load)


static func __loss(repo: DataRepository, state: GameState, code: String, leg: PackedVector2Array) -> int:
	return RoadLoss.of(repo, state, code, leg).whole(repo, SupplyLines.road_km(repo, leg))


## The units to load so that `units` come through a road that loses `loss` per mille.
static func __to_send(units: int, loss: int) -> int:
	var keep := maxi(1, 1000 - loss)
	@warning_ignore("integer_division")  # whole units, rounded up
	return (units * 1000 + keep - 1) / keep


static func __through(units: int, loss: int) -> int:
	@warning_ignore("integer_division")  # whole units
	return units * (1000 - loss) / 1000
