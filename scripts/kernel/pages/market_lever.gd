class_name MarketLever
extends RefCounted
## One thing the king can do about the price of a pool on a province's market, or on the realm's: an order he may
## give, or the page on which it is given (`kernel.market`, levers). The page words it by its codes.

## What it moves: the goods on the market, what goes over the roads, what is needed, or what is made.
const GOODS := "goods"
const ROAD := "road"
const APPETITE := "appetite"
const HANDS := "hands"
## The pages an order is given on (`opens`).
const LAWS := "laws"
const MANORS := "manors"

var kind := ""
var request: ActionRequest = null   ## the order, where it is given from here
var opens := ""                     ## LAWS or MANORS, where it is given there
var law := ""                       ## of a LAWS lever, the law and the value it would be decreed at
var value := ""
var refused: Dictionary = Msg.ok()  ## why the order or the decree is refused now, as the kernel says it


## A decree of `law` to `value`, given on the LAWS page.
static func decree(of_law: String, to: String) -> MarketLever:
	var out := MarketLever.new()
	out.kind = APPETITE
	out.opens = LAWS
	out.law = of_law
	out.value = to
	return out


## The levers on the price of `pool` in the province `code`, "" for the realm: the sale of the crown's goods, the
## province's road, the laws that reach the markets and the mill. None for a province without a market.
static func of(repo: DataRepository, state: GameState, code: String, pool: String) -> Array[MarketLever]:
	var out: Array[MarketLever] = []
	if code != "" and not state.market.provinces.has(code):
		return out
	out.append(__order(repo, state, GOODS, __sale(repo, state, code, pool)))
	if code != "" and not ProvinceRoads.stands(state, code):
		out.append(__order(repo, state, ROAD, ActionRequest.make(RealmOrders.WORKS,
			{"project": ProvinceRoads.PROJECT, "province": code})))
	for lever in __decrees(repo, state, pool):
		lever.refused = ActionSystem.new(repo).validate(
			ActionRequest.make(CourierOrder.Decree.ACTION, {"law": lever.law, "value": lever.value}), state)
		out.append(lever)
	if code != "" and pool == "civil":   # a mill grinds grain
		var mill := MarketLever.new()
		mill.kind = HANDS
		mill.opens = MANORS
		out.append(mill)
	return out


static func __order(repo: DataRepository, state: GameState, of_kind: String, of_request: ActionRequest) -> MarketLever:
	var out := MarketLever.new()
	out.kind = of_kind
	out.request = of_request
	out.refused = ActionSystem.new(repo).validate(of_request, state)
	return out


## The sale of the crown's goods of `pool` at the market `code`: up to market_lever_carts, in whole carts, no more
## than the crown has or the factor still takes. Where that is less than a cart it asks one, so that the order says
## why it cannot be given.
static func __sale(repo: DataRepository, state: GameState, code: String, pool: String) -> ActionRequest:
	var cart := GoodsFigure.units_a_cart(pool, repo)
	var stock := int(state.realm.figure(GoodsTrade.crowns_metric(pool)))
	@warning_ignore("integer_division")  # whole carts
	var carts := mini(int(repo.bal("market_lever_carts")), mini(stock, GoodsFactor.room(repo, state, pool)) / cart)
	return ActionRequest.make("GOODS_SELL", {"pool": pool, "gold": maxi(carts, 1) * cart, "market": code})


## Each law that would change something: the court and the villages rationed (civil goods alone, as the grain law
## moves no other need), and the tariff a step up and a step down, since which way helps hangs on whether a province
## feeds itself or is fed by the roads.
static func __decrees(repo: DataRepository, state: GameState, pool: String) -> Array[MarketLever]:
	var out: Array[MarketLever] = []
	if pool == "civil" and LawSystem.decreed(repo, state, "grain_ration") != "ration":
		out.append(decree("grain_ration", "ration"))
	var tariff := LawSystem.decreed(repo, state, "tariff_rate")
	for step: int in [1, -1]:
		var to := LawRule.def(repo, "tariff_rate").nearest(int(tariff) + step)
		if to != tariff:
			out.append(decree("tariff_rate", to))
	return out
