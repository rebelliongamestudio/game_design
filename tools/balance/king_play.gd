extends RefCounted
## One whole reign under one kind of king, played day by day through the kernel's queue, and what was
## measured in it (issue #1343). Used by tools/balance/kings.gd, which plays many and writes them down,
## and tests/simulation/test_kings.gd.
##
## A king gives only orders a player can give, and pays for them. Events are answered on the day they
## come, by a policy of chapter0_policies.gd; what a battle asks is answered as the commanders would.
##
##   quiet     no order; the cheapest answers
##   steward   each month the council's first suggestion that answers a concern (he has it propose orders for ever);
##             the war below; the cheapest
##   builder   granaries, markets, harbours, mills and workshops on the crown's land, and what they need
##             first, as long as the lord's civil goods last; puts on the market what the factor sells on in a month, so that his
##             price stays up: his own goods first, to the people while they are under the chaplain's line
##             and else for gold, then the grain above the Steward's line; a royal relief when his goods
##             leave them under it; the cheapest
##   soldier   each month a new regiment while two months of wages stay in hand; goes for every host that is
##             over the border and that he can beat, and rides with his army; the most aggressive
##   gentle    tax at LOW_TAX, the stores opened while the people are under the chaplain's line, all unpaid
##             dues forgiven; the war below; the gentlest
##   hard      tax at HIGH_TAX, justice at its severest, unpaid dues pressed, one manor of a house seized a
##             month; the war below; the most aggressive
##   random    two random orders a day (tools/random_orders.gd), random answers
##   mended    random until MENDED_MONTH, the steward from then on
##
## One more is the builder who sells badly, and seven are the quiet king with one habit, to see what that
## habit alone is worth:
##
##   dumper    the builder, but he puts all on the market that the factor takes, each month
##   warden    once the main host stands in its camp, his own regiments go to the crown's town nearest to it
##             and stay; he calls nobody
##   asker     asks the houses for an aid outside custom each month
##   almoner   grants a royal relief whenever it can be granted
##   mason     walls the crown's open towns, the nearest to the main host's camp first, each month as many
##             as leave WAGES_KEPT months of wages in hand
##   castellan the mason and the warden in one: walls, and his own regiments behind the nearest
##   starver   once the main host is over the border, his own regiments go to the middle of the road between its
##             camp and the host, all to one place, and stay; he calls nobody and seeks no battle
##   burner    the starver, but he first sends the strongest of them, up to half, to burn the camp, if they are
##             BURN_ODDS as strong as the foes about it; they join the others when it has burned
##
## And two are the steward with one more way to meet the main host, from the day it gathers in its camp:
##
##   hirer     hires a company of foot, and sends it away once no main host is left in the field
##   raiser    raises a regiment as strong, of the same arm, from the crown's own people
##
## And one knows how a revolt is won:
##
##   captain   the soldier; while lords are in arms against him he besieges the town they muster at, with every
##             regiment that is ready, once those are stronger together than the foes about it. Half of the men before it
##             make ladders, and he storms when his commander's odds are STORM_ODDS or better, or cannot be told
##   reclaimer the captain, who also besieges, one at a time and the nearest to his capital first, each town of the
##             crown's that a foe holds; lords in arms come first
##
## The kings who send regiments out (MARCHERS) feed them as a march's confirm lets a player: a supply line with the
## most wagons from the nearest town behind the regiment that has a month's food in store and an open road. They
## order it the day the regiment has left its town, and from another town when it breaks or its town has nothing left
## and the regiment is under FED_DAYS days in hand. A regiment whose morale is under MORALE they send home, and send again if it stops on the road.
##
## Every king but the random one gives of his own gold when an order is refused for want of it in the treasury and the
## refusal names his own purse.
##
## When the marshal writes that the men are unpaid, all but the quiet king and the seven with one habit give the orders his letter
## offers: the men who stand in the field for nothing go home.
##
## The siege that his council proposes the steward carries through: while his men lie before a town, or are on their way
## to it, he makes ladders and storms as the captain does, and calls nobody away from there or home.
##
## The war of the steward, the gentle and the hard king: when a main host makes for a town of the crown's or
## holds one, he summons the houses and sends every regiment against it, if together they are stronger than the
## foes about it. If they are not within WAIT_DAYS, or no town is at stake, everybody goes home. The soldier
## summons the houses too while a host is over the border. Neither sends his men in one by one: they gather at
## the nearest town that is out of the foe's sight, and strike once those who stand together are the stronger.
##
## What a king knows: where every host stands and how strong it is, as a player does who reads each letter
## and sends his spies. That makes him a little better informed than most players.

const Policies := preload("res://tools/balance/chapter0_policies.gd")
const RandomOrders := preload("res://tools/random_orders.gd")
const KingRevolt := preload("res://tools/balance/king_revolt.gd")
const KingCapital := preload("res://tools/balance/king_capital.gd")

const KINGS: Array[String] = ["quiet", "steward", "builder", "soldier", "gentle", "hard", "random", "mended"]
const PROBES: Array[String] = ["dumper", "warden", "asker", "almoner", "mason", "castellan", "captain", "hirer", "raiser", "starver", "burner", "reclaimer"]
const ANSWERS := {"dumper": "cheapest", "warden": "cheapest", "asker": "cheapest", "almoner": "cheapest", "mason": "cheapest", "castellan": "cheapest", "captain": "aggressive", "reclaimer": "aggressive", "hirer": "cheapest", "raiser": "cheapest", "starver": "cheapest", "burner": "cheapest", "quiet": "cheapest", "steward": "cheapest", "builder": "cheapest", "soldier": "aggressive",
	"gentle": "gentle", "hard": "aggressive"}
const MARCHERS: Array[String] = ["steward", "soldier", "gentle", "hard", "warden", "castellan", "captain", "hirer", "raiser", "starver", "burner", "reclaimer"]
const FIGURES: Array[String] = ["treasury", "grain", "legitimacy", "unrest", "peasant_contentment"]
const PURSES: Array[String] = ["lord_gold", "lord_civil", "strategic"]

const WORKS: Array[String] = ["granary", "market", "harbour", "mill", "war_workshop"]
const LOW_TAX := 2
const HIGH_TAX := 8
const RANDOM_ORDERS := 2       ## a day
const LOOK_EVERY := 5          ## days between two looks of the random king at what the crown holds
const MENDED_MONTH := 13
const WAR_EVERY := 5           ## days between two looks at the war
const WAIT_DAYS := 30          ## how long he keeps the houses waiting to be strong enough
const RECRUITS := 1000         ## the men of a regiment the soldier raises
const COMPANY := "ravens"      ## whom the hirer hires
const COMPANY_ARM := "heavy_infantry"
const WAGES_KEPT := 2          ## months of wages he keeps in hand
const TOGETHER_M := 20000      ## within this of one of them, regiments stand together: an army camps that wide round a town
const FED_DAYS := 15           ## days in hand under which a regiment whose supply line fails is given another
const POST_M := 3000           ## the starver moves on when the road runs farther than this from where his men stand
const BURN_ODDS := 1300        ## per mille: at less the burner sends nobody to the camp
const MORALE := 40             ## under it a regiment is not sent into a fight
const STORM_ODDS := 1300       ## per mille: at less the captain does not storm
const LEARN_LAWS := {"patronage": "scholars", "guild_charter": "granted", "knightly_orders": "on", "tournaments": "on"}  ## two laws a side
const NUDGE_M := 700           ## how far a nudge moves a column at the most, each way

var repo: DataRepository
var player: Policies
## Orders the king leaves out ("" for none): the same reign without them shows what they are worth.
var without: Array[String] = []
## The only orders he gives ([] for all of his).
var only: Array[String] = []
## The policy he answers the events by in place of his own (ANSWERS), "" for his own: the captain answers the Duke's
## petition so harshly that nobody rises, and with "cheapest" he fights the revolt that the quiet king has.
var policy := ""
## The reign's nudge, 0 for none. The day the main host first stands in its camp, each of its columns is moved by up
## to NUDGE_M, by a throw of this number: that early, as a king may come to blows with it before it sets out. It is no
## order of the king's and changes no rule: the war takes another course by it, so several nudges of one seed show how
## much of a figure is luck.
var nudge := 0
## What he has his realm learn besides what his kind does (LearningRule.code): he decrees LEARN_LAWS and chooses each
## of these once it is open to him and the gold is there; "none" decrees and chooses nothing. [] for none of it.
var learn: Array[String] = []
## Months between two drills of the army, whatever kind of king he is: 4 is whenever he may (the order's rest),
## 0 none of his own accord.
var drill_every := 0
## The tax rate he decrees on his first day, whatever kind of king he is: 0 leaves it as the reign found it.
var tax := 0
## The month in which a revolt begins whatever the story has made of it (KingRevolt.rise), 0 for none. The reign then
## ends with that war.
var rising := 0
## Whether he heeds what he is told of his capital (KingCapital), whatever kind of king he is.
var heeds := false
## He gives no order before this month, whatever kind of king he is (PROLOGUE_ACTS.md §5.3 has one wake in month
## 28); 0 for none. His matters he answers all the while.
var idle := 0
## Called at the end of each day of a reign, for a trial that looks at the state or changes it (`player`); none by itself.
var each_day := Callable()

var __realm := ""
var __fork_months := 0  ## how long each answer of an event is tried on a copy (answers); 0 for a plain reign
var __forks: Array = []
var __fork_from := 1    ## the months whose events are tried
var __fork_to := 0
var __random: RandomOrders
var __orders := {}     ## action code -> {given, refused, moved: {figure -> sum}}
var __battles := {}    ## battle id -> "won", "lost" or "drawn"
var __fights: Array = []  ## each battle that was fought out, as __count_battle tells it
var __men_lost := {"dead": 0, "captured": 0, "killed": 0}
var __war := {"too_weak": 0, "gathering": 0, "striking": 0}  ## how his looks at a war ended
var __raised := false  ## whether the raiser has his regiment
var __post := Vector2i.ZERO   ## where the starver's and the burner's men stand on the road, metres; ZERO for nowhere yet
var __afield := {}     ## the regiments he has sent out and not yet called home
## Days times regiments of his in the field: "afield" all of them, "hungry" under army_supply_low_days, "empty" with
## nothing to eat, and the empty by the state of their supply line ("none" for no line).
var __food := {}
var __deserters := {}  ## regiment -> the men who have deserted it, those of a regiment that is gone too
var __held := {}       ## the crown's towns a foe holds today
var __turns: Array[String] = []   ## each town that changed hands, with the day
var __burnt: Array = []   ## each camp the crown burned: [host, day]
var __plundered := {}  ## "host cell" of every manor a host took gold from
var __gold := {}       ## why -> what it brought or took of the treasury this year
var __why := {}        ## figure -> why -> how far it moved it in the reign
var __hosts := {}      ## host -> its modes and targets as they changed, with the day
var __events: Array[String] = []
var __missed: Array[String] = []  ## the bond's lines that failed
var __ending := ""
var __nudged_on := 0   ## the day the host was moved, 0 before
var __learned: Array = []   ## what he chose to learn: [month, code]
var __scores: Array = []    ## each month's end: [Renaissance, Chivalry]
var __capital: KingCapital  ## null for a king who does not heed
var __rose := {}   ## who stood where on the day of `rising`; {} without it
var __woke := {}   ## his lost towns in the month `idle`; {} without it


func _init(data: DataRepository) -> void:
	repo = data
	player = Policies.new(data)
	__realm = data.resolve_realm("player_realm")


## One reign of `king` on `seed_value`, `months` long: {king, seed, months, start, month: a row for each month's
## end, year: {month: the fuller row at the end of each twelfth}, orders, battles, fights, men_lost, war, turns, burnt (the camps he burned: host, day), why, minds, hosts, gold, events,
## ending, missed, revolt (KingRevolt.record), rising, rose (KingRevolt.rise), capital (KingCapital.done), learned (month, what), scores (each month's end: Renaissance, Chivalry), remarks (what the councillors said of his deeds: month, who, the deed, the words), state (a hash of the last state), error ("" or why it stopped)}.
func play(king: String, seed_value: int, months: int) -> Dictionary:
	__begin()
	player.start(seed_value)
	if king in ["steward", "mended", "hirer", "raiser"]:   # they live by the council's proposals, the whole reign
		player.run(&"keep_council_phase", [CouncilPhase.GUIDED])
	player.run(&"next_tick")   # the opening month, as GameRoot opens it
	__random = RandomOrders.new(repo, seed_value * 7919)
	var out := {"king": king, "seed": seed_value, "months": months, "without": without, "only": only, "policy": policy, "nudge": nudge, "rising": rising, "heeds": heeds, "idle": idle, "learn": learn,
		"drill_every": drill_every, "tax": tax, "start": __figures(),
		"month": [], "year": {}, "gold": {}}
	out["error"] = __reign(king, months, out)
	out.merge({"nudged_on": __nudged_on, "orders": __orders, "battles": __tally(), "fights": __fights, "men_lost": __men_lost, "war": __war, "turns": __turns, "burnt": __burnt, "events": __events,
		"why": __why, "minds": __minds(), "hosts": __hosts, "ending": __ending, "missed": __missed, "revolt": KingRevolt.record(repo, __state()), "rose": __rose, "woke": __woke,
		"capital": __capital.done if __capital != null else [], "remarks": __remarks(), "learned": __learned, "scores": __scores,
		"state": JSON.stringify(__state().to_dict()).sha256_text().left(16)})
	return out


## The events of a reign of `king`, each with all its answers tried from the same save: [{king, seed, event,
## month, taken, answers: {choice id: the figures `after` months later}}]. Behind the answer the king rules on as he does.
## Only the events of the months `from` to `to` are tried, so that a reign can be split into short runs.
func answers(king: String, seed_value: int, from: int, to: int, after: int) -> Array:
	__fork_months = after
	__fork_from = from
	__fork_to = to
	__forks = []
	play(king, seed_value, to)
	__fork_months = 0
	for row: Dictionary in __forks:
		row.merge({"king": king, "seed": seed_value, "after": after})
	return __forks


## Every answer of the event that waits, each on a copy of its own.
func __fork(king: String, taken: String) -> void:
	var event := __state().court.pending_event
	var save := __state().to_dict()
	var row := {"event": event.event_id, "month": __state().tick, "taken": taken, "answers": {}}
	for choice in event.choices:
		var twin: RefCounted = (get_script() as GDScript).new(repo)
		row["answers"][choice.choice_id] = twin.follow(king, save, choice.choice_id, __state().tick + __fork_months - 1)
	__forks.append(row)


## `king` reigns on from `save` until month `last` has closed: {hosts, error}, as `play` gives them.
func go_on(king: String, save: Dictionary, last: int) -> Dictionary:
	player.kernel = Kernel.new(repo)
	player.run(&"adopt_state", [GameState._from_dict(save)])
	__begin()
	var why := __reign(king, last, {"month": [], "year": {}, "gold": {}})
	return {"hosts": __hosts, "error": why}


## The figures at the end of month `last`, when the event that waits in `save` gets the answer `choice`.
func follow(king: String, save: Dictionary, choice: String, last: int) -> Dictionary:
	player.kernel = Kernel.new(repo)
	player.run(&"adopt_state", [GameState._from_dict(save)])
	__begin()
	player.run(&"apply_event_choice", [choice])
	var why := __reign(king, last, {"month": [], "year": {}, "gold": {}})
	return __figures().merged({"towns_lost": __state().siege.town_losses.size(), "error": why})


## Days on end until month `months` has closed, written into `out`; "" or why a day stopped.
func __reign(king: String, months: int, out: Dictionary) -> String:
	while __state().tick <= months:
		var month := __state().tick
		var rules := __rules_as(king, month)
		if month == rising and __state().realm.revolt == null:
			player.run(&"fixture", [func(live: GameState) -> void: __rose = KingRevolt.rise(repo, live, nudge)])
		__answer(rules)
		if __state().day == 2:   # he hears his whole council every month
			player.run(&"mark_matters_heard", [[], true])
		__rule(rules)
		var before := __figures()
		var day := player.play_day()
		if day.status != Progress.COMPLETE:
			return "stopped on day %d: %s" % [__state().absolute_day(), day.error]
		if nudge > 0 and __nudged_on == 0:
			__nudge()
		__look()
		__count_food()
		if each_day.is_valid():
			each_day.call()
		if not day.ticked:
			__moved(before, "the days between")
		if day.ticked:
			__count_gold()
			for line in player.kernel.current_report.metric_deltas:
				if line.metric in FIGURES:
					__because(line.metric, Msg.key_of(line.reason), line.delta)
			(out["month"] as Array).append(__figures().merged({"army_quality": snappedf(ArmyTraining.quality(repo, __state()), 0.1)}))
			__scores.append(DevelopmentTier.AXES.map(func(axis: String) -> int: return DevelopmentSystem.score(__state(), __realm, axis)))
			if month % 12 == 0 or month == months:
				out["year"][str(month)] = __full_row()
				out["gold"][str(month)] = __gold
				__gold = {}
		if rising > 0 and __state().realm.revolt != null and not __state().realm.revolt.is_open():
			out["year"][str(month)] = __full_row()
			return ""
	return ""


func __begin() -> void:
	__orders = {}
	__battles = {}
	__fights = []
	__men_lost = {"dead": 0, "captured": 0, "killed": 0}
	__war = {"too_weak": 0, "gathering": 0, "striking": 0}
	__raised = false
	__afield = {}
	__post = Vector2i.ZERO
	__food = {"afield": 0, "hungry": 0, "empty": 0, "line": {}}
	__deserters = {}
	__held = {}
	__turns = []
	__burnt = []
	__plundered = {}
	__gold = {}
	__why = {}
	__hosts = {}
	__events = []
	__missed = []
	__ending = ""
	__nudged_on = 0
	__learned = []
	__scores = []
	__rose = {}
	__woke = {}
	__capital = KingCapital.new(repo) if heeds else null


## Moves the main host's columns once they stand in its camp (`nudge`).
func __nudge() -> void:
	var hosts := EnemyHost.hosts_in(repo, __state(), RaidHost.ROLE_MAIN)
	if hosts.is_empty() or ArmySystem.live_regiments(repo, __state(), hosts[0]).is_empty():
		return
	var host := hosts[0]
	__nudged_on = __state().absolute_day()
	player.run(&"fixture", [func(live: GameState) -> void: move_columns(repo, live, host, nudge)])


## Each column of `host` up to NUDGE_M from where it stands, by the throw `by`; one that keeps a place keeps the new one.
static func move_columns(data: DataRepository, state: GameState, host: String, by: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = by
	for code: String in ArmySystem.live_regiments(data, state, host):
		var column := Regiment.edit_of(state, code)
		var step := Vector2i(rng.randi_range(-NUDGE_M, NUDGE_M), rng.randi_range(-NUDGE_M, NUDGE_M))
		column.x_m += step.x
		column.y_m += step.y
		if column.order == ArmySystem.ORDER_GARRISON:
			column.dest_x_m += step.x
			column.dest_y_m += step.y


func __remarks() -> Array:
	return __state().court.remarks.map(func(said: Change.Entry) -> Array:
		return [said.tick, said.source, said.about, Words.text(NameAnswers._of(repo, __state()), said.reason)])


func __state() -> GameState:
	return player.state()


## How `king` rules in `month`: the mended king changes his ways.
func __rules_as(king: String, month: int) -> String:
	if king == "mended":
		return "steward" if month >= MENDED_MONTH else "random"
	return king


# ---- his days ----------------------------------------------------------

func __rule(king: String) -> void:
	var s := __state()
	if king == "random":
		if s.absolute_day() % LOOK_EVERY == 0 or __random.towns.is_empty():
			__random.look_round(s)
		for i in RANDOM_ORDERS:
			__order(__random.order(s, player.kernel.engine.actions), false)
		return
	if s.tick < idle:
		return
	if idle > 0 and __woke.is_empty():
		__woke = KingRevolt.lost(repo, s)
	if s.day == 2:
		if tax > 0 and s.tick == 1:
			__decree("tax_rate", str(tax))
		__learn()
		__drill()
		if not king in ["quiet", "warden", "asker", "almoner", "mason", "castellan", "starver", "burner"]:
			__heed_the_pay()
		match king:
			"steward", "hirer", "raiser": __take_advice()
			"builder": __build(GoodsFactor._a_month(repo, __state()))
			"dumper": __build(GoodsFactor._barns(repo, __state()))
			"soldier", "captain", "reclaimer": __raise()
			"gentle": __be_gentle()
			"hard": __be_hard()
			"asker": __order(ActionRequest.make("AID_ASK", {"occasion": "other"}))
			"almoner": __order(ActionRequest.make("ROYAL_RELIEF"))
			"mason", "castellan": __wall()
	if heeds:
		__guard_the_capital()
	if king in MARCHERS:
		__feed()
	if s.absolute_day() % WAR_EVERY == 0:
		if king == "hirer":
			__hire()
		elif king == "raiser" and __main_host_stands() and not __raised:
			__raised = __raise(COMPANY_ARM, repo.companies[COMPANY].men)
		if king in MARCHERS:
			__rest_the_broken()
		if king in ["steward", "gentle", "hard", "hirer", "raiser"]:
			__defend()
		elif king == "soldier" or king == "captain" and not __besiege_the_seat() \
				or king == "reclaimer" and not __besiege_the_seat() and not __reclaim():
			__attack()
		elif king in ["warden", "castellan"]:
			__watch()
		elif king == "starver":
			__starve(__ready_men())
		elif king == "burner":
			var party := __burn()
			__starve(__ready_men().filter(func(c: String) -> bool: return not c in party))


## Sends whom he is told of to his capital; they are called home when the war is over as all others are.
func __guard_the_capital() -> void:
	for row: Array in __capital.orders(__state(), __able_men()):
		var march: ActionRequest = row[1]
		var code: String = march.params["regiment"]
		if __may(march) and __order(march):
			__afield[code] = true
			__capital.sent(__state(), row[0], code)


## Every matter before the council, answered on the day it comes.
func __answer(king: String) -> void:
	while __state().court.pending_event != null:
		var event := __state().court.pending_event
		var choice := ""
		if king == "random":
			choice = (__random.of(event.choices) as PendingEvent.Choice).choice_id
		else:
			choice = player.pick_of(ANSWERS[king] if policy == "" else policy, player.rows_of(event.event_id, event.choices), 0).choice_id
		if __fork_months > 0 and event.choices.size() > 1 and __state().tick >= __fork_from and __state().tick <= __fork_to:
			__fork(king, choice)
		if event.event_id in ["c0_12", "c0_12p"]:
			__read_bond()
		if event.event_id in Policies.ENDINGS:
			__ending = event.event_id
		__events.append("%s>%s(%d)" % [event.event_id, choice, __state().tick])
		var before := __figures()
		player.run(&"apply_event_choice", [choice])
		__moved(before, "answer " + event.event_id)


## Which lines of the bond that stands the reckoning's figures miss.
func __read_bond() -> void:
	var page := Bond._standing(__state())
	if page == null:
		return
	var branch: String = page.bond.branches[0]
	var figures := Bond._figures_for(__state(), branch)
	for line in Bond._lines(repo, __state(), branch):
		if not line.holds(__state(), repo, figures):
			__missed.append(line.metric)


## Gives an order and writes down what it moved; false when it was refused or is left out.
## Gives an order and writes down how it went. A king who `pays` gives of his own gold where
## the treasury is short (__gives_his_own) and orders again.
func __order(request: ActionRequest, pays := true) -> bool:
	if request.action_code in without or not only.is_empty() and not request.action_code in only:
		return false
	var before := __figures()
	var done: OrderOutcome = player.run(&"try_execute", [request])
	var row: Dictionary = __orders.get_or_add(request.action_code, {"given": 0, "refused": 0, "moved": {}})
	row["given" if done.ok else "refused"] += 1
	if done.ok:
		__moved(before, "order " + request.action_code)
		var after := __figures()
		for figure: String in FIGURES + PURSES:
			var by: float = after[figure] - before[figure]
			if not is_zero_approx(by):
				row["moved"][figure] = snappedf(float(row["moved"].get(figure, 0.0)) + by, 0.01)
	elif pays and __gives_his_own(done.error):
		return __order(request)
	return done.ok


## Whether the rules let him give this order, once he has given of his own gold what the treasury is short of.
func __may(request: ActionRequest) -> bool:
	var error := player.kernel.engine.actions.validate(request, __state())
	while __gives_his_own(error):
		error = player.kernel.engine.actions.validate(request, __state())
	return Msg.is_ok(error)


## Whether `refusal` says that his own purse would pay, and he has given the treasury some of it: the smaller of the
## two gifts that the realm's page offers, or all he has where that is less.
func __gives_his_own(refusal: Dictionary) -> bool:
	return Purses.own_would_do(refusal) and __order(ActionRequest.make("TREASURY_GIFT",
		{"gold": mini(int(repo.bal("own_gold_gift_step")), int(__state().realm.lord_gold))}))


## Gives the orders the marshal's letter on missed pay offers: the men who stand in the field for nothing go home.
func __heed_the_pay() -> void:
	var s := __state()
	var letters := s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "pay_missed" and s.absolute_day() - m.day < Calendar.DAYS_PER_TICK)
	if letters.is_empty():
		return
	for offer in MissiveBoard._orders_of(repo, s, letters[-1]):
		if Msg.is_ok(offer.error):
			__order(offer.request)


## The whole army at drill, when his habit has it so and the order is his to give.
func __drill() -> void:
	var last := __state().court.event_state._last_action(RealmOrders.DRILL)
	var order := ActionRequest.make(RealmOrders.DRILL)
	if drill_every > 0 and (last < 0 or __state().tick - last >= drill_every) and __may(order):
		__order(order)


func __take_advice() -> void:
	var report := player.kernel.current_report
	if report == null:
		return
	for said in report.suggestions:
		if said.source == Suggestion._OF_A_CONCERN and __order(said.request):
			return


## His works, and then at most `most` of his goods and the grain he can spare to the market.
func __build(most: int) -> void:
	for work in WORKS:
		while true:
			var site := __site_for(work)
			if site == null or not __order(site):
				break
	var left := mini(most, GoodsFactor._room(repo, __state(), "civil"))
	var own := mini(int(__state().realm.lord_civil), left)
	if own > 0:
		var gift := ActionRequest.make("GOODS_GIVE", {"gold": own, "to": LordGoods._PEOPLE})
		var sale := ActionRequest.make("GOODS_SELL", {"pool": "civil", "gold": own, "from": GoodsSellOrder._LORD})
		if __are_hungry() and __order(gift) or __order(sale):
			left -= own
	if __are_hungry():
		__order(ActionRequest.make("ROYAL_RELIEF"))
	var spare := int(__state().realm.grain - ConcernScanner.line_of(__state(), repo, "grain"))
	if mini(spare, left) > 0:
		__order(ActionRequest.make("GOODS_SELL", {"pool": "civil", "gold": mini(spare, left)}))


## Whether the people are under the line the chaplain worries at.
func __are_hungry() -> bool:
	return __state().realm.peasant_contentment < ConcernScanner.line_of(__state(), repo, "peasant_contentment")


## The first of the crown's manors where `work` can be begun today, or one it needs first; null for none.
func __site_for(work: String) -> ActionRequest:
	var crowns := MapManors.manors_of_house(repo, __state(), MapManors.crown(__state()), __realm)
	for cell: int in crowns:
		var request := ActionRequest.make("MANOR_BUILD", {"cell": cell, "building": work})
		if __may(request):
			return request
	for needed in ManorBuildings._building_prereqs(repo, work):
		for cell: int in crowns:
			# only where it leads to the work itself
			if not ManorBuildings.building_land_ok(repo, __state(), cell, work) or ManorBuildings.has_building(__state(), cell, needed):
				continue
			var first := ActionRequest.make("MANOR_BUILD", {"cell": cell, "building": needed})
			if __may(first):
				return first
	return null


func __be_gentle() -> void:
	__decree("tax_rate", str(LOW_TAX))
	# the stores are opened once a decree: he shuts them again so that he can open them anew
	__decree("grain_ration", "release" if __are_hungry() else "market")
	for family: String in HouseContract.houses(repo, __state()):
		if HouseBook.of(__state(), family).unpaid > 0:
			__order(ActionRequest.make("DUES_FORGIVE", {"house": family}))


func __be_hard() -> void:
	__decree("tax_rate", str(HIGH_TAX))
	__decree("justice_severity", str(repo.laws["justice_severity"].highest))
	for family: String in HouseContract.houses(repo, __state()):
		var book := HouseBook.of(__state(), family)
		if book.unpaid > 0 and book.purse > 0:
			__order(ActionRequest.make("DUES_PRESS", {"house": family}))
	for family: String in HouseContract.houses(repo, __state()):
		var manors := MapManors.manors_of_house(repo, __state(), family, __realm)
		if not manors.is_empty():
			__order(ActionRequest.make("MANOR_SEIZE", {"cell": manors[0]}))
			return


## Decrees `value` unless it stands or the law still rests.
func __decree(law: String, value: String) -> void:
	if LawSystem.decreed(repo, __state(), law) == value or __state().tick < int(__state().country.law_cooldown.get(law, 0)):
		return
	__order(ActionRequest.make(CourierOrder.Decree.ACTION, {"law": law, "value": value}))


## Decrees the laws that move both scores, and chooses what he wants of what is open.
func __learn() -> void:
	if learn.is_empty():
		return
	for law: String in LEARN_LAWS:
		__decree(law, LEARN_LAWS[law])
	for rule in Learnings._choices(repo, __state()):
		var request := ActionRequest.make(Learnings.ORDER, {"learning": rule.code})
		if rule.code in learn and __may(request) and __order(request):
			__learned.append([__state().tick, rule.code])


# ---- his wars ----------------------------------------------------------

## Whether a main host stands in its camp or in the field, on no way home.
func __main_host_stands() -> bool:
	return EnemyHost.hosts_in(repo, __state(), RaidHost.ROLE_MAIN).any(func(host: String) -> bool:
		return not __state().force.hosts[host].mode in EnemyHost.HOMEWARD and not ArmySystem.live_regiments(repo, __state(), host).is_empty())


## A company while a main host stands, none when it is over.
func __hire() -> void:
	var stands := __main_host_stands()
	var order := ActionRequest.make(Companies.HIRE, {"company": COMPANY}) if stands else ActionRequest.make(Companies.DISMISS, {})
	if stands == (Companies.serving(__state()) == "") and __may(order):
		__order(order)


## A new regiment of `arm` in the first town that can raise it, while the wages stay in hand. Whether he raised one.
func __raise(arm := "infantry", men := RECRUITS) -> bool:
	var s := __state()
	var free := RecruitmentSystem.available_commanders(repo, s, arm)
	if free.is_empty():
		return false
	for town: String in TownStores.realm_towns(repo, s):
		var form := {"request_id": "raise %d %s" % [s.absolute_day(), town], "mode": RecruitmentProject.Request.NEW,
			"arm": arm, "unit_code": "", "commander_id": free[0], "noble_permille": 0,
			"source_population_field": WorldField.PEOPLE[0], "total": men,
			"source_province": repo.burgs[town].province_code, "assembly_town": town}
		var offer := RecruitmentSystem.quote(repo, s, RecruitmentProject.Request.of(form))
		if Msg.is_ok(offer.error):
			if s.realm.treasury - offer.gold >= WAGES_KEPT * ArmyPay.month_bill(repo, s):
				return __order(ActionRequest.make("ARMY_RECRUIT", form))
			return false
	return false


## The king's regiments against the main host that makes for a town or holds it, or home; while they besiege a town,
## the siege.
func __defend() -> void:
	if WinBack._is_under_way(__state()):
		for town: String in __state().land.occupied_towns():
			if ArmyTasks.besiegers(__state()).values().has(town):
				__press_the_siege(town)
		return
	var town := __town_at_stake()
	if town == "":
		__go_home(true)
		return
	__summon()
	var at := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)
	__close_in(__ready_men(), __foes_near(at), at)


## Whether he lies before the town the rebels muster at, or sends his men there today.
func __besiege_the_seat() -> bool:
	var s := __state()
	if s.realm.revolt == null or not s.realm.revolt.is_open():
		return false
	return __besiege(s.realm.revolt.seat)


## The nearest to his capital of his towns that a foe holds, besieged; false when there is none he can take on.
func __reclaim() -> bool:
	var home := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, CapitalGuard.capital(repo))
	var towns: Array = KingRevolt.lost(repo, __state())["towns"].keys()
	var ranked := towns.map(func(town: String) -> Array:
		return [MapCoords.dist2(home, MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)), town])
	ranked.sort()
	return not ranked.is_empty() and __besiege(ranked[0][1])


## The siege of `seat` pressed, and every regiment that is ready sent to it once those are stronger together than
## the foes about it; false when nobody is there and nobody goes.
func __besiege(seat: String) -> bool:
	var s := __state()
	if not ArmySieges.can_besiege(repo, s, __realm, seat):
		return false
	var before := s.force.regiments.keys().filter(func(c: String) -> bool: return ArmyTasks._besieging(s, c) == seat)
	if not before.is_empty():
		__press_the_siege(seat)
	__summon()
	var ours := __ready_men().filter(func(c: String) -> bool: return not c in before)
	var at := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, seat)
	if ours.is_empty() or before.is_empty() and __power(ours, "attack") <= __power(__foes_near(at), "defend"):
		return not before.is_empty()
	for code: String in ours:
		__afield[code] = true
	return __order(ActionRequest.make("ARMY_TASK", {"request_id": "siege %d" % s.absolute_day(), "kind": "siege",
		"unit_codes": ours, "center_x_m": at.x, "center_y_m": at.y, "radius_m": 1000, "known_target_id": seat,
		"encounter_policy": ""}))


## Half of the men before `town` make ladders; it is stormed once the commander's odds are good (STORM_ODDS).
func __press_the_siege(town: String) -> void:
	var s := __state()
	var orders := SiegeOrders.of(repo, s, town)
	if orders == null:
		return
	var id := Siege.of_town(s, town)
	var men := SiegeTactics.pool(repo, s, id)
	if orders.alloc.is_empty() and men > 1:
		@warning_ignore("integer_division")  # whole men
		var ladders := men / 2
		__order(ActionRequest.make("SIEGE_PLAN", {"town": town, "alloc": {"ladders": ladders, "blockade": men - ladders}}))
	var odds := SiegeStorm.known_odds(repo, s, id)
	var storm := ActionRequest.make("SIEGE_ASSAULT", {"town": town})
	if (odds < 0 or odds >= STORM_ODDS) and __may(storm):
		__order(storm)


## Wagons for every regiment of his in the field that has no supply line, or is under FED_DAYS days in hand and has
## none on their way nor rolling from a town that still has stores.
func __feed() -> void:
	var s := __state()
	for code: String in __in_the_field():
		var days := ArmyStores.days_in_hand(s.force.regiments[code].supplies, ArmyStores.supply_use(repo, Units.row(repo, code, s), s))
		var line := SupplyLines.line(s, code)
		if line != null and (days >= FED_DAYS or line.pending != null or line.state in [SupplyLines.ORDERED, SupplyLines.RIDING]
				or line.state == SupplyLines.FLOWING and TownStores.stock_of(s, line.town).total() > 0):
			continue
		var town := __larder(code)
		if town == "" or line != null and town == line.town:
			continue
		var wagons := ActionRequest.make("SUPPLY_POINT_SET", {"regiment": code, "town": town, "rate": SupplyLines.RATES.max()})
		if __may(wagons):
			__order(wagons)


## His land regiments that no town of the realm feeds, in code order.
func __in_the_field() -> Array:
	var s := __state()
	var out: Array = s.force.regiments.keys().filter(func(c: String) -> bool:
		return HouseMen.is_kings(repo, s, c) and not Units.is_naval(repo, c, s) and Regiment.militia_town_of(s, c) == "" \
			and not s.force.regiments[c].tie.captured and ArmySystem.fit_count(repo, s, c) > 0 and SupplyLines.home_town(repo, s, c) == "")
	out.sort()
	return out


## The nearest town behind `code` whose road is open and whose stores feed it for a month; "" when there is none.
func __larder(code: String) -> String:
	var s := __state()
	var use := ArmyStores.supply_use(repo, Units.row(repo, code, s), s)
	var towns := SupplyLines.mark_ahead(repo, s, code, SupplyLines.eligibility(repo, s, code))
	for town: String in SupplyLines.rear_order(repo, s, code, towns):
		if not Msg.is_ok(towns[town]):
			return ""
		if TownStores.stock_of(s, town).total() < use:
			continue
		if SupplyLines._cut_point(repo, s, SupplyLines.road_px(repo, s, code, town)) == null:
			return town
	return ""


## Walls for the open towns the main host would come to first, while the wages are safe.
func __wall() -> void:
	var hosts := EnemyHost.hosts_in(repo, __state(), RaidHost.ROLE_MAIN)
	if hosts.is_empty():
		return
	var camp := Vector2(EnemyHost.home_m(repo, __state(), hosts[0]))
	var towns := TownStores.realm_towns(repo, __state())
	towns.sort_custom(func(a: String, b: String) -> bool:
		return __far(a, camp) < __far(b, camp) if __far(a, camp) != __far(b, camp) else a < b)
	for town: String in towns:
		if __state().realm.treasury - TownWalls.price(repo, __state()) < ArmyPay.month_bill(repo, __state()) * WAGES_KEPT:
			return
		var wall := ActionRequest.make("TOWN_WALL", {"town": town})
		if __may(wall):
			__order(wall)


func __far(town: String, from: Vector2) -> float:
	return Vector2(MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)).distance_to(from)


## The king's own regiments to the town nearest to the main host's camp, for as long as he reigns.
func __watch() -> void:
	var hosts := EnemyHost.hosts_in(repo, __state(), RaidHost.ROLE_MAIN)
	if hosts.is_empty():
		return
	var camp := Vector2(EnemyHost.home_m(repo, __state(), hosts[0]))
	var post := Vector2i.ZERO
	var best := INF
	for town: String in TownStores.realm_towns(repo, __state()):
		var there := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)
		if Vector2(there).distance_to(camp) < best:
			best = Vector2(there).distance_to(camp)
			post = there
	for code: String in __ready_men():
		__send(code, post)


## Sends the strongest of the king's own regiments, up to half of them, to burn the camp of the main host in the field,
## when together they are strong enough for the foes in the camps round it, the ones the order's sheet counts. Those on that errand, from the day it is ordered.
func __burn() -> Array:
	var s := __state()
	var host := EnemyHost.main_host(repo, s)
	if host == "" or not host in __hosts_afield() or not Msg.is_ok(CampBurning.unfit(repo, s, host)):
		return []
	var men := __ready_men()
	var party := men.filter(func(c: String) -> bool:
		var riding := CourierSystem.riding_march(s, c)
		return s.force.regiments[c].burn_camp == host or riding != null and riding.burn == host)
	if not party.is_empty():
		return party
	men.sort_custom(func(a: String, b: String) -> bool:
		return a < b if __power([a], "attack") == __power([b], "attack") else __power([a], "attack") > __power([b], "attack"))
	var needed := __power(__foes_near(EnemyHost.home_m(repo, s, host), int(repo.bal("army_spread_reach_m"))), "defend") * BURN_ODDS / 1000.0
	for code: String in men.slice(0, ceili(men.size() / 2.0)):
		party.append(code)
		if __power(party, "attack") >= needed:
			break
	if party.is_empty() or __power(party, "attack") < needed:
		return []
	for code: String in party:
		var burn := ActionRequest.make("ARMY_MARCH", {"regiment": code, "burn": host})
		if __may(burn) and __order(burn):
			__afield[code] = true
	return party


## `men` on the road from the main host's camp to its strongest column, half way. They stay where they
## are until the road goes elsewhere or the host comes to them.
func __starve(men: Array) -> void:
	var s := __state()
	var host := EnemyHost.main_host(repo, s)
	if host == "" or not host in __hosts_afield():
		__post = Vector2i.ZERO
		__go_home(true)
		return
	var columns := ArmySystem.live_regiments(repo, s, host)
	var strongest: String = columns.reduce(func(best: String, code: String) -> String:
		return code if ArmySystem.fit_count(repo, s, code) > ArmySystem.fit_count(repo, s, best) else best, columns[0])
	var road := PackedVector2Array([MapCoords.metres_to_pack(repo, EnemyHost.home_m(repo, s, host))])
	for p: Array in RoadGraph.ride_between(repo, road[0], MapCoords.metres_to_pack(repo, s.force.foes[strongest].at())):
		road.append(MapCoords.metres_to_pack(repo, Vector2i(int(p[0]), int(p[1]))))
	var stands := MapGeometry.stopped_at(road, MapCoords.metres_to_pack(repo, __post)) if __post != Vector2i.ZERO else PackedVector2Array()
	if stands.is_empty() or not MapCoords.within_m(MapCoords.pack_to_metres(repo, stands[-1]), __post, POST_M) \
			or not __foes_near(__post).is_empty():
		__post = MapCoords.pack_to_metres(repo, __half_way(road))
	for code: String in men:
		__afield[code] = true
		__send(code, __post)


static func __half_way(road: PackedVector2Array) -> Vector2:
	var whole := 0.0
	for i in range(1, road.size()):
		whole += road[i - 1].distance_to(road[i])
	var run := 0.0
	for i in range(1, road.size()):
		var leg := road[i - 1].distance_to(road[i])
		if run + leg >= whole / 2.0:
			return road[i - 1].lerp(road[i], (whole / 2.0 - run) / maxf(leg, 0.001))
		run += leg
	return road[-1]


## The soldier goes for the nearest host he can beat, wherever it stands over the border.
func __attack() -> void:
	var hosts := __hosts_afield()
	if hosts.is_empty():
		__go_home(true)
		return
	__summon()
	var ours := __ready_men()
	if ours.is_empty():
		return
	var ours_power := __power(ours, "attack")
	var here := Vector2(Units.at_m(repo, __state(), ours[0]))
	var best: Array = []
	var best_d := INF
	for host in hosts:
		var columns := ArmySystem.live_regiments(repo, __state(), host)
		var far := here.distance_to(Vector2(Units.at_m(repo, __state(), columns[0])))
		if far < best_d and ours_power > __power(columns, "defend"):
			best = columns
			best_d = far
	if best.is_empty():
		__war["too_weak"] += 1
		__go_home(false)
		return
	__close_in(ours, best, Units.at_m(repo, __state(), best[0]))


## `ours` against `foes` about `at`: those who stand together strike when they are the stronger, the others
## come up to them; until then all gather. If all of them are too weak they go home.
func __close_in(ours: Array, foes: Array, at: Vector2i) -> void:
	var against := __power(foes, "defend")
	if __power(ours, "attack") <= against:
		__war["too_weak"] += 1
		__go_home(false)
		return
	var body := __together(ours)
	var strike := __power(body, "attack") > against
	__war["striking" if strike else "gathering"] += 1
	var seen := Sight.seen_foes(repo, __state())
	var known := foes.filter(func(c: String) -> bool: return c in seen)
	var muster := Units.at_m(repo, __state(), body[0]) if strike else __muster_place(at)
	for code: String in ours:
		__afield[code] = true
		if not strike or not code in body:
			__send(code, muster)
		elif known.is_empty():
			__send(code, at)
		elif not ArmyAttack.foe_of(__state(), code) in known:
			var march := ActionRequest.make("ARMY_MARCH", {"regiment": code, "foe": __nearest(code, known)})
			if __may(march):
				__order(march)


## The most of `ours` that stand within TOGETHER_M of one of them.
func __together(ours: Array) -> Array:
	var best: Array = []
	for first: String in ours:
		var near := ours.filter(func(c: String) -> bool:
			return MapCoords.within_m(Units.at_m(repo, __state(), c), Units.at_m(repo, __state(), first), TOGETHER_M))
		if near.size() > best.size():
			best = near
			best.erase(first)
			best.push_front(first)
	return best


## The town the crown holds nearest to `at` that no foe can see; `at` itself when there is none.
func __muster_place(at: Vector2i) -> Vector2i:
	var best := at
	var best_d := INF
	for town: String in TownStores.realm_towns(repo, __state()):
		var there := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)
		var far := Vector2(there).distance_to(Vector2(at))
		if far < best_d and ArmySeats.holds(repo, __state(), __realm, town) and __foes_near(there).is_empty():
			best = there
			best_d = far
	return best


func __nearest(code: String, foes: Array) -> String:
	var here := Vector2(Units.at_m(repo, __state(), code))
	var best: String = foes[0]
	for foe: String in foes:
		if here.distance_to(Vector2(Units.at_m(repo, __state(), foe))) < here.distance_to(Vector2(Units.at_m(repo, __state(), best))):
			best = foe
	return best


## The hosts over the border that are not on their way home.
func __hosts_afield() -> Array[String]:
	return EnemyHost.host_codes(__state()).filter(func(host: String) -> bool:
		var record := __state().force.hosts[host]
		return not record.mode in EnemyHost.HOMEWARD and record.mode != EnemyHost.MODE_ASSEMBLE and record.kept_home == "" \
			and not ArmySystem.live_regiments(repo, __state(), host).is_empty())


## The crown's town a main host holds, besieges or marches on; "" for none.
func __town_at_stake() -> String:
	var s := __state()
	for town: String in s.land.occupied_towns():
		if s.land.occupation_of(town).from == __realm:
			return town
	var record := EnemyHost.of(s, EnemyHost.main_host(repo, s))
	if record == null or not record.mode in EnemyHost.TARGETING or record.target_kind != EnemyHost.KIND_TOWN:
		return ""
	return record.target_id


## Calls the houses to arms; one he has asked not again before the summons's own rest is over, though a foe in
## the realm would let him: who has just sent his men home does not call them back the next morning.
func __summon() -> void:
	for family: String in HouseContract.houses(repo, __state()):
		var last := HouseBook.of(__state(), family).summons
		if last != null and __state().absolute_day() - last.sent_day <= int(repo.bal("summons_cooldown_days")):
			continue
		var call_up := ActionRequest.make(CourierOrder.Summons.ACTION, {"house": family})
		if __may(call_up):
			__order(call_up)


## Everybody home whom he called out: the houses' men at once when the danger is over, else when they have
## waited long enough.
func __go_home(over: bool) -> void:
	var s := __state()
	for family: String in HouseContract.houses(repo, s):
		var summons := HouseBook.of(s, family).summons
		var waited := summons == null or s.absolute_day() - summons.sent_day > WAIT_DAYS
		var dismissed := ActionRequest.make("HOUSE_SEND_HOME", {"house": family})
		if (over or waited) and not HouseLevies.serving(repo, s, family).is_empty() and __may(dismissed):
			__order(dismissed)
	for code: String in __able_men():
		__call_home(code)


## The regiments he sent out that have lost heart go home, whatever the others do.
func __rest_the_broken() -> void:
	for code: String in __able_men():
		if __state().force.regiments[code].morale < MORALE:
			__call_home(code)


## Sends `code` home if he sent it out and it is not in a town yet: to its own town, or to the nearest that is safe
## when a foe holds that.
func __call_home(code: String) -> void:
	var s := __state()
	var home := HouseLevies._home_town(repo, s, code)
	if not __afield.has(code) or home == "":
		return
	if SupplyLines.home_town(repo, s, code) != "":
		__afield.erase(code)
	elif ArmySeats.holds(repo, s, __realm, home):
		__send(code, MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, home))
	else:
		__send(code, __muster_place(s.force.regiments[code].at()))


## The land regiments he can send into a fight: those that can march and have not lost heart, in code order.
func __ready_men() -> Array:
	return __able_men().filter(func(c: String) -> bool: return __state().force.regiments[c].morale >= MORALE)


## The land regiments that take the king's orders today and can march, but for those kept for the capital, in code order.
func __able_men() -> Array:
	var s := __state()
	var kept := __capital.kept() if __capital != null else []
	var out: Array = s.force.regiments.keys().filter(func(c: String) -> bool:
		return HouseMen.is_kings(repo, s, c) and Regiment.militia_town_of(s, c) == "" and Units.can_fight(repo, s, c) \
			and not HouseLevies.engaged(repo, s, c) and s.force.regiments[c].tie.disengaging == 0 \
			and not s.force.regiments[c].tie.captured and not c in kept)
	out.sort()
	return out


func __power(codes: Array, stance: String) -> int:
	return codes.reduce(func(sum: int, c: String) -> int:
		return sum + (ArmyPower.power(repo, __state(), c, stance) if Units.can_fight(repo, __state(), c) else 0), 0)


## The foes a march on `at` would meet: those within `reach` metres of it, a host's sight unless given.
func __foes_near(at: Vector2i, reach := int(repo.bal("ai_sight_km") * 1000.0)) -> Array:
	return __state().force.foes.keys().filter(func(c: String) -> bool: return MapCoords.within_m(Units.at_m(repo, __state(), c), at, reach))


## Marches `code` to `at` unless it is there or on its way.
func __send(code: String, at: Vector2i) -> void:
	var unit: Regiment = __state().force.regiments[code]
	var reach := int(repo.bal("battle_contact_km") * 1000.0)
	if MapCoords.within_m(unit.at(), at, reach) or unit.order == ArmySystem.ORDER_MARCH and MapCoords.within_m(Vector2i(unit.dest_x_m, unit.dest_y_m), at, reach):
		return
	if unit.camp_town != "" and MapCoords.within_m(MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, unit.camp_town), at, reach):
		return   # camped round the town, however far out its place is
	var pack := MapCoords.metres_to_pack(repo, at)
	var march := ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": pack.x, "y": pack.y})
	if __may(march):
		__order(march)


# ---- what is measured --------------------------------------------------

func __because(figure: String, why: String, by: float) -> void:
	if not is_zero_approx(by):
		var sums: Dictionary = __why.get_or_add(figure, {})
		sums[why] = snappedf(float(sums.get(why, 0.0)) + by, 0.01)


## What moved since `before`, all of it for one reason.
func __moved(before: Dictionary, why: String) -> void:
	for figure: String in FIGURES:
		__because(figure, why, float(__state().realm.figure(figure)) - float(before[figure]))


## What moved the opinion of each who sits in the council at the end: {character: {seat, why: {reason: sum}}}.
## A decision's own drift is told by the order it was given for.
func __minds() -> Dictionary:
	var out := {}
	for seat: String in __state().people.council:
		var who: Character = __state().people.characters.get(__state().people.council[seat])
		if who == null:
			continue
		var sums := {}
		for line in who.opinion_log:
			var why := Msg.key_of(line.reason)
			if why == OpinionDrift.REASON:
				why = "%s %s" % [line.reason["params"]["stance"], Msg.key_of(line.reason["params"]["label"])]
			sums[why] = int(sums.get(why, 0)) + int(line.delta)
		out[who.id] = {"seat": seat, "why": sums}
	return out


func __figures() -> Dictionary:
	var out := {}
	for figure: String in FIGURES + PURSES + ["tax_rate"]:
		out[figure] = snappedf(RealmFigures.now(repo, __state(), figure), 0.01)
	return out


## The figures at a year's end, with the army, the land and the court.
func __full_row() -> Dictionary:
	var s := __state()
	var men := {"crown": 0, "houses": 0}
	var owed := 0
	for code: String in s.force.regiments:
		var unit: Regiment = s.force.regiments[code]
		if Units.is_naval(repo, code, s) or Regiment.militia_town_of(s, code) != "" or unit.tie.captured:
			continue
		men["crown" if HouseMen.house_of(repo, s, code) == MapManors.crown(s) else "houses"] += MilitaryRoster.living(s, code)
		owed += unit.house_service.owed
	var court := {}
	for seat: String in s.people.council:
		court[seat] = s.people.characters[s.people.council[seat]].opinion if s.people.characters.has(s.people.council[seat]) else null
	var houses := {}
	for family: String in HouseContract.houses(repo, s):
		houses[family] = HouseContract.regard(repo, s, family)
	var stages := {}
	for faction: String in s.realm.factions:
		stages[faction] = s.realm.factions[faction].stage if s.realm.factions[faction].stands() else "over"
	var laws := {}
	for law in LawRule.codes_on(repo, "economy") + LawRule.codes_on(repo, "politics"):
		laws[law] = LawSystem.decreed(repo, s, law)
	var out := __figures()
	out.merge({"laws": laws, "men": men, "owed": owed, "wages": ArmyPay.month_bill(repo, s), "court": court, "houses": houses,
		"factions": stages, "revolt": __revolt(), "battles": __tally(), "towns_lost": s.siege.town_losses.size(), "towns_held_by_foes": __held.size(),
		"towns_back": __turns.filter(func(t: String) -> bool: return "given back" in t).size(),
		"plundered": __plundered.size(), "men_lost": __men_lost.duplicate(), "food": __food.duplicate(true),
		"deserted": __deserters.values().reduce(func(sum: int, men: int) -> int: return sum + men, 0)})
	return out


## The revolt so far: "none", "open", or how it ended (Revolt.verdict).
func __revolt() -> String:
	var revolt := __state().realm.revolt
	if revolt == null:
		return "none"
	return "open" if revolt.is_open() else revolt.verdict


func __tally() -> Dictionary:
	var out := {"won": 0, "lost": 0, "drawn": 0}
	for id: String in __battles:
		out[__battles[id]] += 1
	return out


## The day's news: battles that ended, towns that changed hands, manors that were plundered.
func __look() -> void:
	var s := __state()
	for record in s.battle.battle_records:
		if not __battles.has(str(record.battle_id)):
			__count_battle(str(record.battle_id), record)
	var held := {}
	for town: String in s.land.occupied_towns():
		if s.land.occupation_of(town).from == __realm:
			held[town] = true
	for town: String in held.keys() + __held.keys():
		if held.has(town) != __held.has(town):
			__turns.append("%s %s day %d" % [town, "taken" if held.has(town) else "given back", s.absolute_day()])
	__held = held
	var said := {}   # host -> why its mode changed today
	for told in player.kernel.engine.host_news:
		var news := told.to_dict()
		if news.get("type", "") == "host_mode":
			said[news["host"]] = news["why"]
	for host: String in s.force.hosts:
		var now := ("%s %s %s" % [s.force.hosts[host].mode, s.force.hosts[host].target_id, s.force.hosts[host].kept_home]).strip_edges()
		var before: Array = __hosts.get_or_add(host, [])
		if before.is_empty() or before[-1]["now"] != now:
			before.append({"day": s.absolute_day(), "now": now, "why": str(said.get(host, ""))})
		if s.force.hosts[host].burnt_day >= 0 and not [host, s.force.hosts[host].burnt_day] in __burnt:
			__burnt.append([host, s.force.hosts[host].burnt_day])
		for cell: String in s.enemy.minds[host].raided:
			if s.enemy.minds[host].raided[cell].taken > 0:
				__plundered["%s %s" % [host, cell]] = true


## The day's hunger in the field, and the men who have deserted.
func __count_food() -> void:
	var s := __state()
	for code: String in __in_the_field():
		var days := ArmyStores.days_in_hand(s.force.regiments[code].supplies, ArmyStores.supply_use(repo, Units.row(repo, code, s), s))
		__food["afield"] += 1
		if days < int(repo.bal("army_supply_low_days")):
			__food["hungry"] += 1
		if s.force.regiments[code].supplies <= 0:
			__food["empty"] += 1
			var line := SupplyLines.state_of(s, code) if SupplyLines.line(s, code) != null else "none"
			__food["line"][line] = int(__food["line"].get(line, 0)) + 1
	for code: String in s.force.regiments:
		if Desertion.total(s, code) > 0:
			__deserters[code] = Desertion.total(s, code)


func __count_battle(id: String, record: BattleRecord) -> void:
	var side := ""
	for unit in record.participants:
		if unit.realm == __realm:
			side = unit.side
	if side == "" or record.rounds == 0:
		return
	var winner := record.outcome.winner if record.outcome != null else ""
	__battles[id] = "drawn" if winner == "" else "won" if winner == side else "lost"
	var others := "def" if side == "att" else "att"
	__fights.append({"day": record.end_day, "town": record.town, "who": __who_fought(record, side), "side": side,
		"came": __battles[id], "rounds": record.rounds, "men": record.personnel.side(side).participants,
		"foes": record.personnel.side(others).participants, "dead": record.personnel.side(side).dead,
		"foes_dead": record.personnel.side(others).dead})
	__men_lost["dead"] += record.personnel.side(side).dead
	__men_lost["captured"] += record.personnel.side(side).captured
	__men_lost["killed"] += record.personnel.side(others).dead


## Whose battle it was on the crown's side: the "king" when a regiment under his orders fought in it, a
## "house" when only houses' own did, a town's "militia" when nobody else stood there.
func __who_fought(record: BattleRecord, side: String) -> String:
	var who := "militia"
	for unit in record.participants:
		if unit.side != side or unit.code.begins_with("militia:"):
			continue
		if HouseMen.is_kings(repo, __state(), unit.code):
			return "king"
		who = "house"
	return who


## The treasury's lines of the month that closed, by their reason.
func __count_gold() -> void:
	var month: PurseMonth = player.kernel.current_report.purses.get("treasury")
	if month == null:
		return
	for line in month.lines + month.ordered:
		var why := Msg.key_of(line.reason)
		__gold[why] = snappedf(float(__gold.get(why, 0.0)) + line.delta, 0.01)
