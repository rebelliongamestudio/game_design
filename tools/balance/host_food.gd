extends SceneTree
## What the enemy's supply rules are weighed by: a host living off a camp depot over a road that the
## crown's regiments within supply_cut_reach_m of it cut, and off the stores of a town it takes.
## A row for each camp of a main or reserve host and each of the crown's towns the enemy could take
## from there (EnemyTargets._gather: within ai_target_reach_km, held by the crown, not stripped bare):
##   need       supply units the host's whole army eats in a month where it stands now
##   inflow     units the manors a capture takes (SiegeSystem._taken_cells) make in a month
##   km, loss   the road from the camp to the town, and what is lost on it, per mille
##   garrisons  the crown's regiments beside that road, the town's own left out: a besieger shuts them in
##   days       the march from the camp to the town, as the enemy counts it
##   worth      the enemy's score of the town weighed from the camp, with no other host's claim on it
##   reachable  whether the enemy could choose it: days within the host's supply horizon, which is
##              EnemyTargets._supply_reach_days of the host fresh in its camp (the days in hand of its
##              hungriest column less ai_retreat_supply_days and ai_supply_margin_days)
##   stock      units in the town's stores now, all pools
## days and worth are EnemyTargets.weigh_target's. A host's rows stand with the towns in reach first and
## those out of reach after them, each group in the order of its worth, the most wanted first; ties by
## town code. A host with nobody left to feed has none.
##
##   Godot --headless --path . -s tools/balance/host_food.gd -- [--seed 11] [--months 1,13,17,23]
##
## The reign is played on from its opening with nobody giving orders and measured on the first day of each
## month asked for: 1 is the first spring, 13 the second (the muster), 17 high summer, 23 winter, the
## invasion over the border. It prints Markdown.

const SEED := "11"
const MONTHS := "1,13,17,23"

## What the program ends with; a script error on the way leaves it at 1.
var __code := 1


## _initialize has played everything or broken off: either way the program ends here.
func _process(_delta: float) -> bool:
	quit(__code)
	return true


func _initialize() -> void:
	var repo := DataRepository.load_all("res://data")
	if repo == null:
		printerr("host_food: ", DataRepository.last_error)
		return
	var state := CampaignFactory.new_campaign(repo, int(__arg("--seed", SEED)))
	if state == null:
		printerr("host_food: ", CampaignFactory.last_error)
		return
	var engine := TickEngine.new(repo)
	engine.advance(state)
	var months: Array = Array(__arg("--months", MONTHS).split(",", false)).map(
		func(month: String) -> int: return int(month))
	months.sort()
	for month: int in months:
		if not __play_to(repo, engine, state, month):
			return
		__print(state, rows(repo, state))
	__code = 0


## One row for each camp of a main or reserve host and each town of the crown the enemy could take from
## it: {host, town, need, inflow, km, loss_permille, garrisons, days, horizon, reachable, worth, stock},
## `horizon` the host's supply horizon in march days. `state` is only read.
static func rows(repo: DataRepository, state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for host: RaidHost in repo.raid_hosts:
		if not host.role in RaidHost.INVASION.split("|"):
			continue
		var units := ArmySystem.host_units(repo, state, host)
		var need := __need(repo, state, units)
		if need <= 0:
			continue
		var camp := __at_camp(repo, state, host)
		var horizon := EnemyTargets._supply_reach_days(repo, camp, host.host_code)
		var found: Array[Dictionary] = []
		for target: Dictionary in EnemyTargets._gather(repo, camp, host.host_code):
			if String(target["kind"]) != EnemyHost.KIND_TOWN:
				continue
			var town := String(target["id"])
			var route := SupplyLines.road_between_px(repo, town, host.start_px)
			var km := SupplyLines.road_km(repo, route)
			var weighed := __weigh(repo, camp, host.host_code, town)
			var days := int(weighed["distance_days"])
			found.append({"host": host.host_code, "town": town, "need": need,
				"inflow": __inflow(repo, state, town), "km": km,
				"loss_permille": RoadLoss.of(repo, state, String(units[0]), route).whole(repo, km),
				"garrisons": __beside_road(repo, state, route, town),
				"days": days, "horizon": horizon, "reachable": days >= 0 and days <= horizon,
				"worth": int(weighed["score"]),
				"stock": TownStores.stock_of(state, town).total()})
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["reachable"] != b["reachable"]:
				return a["reachable"]
			if int(a["worth"]) != int(b["worth"]):
				return int(a["worth"]) > int(b["worth"])
			return String(a["town"]) < String(b["town"]))
		out.append_array(found)
	return out


## A copy of `state` in which the host stands fresh in its camp with no battle on, whether it has come
## there yet or has long marched, and no other host claims a target: the enemy weighs a town from there.
static func __at_camp(repo: DataRepository, state: GameState, host: RaidHost) -> GameState:
	var camp := state.copy()
	Battle.take_off(camp, Battle.ids(camp))
	for code: String in ArmySystem.host_units(repo, state, host):
		camp.force.foes.erase(code)
	EnemyAi.spawn(repo, camp, host)
	for other: String in EnemyHost.host_codes(camp):
		if other != host.host_code and EnemyHost.of(camp, other).target_id != "":
			camp.force.host_to_write(other).target_id = ""
	return camp


## The enemy's candidate for `town`, with its distance_days and its score, for a host standing in
## `camp` (EnemyTargets.weigh_target, which weighs the target of the host's mind).
static func __weigh(repo: DataRepository, camp: GameState, host: String, town: String) -> Dictionary:
	var record := camp.force.host_to_write(host)
	record.target_kind = EnemyHost.KIND_TOWN
	record.target_id = town
	return EnemyTargets.weigh_target(repo, camp, host)


static func __need(repo: DataRepository, state: GameState, units: Array) -> int:
	var out := 0
	for code: String in units:
		out += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return out


static func __inflow(repo: DataRepository, state: GameState, town: String) -> int:
	var lines := RealmEconomy.lines_table(repo, state, SiegeSystem._taken_cells(repo, state, town))
	var gold := 0
	for cell: int in lines:
		gold += int(lines[cell]["strategic"])
	return gold * TownStores.units_per_gold(repo)


## The crown's regiments with men fit to fight within supply_cut_reach_m of `route`, those that defend
## `town` left out.
static func __beside_road(repo: DataRepository, state: GameState, route: PackedVector2Array, town: String) -> int:
	var own := ArmyGround.defenders_of(repo, state, town)
	var crown := SupplyLines.Foes.new()   # to the enemy's road, the crown's men are the foes
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for code: String in codes:
		if not code in own and Units.can_fight(repo, state, code):
			crown.regiments.append([Units.position_of(repo, state, Units.row(repo, code, state)),
				Units.realm_of(repo, code, state), code])
	return SupplyLines.on_road(repo, route, crown).size()


## Plays on with nobody giving orders until month `month` has begun.
static func __play_to(repo: DataRepository, engine: TickEngine, state: GameState, month: int) -> bool:
	DevOrders.answer_events(engine.events, engine.actions, state)
	while state.tick < month:
		var day := engine.resolve_day(state)
		while day.status == Progress.BLOCKED:
			var asked := day.decision
			var reply := engine.resolve_decision(state, String(asked["token"]),
				DevOrders.unattended_choice(repo, state, asked))
			if reply.status != DecisionReply.ACCEPTED:
				printerr("host_food: day %d takes no answer to %s" % [state.absolute_day(), asked["kind"]])
				return false
			day = engine.resolve_day(state)
		if day.status != Progress.COMPLETE:
			printerr("host_food: day %d stopped: %s" % [state.absolute_day(), day.error])
			return false
		DevOrders.answer_events(engine.events, engine.actions, state)
	return true


func __print(state: GameState, found: Array[Dictionary]) -> void:
	print("\n### Month %d (day %d, %s)\n" % [state.tick, state.absolute_day(),
		Calendar.season_of_day(state.absolute_day())])
	var horizons := {}
	for row: Dictionary in found:
		horizons[row["host"]] = "%s %d days" % [row["host"], row["horizon"]]
	print("Supply horizon of a host fresh in its camp: %s.\n" % ", ".join(PackedStringArray(horizons.values())))
	print("| host | town | need | inflow | inflow/need | km | loss ‰ | garrisons | days | reachable | worth | stock |")
	print("|---|---|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|")
	for row: Dictionary in found:
		@warning_ignore("integer_division")  # whole per cent, rounded down
		var share := int(row["inflow"]) * 100 / int(row["need"])
		print("| %s | %s | %d | %d | %d%% | %d | %d | %d | %d | %s | %d | %d |" % [row["host"], row["town"],
			row["need"], row["inflow"], share, row["km"], row["loss_permille"], row["garrisons"], row["days"],
			"yes" if row["reachable"] else "no", row["worth"], row["stock"]])


func __arg(name: String, fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else fallback
