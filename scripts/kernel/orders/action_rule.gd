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


static func of(line: CsvLine) -> ActionRule:
	var out := ActionRule.new()
	out.action_code = line.text("action_code")
	out.label = line.text("label")
	out.on_character = line.text("target_type") == "character"
	out.price_key = PRICES.get(line.text("gold_cost_formula"), "")   # a formula with no key here adds nothing
	out.cooldown_ticks = line.whole("cooldown_ticks")
	out.notes = line.text("notes")
	return out


func named() -> Variant:
	return said("label", label)


func gold_cost(data: DataRepository) -> float:
	return data.bal(price_key) if price_key != "" else 0.0


## Whether an order of `code` is carried out.
static func executes(repo: DataRepository, code: String) -> bool:
	return repo.actions.has(code) and not code in UNBUILT and not code in RETIRED
