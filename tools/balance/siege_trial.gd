extends SceneTree
## The king's own siege of an enemy town, played by orders alone from the spy to the fall, to weigh how
## long a siege lasts, how long an army can sit before a town and how often the enemy relieves it (#1336):
##   Godot --headless --path . -s tools/balance/siege_trial.gd [-- --seeds 1,2,3 --from 110
##       --plans hunger,ladders,engines,guns,mine --works walls --nth 1,2 --army 6 --odds 50 --days 40 --king rides|stays --feed all|letters --terms armed|unarmed|captive[:respite]
##       --set key=value,key=value --relief main=3000,raider=1500 --learned bombard --out FILE --saves DIR --trace --twin 20]
##
## The realm lives to the day `--from` with no order but the cheapest answer to each event, once a seed;
## every plan starts from that day (`--saves` keeps it in DIR for other runs). Then the king sends a spy to the
## nearest enemy town of `--works`, or the `--nth` nearest, and another spy when none has written; orders the
## `--army` strongest of his own regiments to besiege it, for `guns` those with guns before all others, and
## rides with the first of them; feeds every regiment that has under LOW_DAYS of food from the town the marshal
## would name (`--feed letters`: only takes what his letters offer); divides the men as the plan
## says (PLANS) as soon as the siege opens and again when a tenth of them has come or gone or a work is done;
## offers the town the terms of `--terms` whenever he may; and orders the storm when the town can be stormed and his commander gives him `--odds` in a hundred. Every
## order goes through the kernel's queue, is paid and rides with its courier.
##
## A line a siege, its days counted from its opening: how it ended (`taken`, `yielded`, `lifted`, `open` when
## `--days` are over, `never opened`), when the ladders were ready, the walls breached and the town first
## hungry, the storms and those thrown back, the men, the dead on both sides in the storms and in the field, all
## whom the army lost (dead, captured, deserted), the days a besieging regiment had no food and of how many days of a
## regiment that is, who cut its supply lines (days of a regiment), the engines built, the day a host turned to
## relieve the town, whose it was, the day it fought the besiegers and with what end. A line a plan sums them.
## `--out` appends each siege to FILE as JSON, with the guns of the army and the day the first of them stood in the
## siege (`guns_at`), why its hungry regiments were hungry (`hungry_because`, days of a regiment) and, for those
## whose road was cut, who cut it and whether another town could have fed them (`cut_days`).
## `offers` counts his offers, `answers` why each was refused.
## `--trace` adds a line a day. `--twin D` plays each siege twice, the second time through a save on its day D,
## and tells whether both end alike.
## `--set` changes a value of a balance.csv and `--relief` a doctrine's relief_bonus, for this run only.
## `--learned` is what the crown's realm has mastered (LearningRule.code) before the siege: without the bombard
## its guns break nothing.

const Policies := preload("res://tools/balance/chapter0_policies.gd")
const SuiteData := preload("res://tests/suite_data.gd")

## What each plan puts the men to, per mille. Men whose work is done join the blockade: the makers of ladders once
## they are ready, those of engines once there are as many as the plan's crews can serve, and all of them and
## the crews once the walls are breached.
const PLANS: Dictionary[String, Dictionary] = {
	"hunger": {"blockade": 1000},
	"ladders": {"blockade": 500, "ladders": 500},
	"engines": {"blockade": 400, "bombard": 200, "engines": 400},
	"guns": {"blockade": 500, "bombard": 500},
	"mine": {"blockade": 700, "mine": 300},
	"mixed": {"blockade": 400, "bombard": 100, "ladders": 250, "engines": 250},
}
const SPY_DAYS := 45      ## how long he waits for a spy's letter
const ROAD_DAYS := 60     ## how long the army may take to the town
const LOW_DAYS := 10
const EMPTY := 100        ## a town with less food in store has none to send
const NEVER := -1

var __repo: DataRepository
var __king: Policies
var __town := ""
var __codes: Array = []
var __planned: Dictionary = {}   ## the division last ordered
var __cutter := ""   ## the unit __who_cuts found last
var __out: Dictionary = {}
var __code := 1   ## what the program ends with; a script error on the way leaves it at 1


## _initialize has played everything or broken off: either way the program ends here.
func _process(_delta: float) -> bool:
	quit(__code)
	return true


func _initialize() -> void:
	__repo = DataRepository.load_all("res://data")
	if __repo == null:
		push_error("siege_trial: %s" % DataRepository.last_error)
		return
	var plans := __arg("--plans", ",".join(PLANS.keys())).split(",", false)
	var learned := __arg("--learned", "")
	if not __tune() or not (learned == "" or __repo.learnings.has(learned)) or not Array(plans).all(func(plan: String) -> bool: return PLANS.has(plan)):
		printerr("siege_trial: no such value, doctrine, plan or thing to learn")
		__code = 2
		return
	var rows := {}
	for plan in plans:
		rows[plan] = []
	var broken := false
	for seed_text in __arg("--seeds", "1,2,3").split(",", false):
		var save := __before(int(seed_text))
		if save.is_empty():
			return
		for nth in __arg("--nth", "1").split(",", false):
			for plan in plans:
				var row := __play(save, plan, int(nth), NEVER)
				row.merge({"seed": int(seed_text), "plan": plan, "works": __arg("--works", "walls"), "from": int(__arg("--from", "110"))})
				print("%s seed %s: %s" % [plan, seed_text, __told(row)])
				__write(row)
				(rows[plan] as Array).append(row)
				broken = broken or row["error"] != ""
				var cut := int(__arg("--twin", str(NEVER)))
				if cut != NEVER:
					var alike: bool = __play(save, plan, int(nth), cut)["state"] == row["state"]
					print("  through a save on day %d: %s" % [cut, "alike" if alike else "ANOTHER END"])
					broken = broken or not alike
	for plan in plans:
		print("== %s: %s" % [plan, __summed(rows[plan])])
	__code = 1 if broken else 0


func __arg(name: String, fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else fallback


func __write(row: Dictionary) -> void:
	var path := __arg("--out", "")
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(row))


## `--set` and `--relief` written into this run's data; false for a name that is none.
func __tune() -> bool:
	for pair in __arg("--set", "").split(",", false):
		if not __repo.balance.has(pair.get_slice("=", 0)):
			return false
		__repo.balance[pair.get_slice("=", 0)] = float(pair.get_slice("=", 1))
	for pair in __arg("--relief", "").split(",", false):
		if not __repo.ai_doctrines.has(pair.get_slice("=", 0)):
			return false
		__repo.ai_doctrines[pair.get_slice("=", 0)].relief_bonus = int(pair.get_slice("=", 1))
	return true


# ---- the reign ---------------------------------------------------------

func __state() -> GameState:
	return __king.state()


## The realm of `seed_value` on the day `--from`, as a save; {} when a day stopped.
func __before(seed_value: int) -> Dictionary:
	var kept := __arg("--saves", "")
	var path := "%s/siege_%d_%s.json" % [kept, seed_value, __arg("--from", "110")]
	if kept != "" and FileAccess.file_exists(path):
		return SaveLoad.load_game(path).to_dict()
	__king = Policies.new(__repo)
	__king.start(seed_value)
	__king.run(&"next_tick")   # the opening month, as GameRoot opens it
	while __state().absolute_day() < int(__arg("--from", "110")):
		if __day() != "":
			return {}
	if kept != "":
		SaveLoad.save_game(__state(), path)
	return __state().to_dict()


## One day, the events answered first; "" or why it stopped.
func __day() -> String:
	__king.answer_council("cheapest")
	var day := __king.play_day()
	if day.status == Progress.COMPLETE:
		return ""
	push_error("siege_trial: stopped on day %d: %s" % [__state().absolute_day(), day.error])
	return "stopped"


func __adopt(save: Dictionary) -> void:
	__king = Policies.new(__repo)
	__king.kernel = Kernel.new(__repo)
	var state := GameState.from_dict(save)
	if __arg("--learned", "") != "":
		SuiteData.master(__repo, state, __arg("--learned", ""))
	__king.run(&"adopt_state", [state])


## Gives an order; false when it is refused, which `refused` counts by its reason.
func __order(request: ActionRequest) -> bool:
	var done: OrderOutcome = __king.run(&"try_execute", [request])
	if not done.ok:
		var why := "%s %s" % [request.action_code, Msg.key_of(done.error)]
		__out["refused"][why] = int(__out["refused"].get(why, 0)) + 1
	return done.ok


# ---- one siege ---------------------------------------------------------

## The siege of `plan` from `save` before the `nth` nearest town; read from a save again on its day `cut`
## unless that is NEVER.
func __play(save: Dictionary, plan: String, nth: int, cut: int) -> Dictionary:
	__out = {"end": "never opened", "town": "", "learnt": NEVER, "road": NEVER, "days": 0, "ladders": NEVER, "breached": NEVER,
		"starving": NEVER, "storms": 0, "repulsed": 0, "offers": 0, "answers": {}, "by": "", "regiments": 0, "men": 0, "lost": 0, "engines": 0, "odds": NEVER,
		"storm_dead": 0, "storm_foes_dead": 0, "field_dead": 0, "field_foes_dead": 0, "fights": [],
		"unfed": 0, "unfed_regiment_days": 0, "regiment_days": 0, "cut_by": {},
		"hungry_because": {}, "cut_days": {}, "guns_at": NEVER, "guns": 0, "defenders": 0,
		"relief": NEVER, "relief_by": "", "relief_met": NEVER, "relief_end": "", "refused": {}, "error": "", "state": ""}
	__planned = {}
	__codes = []
	__adopt(save)
	if __learn_of_a_town(nth):
		__march_and_sit(plan, cut)
	__out["lost"] = int(__out["men"]) - __living()
	__out["state"] = SaveLoad.state_hash(__state())
	return __out


## A spy to the nearest enemy town of the wanted works, and another when he is lost, until the crown knows it.
func __learn_of_a_town(nth: int) -> bool:
	__town = __nearest_town(nth)
	__out["town"] = __town
	if __town == "":
		__out["end"] = "no such town"
		return false
	var at := MapCoords.metres_to_pack(__repo, MapManors.town_point_m(__repo, __town))
	for waited in SPY_DAYS:
		if ArmyTasks.known_town(__repo, __state(), __town):
			__out["learnt"] = waited
			return true
		if not __state().couriers.any(func(rider: Courier) -> bool: return rider.kind == CourierKind.SPY):
			__order(ActionRequest.make("SPY_SEND", {"x": at.x, "y": at.y}))
		__out["error"] = __day()
		if __out["error"] != "":
			return false
	__out["end"] = "no word of the town"
	return false


func __nearest_town(nth: int) -> String:
	var wanted := __arg("--works", "walls")
	var player := __repo.resolve_realm("player_realm")
	var from := Vector2i(__state().king_state.x_m, __state().king_state.y_m)
	var towns := __repo.burgs.keys().filter(func(town: String) -> bool:
		return TownWalls.works_of(__repo, __state(), town) == wanted and ArmySieges.can_besiege(__repo, __state(), player, town))
	var ranked := towns.map(func(town: String) -> Array: return [MapCoords.dist2(from, MapManors.town_point_m(__repo, town)), town])
	ranked.sort()
	return ranked[nth - 1][1] if ranked.size() >= nth else ""


func __march_and_sit(plan: String, cut: int) -> void:
	__codes = __strongest(int(__arg("--army", "6")), plan == "guns")
	__out["men"] = __living()
	__out["regiments"] = __codes.size()
	__out["guns"] = __codes.reduce(func(sum: int, code: String) -> int: return sum + SiegeTactics.fit_guns(__repo, __state(), code), 0)
	if __codes.is_empty() or not __order(ArmySieges.order_for(__repo, __state(), __codes, __town)):
		__out["end"] = "no army"
		return
	for day in ROAD_DAYS:
		if SiegeOrders.of(__repo, __state(), __town) != null or not __goes_on():
			break
		__out["road"] = day + 1
	var last := int(__arg("--days", "40"))
	while Siege.at_town(__state(), __town) != null and Siege.at_town(__state(), __town).attacker == __repo.resolve_realm("player_realm"):
		__out["end"] = "open"
		__out["days"] += 1
		if int(__out["days"]) > last:
			__out["days"] = last
			return
		if int(__out["days"]) == cut:
			__adopt(JSON.parse_string(JSON.stringify(__state().to_dict())))
		if SiegeOrders.of(__repo, __state(), __town) != null:   # else all of them are beaten off
			__divide(plan)
			__offer_terms()
			__storm()
		if not __goes_on():
			return


## The strongest of the king's own regiments that can march, by their power in attack; `guns`: those with guns first.
func __strongest(most: int, guns: bool) -> Array:
	var state := __state()
	var free := state.regiments.keys().filter(func(code: String) -> bool:
		return HouseMen.is_kings(__repo, state, code) and Regiment.militia_town_of(state, code) == "" \
			and not Units.is_naval(__repo, code, state) and Units.can_fight(__repo, state, code) and Battle.of(state, code) == null)
	var ranked := free.map(func(code: String) -> Array: return [-SiegeTactics.fit_guns(__repo, state, code) if guns else 0, -ArmyPower.power(__repo, state, code, "attack"), code])
	ranked.sort()
	return ranked.slice(0, most).map(func(row: Array) -> String: return row[2])


## A day of the war: the marshal's offers taken, the day played and what came of it written down; false when
## it stopped or the siege is over.
func __goes_on() -> bool:
	__feed()
	__ride()
	var fought := __state().battle_records.size()
	__out["error"] = __day()
	if __out["error"] != "":
		return false
	return __look(__state().battle_records.values().slice(fought))


## The king joins the first of the army that is out of its town, unless he stays at home.
func __ride() -> void:
	if __arg("--king", "rides") != "rides" or __state().king_state.follow_code in __codes:
		return
	for code: String in __codes:
		var ride := ActionRequest.make("KING_FOLLOW", {"regiment": code})
		if Msg.is_ok(__king.kernel.engine.actions.validate(ride, __state())):
			__order(ride)
			return


## The orders for the army's supply: what the marshal would offer each regiment that is low, or only what
## his letters of the last day offer.
func __feed() -> void:
	var state := __state()
	if __arg("--feed", "all") == "all":
		for code: String in __codes:
			if not state.regiments.has(code) or __food_days(code) >= LOW_DAYS:
				continue
			var news := Missive.SupplyNews.new()
			news.about.assign(["low@" + code])
			for offer in SupplyReading.of(__repo, state, news).orders:
				if Msg.is_ok(__king.kernel.engine.actions.validate(offer.request, state)):
					__order(offer.request)
		return
	for letter: Missive in state.missives:
		if letter.supply == null or letter.day < state.absolute_day() - 1:
			continue
		for offer in MissiveBoard.orders_of(__repo, state, letter):
			var of: Array = offer.request.params.get("regiments", [offer.request.params.get("regiment", "")])
			if Msg.is_ok(offer.error) and offer.request.action_code.begins_with("SUPPLY_") \
					and of.any(func(code: String) -> bool: return code in __codes):
				__order(offer.request)


## The men divided as `plan` says, when a tenth of them has come or gone, or the ladders are ready, since the last.
func __divide(plan: String) -> void:
	var state := __state()
	var rec := SiegeOrders.of(__repo, state, __town)
	var men := SiegeTactics.pool(__repo, state, Siege.of_town(state, __town))
	var shares := PLANS[plan].duplicate()
	var done: Array[String] = []
	if SiegeTactics.ladders_ready(__repo, state, rec):
		done.append("ladders")
	if rec.breach or rec.engines_built * int(__repo.bal("siege_engine_crew")) * 1000 >= men * int(shares.get("bombard", 0)):
		done.append("engines")
	if rec.breach:
		done.append("bombard")
		done.append(SiegeTactics.MINE)
	for tactic in done:
		if shares.has(tactic):
			shares["blockade"] += shares[tactic]
			shares.erase(tactic)
	var before: int = __planned.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	if shares.keys() == __planned.keys() and absi(men - before) * 10 <= before or men <= 0:
		return
	var alloc := TownStores.apportion(men, shares)
	if __order(ActionRequest.make("SIEGE_PLAN", {"town": __town, "alloc": alloc})):
		__planned = {}
		for tactic: String in shares:   # in the shares' order, which `keys()` above compares
			__planned[tactic] = int(alloc[tactic])


## The terms of `--terms` offered, when they may be and no offer is on its way.
func __offer_terms() -> void:
	var words := __arg("--terms", "").split(":")
	var state := __state()
	if words[0] == "" or state.couriers.any(func(rider: Courier) -> bool:
			return rider.orders.any(func(order: CourierOrder) -> bool: return order is CourierOrder.Terms)):
		return
	var offer := {"town": __town, "garrison": words[0], "spared": true, "gold": 0,
		"respite": int(__repo.bal("siege_terms_respite_days")) if words.size() > 1 else 0}
	if Msg.is_ok(SiegeOrders.terms_refusal(__repo, state, __town, SiegeOrders.offer_of(__repo, offer))) \
			and __order(ActionRequest.make("SIEGE_TERMS", offer)):
		__out["offers"] += 1


## The storm ordered, when it can be and the commander's odds are good enough; none on its way already.
func __storm() -> void:
	var state := __state()
	if not Msg.is_ok(SiegeOrders.assault_refusal(__repo, state, __town)):
		return
	var odds := SiegeStorm.known_odds(__repo, state, Siege.of_town(state, __town))
	__out["odds"] = maxi(int(__out["odds"]), odds)
	if odds < int(__arg("--odds", "50")) * 10:
		return
	for rider in state.couriers:
		if rider.orders.any(func(order: CourierOrder) -> bool: return order is CourierOrder.Assault):
			return
	if __order(ActionRequest.make("SIEGE_ASSAULT", {"town": __town})):
		__out["storms"] += 1


# ---- what is measured --------------------------------------------------

## The day's news of the siege; false once it is over.
func __look(fights: Array) -> bool:
	__count_fights(fights)
	__look_for_relief()
	var today := int(__out["days"])
	if today > 0:
		__count_food()
	var rec := Siege.at_town(__state(), __town)
	if rec != null:
		__out["engines"] = maxi(int(__out["engines"]), rec.engines_built)
		if int(__out["defenders"]) == 0:
			__out["defenders"] = SiegeSystem.garrison_fit(__repo, __state(), __town)
	if "--trace" in OS.get_cmdline_user_args():
		__trace()
	for event: Dictionary in __king.kernel.engine.day_siege:
		if event.get("town", "") != __town:
			continue
		match String(event.get("kind", "")):
			"siege_ours_ladders", "siege_ours_breached", "siege_ours_starving":
				var what := String(event["kind"]).trim_prefix("siege_ours_")
				if int(__out[what]) == NEVER:
					__out[what] = today
			"siege_ours_terms_refused", "siege_ours_terms_off":
				var why := Msg.key_of(event["reason"])
				__out["answers"][why] = int(__out["answers"].get(why, 0)) + 1
			"siege_ours_repulsed":
				__out["repulsed"] += 1
			"siege_ours_taken":
				__out["end"] = "taken"
				__out["by"] = "terms" if event.has("terms") else "hunger" if event.has("yielded") else "nobody left" if int(__out["storms"]) == 0 \
					else "storm by the breach" if int(__out["breached"]) != NEVER else "storm by ladders" if int(__out["ladders"]) != NEVER else "storm"
				return false
			"siege_ours_lifted":
				__out["end"] = "lifted (%s)" % event["why"]
				return false
	return true


## The battles that ended today with one of the army in them: at the town a storm, else in the field.
func __count_fights(fights: Array) -> void:
	for record: BattleRecord in fights:
		var side := ""
		var foes: Array[String] = []
		for unit in record.participants:
			if unit.code in __codes:
				side = unit.side
		if side == "" or record.rounds == 0:
			continue
		for unit in record.participants:
			if unit.side != side:
				foes.append(unit.code)
		var other := "def" if side == "att" else "att"
		var where := "storm" if record.town == __town else "field"
		__out[where + "_dead"] += record.personnel.side(side).dead
		__out[where + "_foes_dead"] += record.personnel.side(other).dead
		var winner := record.outcome.winner if record.outcome != null else ""
		var end := "drawn" if winner == "" else "won" if winner == side else "lost"
		var hosts := {}
		for host: String in __state().ai_hosts:
			if HostMind.regiments_of(__state(), host).any(func(code: String) -> bool: return code in foes):
				hosts[HostMind.role_of(__repo, __state(), host)] = true
		(__out["fights"] as Array).append("%s %s day %d, %d rounds, dead %d to %d, against %s" % [where, end, int(__out["days"]), record.rounds,
			record.personnel.side(side).dead, record.personnel.side(other).dead, "a host: " + ",".join(hosts.keys()) if not hosts.is_empty() else "a garrison"])
		if where == "field" and not hosts.is_empty() and int(__out["relief"]) != NEVER and int(__out["relief_met"]) == NEVER:
			__out["relief_met"] = int(__out["days"])
			__out["relief_end"] = end


## The first host that made the town its target to relieve it, and the day.
func __look_for_relief() -> void:
	if int(__out["relief"]) != NEVER:
		return
	for host: String in __state().ai_hosts:
		var mind := __state().ai_hosts[host]
		if mind.target_kind == HostMind.KIND_RELIEF and mind.target_id == __town and mind.mode in HostMind.TARGETING:
			__out["relief"] = int(__out["days"])
			__out["relief_by"] = HostMind.role_of(__repo, __state(), host)


## The besieging regiments that have nothing to eat today, and who cuts the lines of the army.
func __count_food() -> void:
	var state := __state()
	for code: String in __codes:
		if state.regiments.has(code) and SupplyLines.state_of(state, code) == SupplyLines.CUT:
			var who := __who_cuts(SupplyLines.cut_point(__repo, state, SupplyLines.road_px(__repo, state, code, SupplyLines.town_of(state, code))))
			__out["cut_by"][who] = int(__out["cut_by"].get(who, 0)) + 1
	var unfed := 0
	var besiegers := SiegeGround.stationed(__repo, state, Siege.of_town(state, __town))
	for code: String in besiegers:
		__out["regiment_days"] += 1
		if __food_days(code) == 0:
			unfed += 1
			var why := __why_hungry(code)
			__out["hungry_because"][why] = int(__out["hungry_because"].get(why, 0)) + 1
			if why == "road cut":
				var cut := __cut_story(code)
				__out["cut_days"][cut] = int(__out["cut_days"].get(cut, 0)) + 1
	if int(__out["guns_at"]) == NEVER and besiegers.any(func(code: String) -> bool: return SiegeTactics.fit_guns(__repo, state, code) > 0):
		__out["guns_at"] = int(__out["days"])
	__out["unfed_regiment_days"] += unfed
	__out["unfed"] += 1 if unfed > 0 else 0


## Why a regiment with nothing in hand has nothing: the state of its supply line today; for one that flows, whether
## the town it draws on has food left.
func __why_hungry(code: String) -> String:
	var state := __state()
	match SupplyLines.state_of(state, code):
		"":
			return "no line"
		SupplyLines.CUT:
			return "road cut"
		SupplyLines.FLOWING:
			return "town empty" if TownStores.stock_of(state, SupplyLines.town_of(state, code)).total() < EMPTY else "flows, yet too little"
		SupplyLines.FRONT:
			return "its town lies ahead"
	return "wagons on the road"


## Of a hungry regiment whose road is cut: who cuts it, whether the crown sees them, and whether another town it
## may draw on has an open road ("another town open", "open but empty") or none has ("no open road").
func __cut_story(code: String) -> String:
	var state := __state()
	var cut := SupplyLines.cut_point(__repo, state, SupplyLines.road_px(__repo, state, code, SupplyLines.town_of(state, code)))
	var who := __who_cuts(cut)
	var towns := SupplyLines.mark_ahead(__repo, state, code, SupplyLines.eligibility(__repo, state, code))
	var way := "no open road"
	for town: String in towns:
		if Msg.is_ok(towns[town]) and SupplyLines.cut_point(__repo, state, SupplyLines.road_px(__repo, state, code, town)).is_empty():
			if TownStores.stock_of(state, town).total() >= EMPTY:
				way = "another town open"
				break
			way = "open but empty"
	return "%s, %s, %s" % [who, "seen" if __cutter in Sight.seen_foes(__repo, state) else "unseen", way]


## The enemy that stands nearest to where the road is `cut`: a host's column, a garrison by its own town, or
## another; "nobody now" once the road is free again.
func __who_cuts(cut: Dictionary) -> String:
	if cut.is_empty():
		return "nobody now"
	var state := __state()
	var player := __repo.resolve_realm("player_realm")
	var best := ""
	var least := INF
	for code: String in ArmySystem.roster(__repo, state):
		var far := Units.position_of(__repo, state, Units.row(__repo, code, state)).distance_to(cut["at"])
		if far < least and ArmySystem.realm_of(__repo, code, state) != player:
			least = far
			best = code
	__cutter = best
	var foe := Units.record(state, best)
	if foe != null and foe.host != "":
		return "a host: %s" % HostMind.role_of(__repo, state, foe.host)
	return "the town besieged" if best in ArmyGround.defenders_of(__repo, state, __town) else "a garrison elsewhere"


func __food_days(code: String) -> int:
	return ArmyStores.days_in_hand(__state().regiments[code].supplies, ArmyStores.supply_use(__repo, Units.row(__repo, code, __state()), __state()))


func __living() -> int:
	return __codes.reduce(func(sum: int, code: String) -> int:
		return sum + (MilitaryRoster.living(__state(), code) if __state().regiments.has(code) else 0), 0)


func __trace() -> void:
	var state := __state()
	var rec := SiegeOrders.of(__repo, state, __town)
	var lines := ", ".join(__codes.filter(func(code: String) -> bool: return state.regiments.has(code)).map(func(code: String) -> String:
		var far := Vector2(state.regiments[code].at() - MapManors.town_point_m(__repo, __town)).length()
		return "%s %d km food %d %s" % [state.regiments[code].order, roundi(far / 1000.0), __food_days(code), SupplyLines.state_of(state, code)]))
	if SiegeOrders.of(__repo, state, __town) == null:
		print("  day %d on the road, %d men, %s" % [state.absolute_day(), __living(), lines])
		return
	print("  day %d of the siege: %d men, ways %d of %d shut, stores %d, walls %d, ladders %d%%, engines %d, defenders %d, odds %d, %s" % [
		int(__out["days"]), SiegeTactics.pool(__repo, state, Siege.of_town(state, __town)), rec.closed_ways(), rec.entries.size(),
		rec.stores, rec.integrity, SiegeTactics.ladders_percent(__repo, state, rec), rec.engines_built, SiegeSystem.garrison_fit(__repo, state, __town), SiegeStorm.known_odds(__repo, state, Siege.of_town(state, __town)), lines])


func __told(row: Dictionary) -> String:
	return "%s %s after %d days (%s, %d defenders), word of it after %d, road %d, ladders %d, breach %d (%d engines), hungry %d, storms %d (%d thrown back), best odds %d, men %d, lost %d, dead %d and in the field %d, foes dead %d and in the field %d, unfed on %d days, %d of %d days of a regiment, lines cut by %s, relief day %d %s, met day %d %s, fights %s, refused %s" % [
		row["end"], row["by"], row["days"], row["town"], row["defenders"], row["learnt"], row["road"], row["ladders"], row["breached"], row["engines"],
		row["starving"], row["storms"], row["repulsed"], row["odds"], row["men"], row["lost"], row["storm_dead"], row["field_dead"],
		row["storm_foes_dead"], row["field_foes_dead"], row["unfed"], row["unfed_regiment_days"], row["regiment_days"], row["cut_by"], row["relief"], row["relief_by"],
		row["relief_met"], row["relief_end"], row["fights"], row["refused"]]


func __summed(rows: Array) -> String:
	var won := rows.filter(func(row: Dictionary) -> bool: return row["end"] == "taken")
	var opened := rows.filter(func(row: Dictionary) -> bool: return int(row["days"]) > 0)
	var days: int = won.reduce(func(sum: int, row: Dictionary) -> int: return sum + int(row["days"]), 0)
	return "%d of %d opened, %d taken in %.1f days, %d relieved, %d with a day unfed" % [opened.size(), rows.size(), won.size(),
		float(days) / maxi(1, won.size()), rows.filter(func(row: Dictionary) -> bool: return int(row["relief"]) != NEVER).size(),
		rows.filter(func(row: Dictionary) -> bool: return int(row["unfed"]) > 0).size()]
