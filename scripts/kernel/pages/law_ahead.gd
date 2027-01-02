class_name LawAhead
extends RefCounted
## What a law does now, and what it would do at another value, before the king decrees it: the month's
## figures side by side, what is paid once as the word arrives, and whom it would move at the table. Each
## figure is asked of the rule that pays it, on a copy: first as the realm stands, then as if every courier had
## arrived (LawDecrees.arrive_everywhere). Of a law that reaches the markets (ProvinceMarkets.LAWS) there is also
## what bread would fetch two months on, by the markets' look ahead (MarketAhead). That takes longer than a frame
## has, so it is not told as this is made: `step` does a little of it, until `is_known`. A figure no rule can give is
## not here.

## What a figure is of, where it is no metric of the realm's, no unit's channel (LawEffect.MARK, PACE) and no
## development axis (LawEffect.DEV_PREFIX).
const DUES := "dues"               ## gold a month: what the houses pay the treasury
const OWN_TAX := "own_tax"         ## gold a month: the tax of the king's own manors, to his own purse
const HOUSES := "houses"           ## gold a month: what the houses keep of their tax
const RATION := "ration"           ## grain a month: what the court eats
const DESERTERS := "deserters"     ## how many run, against the usual, per mille
const BREAD := "bread"             ## gold a cart: what civil goods fetch over the realm two months on

## What the men have of a law as long as they follow it, not month by month.
const __STANDING: Array[String] = [LawEffect.MARK, LawEffect.PACE, DESERTERS]

## The laws whose rate is gold in the month's purses (ManorEconomy.rates_of).
const __RATES: Array[String] = ["tax_rate", "tariff_rate"]


class Figure:
	extends RefCounted
	var what := ""
	var now := 0.0
	var then := 0.0
	## Which way is good for the crown: 1, -1, or 0 for neither.
	var good := 0
	## Whether each side is told yet (LawAhead.step).
	var now_known := true
	var then_known := true


	func moves() -> bool:
		return now_known and then_known and not is_equal_approx(now, then)


var law := ""
var value := ""
## What the law is worth a month, now and then.
var monthly: Array[Figure] = []
## What the men have of it while it stands, now and then.
var standing: Array[Figure] = []
## What the provinces pay or gain once, together, as the word reaches them; `now` is 0.
var once: Array[Figure] = []
## Whom the decree would move, as an outcome of the order (LawJudgement.in_order).
var judged: OrderOutcome

## Of a law that reaches the markets: their look ahead, the decree's place in it, and the figure it tells.
var __look: MarketAhead = null
var __lever := 0
var __bread: Figure = null


## `before` is a sheet of the same law, read while the state stood as it does: its look at the markets is taken over,
## so that as things stand is not worked out again.
static func _of(repo: DataRepository, state: GameState, p_law: String, p_value: String,
		before: LawAhead = null) -> LawAhead:
	var out := LawAhead.new()
	out.law = p_law
	out.value = p_value
	var now := __month(repo, state, p_law)
	var kept := RealmEconomy.set_aside(state)
	var tx := StateTx.begin(state)
	out.judged = LawJudgement._foretell(repo, tx.work, p_law, p_value)
	var paid: Dictionary[String, float] = {}
	for line in LawDecrees.arrive_everywhere(repo, tx.work, p_law, p_value):
		paid[line.metric] = paid.get(line.metric, 0.0) + line.delta
	var then := __month(repo, tx.work, p_law)
	tx.rollback()
	RealmEconomy.put_back(state, kept)
	for figure in __side_by_side(repo, now, then):
		(out.standing if figure.what in __STANDING else out.monthly).append(figure)
	out.once = __side_by_side(repo, {}, paid)
	if p_law in ProvinceMarkets.LAWS:
		out.__look = before.__look if before != null and before.law == p_law \
			else MarketAhead.new(repo, state, "", "civil")
		out.__lever = out.__look._add(MarketLever._decree(p_law, p_value))
		out.__bread = Figure.new()
		out.__bread.what = BREAD
		out.__bread.good = __good(repo, BREAD)
		out.monthly.append(out.__bread)
		out.__read_look()
	return out


## Whether every figure is told.
func is_known() -> bool:
	return __bread == null or (__bread.now_known and __bread.then_known)


## Does a little more of what is still to be told; true when all is.
func step() -> bool:
	if not is_known():
		__look.step()
		__read_look()
	return is_known()


func __read_look() -> void:
	__bread.now_known = __look.is_told()
	__bread.now = float(__look.gold())
	__bread.then_known = __look.is_told(__lever)
	__bread.then = float(__look.gold(__lever))


## Whether it moves a metric of the realm's, each month or once.
func touches(metric: String) -> bool:
	return (monthly + once).any(func(f: Figure) -> bool: return f.what == metric)


static func __side_by_side(repo: DataRepository, now: Dictionary[String, float], then: Dictionary[String, float]) -> Array[Figure]:
	var out: Array[Figure] = []
	for what: String in now.keys() + then.keys().filter(func(key: String) -> bool: return not now.has(key)):
		var figure := Figure.new()
		figure.what = what
		figure.now = now.get(what, 0.0)
		figure.then = then.get(what, 0.0)
		figure.good = __good(repo, what)
		if not (is_zero_approx(figure.now) and is_zero_approx(figure.then)):
			out.append(figure)
	return out


static func __good(repo: DataRepository, what: String) -> int:
	match what:
		HOUSES, DESERTERS, RATION, BREAD:
			return {HOUSES: 0, DESERTERS: -1, RATION: -1, BREAD: -1}[what]
		DUES, OWN_TAX, LawEffect.MARK, LawEffect.PACE:
			return 1
	return 1 if what.begins_with(LawEffect.DEV_PREFIX) else int(repo.metric_polarity.get(what, 0))


## What `p_law` is worth a month in `state`: what -> how much, by the rules that settle the month.
static func __month(repo: DataRepository, state: GameState, p_law: String) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	if p_law in __RATES:
		var split := RealmEconomy.purses(repo, state)
		out[DUES] = split.crown.tax
		out[OWN_TAX] = split.lord.tax
		out[HOUSES] = 0.0
		for family in split.houses:
			out[HOUSES] += split.houses[family].tax - split.houses[family].paid
	match p_law:
		"tax_rate":
			out["unrest"] = RealmEconomy.tax_unrest(repo, state)
		"grain_ration":
			out[RATION] = RealmEconomy.ration_of(repo, state)
		Desertion.LAW:
			out[DESERTERS] = Desertion.permille_under(repo, LawSystem.decreed(repo, state, p_law))
	for line in LawEffects.month_lines(repo, state, p_law):
		out[line.metric] = out.get(line.metric, 0.0) + line.delta
	var held := LawSystem.decreed(repo, state, p_law)
	for axis: String in DevelopmentTier.AXES:
		out[LawEffect.DEV_PREFIX + axis] = LawRule.decree_points(repo, p_law, held, axis)
	out[LawEffect.MARK] = LawEffects.mark_of(repo, p_law, held)
	out[LawEffect.PACE] = LawEffects.pace_of(repo, p_law, held)
	return out
