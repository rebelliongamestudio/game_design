class_name EnemyAi
extends RefCounted
## The hosts at war with the crown: the raider realm's, and the rebels' (RealmData.revolt).
## A raider's is a row of the pack's raid_hosts.csv: its regiments stand in
## ForceData.foes (never in `regiments`) at the assembly point, and it is
## an EnemyHost with a HostMind (`raise`). Pure and deterministic: no random number, no
## wall-clock; the commander is in the column, so a host's orders take effect
## at once, with no courier.

## _arrival_mode's answer for a host reaching a town another host besieges.
const __ARRIVAL_RETHINK := "RETHINK"
## _arrival_mode's answer for a target the crown no longer holds: drop it and
## choose again the same day (think_day 0), never home for good on that alone.
const _ARRIVAL_LOST := "LOST"

## _should_retreat's answer for a host that lost a battle.
const _BEATEN := "beaten: it lost a battle"
## Its answer for one that has had nothing to eat for `host_empty_days`.
const STARVED := "starved: days on end without food"


## Puts `host` (a DataRepository.raid_hosts row) in the field: a foe for each of
## its UNITS (ArmySystem.host_units), in the same shape as a player unit's state and keyed
## by the unit's code, standing at the host's assembly point (whole metres of
## the pack's measure) with no order — the first unit ON it, the rest spread
## round it on the camp lattice in code order, each clear of the others and of
## whoever stands there already (CampSlots.free_slot; the first too, when the
## point is held; stacked on it when that rule is off) — and the host in ASSEMBLE. A unit leaves its
## camp: a seat it held is emptied and refilled from the camp it left
## (ArmyGround.refill), so no unit of a host holds a town. A regiment the crown
## has met is taken as any other (Sight.meet), but not out of a battle. Run it after the split (the
## roster in `state`).
static func spawn(repo: DataRepository, state: GameState, host: RaidHost) -> void:
	var code := host.host_code
	var start := MapCoords.pack_to_metres(repo, host.start_px)
	var units := ArmySystem.host_units(repo, state, host).filter(func(c: String) -> bool: return Battle.of(state, c) == null)
	var taken := CampSlots.new_taken(repo)
	var all := ArmySystem.roster(repo, state)
	for c: String in all:
		if not c in units:
			ArmyGround.take_unit(repo, state, taken, all[c])
	var first := true
	for unit: String in units:
		var reg := Units.row(repo, unit, state)
		var at := start
		if CampSlots.clearance_on(repo):
			if not first or not CampSlots.is_clear(repo, taken, at, CampSlots.unit_radius(repo, reg)):
				var arm := Units.arm_of(repo, reg)
				at = CampSlots.free_slot(repo, start, arm, taken, "")
				if at == CampSlots.NONE:
					at = CampSlots.free_slot(repo, start, arm, taken, "", true)
				if at == CampSlots.NONE:
					at = start
			CampSlots.take(taken, at, CampSlots.unit_radius(repo, reg))
			first = false
		# Initial rations use the live personnel and actual assembly terrain.
		var opening_reg := reg.clone() as Unit
		var opening_px := MapCoords.metres_to_pack(repo, at)
		opening_reg.x = opening_px.x
		opening_reg.y = opening_px.y
		var st := ArmySystem.starting_state(repo, opening_reg, state)
		st.x_m = at.x
		st.y_m = at.y
		st.dest_x_m = at.x
		st.dest_y_m = at.y
		st.order = ArmySystem.ORDER_STANDBY
		st.camp_town = ""
		st.host = code
		state.force.put_foe(unit, st)
	var towns := state.land.seated.keys()
	towns.sort()
	for town: String in towns:
		if state.land.seated[town] in units:
			state.land.seat_unit(town, "")
			ArmyGround.refill(repo, state, town)
	raise(state, code, EnemyHost.make(EnemyHost.MODE_ASSEMBLE))


## `host`, new under `code`, with a mind that remembers nothing. Every host comes here and goes by `dismiss`, so that
## none is without its mind, and no mind without its host.
static func raise(state: GameState, code: String, host: EnemyHost) -> void:
	state.force.add_host(code, host)
	state.enemy.add_mind(code, HostMind.new())


## The host `code` is no more.
static func dismiss(state: GameState, code: String) -> void:
	state.force.drop_host(code)
	state.enemy.drop_mind(code)


## Raises the hosts whose camp_day is today: their regiments leave their
## quarters and stand at the assembly point. On that day alone, and those of
## the opening day are CampaignFactory's, so a campaign that goes without a
## host (a fixture that cleared them) never gets it back.
static func __muster(repo: DataRepository, state: GameState) -> void:
	if state.absolute_day() <= 1:
		return
	for host in repo.raid_hosts:
		if host.camp_day == state.absolute_day() and not state.force.hosts.has(host.host_code):
			spawn(repo, state, host)


## One day of the hosts' minds, in host-code order, once the hosts whose
## camp_day it is have come to their camp (__muster) and their commanders have
## looked at the battles they are in (EnemyAnswer.look). A host beaten in its camp
## goes home from there, unless it musters. A host
## assembled until its appear_day (the campaign's absolute day, the pack's
## row) sets out on that day's end: ASSEMBLE becomes ADVANCE, unless
## ForeignCourts.keeps_home keeps it home that day; then its mind keeps the
## reason (kept_home) and it stays assembled for good. A host that musters (EnemyMuster)
## also gathers its days first, and again when it has come home or was beaten in its camp, and no host with a depot
## at its camp leaves it while that holds too little (EnemyMuster._is_ready). The guard it leaves there
## (EnemyGarrison._leave_guard) keeps the camp, beaten or not, and never sets out. A host under a truce eats
## its own supplies and does nothing else; the day after its last it is in
## ADVANCE again. A host in the field then
##  1. reserves its day-end meal (an assembling host is fed by its own realm);
##  2. in an EnemyHost.TARGETING mode, turns to RETREAT when _should_retreat gives a reason,
##     else to WITHDRAW once its doctrine's leave_after_days have passed since
##     its appear_day;
##  3. in ADVANCE, once its FIRST column reaches the target (_arrival_mode),
##     starts DEPLOYING, RAIDs, or WITHDRAWs — or, at a town another host
##     already besieges, drops the target to choose again; on half rations
##     (EnemyHost.is_weak) it starts nothing and stands where it is;
##  4. sends every idle column of its own on: those called to a fight for it, an
##     advancing, besieging or raiding host's others for the target, a homeward host's
##     for its start point (a battle halts a column; the host, not a courier, moves it on).
## Who crosses the border, and every change of mode, is told on the bus (HostTold).
## Run it once a day, BEFORE the day's tactical substeps (TickEngine); a column
## that arrives during them is arrival_substep's.
static func step_day(repo: DataRepository, state: GameState) -> void:
	__muster(repo, state)
	EnemyMuster._ensure_depots(repo, state)
	EnemyHostMarch._ensure_deployments(repo, state)
	EnemyAnswer.look(repo, state)
	var today := state.absolute_day()
	for code: String in EnemyHost.host_codes(state):
		if not state.force.hosts.has(code):
			continue   # a guard whose host came home earlier in this loop (EnemyMuster._come_home)
		var record := state.force.host_to_write(code)
		var mode := record.mode
		if EnemyHost.guards_camp(state, code):
			_march_host(repo, state, code)
			EnemyMuster._rest_day(repo, state, code)
			continue
		if mode == EnemyHost.MODE_ASSEMBLE:
			if not EnemyMuster._beaten_in_camp(repo, state, code) and record.kept_home == "" \
					and not EnemyMuster._musters(repo, state, code) and __lost_battle(repo, state, code, ArmySystem.live_regiments(repo, state, code)):
				BattleRetreat.send_host_home(repo, state, code, EnemyHost.MODE_RETREAT, _BEATEN)
				continue
			_march_host(repo, state, code)
			EnemyMuster._rest_day(repo, state, code)
			var row := EnemyHost.row_of(repo, state, code)
			if row == null or today < row.appear_day or record.kept_home != "" or EnemyMuster._gathers(repo, state, code):
				continue
			var kept := ForeignCourts.keeps_home(repo, state, code)
			if kept != "":
				record.keep_home(kept)
				continue
			if EnemyMuster._waits_for_the_main(repo, state, code):
				continue
			EnemyMuster._set_out(repo, state, code)
			state.force.turn_host(code, EnemyHost.MODE_ADVANCE)
			NewsBus.post(repo, state, HostTold.of(HostNews.of(HostNews._ADVANCE, code, today)))
			continue
		if mode in EnemyHost.HOMEWARD and EnemyMuster._come_home(repo, state, code):
			continue
		if mode == EnemyHost.MODE_TRUCE:
			if __truce_holds(state, code):
				state.enemy.mind_to_write(code)._owe_meal(today)
				continue
			mode = EnemyHost.MODE_ADVANCE
			HostIntent.turn(repo, state, code, mode, "the truce is out")
		state.enemy.mind_to_write(code)._owe_meal(today)
		if mode in EnemyHost.TARGETING:
			var why := _should_retreat(repo, state, code, true)
			if why != "":
				BattleRetreat.send_host_home(repo, state, code, EnemyHost.MODE_RETREAT, why)
				continue
			if __overstayed(repo, state, code, today):
				BattleRetreat.send_host_home(repo, state, code, EnemyHost.MODE_WITHDRAW, "its days over the border are done")
				continue
		if mode == EnemyHost.MODE_ADVANCE and record.target_id != "" and not record.is_weak():
			var next := _arrival_mode(repo, state, code)
			if next == __ARRIVAL_RETHINK:
				# another host already besieges it: drop it, choose again, and
				# stand aside today so no column of it fights the town alone
				record.choose_again()
				__stand_aside(repo, state, code)
			elif next == _ARRIVAL_LOST:
				# the crown no longer holds it: choose again today (think_day
				# runs after step_day); home only if nothing else is worth it
				record.choose_again()
			elif next != "":
				HostIntent.turn(repo, state, code, next, __arrival_why(next))
				if next == EnemyHost.MODE_DEPLOYING:
					EnemyHostMarch._start_deployment(repo, state, code)
					SiegeOpening.ensure_for(repo, state, code)
		_march_host(repo, state, code)
		if record.mode == EnemyHost.MODE_DEPLOYING:
			EnemyHostMarch._update_deployment(repo, state, code)
	# a reserve besieging or holding beside a main host that turned home today
	# follows it now, before the day's battles
	HostSieges._follow_main(repo, state)


## Apply physical arrivals after a tactical movement substep. Daily feeding,
## retreat checks and thinking remain in step_day.
static func arrival_substep(repo: DataRepository, state: GameState, march_entries: Dictionary[String, DayColumn] = {}) -> void:
	for code: String in EnemyHost.host_codes(state):
		var record := state.force.host_to_write(code)
		if record.mode == EnemyHost.MODE_ADVANCE and record.target_id != "" and not record.is_weak():
			var next := _arrival_mode(repo, state, code)
			if next == __ARRIVAL_RETHINK:
				record.choose_again()
				__stand_aside(repo, state, code)
			elif next == _ARRIVAL_LOST:
				record.choose_again()
			elif next != "":
				HostIntent.turn(repo, state, code, next, __arrival_why(next))
				if next == EnemyHost.MODE_DEPLOYING:
					# no record here: a slice's work changes no body or personnel, so the
					# militia rises as the day's siege settles (HostSieges.settle_day)
					EnemyHostMarch._start_deployment(repo, state, code)
		var mode := record.mode
		if mode not in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE]:
			continue
		var town := record.target_id
		var occupation := ""
		if mode == EnemyHost.MODE_SIEGE and SiegeSystem.garrison_fit(repo, state, town) == 0:
			occupation = EnemyHostMarch._occupation_column(repo, state, code, MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town))
		for c: String in ArmySystem.live_regiments(repo, state, code):
			if EnemyAnswer.on_its_way(state, c) or EnemyHostMarch._bound_elsewhere(repo, state, c, town):
				continue
			if EnemyHostMarch._station_at_town(repo, state, c, town, occupation) and march_entries.has(c):
				ArmyMarch.retire_column(march_entries[c], state.force.foes[c])
		if mode == EnemyHost.MODE_DEPLOYING:
			EnemyHostMarch._update_deployment(repo, state, code)


## --- choosing -------------------------------------------------------

## A host's decision, told when it turns to WITHDRAW or leaves a raid (HostIntent). A host in ADVANCE
## thinks, and one that raids while the crown besieges a town of its realm: it leaves the
## raid only to relieve that town. A reserve follows the first main host EVERY call: it takes the main
## host's target (WITHDRAWs when the main host goes home, waits while it has
## none). Any other host chooses only when it has no target or ai_think_days
## have passed since its last decision (think_day); between, it keeps its
## target, so the player can read its intent. While the column it measures from
## is held in a battle it puts the choice off: nothing is in that column's reach
## until the battle lets it go. It takes rank's best of its
## candidates, a target another host holds paying the overlap
## (ai_target_overlap_permille, 1000: a ban); with none worth more than 0 it
## WITHDRAWs. On half rations it chooses nothing and does not go home for want of a target. A chosen target sends every column of the host marching for it at
## once (no courier); a withdrawal sends it home.
static func _think(repo: DataRepository, state: GameState, host_code: String) -> void:
	if not state.force.hosts.has(host_code):
		return
	var record := state.force.host_to_write(host_code)
	var raiding := record.mode == EnemyHost.MODE_RAID
	if not (record.mode == EnemyHost.MODE_ADVANCE or (raiding and not EnemyRelief._besieged(repo, state, host_code).is_empty())):
		return
	var today := state.absolute_day()
	var pick: Dictionary = {}
	var why := "nothing within reach is worth taking"
	if EnemyHost.role_of(repo, state, host_code) == RaidHost.ROLE_RESERVE:
		var lead := __main_mind(repo, state)
		if lead == null:
			return                # no main host out yet: the reserve waits
		if lead.mode in EnemyHost.HOMEWARD:
			why = "the main host is going home"
		elif lead.target_id == "" or record.is_weak():
			return
		else:
			pick = {"kind": lead.target_kind, "id": lead.target_id}
		record.think_on(today)
	else:
		if record.is_weak() or record.target_id != "" and today - record.think_day < int(repo.bal("ai_think_days")):
			return
		if not Battle.may_withdraw(state, EnemyTargets._anchor_of(repo, state, host_code)):
			return
		record.think_on(today)
		pick = EnemyTargets._choose_target(repo, state, host_code)
	if raiding:
		if String(pick.get("kind", "")) != EnemyHost.KIND_RELIEF:
			return
		HostIntent.turn(repo, state, host_code, EnemyHost.MODE_ADVANCE, "goes to relieve a town")
	if pick.is_empty():
		record.aim("", "")
		HostIntent.turn(repo, state, host_code, EnemyHost.MODE_WITHDRAW, why)
	else:
		record.aim(String(pick["kind"]), String(pick["id"]))
	_march_host(repo, state, host_code)


## Every host's decision of the day: the hosts with targets of their own in
## code order, one that holds a town deciding whether to go on from it
## (EnemyGarrison._move_on), then the reserves, so a reserve follows today's main target.
## The day itself takes the hosts one a part, by the same two (TickEngine.__think_next).
static func _think_day(repo: DataRepository, state: GameState) -> void:
	for h in thinkers(repo, state):
		decide(repo, state, h)


## The hosts that decide today, in the order in which they do (_think_day).
static func thinkers(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	var reserves: Array[String] = []
	for h: String in EnemyHost.host_codes(state):
		(reserves if EnemyHost.role_of(repo, state, h) == RaidHost.ROLE_RESERVE else out).append(h)
	return out + reserves


## One host's decision of the day.
static func decide(repo: DataRepository, state: GameState, host_code: String) -> void:
	if state.force.hosts.has(host_code) and state.force.hosts[host_code].mode == EnemyHost.MODE_HOLD \
			and EnemyHost.role_of(repo, state, host_code) != RaidHost.ROLE_RESERVE:
		EnemyGarrison._move_on(repo, state, host_code)
	else:
		_think(repo, state, host_code)


## --- the warnings -----------------------------------------------

## The letters the crown hears of the hosts TODAY, for TickEngine to file: the
## border rumour (SightLetters.raid_rumour) of each wave, about the host that
## opens it (Sight.rumoured_host). Today only, so it comes once a wave. The spy's count
## of a column near his point is SpySystem's (foe facts).
static func warnings(repo: DataRepository, state: GameState) -> Array[Missive]:
	var first := Sight.rumoured_host(repo, state)
	if first == "":
		return []
	return [SightLetters.raid_rumour(repo, state, EnemyHost.home_m(repo, state, first))]


## --- engage and retreat ---------------------------------------------------


## Why the host turns for home, "" when it holds on: it was beaten
## (__lost_battle; one column that broke in a battle still going on, or one its
## side won, or a fight lost by a small part of it, is no reason); its live columns' mean
## morale below the doctrine's retreat_morale; or it is out of food: a host that lives off a road
## (HostRoad) when it has had none for host_empty_days on end (HostHunger), a foray, which has nothing behind it, as
## soon as its hungriest live column's days in hand (ArmyStores.days_in_hand) are below ai_retreat_supply_days.
static func _should_retreat(repo: DataRepository, state: GameState, host_code: String, after_meal := false) -> String:
	var live := ArmySystem.live_regiments(repo, state, host_code)
	if __lost_battle(repo, state, host_code, live):
		return _BEATEN
	if live.is_empty():
		return ""
	var morale := ArmyStores.mean_morale(repo, state, host_code)
	var floor_morale := EnemyHost.doctrine_of(repo, state, host_code).retreat_morale
	if morale < floor_morale:
		return "morale %d below %d" % [morale, floor_morale]
	if HostRoad.has_one(repo, state, host_code):
		return STARVED if state.enemy.mind_of(host_code).empty_days >= int(repo.bal("host_empty_days")) else ""
	var least := ArmyStores.least_days(repo, state, host_code, after_meal)
	var floor_days := int(repo.bal("ai_retreat_supply_days"))
	if least < floor_days:
		return "supplies for %d days, below %d" % [least, floor_days]
	return ""


## Whether the host is beaten: it left the crown a field (`field_lost_day`, HostMemory) or its side is
## routed in a battle not over yet, with enough of its men in it (EnemyAnswer.beaten_by), or every
## one of its `live` columns is falling back.
static func __lost_battle(repo: DataRepository, state: GameState, host_code: String, live: Array) -> bool:
	var record := EnemyHost.of(state, host_code)
	if record != null and state.enemy.mind_of(host_code).field_lost_day >= 0:
		return true
	var own := func(c: String) -> bool: return state.force.foes.has(c) and state.force.foes[c].host == host_code
	for battle: Battle in Battle.all(state):
		if battle.flight.routed_side != "" and battle.side(battle.flight.routed_side).units.any(own) \
				and EnemyAnswer.beaten_by(repo, state, host_code, battle.id, battle.side(battle.flight.routed_side).units.filter(own)):
			return true
	return not live.is_empty() and live.all(func(c: String) -> bool:
		return state.force.foes[c].tie.disengaging == 1)


## Whether the crown has beaten a host of `roles`: it lost a battle that sent it
## home (`field_lost_day`, HostMemory), or a column of it gave itself up.
static func beaten(repo: DataRepository, state: GameState, roles: String) -> bool:
	for h: String in EnemyHost.hosts_in(repo, state, roles):
		if state.enemy.minds[h].field_lost_day >= 0 or EnemyHost.regiments_of(state, h).any(
				func(c: String) -> bool: return state.force.foes[c].tie.captured):
			return true
	return false


## The plunder the hosts of `roles` carry, whole gold.
static func plunder_of(repo: DataRepository, state: GameState, roles: String) -> int:
	var gold := 0
	for h: String in EnemyHost.hosts_in(repo, state, roles):
		gold += state.force.hosts[h].plunder
	return gold


## Whether a host has been over the border its doctrine's leave_after_days
## (0: it never leaves on that account).
static func __overstayed(repo: DataRepository, state: GameState, host_code: String, today: int) -> bool:
	var days := EnemyHost.doctrine_of(repo, state, host_code).leave_after_days
	var row := EnemyHost.row_of(repo, state, host_code)
	return days > 0 and row != null and today >= row.appear_day + days


## --- arrival --------------------------------------------------------------

## What an ADVANCING host does now, "" for nothing new. Nothing while any of
## its live columns is in a battle (the battle decides first). At a town a
## player regiment GARRISONS (ArmyGround.garrison_town): once its FIRST live
## column touches the town as a battle would (within battle_contact_km of a
## garrisoning regiment or of the town's point, or within the town's reach) →
## DEPLOYING, so BattleSystem holds off an isolated assault while the
## other columns come up (a reserve deploys beside its main host so) — or, for a
## NON-reserve host, __ARRIVAL_RETHINK when another non-reserve host already
## besieges that town (no second siege). Else, once its first live
## column stands within battle_contact_km of the target's point: the player no
## longer holds the target → _ARRIVAL_LOST (choose again); a player regiment it sees stands at the
## target → nothing (contact fights it); else a town with no garrison →
## DEPLOYING (its militia defends it) and an open manor → RAID. A host that
## turns DEPLOYING in the morning's step opens the town's record at once
## (SiegeOpening.ensure_for); one that arrives in a body-day slice opens it as
## the day's siege settles, before any assault or fall.
static func _arrival_mode(repo: DataRepository, state: GameState, host_code: String) -> String:
	var record := EnemyHost.of(state, host_code)
	var kind := record.target_kind
	var id := record.target_id
	var live := ArmySystem.live_regiments(repo, state, host_code)
	if id == "" or live.is_empty():
		return ""
	for c: String in live:
		if Battle.of(state, c) != null:
			return ""
	if kind == EnemyHost.KIND_RELIEF:   # it meets the besiegers on its way: nothing is left to do but the end
		return "" if SiegeSystem.target_held(repo, state, kind, id) else _ARRIVAL_LOST
	var at := MapManors.target_point_m(repo, kind, id)
	var reach := int(round(repo.bal("battle_contact_km") * 1000.0))
	if kind == EnemyHost.KIND_TOWN:
		var garrison := ArmyGround.garrison_of(repo, state, id)
		if not garrison.is_empty():
			var town_m := int(round(CampSlots.town_reach_m(repo, id)))
			for c: String in live:
				var here := Units.at_m(repo, state, c)
				var touches := MapCoords.within_m(here, at, maxi(reach, town_m))
				for p: String in garrison:
					touches = touches or MapCoords.within_m(here, Units.at_m(repo, state, p), reach)
				if touches:
					if EnemyHost.role_of(repo, state, host_code) != RaidHost.ROLE_RESERVE and __besieged_by_another(repo, state, host_code, id):
						return __ARRIVAL_RETHINK
					return EnemyHost.MODE_DEPLOYING
			return ""
	var come := false
	for c: String in live:
		come = come or MapCoords.within_m(Units.at_m(repo, state, c), at, reach)
	if not come:
		return ""
	if not SiegeSystem.target_held(repo, state, kind, id):
		return _ARRIVAL_LOST
	if not EnemyTargets._defenders_of(repo, state, kind, id, Sight.seen_by_host(repo, state, host_code)).is_empty():
		return ""
	if kind == EnemyHost.KIND_TOWN:
		# an empty town is besieged, its militia raised
		if EnemyHost.role_of(repo, state, host_code) != RaidHost.ROLE_RESERVE and __besieged_by_another(repo, state, host_code, id):
			return __ARRIVAL_RETHINK
		return EnemyHost.MODE_DEPLOYING
	return EnemyHost.MODE_RAID


## --- inside ------------------------------------------------------------------------


## The first main host's record (code order), null when none is out of ASSEMBLE. Read only.
static func __main_mind(repo: DataRepository, state: GameState) -> EnemyHost:
	return EnemyHost.of(state, EnemyHost.main_host(repo, state))


## Whether a day of the host's truce is left: the last its columns were let go for.
static func __truce_holds(state: GameState, host_code: String) -> bool:
	return EnemyHost.regiments_of(state, host_code).any(func(c: String) -> bool:
		return state.force.foes[c].tie.let_go_until >= state.absolute_day())


## Halts every live column of the host that is in no battle where it stands
## (order garrison, destination its own place), but those that are `away` on orders of their own.
static func __halt(repo: DataRepository, state: GameState, host_code: String,
		away: Dictionary[String, Vector2i] = {}) -> Array[String]:
	var halted: Array[String] = []
	for c: String in ArmySystem.live_regiments(repo, state, host_code):
		if Battle.of(state, c) != null or state.force.foes[c].tie.disengaging == 1 or away.has(c):
			continue
		var e := Regiment.edit_of(state, c)
		e.order = ArmySystem.ORDER_GARRISON
		e.dest_x_m = e.x_m
		e.dest_y_m = e.y_m
		halted.append(c)
	return halted


## The host halts (__halt), out of contact for the rest of today (`disengaged_until` = today, the pause's last day,
## never shortening a longer pause): one that found its town besieged by another stands aside while it chooses again.
static func __stand_aside(repo: DataRepository, state: GameState, host_code: String) -> void:
	for c in __halt(repo, state, host_code):
		var tie := Regiment.edit_of(state, c).tie
		tie.disengaged_until = maxi(tie.disengaged_until, state.absolute_day())


## True when a non-reserve host other than `host_code` sits in SIEGE at `town`.
static func __besieged_by_another(repo: DataRepository, state: GameState, host_code: String, town: String) -> bool:
	for h: String in EnemyHost.host_codes(state):
		if h == host_code or EnemyHost.role_of(repo, state, h) == RaidHost.ROLE_RESERVE:
			continue
		var m := EnemyHost.of(state, h)
		if m.mode in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE] and m.target_kind == EnemyHost.KIND_TOWN and m.target_id == town:
			return true
	return false


static func __arrival_why(mode: String) -> String:
	match mode:
		EnemyHost.MODE_DEPLOYING:
			return "first column arrived; remaining columns are deploying"
		EnemyHost.MODE_SIEGE:
			return "leading columns deployed at the town"
		EnemyHost.MODE_RAID:
			return "reached an undefended target"
	return "the target is no longer the enemy's"


## Sends the columns called to a fight there (EnemyAnswer.called), those on an errand on it (HostErrands), and the
## host's others where its mode wants them: ADVANCE, DEPLOYING, SIEGE and RAID for its target (the columns behind the first
## come up), RETREAT / WITHDRAW home (BattleRetreat.march_host_home), ASSEMBLE and HOLD back to the
## camp or the town a fight drew them from; any other mode, or ADVANCE with no target,
## leaves them. A host on half rations that was on its way to a target halts instead. A column in a battle is never ordered (an order would take it
## out of the fight); one with no fit man cannot move; one already there stays.
static func _march_host(repo: DataRepository, state: GameState, host_code: String) -> void:
	var record := EnemyHost.of(state, host_code)
	var mode := record.mode
	if mode in EnemyHost.HOMEWARD:
		BattleRetreat.march_host_home(repo, state, host_code)
		return
	var to := Vector2i.ZERO
	var stays := mode in [EnemyHost.MODE_ASSEMBLE, EnemyHost.MODE_HOLD]
	# a guard stands where it keeps the fire off (CampBurning), the rest anywhere in the camps round the place
	var near := int(repo.bal("camp_burn_reach_m" if EnemyHost.guards_camp(state, host_code) else "army_spread_reach_m"))
	var called := EnemyAnswer.called(repo, state, host_code)
	for c in called:
		CampSystem.aim_with_camp_gate(repo, state, c, called[c])
	var away := called.duplicate()
	var errands := HostErrands._of_day(repo, state, host_code)
	for c in errands:
		if not called.has(c):
			away[c] = errands[c]
			if not HostErrands._is_there(repo, state, c, errands[c]) and not ArmyRoute.stands_halted(repo, state, c, state.force.foes[c], errands[c]):
				CampSystem.aim_with_camp_gate(repo, state, c, errands[c])
	if mode == EnemyHost.MODE_ASSEMBLE:
		to = EnemyHost.home_m(repo, state, host_code)
	elif mode == EnemyHost.MODE_ADVANCE and record.is_weak():
		__halt(repo, state, host_code, away)
		return
	elif mode in EnemyHost.TARGETING and record.target_id != "":
		to = EnemyRelief._point_m(repo, state, host_code, record.target_id) if record.target_kind == EnemyHost.KIND_RELIEF \
			else MapManors.target_point_m(repo, record.target_kind, record.target_id)
	else:
		return
	var occupation := ""
	if mode == EnemyHost.MODE_SIEGE and SiegeSystem.garrison_fit(repo, state, record.target_id) == 0:
		occupation = EnemyHostMarch._occupation_column(repo, state, host_code, to)
	for c: String in ArmySystem.live_regiments(repo, state, host_code):
		var e: Regiment = state.force.foes[c]
		if Battle.of(state, c) != null or away.has(c):
			continue
		if e.tie.disengaging == 1:
			continue
		if stays and e.order != ArmySystem.ORDER_MARCH and MapCoords.within_m(e.at(), to, near):
			continue
		if c == occupation and BattleContacts.town_contact(repo, state, record.target_id, c) == "":
			CampSystem.aim_with_camp_gate(repo, state, c, to)
			continue
		if mode in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE] and EnemyHostMarch._station_at_town(repo, state, c, record.target_id, occupation):
			continue
		if e.x_m == to.x and e.y_m == to.y:
			continue
		if ArmyRoute.stands_halted(repo, state, c, e, to):
			continue      # a standoff before the crown (or a slot round the target) holds while its aim does
		# round ground it cannot climb, as the crown's columns go (MarchPath)
		CampSystem.aim_with_camp_gate(repo, state, c, to)
