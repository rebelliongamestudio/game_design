extends SceneTree
## A wave of the raider realm's war played whole on many seeds, on the pack's own dates, to weigh a
## change to how its hosts fight:
##   Godot --headless --path . -s tools/balance/war_sweep.gd -- --wave foray|invasion
##       [--crown houses|field|apart] [--middle] [--seeds 1,2,3] [--days N] [--saves DIR] [--prepare]
##       [--set host_beaten_permille=1,host_call_days=3] [--walled] [--training 30] [--trace]
## `--crown houses`: nobody gives an order, the houses defend their land. `--crown field`: every
## house serves the king, and the ARMY strongest units stand together near the border when the wave
## crosses and strike in a body at the nearest column they see (__strike). `--crown apart`: the same
## units set out from where each of them stands, every one by itself, so that they come up one after another.
## `--middle`: units of middling strength in place of the strongest.
## With either, `--training` is how well the men who serve him are drilled as the wave crosses; the hosts keep theirs.
## The realm before the wave is the same whatever the hosts do later, so `--prepare` plays each seed
## to the day before the crossing and keeps it in DIR; a run with `--saves DIR` starts from there.
## Two checkouts read the same files, so both meet the same realm.
##
## A line a seed: whether the crown won (every host of the wave is gone and holds no town; the foray,
## which goes home by itself, must have left beaten), the towns that fell, the day and month it was
## decided (the last host turned for home), the battles won and lost, the men lost on each side and
## the plunder. The DREW OFF line before it counts the field battles his commanders left on their own reckoning
## (EnemyAnswer), before the lines fought and after, the rounds they fought, and the men the pursuit took from each side. "open" is a war not over when the run ends, `--days` after the crossing.
## `--walled`: every open town of the crown has walls, as if the king had built them.
## A SIEGE line tells what a host sits down before; a TURNED line when a host turned for home and why; `--trace` adds a line for each battle that begins or ends.
## `--set` plays with other values of `data/battle/balance.csv` and the other balance tables.

const Play := preload("res://tests/invasion_play.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const ROLES := {"foray": RaidHost.ROLE_RAIDER, "invasion": RaidHost.INVASION}
const DAYS := {"foray": 45, "invasion": 150}
const ARMY := 8
const BODY := 4          # as many units together before they strike
const BODY_M := 12000    # together: within this of the first of them
const REACH_M := 70000   # as far as they go for a column

var __args := OS.get_cmdline_user_args()
var __repo: DataRepository
var __roles := ""
var __muster := Vector2i.ZERO
var __stopped := false


func _initialize() -> void:
	var wave := __option("--wave", "foray")
	__roles = ROLES[wave]
	__repo = SuiteData.loaded()   # as the game loads it: SuiteData.repo has no stand-off, and every host at its camp from the first day
	for seed_text: String in __option("--seeds", "7").split(","):
		var path := "%s/%s_%s.json" % [__option("--saves", "."), wave, seed_text]
		var state: GameState
		if "--saves" in __args and not "--prepare" in __args:
			state = SuiteData.load_file(__repo, path)
		else:
			state = __before_the_wave(int(seed_text))
		if __stopped:
			quit(1)
			return
		if "--prepare" in __args:
			SaveLoad.save_game(state, path)
			print("%s: day %d" % [path, state.absolute_day()])
			continue
		if "--walled" in __args:
			__wall(state)
		print("%s %s seed %s: %s" % [wave, __option("--crown", "houses"), seed_text,
			__war(state, int(__option("--days", str(DAYS[wave]))))])
	quit()


## Walls round every open town the crown holds.
func __wall(state: GameState) -> void:
	for town: String in __repo.burgs:
		if MapOwnership.town_holder(__repo, state, town) == __repo.resolve_realm("player_realm") and not TownWalls.is_fortified(__repo, state, town):
			__repo.burgs[town].features.append("walls")


func __option(name: String, fallback: String) -> String:
	var at := __args.find(name)
	return __args[at + 1] if at >= 0 and at + 1 < __args.size() else fallback


func __crossing() -> int:
	return __repo.raid_hosts.filter(func(host: RaidHost) -> bool: return host.role in __roles.split("|")).map(
		func(host: RaidHost) -> int: return host.appear_day).min()


func __before_the_wave(seed_value: int) -> GameState:
	var engine := TickEngine.new(__repo)
	var state := Play.opened(__repo, engine, seed_value)
	while not __stopped and state.absolute_day() < __crossing() - 1:
		__day(engine, state)
	return state


## A day with nobody at the table: each question answered as the commanders would, each event by its first choice.
func __day(engine: TickEngine, state: GameState) -> void:
	var out := Play.day(engine, state, true)
	if out.status != "complete":   # a day that does not end would be played for ever
		push_error("war_sweep: day %d stopped: %s" % [state.absolute_day(), out.error])
		__stopped = true
	while state.court.pending_event != null:
		engine.events.apply_choice(state.court.pending_event.choices[0].choice_id, state, state.orders.is_resting(CouncilDebates.RULE, state.tick))


func __war(state: GameState, days: int) -> String:
	for pair: String in __option("--set", "").split(",", false):
		__repo.balance[pair.get_slice("=", 0)] = float(pair.get_slice("=", 1))
	var engine := TickEngine.new(__repo)
	var last := __crossing() + days
	var army: Array = []
	if __option("--crown", "houses") != "houses":
		army = __raise(state)
	var tally := {"towns": 0, "won": 0, "lost": 0, "drawn": 0, "beaten": 0, "terms": 0, "refused": 0,
		"mines": 0, "mined": 0}
	var turned := {}
	var drew_off := {}   # battle id -> whether the lines had fought when his commander ordered it left
	var line_rounds := {}   # battle id -> the rounds its lines fought, a chase not counted
	var fields := {}     # the field battles met
	var cut := [0, 0]    # the crown's men and his, dead and wounded as they left
	var men := [__men(state, false), __men(state, true)]
	while not __stopped and state.absolute_day() < last and not __over(state):
		if not army.is_empty():
			__strike(state, army)
		__day(engine, state)
		for told in engine.host_news:
			var event := told.to_dict()
			if event.get("type", "") == "host_mode" and event["mode"] in EnemyHost.HOMEWARD \
					and EnemyHost.role_of(__repo, state, event["host"]) in __roles.split("|"):
				turned[event["host"]] = event["day"]
				print("TURNED day %d %s %s: %s" % [int(event["day"]) - __crossing(), event["host"], event["mode"], event["why"]])
				tally["beaten"] += 1 if String(event["why"]).begins_with("beaten") else 0
		for news in engine.outside.sieges:
			var event := news.to_dict()
			if event.get("kind", "") == "siege_begin":
				print("SIEGE day %d %s %s" % [state.absolute_day() - __crossing(), event["town"], TownWalls.works_of(__repo, state, event["town"])])
			tally["towns"] += 1 if event.get("kind", "") == "siege_fallen" else 0
			tally["terms"] += 1 if event.get("kind", "") == "siege_fallen" and event.has("terms") else 0
			tally["refused"] += 1 if event.get("kind", "") == "siege_terms_refused" else 0
			tally["mines"] += 1 if event.get("kind", "") == "siege_mining" else 0
			tally["mined"] += 1 if event.get("kind", "") == "siege_breached" and event["mined"] else 0
		for battle in state.battle.battles:
			for side: String in Battle.SIDES:
				var order := battle.side(side).order
				if order != null and order.kind == "retreat" and Msg.key_of(order.reason) == "battle.reason.host_draws_off" and not drew_off.has(battle.id):
					drew_off[battle.id] = line_rounds.has(battle.id)
		for news in engine.day_battles:
			if news.kind == BattleNews.START and news.field.town == "":
				fields[news.battle_id] = true
			if news is BattleNews.Round and (news as BattleNews.Round).drawn.pairs.any(func(pair: LinePair) -> bool: return pair.kind == "line"):
				line_rounds[news.battle_id] = int(line_rounds.get(news.battle_id, 0)) + 1
			if news is BattleNews.Pursuit:
				for code in (news as BattleNews.Pursuit).results:
					var toll := (news as BattleNews.Pursuit).results[code]
					cut[1 if Units.is_foe(state, code) else 0] += toll.dead + toll.wounded
			if news.kind in [BattleNews.START, BattleNews.END] and "--trace" in OS.get_cmdline_user_args():
				print("%s day %d %s" % [news.kind.to_upper(), state.absolute_day() - __crossing(), news.to_dict()])
			if news is BattleNews.Over and (news as BattleNews.Over).rounds > 0:
				tally[__result(state, news)] += 1
	print("DREW OFF %d fields met, left before the lines fought %d, after %d, rounds the lines fought %d, men cut down leaving %d / %d" % [
		fields.size(), drew_off.values().count(false), drew_off.values().count(true),
		line_rounds.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0), cut[0], cut[1]])
	var over := __over(state)
	var held := state.land.occupied.size()
	var won: bool = over and held == 0 and (tally["beaten"] > 0 or __option("--wave", "foray") == "invasion")
	var decided: int = turned.values().max() if over and not turned.is_empty() else -1
	return "%s, towns fell %d (on terms %d, refused %d) held %d, mines %d (through %d), decided %s, beaten hosts %d, battles %d won %d lost %d drawn, men lost %d / %d, plunder %d" % [
		"won" if won else ("lost" if over else "open"), tally["towns"], tally["terms"], tally["refused"], held,
		tally["mines"], tally["mined"],
		"day %d month %d" % [decided - __crossing(), Calendar.tick_of_day(decided)] if decided >= 0 else "never",
		tally["beaten"], tally["won"], tally["lost"], tally["drawn"],
		men[0] - __men(state, false), men[1] - __men(state, true), EnemyAi.plunder_of(__repo, state, __roles)]


func __result(state: GameState, end: BattleNews.Over) -> String:
	if end.winner == "":
		return "drawn"
	return "lost" if end.units_of(end.winner).any(func(c: String) -> bool: return Units.is_foe(state, c)) else "won"


func __over(state: GameState) -> bool:
	return EnemyHost.hosts_in(__repo, state, __roles).all(func(host: String) -> bool:
		return WarBeats._gone(__repo, state, host) or state.force.hosts[host].kept_home != "")


## The living men of the crown's land units, or of the wave's hosts.
func __men(state: GameState, foes: bool) -> int:
	var codes: Array = []
	if foes:
		for host: String in EnemyHost.hosts_in(__repo, state, __roles):
			codes.append_array(EnemyHost.regiments_of(state, host))
	else:
		codes = state.force.regiments.keys().filter(func(c: String) -> bool: return Regiment.militia_town_of(state, c) == "")
	return codes.reduce(func(sum: int, c: String) -> int: return sum + MilitaryRoster.living(state, c), 0)


## Every house serves; the strongest units stand at the crown's town nearest to where the wave crosses.
func __raise(state: GameState) -> Array:
	SuiteData.summoned(__repo, state)
	var home := EnemyHost.home_m(__repo, state, EnemyHost.hosts_in(__repo, state, __roles)[0])
	var towns: Array = TownStores.realm_towns(__repo, state).map(func(town: String) -> Array:
		return [MapCoords.dist2(Play.town_m(__repo, town), home), town])
	towns.sort()
	__muster = Play.town_m(__repo, towns[0][1])
	var units: Array = state.force.regiments.keys().filter(func(c: String) -> bool:
		return not Units.is_naval(__repo, c, state) and Units.can_fight(__repo, state, c)).map(func(c: String) -> Array:
			return [-ArmyPower.power(__repo, state, c, "attack"), c])
	units.sort()
	@warning_ignore("integer_division")
	var from := (units.size() - ARMY) / 2 if "--middle" in __args else 0
	var army: Array = units.slice(from, from + ARMY).map(func(row: Array) -> String: return row[1])
	if not __apart():
		for code: String in army:
			Play.arrive(__repo, state, code, __muster)
	if "--training" in __args:
		for code in ArmyTraining.under_orders(__repo, state):
			Regiment.edit_of(state, code).training = int(__option("--training", ""))
	return army


func __apart() -> bool:
	return __option("--crown", "houses") == "apart"


## The army's morning: those who are together and fit go for the nearest column in sight, each as an
## attack order sends it; the others come back to the muster town. `--crown apart`: each for itself.
func __strike(state: GameState, army: Array) -> void:
	var free: Array = army.filter(func(c: String) -> bool:
		if not state.force.regiments.has(c) or not Units.can_fight(__repo, state, c) or Battle.of(state, c) != null:
			return false
		var unit: Regiment = state.force.regiments[c]
		return unit.tie.disengaging == 0 and unit.tie.let_go_until < 0 and unit.morale >= 40 and not unit.tie.captured)
	if __apart():
		for code: String in free:
			if ArmyAttack.foe_of(state, code) == "":
				__send(state, [code], 1)
		return
	if free.is_empty() or free.any(func(c: String) -> bool: return ArmyAttack.foe_of(state, c) != ""):
		return
	__send(state, free, BODY)


## Those of `free` who stand together, at least `least`, go for the nearest column they see.
func __send(state: GameState, free: Array, least: int) -> void:
	var body: Array = []
	for first: String in free:
		var near: Array = free.filter(func(c: String) -> bool: return MapCoords.within_m(Units.at_m(__repo, state, c), Units.at_m(__repo, state, first), BODY_M))
		if near.size() > body.size():
			body = near
	var foes: Array = Sight.seen_foes(__repo, state).filter(func(f: String) -> bool:
		return Units.can_fight(__repo, state, f) and not EnemyHost.homeward(state, f)).map(func(f: String) -> Array:
			return [MapCoords.dist2(Units.at_m(__repo, state, f), Units.at_m(__repo, state, body[0])), f])
	foes.sort()
	if body.size() >= least and not foes.is_empty() and foes[0][0] <= REACH_M * REACH_M:
		for code: String in body:
			ArmyRoute.set_march_m(__repo, state, code, Units.at_m(__repo, state, foes[0][1]))
			Regiment.edit_of(state, code).follow_foe = foes[0][1]
		return
	for code: String in free:
		if not MapCoords.within_m(Units.at_m(__repo, state, code), __muster, BODY_M) and state.force.regiments[code].order != ArmySystem.ORDER_MARCH:
			ArmyRoute.set_march_m(__repo, state, code, __muster)
