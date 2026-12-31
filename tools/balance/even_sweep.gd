extends SceneTree
## Even field battles, six units a side, to weigh who wins them: the side that attacks or the one that
## holds, the crown or the enemy, and how many nobody wins:
##   Godot --headless --path . -s tools/balance/even_sweep.gd [-- --seeds N --from N
##       --mix mixed,foot,horse --set battle_tactic_stance_permille=40,battle_max_rounds=15
##       --turned --flat --lines --rite pray --men 500 --foe-men 750 --morale 50 --first-morale 90
##       --training 30 --learned knights_oath --arms halberdier,heavy_infantry
##       --leaves crown,foe --after 0,2 --charge]
## Every unit has 600 men of one arm and 80 morale, other units and commanders each seed; each side
## fights by its commanders' picks. Every seed is played twice a mix, with the crown attacking and
## holding. The crown comes from the west, whose ground lies lower: `--turned` has it come from the
## east, `--flat` makes all ground alike.
## `--rite` is the rite asked for before each battle (an answer of BattleKingsRite), and the
## last figure says in how many he did it. These units have no noble at their head who could be raised to
## banneret; `--first-morale`, the heart of the crown's first unit alone, stands for what that is worth in
## a fight. `--men` and `--foe-men` give the crown's units and the enemy's other numbers (at most 1000; of horse
## half are riders, Arm.crew), `--morale` the crown's men
## another heart; `--training` gives the crown's men that training, and the enemy keeps what he opens with.
## `--arms` sets arm against arm: all six of the crown's units are of the first, all six of the enemy's of the second.
## `--leaves` is the side ordered off the field (`crown` or `foe`), once `--after` rounds are fought (0: on the
## day the lines stand drawn up); of several of either, each case has a tally of its own. It counts, a battle, the men each side lost from that order to the
## battle's end, dead, wounded and taken, and how many of a hundred that is of those who left; `told`, in a line of
## JSON, is what the order said it would cost the crown.
## `--charge` has all horse take the charge as their tactic, whatever their commanders would, and counts what they and the
## units they strike lose, dead and wounded, in the rounds of their charges, and in the whole battle.
## `--learned` is what the crown's realm has mastered (LearningRule.code). The dead of a tally
## are the crown's and the enemy's, a battle. `--set` plays with other values of the balance tables, `--lines` adds a line of JSON a battle.

const SuiteData := preload("res://tests/suite_data.gd")
const Field := preload("res://tests/battle_field.gd")
const Play := preload("res://tests/invasion_play.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const MEN := 600
const MORALE := 80
const UNITS := 6
const LAST_DAY := 30
## Mix -> the arm of each unit, in the order the units take their cells.
const MIXES := {"mixed": ["infantry", "infantry", "cavalry", "archers", "infantry", "cavalry"],
	"foot": ["infantry", "infantry", "infantry", "archers", "archers", "infantry"],
	"horse": ["cavalry", "infantry", "cavalry", "cavalry", "archers", "infantry"]}

var __args := OS.get_cmdline_user_args()
var __repo: DataRepository
var __spot := Vector2i.ZERO   # the ground they all fight on
var __leaves := ""   # the side ordered off in the case under way, crown or foe, and after how many rounds
var __after := 0
var __land: Array = []   # the crown's units to draw from


func _initialize() -> void:
	__repo = DataRepository.load_all("res://data")
	for pair: String in __option("--set", "").split(",", false):
		__repo.balance[pair.get_slice("=", 0)] = int(pair.get_slice("=", 1))
	if "--flat" in __args:
		__repo.army_terrain.clear()
		__repo.balance["army_height_bonus_permille_per_100m"] = 0
	__spot = Field.ground(__repo)
	__land = Play.land_regiments(__repo, 100)
	for leaves: String in __option("--leaves", "").split(","):
		for after: String in __option("--after", "0").split(","):
			__leaves = leaves
			__after = int(after)
			if leaves != "":
				print("LEAVES %s after %s rounds" % [leaves, after])
			__play_case()
	quit()


func __play_case() -> void:
	var from := int(__option("--from", "1"))
	var sum := {}
	for mix: String in __option("--mix", ",".join(MIXES.keys())).split(","):
		var here := {}
		for seed_value: int in range(from, from + int(__option("--seeds", "18"))):
			for crown: String in Battle.SIDES:
				var out := __battle(mix, crown, seed_value)
				for tally: Dictionary in [here, sum]:
					__count(tally, out, crown)
				if "--lines" in __args:
					print("LINE ", JSON.stringify(out.merged({"mix": mix, "crown": crown, "seed": seed_value})))
		print("%-6s %s" % [mix, __told(here)])
	print("%-6s %s" % ["all", __told(sum)])


func __option(name: String, fallback: String) -> String:
	var at := __args.find(name)
	return __args[at + 1] if at >= 0 and at + 1 < __args.size() else fallback


func __count(tally: Dictionary, out: Dictionary, crown: String) -> void:
	var won := String(out["winner"])
	for key: String in ["battles", "drawn"] if won == "" else ["battles", won, "crown" if won == crown else "foe"]:
		tally[key] = int(tally.get(key, 0)) + 1
	tally["rites"] = int(tally.get("rites", 0)) + int(out["rite"])
	for key: String in ["left_men", "left_lost", "stay_lost", "charges", "riders_lost", "struck_lost"]:
		tally[key] = int(tally.get(key, 0)) + int(out.get(key, 0))
	for side: String in out["dead"]:
		var whose := "crown_dead" if side == crown else "foe_dead"
		tally[whose] = int(tally.get(whose, 0)) + int(out["dead"][side])


func __told(tally: Dictionary) -> String:
	@warning_ignore("integer_division")
	var left := "" if __leaves == "" else " | after the order %d of %d left lost (%.1f in 100), the others %d" % [
		int(tally.get("left_lost", 0)) / int(tally["battles"]), int(tally.get("left_men", 0)) / int(tally["battles"]),
		100.0 * int(tally.get("left_lost", 0)) / maxi(1, int(tally.get("left_men", 0))), int(tally.get("stay_lost", 0)) / int(tally["battles"])]
	if "--charge" in __args:
		var charges := maxi(1, int(tally.get("charges", 0)))
		left += " | charges %d: the horse lost %.1f each, the struck %.1f" % [int(tally.get("charges", 0)),
			1.0 * int(tally.get("riders_lost", 0)) / charges, 1.0 * int(tally.get("struck_lost", 0)) / charges]
	return "attackers %d, holders %d | crown %d, enemy %d | drawn %d of %d | rites %d | dead %d, %d" % [tally.get("att", 0), tally.get("def", 0),
		tally.get("crown", 0), tally.get("foe", 0), tally.get("drawn", 0), tally["battles"], tally.get("rites", 0),
		int(tally.get("crown_dead", 0)) / int(tally["battles"]), int(tally.get("foe_dead", 0)) / int(tally["battles"])] + left


## One battle to its end: `{winner (the side that kept the field, "att", "def" or ""), why, rounds, units}`. `units`: a row each, as
## it stood after the first round.
func __battle(mix: String, crown: String, seed_value: int) -> Dictionary:
	var state := __field(mix, crown, seed_value)
	var engine := TickEngine.new(__repo)
	var first := state.absolute_day()
	var main := -1
	var out := {"winner": "", "why": "never", "rounds": 0, "units": [], "falls": [], "rite": false, "dead": {}}
	var leaver := "" if __leaves == "" else (crown if __leaves == "crown" else ("def" if crown == "att" else "att"))
	var men := {}
	while state.absolute_day() - first < LAST_DAY:
		if leaver != "" and men.is_empty() and __time_to_leave(state, main):
			for side: String in Battle.SIDES:
				men[side] = Battle.by_id(state, main).side(side).codes()
			out["left_men"] = __fit(state, men[leaver])
			out["stay_lost"] = __fit(state, men["def" if leaver == "att" else "att"])
			if __leaves == "crown":
				out["told"] = BattlePursuit.forecast(__repo, state, Battle.by_id(state, main), men[leaver])
			Battle.edit_of(state, main).side(leaver).order = Battle.Order.new("retreat", Msg.make("battle.reason.host_draws_off"))
		if "--charge" in __args and main >= 0 and Battle.by_id(state, main) != null:
			__order_charge(state, Battle.edit_of(state, main))
		var today := state.absolute_day()
		var day := __day(engine, state)
		if day.status != "complete":
			push_error("even_sweep: the day waits: %s" % day.error)
			return out
		for news in day.journal.battles:
			if news.kind == BattleNews.START and main < 0:
				main = news.battle_id
			if news.battle_id != main:
				continue
			if news is BattleNews.Rite:
				out["rite"] = true
			if news is BattleNews.Round:
				if "--charge" in __args:
					__count_charges(state, news as BattleNews.Round, out, today)
				(out["falls"] as Array).append((news as BattleNews.Round).drawn.pairs.map(func(p: LinePair) -> Array:
					return [p.kind, p.outcome.tier, p.outcome.att_power, p.outcome.def_power]))
			if news is BattleNews.Over:
				if not men.is_empty():
					out["left_lost"] = int(out["left_men"]) - __fit(state, men[leaver])
					out["stay_lost"] = int(out["stay_lost"]) - __fit(state, men["def" if leaver == "att" else "att"])
				out["why"] = (news as BattleNews.Over).why
				out["rounds"] = (news as BattleNews.Over).rounds
				for record in state.battle.battle_records:
					for side: String in Battle.SIDES:
						out["dead"][side] = int(out["dead"].get(side, 0)) + record.personnel.side(side).dead
				out["winner"] = BattleRecord.find(state, Battle.canonical(state, main)).kept_by()
				return out
		var battle := Battle.by_id(state, main)
		if battle != null and battle.rounds == 1 and (out["units"] as Array).is_empty():
			for side: String in Battle.SIDES:
				for code: String in battle.side(side).units:
					out["units"].append(__row(state, battle, side, code))
	return out


## Once the units have their tactics, those of the horse become the charge.
func __order_charge(state: GameState, battle: Battle) -> void:
	if battle.conduct.tactics == null:
		return
	for side: String in Battle.SIDES:
		for code: String in battle.side(side).units:
			if BattleTacticUse.arm_of(__repo, state, code) == BattleTactics._HORSE:
				battle.conduct.tactics[code] = "charge"


## Adds to `out` what the horse that charged in the round `event`, fought `today`, lost in it, and those they struck.
func __count_charges(state: GameState, news: BattleNews.Round, out: Dictionary, today: int) -> void:
	for pair in news.drawn.pairs:
		for side: String in Battle.SIDES:
			var code := pair.main(side)
			var foe := pair.main("def" if side == "att" else "att")
			var r := Units.record(state, code)
			if r == null or r.tie.charge == null or r.tie.charge.ready_day != BattleTactics._ready_after(__repo, "charge", today):
				continue
			for row: Array in [["riders", code], ["struck", foe]]:
				var lost: BattleNews.Toll = news.results.get(row[1])
				if lost != null:
					out[row[0] + "_lost"] = int(out.get(row[0] + "_lost", 0)) + lost.dead + lost.wounded
			out["charges"] = int(out.get("charges", 0)) + 1


## Whether the morning has come on which the side that `--leaves` is ordered off.
func __time_to_leave(state: GameState, id: int) -> bool:
	var battle := Battle.by_id(state, id)
	return battle != null and battle.rounds == __after and (__after > 0 or BattleDeployment._drawn_up(__repo, state, battle))


func __fit(state: GameState, codes: Array) -> int:
	return codes.reduce(func(sum: int, code: String) -> int: return sum + MilitaryRoster.fit(state, code), 0)


## The day, with the parley refused and every other question answered as the commanders would.
func __day(engine: TickEngine, state: GameState) -> TickEngine.Day:
	var out := engine.resolve_day(state)
	while out.status == "blocked":
		var asked := out.decision
		var answer := Play.unattended_choice(__repo, state, asked)
		if String(asked["kind"]) == BattleParley.KIND:
			answer = __parley_answer(asked)
		elif answer == "":
			answer = String(asked["choices"][0])
		if engine.resolve_decision(state, String(asked["token"]), answer).status != "accepted":
			break
		out = engine.resolve_day(state)
	return out


## The rite asked for where one is offered; the envoys and the champions are sent back.
func __parley_answer(asked: Dictionary) -> String:
	var choices: Array = asked["choices"]
	if String(asked["step"]) == BattleKingsRite.STEP and "--rite" in __args:
		for choice: String in choices:
			if choice.begins_with(__option("--rite", "")):
				return choice
	return "pass" if "pass" in choices else "refuse"


func __field(mix: String, crown: String, seed_value: int) -> GameState:
	var state := SuiteData.summoned(__repo, SuiteData.campaign(__repo, seed_value))
	for host: RaidHost in __repo.raid_hosts:
		for code: String in ArmySystem.host_units(__repo, null, host):
			if not state.force.foes.has(code) and not Units.is_naval(__repo, code):
				state.force.put_foe(code, ArmySystem.starting_state(__repo, Units.row(__repo, code, state), state))
	if "--learned" in __args:
		SuiteData.master(__repo, state, __option("--learned", ""))
	var ours := __drawn(state, __land, seed_value)
	var foes := __drawn(state, state.force.foes.keys(), seed_value)
	for code: String in state.force.foes.keys():
		if not code in foes:
			state.force.foes.erase(code)
	Play.park_army(__repo, state, __spot)
	var west := 1 if "--turned" in __args else -1
	__stand(state, ours, __arms_of(mix, 0), west, crown == "att", int(__option("--men", str(MEN))), int(__option("--morale", str(MORALE))))
	for code: String in ours:
		Regiment.edit_of(state, code).training = int(__option("--training", str(__repo.bal("army_start_training"))))
	Regiment.edit_of(state, ours[0]).morale = int(__option("--first-morale", __option("--morale", str(MORALE))))
	__stand(state, foes, __arms_of(mix, 1), -west, crown == "def", int(__option("--foe-men", str(MEN))), MORALE)
	for code: String in foes:
		var column := Regiment.edit_of(state, code)
		column.extra["battle_plan"] = "attack" if crown == "def" else "hold"
		column.host = ""   # of no host: nobody weighs the fight each morning and draws off (EnemyAnswer)
	SuiteData.clear_hosts(state)
	SuiteData.no_seats(state)   # a unit that keeps its town's seat would fight in the field as if behind its walls (ArmySeats.seated_in)
	return state


## The arm of each unit of a side (0 the crown's, 1 the enemy's): the mix's, or the one `--arms` gives that side.
func __arms_of(mix: String, side: int) -> Array:
	var given := __option("--arms", "").split(",", false)
	if given.is_empty():
		return MIXES[mix]
	var out := []
	out.resize(UNITS)
	out.fill(given[side])
	return out


## Six of `codes` that can fight under a commander, other ones each seed.
func __drawn(state: GameState, codes: Array, seed_value: int) -> Array:
	var able := codes.filter(func(code: String) -> bool:
		return not Units.is_naval(__repo, code) and Units.can_fight(__repo, state, code) and UnitRoster.commander_of(state, code) != "")
	able.sort()
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value * 7919
	for i: int in range(able.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var kept: String = able[i]
		able[i] = able[j]
		able[j] = kept
	return able.slice(0, UNITS)


## `codes` of `arms` on their side of the ground (`way` -1 or 1), marching through it or waiting at it.
func __stand(state: GameState, codes: Array, arms: Array, way: int, marches: bool, men: int, morale: int) -> void:
	for i: int in codes.size():
		Drawn.set_arm(__repo, state, codes[i], arms[i], men)
		var from := __spot + Vector2i(way * (6000 if marches else 1500), (i * 2 - 5) * 600)
		Play.place(__repo, state, codes[i], from, ArmySystem.ORDER_MARCH if marches else ArmySystem.ORDER_GARRISON)
		var unit := Regiment.edit_of(state, codes[i])
		if marches:
			unit.dest_x_m = __spot.x - way * 12000
			unit.dest_y_m = from.y
		unit.supplies = 400000
		unit.morale = morale
		unit.stance = ArmySystem.STANCE_DEFAULT


func __row(state: GameState, battle: Battle, side: String, code: String) -> Dictionary:
	var person: Character = state.people.characters.get(UnitRoster.commander_of(state, code)) as Character
	var row := {"code": code, "side": side, "crown": not Units.is_foe(state, code), "arm": BattleTacticUse.arm_of(__repo, state, code),
		"tactic": BattleTacticUse.of(battle, code), "boldness": person.attributes.get("boldness", 50) if person != null else -1,
		"training": Units.record(state, code).training}
	var foe := BattleLines.opposite(battle, code)
	var strength := BattleRounds._unit_strength(__repo, state, code, func(c: String) -> String: return BattleSystem.stance_of(state, c),
		BattleRounds.unit_action(__repo, state, battle, code).kind == "attack", [foe] if foe != "" else [])
	row["base"] = strength.get("base", 0)
	row["power"] = strength.get("power", 0)
	row["foe"] = foe
	for factor: Dictionary in strength.get("factors", []):
		var source := String(factor["source"])
		row["tactic:own" if source.begins_with("tactic") else source] = factor["permille"]
	return row
