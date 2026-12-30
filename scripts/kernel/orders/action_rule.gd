class_name ActionRule
extends WordedRow
## An order the crown can give: a row of data/council/policy_actions_court_additions.csv or
## data/realm/policy_actions_domain.csv. What it always costs is its OrderCost, what the council
## thinks of it its ActionSignature: both tables also hold codes that are no order.

## Rows of the action tables that no system carries out: not built yet, or retired (ActionSystem's
## `validate_formation` says why). `executes` is what everything asks before it offers, promises or charges
## an order; a code leaves its list with the change that builds it.
const UNBUILT := ["COURT_MARRIAGE", "GUARD_ADJUST", "SEAT_UNLOCK"]
const RETIRED := ["BATTLE_FORMATION"]

## The kinds a param may be of. NAME is a code, a label or a number that stands for a thing; WHOLE a whole number, in
## digits too; POINTS a list of places, each a Vector2 or [x, y]; OWN is read by the order itself, which says in its own
## words what is wrong with it.
const TEXT := "text"
const NAME := "name"
const WHOLE := "whole"
const NUMBER := "number"
const FLAG := "flag"
const LIST := "list"
const POINTS := "points"
const RECORD := "record"
const OWN := "own"
const KINDS: Array[String] = [TEXT, NAME, WHOLE, NUMBER, FLAG, LIST, POINTS, RECORD, OWN]

## gold cost formula name -> balance key
const PRICES: Dictionary[String, String] = {
	"spy_cost": "spy_cost",
	"formula_reward_cost": "reward_gold_cost",
}

var action_code := ""
var label := ""
var on_character := false    ## its target is a person
var price_key := ""          ## the balance value it costs in gold; "" for none
var cooldown_ticks := 0
var personal := false        ## any courtier offers it, whatever his seat
var notes := ""              ## what the model is told of it
## What it may be given, param -> its kind (KINDS). One left out is the order's own affair; one given in another kind
## is an order nobody understands (`understands`).
var params: Dictionary[String, String] = {}


static func of(line: CsvLine) -> ActionRule:
	var out := ActionRule.new()
	out.action_code = line.text("action_code")
	out.label = line.text("label")
	out.on_character = line.text("target_type") == "character"
	out.price_key = PRICES.get(line.text("gold_cost_formula"), "")   # a formula with no key here adds nothing
	out.cooldown_ticks = line.whole("cooldown_ticks")
	out.notes = line.text("notes")
	for given: String in line.text("params").split(" ", false):
		if not given.get_slice(":", 1) in KINDS:
			line.wrong("params", "\"%s\" is no param with its kind" % given)
		out.params[given.get_slice(":", 0)] = given.get_slice(":", 1)
	return out


## Whether each of the params `given` is of its kind: a model may write a list for a sum of gold, or nothing at all. One
## the row does not name is left to `test_order_params.gd`, which reports it.
func understands(given: Dictionary) -> bool:
	return params.keys().all(func(param: String) -> bool: return not given.has(param) or __is_of(params[param], given[param]))


static func __is_of(kind: String, value: Variant) -> bool:
	match kind:
		TEXT:
			return value is String or value is StringName
		NAME:
			return value is String or value is StringName or __is_whole(value)
		WHOLE:
			return __is_whole(value) or value is String and (value as String).is_valid_int()
		NUMBER:
			return value is int or value is float or value is String and (value as String).is_valid_float()
		FLAG:
			return value is bool or value is int or value is float
		LIST:
			return value is Array
		POINTS:
			return value is Array and (value as Array).all(func(at: Variant) -> bool: return at is Vector2 or __is_pair(at))
		RECORD:
			return value is Dictionary
	return true


static func __is_pair(value: Variant) -> bool:
	return value is Array and (value as Array).size() == 2 and (value as Array).all(func(n: Variant) -> bool: return __is_of(NUMBER, n))


static func __is_whole(value: Variant) -> bool:
	return value is int or value is float and is_finite(value) and value == roundf(value)


func named() -> Variant:
	return said("label", label)


func gold_cost(data: DataRepository) -> float:
	return data.bal(price_key) if price_key != "" else 0.0


## Whether an order of `code` is carried out.
static func executes(repo: DataRepository, code: String) -> bool:
	return repo.actions.has(code) and not code in UNBUILT and not code in RETIRED
