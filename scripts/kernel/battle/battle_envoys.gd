class_name BattleEnvoys
extends RefCounted
## The envoys before a field battle (docs/design/BATTLE_PARLEY.md §5.1): when they ride, what the
## enemy opens with, what the king may answer, what the enemy takes, and what an agreement does.
## BattleParley calls it before the champions' step. It draws nothing: every answer is a score.
## The rules above `decision` are pure reads; `answer` writes.

const STEP := "envoys"

## A term, as it stands in a decision: "pay:<gold>", "truce", "leave" or "defiance" (no terms).
const __PAY := "pay:"
const __TRUCE := "truce"
const __LEAVE := "leave"
const __DEFIANCE := "defiance"

## The king's answers: "accept" the opening, "offer:<term>" of his own, or "refuse".
const __ACCEPT := "accept"
const OFFER := "offer:"
const REFUSE := "refuse"

## What an agreement comes to, and the code its battle ends by (BattleSystem._ENDS).
const __PAID_HOME := "paid_home"
const __PAID_TRUCE := "paid_truce"
const __AGREED_TRUCE := "truce"
const __FOE_LEAVES := "foe_leaves"
const CROWN_LEAVES := "crown_leaves"
const ENDS := {__PAID_HOME: "terms_foe", __PAID_TRUCE: "truce", __AGREED_TRUCE: "truce",
	__FOE_LEAVES: "terms_foe", CROWN_LEAVES: "terms_crown"}

## The roles whose terms bind a mixed host, the strictest first.
const __STRICTEST := [RaidHost.ROLE_MAIN, RaidHost.ROLE_RESERVE, RaidHost.ROLE_RAIDER]
## The traits of a man whom gold moves (character_traits.csv).
const __GRASPING := ["venal", "vain"]


## The hosts a parley with `battle`'s enemy binds, in code order: every one with a unit in it. None
## when a unit there has no host or the rebels', a host is going home, or one parleyed too lately.
static func bound_hosts(repo: DataRepository, state: GameState, battle: Battle) -> Array[String]:
	var out: Array[String] = []
	var foe := BattleParley.other_side(BattleParley.crown_side(state, battle))
	for code: String in battle.side(foe).units:
		var row: Regiment = state.foes.get(code)
		var host := row.host if row != null else ""
		if not EnemyHost.role_of(repo, state, host) in __STRICTEST or not state.force.hosts.has(host) or EnemyHost.homeward(state, code):
			return []
		if not host in out:
			out.append(host)
	out.sort()
	return [] if BattleParley._in_cooldown(state, battle, foe) else out


## The bound host whose role is the strictest: its role decides what the enemy may grant.
static func __leading_host(repo: DataRepository, state: GameState, hosts: Array[String]) -> String:
	for role: String in __STRICTEST:
		for host: String in hosts:
			if EnemyHost.role_of(repo, state, host) == role:
				return host
	return ""


## Whether the enemy may go home on terms: a foray, with no host of the invasion beside it.
static func __may_go_home(repo: DataRepository, state: GameState, hosts: Array[String]) -> bool:
	return EnemyHost.role_of(repo, state, __leading_host(repo, state, hosts)) == RaidHost.ROLE_RAIDER


## The one who speaks for `side`: its commander while he still leads a unit of it (a duel may have cost
## it him today), else its ablest officer; "" for none.
static func speaker(repo: DataRepository, state: GameState, battle: Battle, side: String) -> String:
	var person := battle.side(side).commander
	return person if state.people.characters.has(person) and BattleParley.unit_of(state, battle, side, person) != "" \
		else BattleCommand._select(state, BattleParley.champions(repo, state, battle, side), "")


## Whether envoys ride today: the lines stand (BattleParley._stands_ready) and the enemy can bind
## himself (`bound_hosts`).
static func _due(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	return BattleParley._stands_ready(repo, state, battle) and not bound_hosts(repo, state, battle).is_empty()


## The gold the enemy asks: a share of what the richest target of the bound hosts yields in a month
## (ManorBars.month_of), in whole tens, never under the floor.
@warning_ignore("integer_division")  # whole gold
static func __price(repo: DataRepository, state: GameState, hosts: Array[String]) -> int:
	var month := 0
	for host: String in hosts:
		var record := EnemyHost.of(state, host)
		var target := record.target_id
		if target != "":
			var cell := MapManors.target_cell(repo, record.target_kind, target)
			if cell >= 0:
				month = maxi(month, ManorBars.month_of(repo, state, cell))
	return maxi(month * int(repo.bal("envoys_price_permille")) / 10000 * 10, int(repo.bal("envoys_price_min")))


## How much the enemy would rather not fight, in points: his odds as he weighs any fight
## (EnemyAnswer.engages), his men's morale, his days of supply, and his commander's boldness and temper.
## Above 0 he would be glad of terms, below it he wants the battle.
static func __reluctance(repo: DataRepository, state: GameState, battle: Battle, hosts: Array[String]) -> int:
	var crown := BattleParley.crown_side(state, battle)
	var foe := BattleParley.other_side(crown)
	var theirs: Array = battle.side(foe).units
	var ours: Array = battle.side(crown).units
	var stance := func(code: String) -> String: return BattleSystem.stance_of(state, code)
	var odds := BattleRounds.odds_permille(BattleRounds.side_power(repo, state, theirs, stance, true, ours),
		BattleRounds.side_power(repo, state, ours, stance, false, theirs))
	var morale := 0
	for code: String in theirs:
		var r := Units.record(state, code)
		morale += r.morale if r != null else 0
	@warning_ignore("integer_division")  # whole points
	morale /= theirs.size()
	var days := -1
	for host: String in hosts:
		var least := ArmyStores.least_days(repo, state, host)
		days = least if days < 0 else mini(days, least)
	var chief: Character = state.people.characters.get(speaker(repo, state, battle, foe)) as Character
	var boldness := 50 if chief == null else int(chief.attributes.get("boldness", 50))
	var temper := 50 if chief == null else int(chief.attributes.get("temper", 50))
	return 500 - odds + int(repo.bal("envoys_per_morale")) * (int(repo.bal("envoys_morale_even")) - morale) \
		+ int(repo.bal("envoys_per_supply_day")) * maxi(0, int(repo.bal("envoys_supply_days")) - days) \
		- int(repo.bal("envoys_per_boldness")) * (boldness - 50) - int(repo.bal("envoys_per_temper")) * (temper - 50)


## How far gold moves the enemy, per mille: his doctrine's greed, and his commander's own.
static func __greed(repo: DataRepository, state: GameState, battle: Battle, hosts: Array[String]) -> int:
	var out := EnemyHost.doctrine_of(repo, state, __leading_host(repo, state, hosts)).greed_permille
	var foe := BattleParley.other_side(BattleParley.crown_side(state, battle))
	var chief: Character = state.people.characters.get(speaker(repo, state, battle, foe)) as Character
	if chief != null:
		for code: String in __GRASPING:
			if code in chief.traits:
				out += int(repo.bal("envoys_grasping_permille"))
	return out


## What the enemy opens with. One who would rather not fight asks a truce; one who wants the battle
## has no terms; between them, one who is much the stronger and not greedy bids the crown leave, and
## the rest ask gold.
static func _opening(repo: DataRepository, state: GameState, battle: Battle) -> String:
	var hosts := bound_hosts(repo, state, battle)
	var want := __reluctance(repo, state, battle, hosts)
	if want >= int(repo.bal("envoys_open_truce")):
		return __TRUCE
	if want <= int(repo.bal("envoys_open_defiance")):
		return __DEFIANCE
	if want <= int(repo.bal("envoys_open_leave")) and __greed(repo, state, battle, hosts) < int(repo.bal("envoys_greedy_permille")):
		return __LEAVE
	return __PAY + str(__price(repo, state, hosts))


## Whether the enemy takes `term` from the king.
@warning_ignore("integer_division")  # whole points
static func takes(repo: DataRepository, state: GameState, battle: Battle, term: String) -> bool:
	var hosts := bound_hosts(repo, state, battle)
	var want := __reluctance(repo, state, battle, hosts)
	if term == __TRUCE:
		return want >= int(repo.bal("envoys_take_truce"))
	if term == __LEAVE:
		return __may_go_home(repo, state, hosts) and want >= int(repo.bal("envoys_take_leave"))
	var worth := int(repo.bal("envoys_gold_weight")) * gold_of(term) / __price(repo, state, hosts)
	return want + worth * __greed(repo, state, battle, hosts) / 1000 >= int(repo.bal("envoys_take_gold"))


## The gold a term names, 0 for one that names none.
static func gold_of(term: String) -> int:
	return int(term.trim_prefix(__PAY)) if term.begins_with(__PAY) else 0


## Whether the treasury covers `term`.
static func affordable(state: GameState, term: String) -> bool:
	return float(state.metrics.get("treasury", 0.0)) >= float(gold_of(term))


## The king's answers to `opened`: to accept it, one term of his own (half the gold asked, or the
## whole of the price to an enemy who asked none and may go home for it or has no terms at all; a
## truce; that a foray go home), or no terms. A term the treasury cannot cover is left out.
static func __choices_for(repo: DataRepository, state: GameState, battle: Battle, opened: String) -> Array:
	var hosts := bound_hosts(repo, state, battle)
	var home := __may_go_home(repo, state, hosts)
	var out: Array = []
	if opened != __DEFIANCE and affordable(state, opened):
		out.append(__ACCEPT)
	var gold := gold_of(opened)
	if gold > 0:
		@warning_ignore("integer_division")  # half, in whole gold
		gold /= 2
	elif home or opened != __TRUCE:
		gold = __price(repo, state, hosts)
	if gold > 0 and affordable(state, __PAY + str(gold)):
		out.append(OFFER + __PAY + str(gold))
	if opened != __TRUCE:
		out.append(OFFER + __TRUCE)
	if home:
		out.append(OFFER + __LEAVE)
	out.append(REFUSE)
	return out


## What `term` comes to once agreed; `by_crown`: the king asks it of the enemy, not the enemy of him.
static func outcome_of(repo: DataRepository, state: GameState, hosts: Array[String], term: String, by_crown: bool) -> String:
	if term == __TRUCE:
		return __AGREED_TRUCE
	if term == __LEAVE:
		return __FOE_LEAVES if by_crown else CROWN_LEAVES
	return __PAID_HOME if __may_go_home(repo, state, hosts) else __PAID_TRUCE


## What `outcome` costs the king at court.
static func court_price(repo: DataRepository, outcome: String) -> CourtPrice:
	var price := CourtPrice.new()
	match outcome:
		__PAID_HOME, __PAID_TRUCE:
			price.legitimacy = -int(repo.bal("envoys_paid_legitimacy"))
			price.bold = -int(repo.bal("envoys_paid_bold_opinion"))
		CROWN_LEAVES:
			price.legitimacy = -int(repo.bal("envoys_left_legitimacy"))
			price.bold = -int(repo.bal("envoys_left_bold_opinion"))
			price.cautious = int(repo.bal("envoys_left_cautious_opinion"))
	return price


## The envoys' step of a parley: the enemy's opening in `called`, and the king's answers.
static func _decision(repo: DataRepository, state: GameState, battle: Battle) -> BattleRite.Choice:
	var id := battle.id
	var opened := _opening(repo, state, battle)
	var out := BattleRite.Choice.new()
	out.token = "parley:%d:%d:%s" % [id, state.absolute_day(), STEP]
	out.kind = BattleParley.KIND
	out.battle_id = id
	out.step = STEP
	out.called = opened
	out.choices = __choices_for(repo, state, battle, opened)
	return out


## The king's answer to the envoys, carried out.
class Answered:
	extends RefCounted

	var talk: BattleNews.Talk             ## what was said and what it cost
	var over := false                     ## whether the battle ended by it
	var events: Array[BattleNews] = []    ## the day's news


	func _init(line: BattleNews.Talk, p_over: bool, p_events: Array[BattleNews]) -> void:
		talk = line.clone() as BattleNews.Talk
		over = p_over
		events = p_events


## The king's `choice` in `asked` (one of its choices), carried out.
static func _answer(repo: DataRepository, state: GameState, battle: Battle, asked: BattleRite.Choice, choice: String) -> Answered:
	var hosts := bound_hosts(repo, state, battle)
	var line := __line(repo, state, battle, asked, choice)
	var by_crown := choice.begins_with(OFFER)
	var term := asked.called if choice == __ACCEPT else choice.trim_prefix(OFFER)
	if choice != REFUSE and affordable(state, term) and (choice == __ACCEPT or takes(repo, state, battle, term)):
		line.agreed = outcome_of(repo, state, hosts, term, by_crown)
		line.gold = gold_of(term)
	var events: Array[BattleNews] = []
	if __is_news(line):
		events.append(line)
	if line.agreed == "":
		BattleReport._note(battle, events)
		return Answered.new(line, false, events)
	__charge(repo, state, line)
	__carry_out(repo, state, battle, hosts, line, events)
	return Answered.new(line, true, events)


## Whether the talk is told in the day's letter: something was asked, by either side.
static func __is_news(line: BattleNews.Talk) -> bool:
	return line.opening != __DEFIANCE or line.choice.begins_with(OFFER)


## The talk as the battle's report, the day and the window have it. `agreed` "" for no terms.
static func __line(repo: DataRepository, state: GameState, battle: Battle, asked: BattleRite.Choice, choice: String) -> BattleNews.Talk:
	var line := BattleNews.Talk.new(STEP, battle.id, BattleNews.Field.of(battle))
	line.token = asked.token
	line.crown_side = BattleParley.crown_side(state, battle)
	line.crown = speaker(repo, state, battle, line.crown_side)
	line.enemy = speaker(repo, state, battle, BattleParley.other_side(line.crown_side))
	line.opening = asked.called
	line.choice = choice
	return line


## The king pays for what he agreed: the gold, then the court's regard.
static func __charge(repo: DataRepository, state: GameState, line: BattleNews.Talk) -> void:
	var effects := line.effects
	var token := line.token
	var outcome := line.agreed
	var gold := line.gold
	var reason := Msg.make("battle.reason.envoys_left" if outcome == CROWN_LEAVES else "battle.reason.envoys_paid", {"character": line.enemy})
	if gold > 0:
		var paid := WorldLedger.apply(repo, state, "metrics.treasury", -float(gold), reason, token, true)
		effects.append(BattleRite.Moved.of(BattleRite.Moved.GOLD, repo.resolve_realm("player_realm"), roundi(paid.delta), reason))
	var court := court_price(repo, outcome)
	if not court.is_nothing():
		BattleParley._charge_court(repo, state, token, reason, court, effects)


## The battle ends with no winner, and each side does what it agreed to. `events` takes the end.
static func __carry_out(repo: DataRepository, state: GameState, battle: Battle, hosts: Array[String], line: BattleNews.Talk, events: Array[BattleNews]) -> void:
	var outcome := line.agreed
	var crown := line.crown_side
	var ours: Array = battle.side(crown).codes()
	var theirs: Array = battle.side(BattleParley.other_side(crown)).codes()
	if outcome == CROWN_LEAVES:
		for code: String in ours:
			BattleRetreat._fall_back(repo, state, code, battle)
			BattleBreak.let_go(repo, state, code, theirs)
	for host: String in hosts:
		EnemyHost.talked(repo, state, host)
	BattleSystem.close(repo, state, battle, String(ENDS[outcome]), events)
	state.battle.take_off([battle.id])
	if line.gold > 0:
		state.force.host_to_write(__leading_host(repo, state, hosts)).add_plunder(line.gold)
	for host: String in hosts:
		if outcome != CROWN_LEAVES:
			__keep_terms(repo, state, host, ours, outcome in [__PAID_HOME, __FOE_LEAVES])
	ArmyGround.open_out(repo, state, ours + theirs)


## The host keeps the terms its commander gave, all its columns `parley_truce_days` out of reach of
## any battle with `foes` or another: it goes `home`, or it halts and camps under the truce. A
## column in another battle fights that one out. The guard at a camp (EnemyHost.guards_camp) is at home and stays there.
static func __keep_terms(repo: DataRepository, state: GameState, host_code: String, foes: Array, home: bool) -> void:
	if not EnemyHost.guards_camp(state, host_code):
		HostIntent.turn(repo, state, host_code, EnemyHost.MODE_WITHDRAW if home else EnemyHost.MODE_TRUCE, "the terms its commander gave", "",
			HostNews.Turn.TERMS)
	for c: String in EnemyHost.regiments_of(state, host_code):
		if Battle.of(state, c) != null:
			continue
		BattleBreak.let_go(repo, state, c, foes, int(repo.bal("parley_truce_days")))
		if not home:
			ArmyRoute.halt(state, c)
	if home:
		BattleRetreat.march_host_home(repo, state, host_code)
