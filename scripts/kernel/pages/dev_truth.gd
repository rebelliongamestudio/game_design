class_name DevTruth
extends RefCounted
## What DEV MODE writes beside what the king knows (DevMode): how a faction really stands, the mind of an
## enemy host, a house's purse, a town's food, what a person is, where the armies of others stand. Each
## answers with nothing while DEV MODE is off. Read only, and never part of what a save holds: what the
## king knows (Intel, FactionCourse.known_log, …) stays what it is, for the kernel writes letters and
## reasons by it.

## The code of a truth on a card (data/screens/ui/fact_card_sections.csv, `truth`).
const FACT := "dev_truth"


## One line of a faction's log, and whether the king knows of it.
class LogLine extends RefCounted:
	var row: Faction.Line
	var known := true

	func _init(p_row: Faction.Line, p_known: bool) -> void:
		row = p_row
		known = p_known

	func said() -> Dictionary:
		var line := FactionCards.log_line(row)
		return line if known else Msg.make("dev.unknown_to_the_king", {"said": line})


## The regiments of one host, or of one realm, that stand together.
class Army extends RefCounted:
	var whose := ""            ## a host's code, or a realm's
	var at := Vector2i.ZERO    ## whole metres
	var men := 0
	var said: Dictionary = {}


static func say_on(card: FactCard, lines: Array[Dictionary]) -> void:
	for line in lines:
		card.say(FACT, line)


# --- Factions ----------------------------------------------------------------------

## A faction's log, oldest first: the lines the king knows of, in DEV MODE every line.
static func log_of(repo: DataRepository, state: GameState, faction: String) -> Array[LogLine]:
	var out: Array[LogLine] = []
	var known := FactionCourse.known_log(repo, state, faction)
	for row: Faction.Line in state.realm.factions[faction].log if DevMode.on else known:
		out.append(LogLine.new(row, row in known))
	return out


## The stage it stands at beside the one the king was told of, its strength in figures and what the
## next stage takes.
static func of_faction(repo: DataRepository, state: GameState, faction: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DevMode.on or not repo.factions.has(faction) or not FactionSystem.stands(state, faction):
		return out
	var f := state.realm.factions[faction]
	var at := repo.faction_stages[f.stage]
	out.append(Msg.make("dev.faction.stage", {"stage_name": at.named(), "date": Calendar.month(f.stage_tick),
		"told_name": repo.faction_stages[f.told].named() if f.told != "" else Msg.make("dev.faction.untold")}))
	@warning_ignore("integer_division")  # whole percent
	var cohesion := FactionCourse.cohesion_of(repo, state, f) / 10
	out.append(Msg.make("dev.faction.power", {"power": __points(FactionCourse.power_of(repo, state, faction)),
		"seen": __points(FactionCourse.known_power(repo, state, faction)), "cohesion": cohesion, "least": at.least_power}))
	var next := FactionSystem.stage_after(repo, faction, f.stage)
	if next != null:
		out.append(Msg.make("dev.faction.next", {"stage_name": next.named(), "needed": next.least_power,
			"date": Calendar.month(maxi(f.stage_tick + at.least_ticks, state.tick + 1))}))
	return out


## Every member's commitment and where it is heading, those the king does not see among them.
static func of_members(repo: DataRepository, state: GameState, faction: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DevMode.on or not repo.factions.has(faction) or not FactionSystem.stands(state, faction):
		return out
	var f := state.realm.factions[faction]
	for who in f.member_ids():
		var said := Msg.make("dev.faction.member", {"character": who, "commitment": f.members[who].commitment,
			"resolve": FactionSystem.resolve_of(state, who, FactionSystem.leader_of(repo, state, faction))})
		out.append(Msg.make("dev.unknown_to_the_king", {"said": said}) if f.members[who].hidden else said)
	return out


## Of a story of the chapter: how its faction really stands, and the ends whose months are running.
static func of_story(repo: DataRepository, state: GameState, arc: String) -> Array[Dictionary]:
	var out := of_faction(repo, state, arc)
	var story := ChapterArc.of(state, arc)
	if not DevMode.on or story == null or story.outcome != "":
		return out
	var held := story.months_held
	for rule in ChapterArcs.rules_of(repo, arc):
		if held.has(rule.outcome):
			out.append(Msg.make("dev.story.held", {"end_name": Msg.make("chronicle.end." + rule.outcome),
				"held": held[rule.outcome], "of": rule.run_months}))
	return out


## Hundredths of a point, as the tables count strength.
static func __points(hundredths: int) -> String:
	return "%.1f" % (hundredths / 100.0)


# --- The enemy ---------------------------------------------------------------------

## The mind of the host that the foe `code` marches with: what it is about, what it wants and why,
## what it waits for and what would turn it home.
static func of_host(repo: DataRepository, state: GameState, code: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var host := state.force.foes[code].host if DevMode.on and state != null and state.force.foes.has(code) else ""
	var record := EnemyHost.of(state, host) if host != "" else null
	if record == null:
		return out
	out.append(Msg.make("dev.host.mode", {"host_name": SiegeSystem.host_label(repo, state, host), "mode_name": mode_word(record.mode)}))
	if record.target_id != "" and record.mode in EnemyHost.TARGETING:
		out.append(__target(repo, state, host, record))
	out.append_array(__waits_for(repo, state, host, record))
	if HostDepots.has_one(repo, state, host):
		out.append(Msg.make("dev.host.food", {"depot": HostDepots.days_left(repo, state, host), "days": HostHunger.days_of(repo, state, host)}))
	var cut_by := HostMemory.road_cut_by(state, host)
	if cut_by != "":
		out.append(Msg.make("dev.host.road_cut", {"regiment": cut_by}))
	out.append_array(__turns_home(repo, state, host, record))
	if record.plunder > 0:
		out.append(Msg.make("dev.host.plunder", {"gold": Msg.grouped(record.plunder)}))
	return out


static func mode_word(mode: String) -> Dictionary:
	return Msg.make("dev.mode." + mode.to_lower())


## What it goes for, and what that is worth to it as things stand today (EnemyTargets._score).
static func __target(repo: DataRepository, state: GameState, host: String, record: EnemyHost) -> Dictionary:
	var place := Msg.make("dev.place.town", {"town": record.target_id}) if record.target_kind in EnemyHost.AT_TOWNS \
		else Msg.make("dev.place.manor", {"manor": record.target_id})
	var worth := EnemyTargets.weigh_target(repo, state, host)
	if worth.is_empty():
		return Msg.make("dev.host.target", {"place_name": place})
	return Msg.make("dev.host.target_worth", {"place_name": place, "score": int(worth["score"]), "value": int(worth["value"]),
		"days": int(worth["distance_days"]), "defence": int(worth["defence"])})


static func __waits_for(repo: DataRepository, state: GameState, host: String, record: EnemyHost) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match record.mode:
		EnemyHost.MODE_ASSEMBLE:
			if record.kept_home != "":
				out.append(Msg.make("dev.kept_home." + record.kept_home))
			elif EnemyHost.row_of(repo, state, host) != null and not EnemyHost.guards_camp(state, host):
				out.append(Msg.make("dev.host.sets_out", {"date": Calendar.date_of_day(HostDepots.sets_out_on(repo, state, host))}))
		EnemyHost.MODE_ADVANCE:
			out.append(Msg.make("dev.host.looks_again", {"date": Calendar.date_of_day(maxi(state.absolute_day(),
				record.think_day + int(repo.bal("ai_think_days"))))}))
		EnemyHost.MODE_SIEGE:
			out.append_array(__storm(repo, state, host, record))
		EnemyHost.MODE_HOLD:
			var held := SiegeSystem.occupation_of_host(state, host)
			var stays := EnemyHost.doctrine_of(repo, state, host).hold_days
			if held != null and stays > 0 and not EnemyGarrison.is_garrison(state, host):
				out.append(Msg.make("dev.host.moves_on", {"date": Calendar.date_of_day(maxi(state.absolute_day(), held.day + stays))}))
		EnemyHost.MODE_TRUCE:
			var until := state.absolute_day()
			for column: String in EnemyHost.regiments_of(state, host):
				until = maxi(until, state.force.foes[column].tie.let_go_until)
			out.append(Msg.make("dev.host.truce", {"date": Calendar.date_of_day(until)}))
	return out


## When it storms (SiegeStorm._wanted).
static func __storm(repo: DataRepository, state: GameState, host: String, record: EnemyHost) -> Array[Dictionary]:
	var id := Siege.of_town(state, record.target_id)
	var rec := Siege.by_id(state, id)
	if rec == null:
		return []
	if not SiegeStorm.possible(repo, state, rec):
		return [Msg.make("dev.host.no_way_in")]
	if not SiegeStorm.has_food(repo, state, id):
		return [Msg.make("dev.host.no_food")]
	var doctrine := EnemyHost.doctrine_of(repo, state, host)
	@warning_ignore("integer_division")  # whole percent
	return [Msg.make("dev.host.storms", {"rest": doctrine.storm_rest_days, "gone": rec.quiet_days,
		"odds": SiegeStorm.odds(repo, state, id) / 10, "needed": doctrine.storm_odds_permille / 10})]


## What sent it home, or what would (EnemyAi._should_retreat, and the days its doctrine gives it).
static func __turns_home(repo: DataRepository, state: GameState, host: String, record: EnemyHost) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var lost_day := HostMemory.beaten_on(state, host)
	if lost_day >= 0:
		out.append(Msg.make("dev.host.beaten", {"date": Calendar.date_of_day(lost_day)}))
	if not record.mode in EnemyHost.TARGETING or ArmySystem.live_regiments(repo, state, host).is_empty():
		return out
	var doctrine := EnemyHost.doctrine_of(repo, state, host)
	var morale := {"morale": ArmyStores.mean_morale(repo, state, host), "least": doctrine.retreat_morale}
	if HostRoad.has_one(repo, state, host):
		out.append(Msg.make("dev.host.turns_home_starved", morale.merged({"most": int(repo.bal("host_empty_days")), "empty": HostMemory.days_without_food(state, host)})))
	else:
		out.append(Msg.make("dev.host.turns_home", morale.merged({"days": ArmyStores.least_days(repo, state, host),
			"least_days": int(repo.bal("ai_retreat_supply_days"))})))
	var row := EnemyHost.row_of(repo, state, host)
	if doctrine.leave_after_days > 0 and row != null:
		out.append(Msg.make("dev.host.leaves", {"date": Calendar.date_of_day(row.appear_day + doctrine.leave_after_days)}))
	return out


## The armies that are not the crown's: the regiments of one host, or of one realm, that stand within a
## camp's reach of each other are one. In the roster's order.
static func armies_of_others(repo: DataRepository, state: GameState) -> Array[Army]:
	var out: Array[Army] = []
	if not DevMode.on:
		return out
	var crown := repo.resolve_realm("player_realm")
	var together := int(repo.bal("army_spread_reach_m"))
	for unit: Unit in ArmySystem.roster(repo, state).values():
		var code := unit.regiment_code
		var men := ArmySystem.living_count(repo, state, code)
		if unit.kingdom_code == crown and not Units.is_foe(state, code) or men <= 0:
			continue
		var foe: Regiment = state.force.foes.get(code)
		var whose := foe.host if foe != null and foe.host != "" else unit.kingdom_code
		var at := Units.at_m(repo, state, code)
		var found := out.find_custom(func(army: Army) -> bool:
			return army.whose == whose and MapCoords.within_m(army.at, at, together))
		var army := out[found] if found >= 0 else Army.new()
		if found < 0:
			army.whose = whose
			army.at = at
			out.append(army)
		army.men += men
	for army in out:
		var record := EnemyHost.of(state, army.whose)
		army.said = Msg.make("dev.war.army", {"army_name": repo.realm_named(army.whose), "men": Msg.grouped(army.men)}) if record == null \
			else Msg.make("dev.war.host", {"army_name": SiegeSystem.host_label(repo, state, army.whose),
				"men": Msg.grouped(army.men), "mode_name": mode_word(record.mode)})
	return out


# --- The realm's people and places --------------------------------------------------

## Of a regiment of the crown's: that the king has yet to hear how its last battle went.
static func of_regiment(repo: DataRepository, state: GameState, code: String) -> Array[Dictionary]:
	if DevMode.on and state != null and state.force.regiments.has(code) and BattleReports.word_is_on_its_way(repo, state, code):
		return [Msg.make("dev.regiment.no_word")]
	return []


static func of_house(state: GameState, family: String) -> Array[Dictionary]:
	if not DevMode.on:
		return []
	return [Msg.make("dev.house.purse", {"gold": Msg.grouped(HouseContract.purse_of(state, family))})]


## The food left in a besieged town that is not the crown's (its own towns' cards say theirs).
static func of_town(repo: DataRepository, state: GameState, town: String) -> Array[Dictionary]:
	var rec := Siege.at_town(state, town) if DevMode.on and state != null else null
	if rec == null or not rec.has_blockade() or TownStores.is_realm_town(repo, state, town):
		return []
	return [Msg.make("dev.town.food", {"units": Msg.grouped(rec.stores), "need": Msg.grouped(SiegeBlockade.need(repo, state, town))})]


## What a person keeps to himself: his loyalty and ambition, and what he has taken off the flows he runs
## that no audit has found.
static func of_person(state: GameState, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DevMode.on or not state.people.characters.has(who):
		return out
	var is_so := (state.people.characters[who] as Character).attributes
	out.append(Msg.make("dev.person.mind", {"loyalty": int(is_so.get("loyalty", 0)), "ambition": int(is_so.get("ambition", 0))}))
	var flows: Array = state.realm.skims[who].by_flow.keys() if state.realm.skims.has(who) else []
	flows.sort()
	for flow: String in flows:
		if Governance.skimmed_on(state, who, flow) > 0:
			out.append(Msg.make("dev.person.skims", {"flow": flow, "gold": Msg.grouped(Governance.skimmed_on(state, who, flow))}))
	return out
