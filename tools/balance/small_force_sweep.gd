extends SceneTree
## The four choices of a small force of the crown's (SmallForce) against the enemies it may meet, for tuning
## their rows in data/battle/balance.csv and tactics.csv:
##   Godot --headless --path . -s tools/balance/small_force_sweep.gd [-- --seeds N --leader plain --foes 100,150 --set key=value,key=value]
## One unit of the crown's foot alone against one of the enemy's, in the kernel's own days from the choice to
## the end of the battle, the enemy's tactic each of the foot's in turn. Three leaders: poor (martial and
## boldness 30), plain (50) and able (75). A row a leader and an enemy, for each choice: the fields won in
## per cent, our men left alive and free, the enemy's lost (dead and wounded) in per cent of what each
## brought, and the rounds. `eight`: the same men led in the eight tactics, as if they could form them.

const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const OURS := 150
const FOES: Array[int] = [100, 150, 200, 300, 310, 400, 600, 900]
const LEADERS := {"poor": 30, "plain": 50, "able": 75}
const MORALE := 70
const DAYS := 60

var __set := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[args.find("--seeds") + 1]) if args.has("--seeds") else 24
	if args.has("--set"):
		for part: String in args[args.find("--set") + 1].split(","):
			__set[part.get_slice("=", 0)] = float(part.get_slice("=", 1))
	var enemies: Array[int] = FOES
	if args.has("--foes"):
		enemies.assign(Array(args[args.find("--foes") + 1].split(",")).map(func(men: String) -> int: return int(men)))
	for leader: String in LEADERS:
		if args.has("--leader") and args[args.find("--leader") + 1] != leader:
			continue
		print("\n%s leader, %d men: won %% / our men left %% / enemy lost %% / rounds" % [leader, OURS])
		for foes: int in enemies:
			var pressed := foes > OURS * 2
			var line := "  against %4d" % foes
			for choice: String in ["eight"] + (SmallForce._DESPERATE if pressed else [SmallForce._HARRY, SmallForce.NIGHT_RAID] as Array[String]):
				line += "   %-10s %3.0f /%4.0f /%4.0f /%5.1f" % ([choice] + __mean(choice, foes, LEADERS[leader], seeds))
			print(line)
	quit()


func __mean(choice: String, foes: int, skill: int, seeds: int) -> Array:
	var sum := [0.0, 0.0, 0.0, 0.0]
	for number: int in seeds:
		var one := __battle(choice, foes, skill, number)
		for i: int in 4:
			sum[i] += one[i]
	return sum.map(func(all: float) -> float: return all / seeds)


func __battle(choice: String, foes: int, skill: int, number: int) -> Array:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9000 + number, ["infantry"], ["infantry"], OURS)
	for key: String in __set:
		f.repo.balance[key] = __set[key]
	Drawn.set_arm(f.repo, f.state, f.def[0], "infantry", foes)
	for code: String in f.att + f.def:
		var entry := Regiment.edit_of(f.state, code)
		entry.morale = MORALE
		entry.training = 50
		entry.stance = ArmySystem.STANCE_DEFAULT
	# half of them met the crown on its way, half it met on theirs
	if number % 2 == 1:
		var came: Battle.Side = f.battle.att
		f.battle.att = f.battle.def
		f.battle.def = came
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	var crown := BattleParley.crown_side(f.state, f.battle)
	var leader := __leader(f, skill)
	f.battle.side(crown).commander = leader
	var foot := BattleTactics._of_arm(f.repo, BattleTactics._FOOT)
	f.battle.conduct.tactics = {f.def[0]: foot[number / 2 % foot.size()]}
	if choice == "eight":
		f.battle.conduct.tactics[f.att[0]] = BattleTactics._choose(f.repo, foot, [BattleTactics._FOOT] as Array[String], skill, BattleOrders.kind(f.battle, crown))
	else:
		SmallForceFate._take(f.repo, f.state, f.battle, choice)
	for day: int in DAYS:
		if Battle.by_id(f.state, Drawn.ID) == null:
			break
		Drawn.next_day(f)
		BattleSystem.step_battle(f.repo, f.state, Drawn.ID)
		Drawn.flee(f)
	var record := BattleRecord.find(f.state, Drawn.ID)
	var won := record != null and record.outcome != null and record.outcome.winner == crown
	return [100.0 * float(won), 100.0 * MilitaryRoster.living(f.state, f.att[0]) / OURS,
		100.0 * (foes - MilitaryRoster.fit(f.state, f.def[0])) / foes, float(record.rounds) if record != null else float(f.battle.rounds)]


func __leader(f: Dictionary, skill: int) -> String:
	var ids: Array = f.state.people.characters.keys().filter(func(id: String) -> bool: return id != "you")
	ids.sort()
	var man := Character.edit_of(f.state, ids[0])
	man.skills["sk_martial"] = skill
	man.attributes["boldness"] = skill
	return ids[0]
