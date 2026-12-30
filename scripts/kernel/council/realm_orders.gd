class_name RealmOrders
extends RefCounted
## The orders that are about the whole realm and name no one thing in it, as the place that gives
## each offers it (COUNCIL_SYSTEM.md, "Every order has a place of its own"): the drill in a
## regiment's menu, the public works on a province's card, the whisperers on the Spymaster's page.
## A minister may propose any of them too (SuggestionGenerator). Whether one is refused now is
## asked with ActionSystem.check_offers.

const DRILL := "LEVY_RAISE"
const WORKS := "BUILD_ECONOMIC"
const _GRANARY := "granary"  ## the manor building (manor_buildings.csv)
const WHISPERS := "SPY_MISSION"


## The drill of every regiment under the king's orders (ArmyTraining): its label with today's price, what it does in words.
static func drill(repo: DataRepository, state: GameState) -> OrderOffer:
	return OrderOffer.make(DRILL, {}, Msg.make("order.army.drill.label", {
		"gold": Msg.grouped(ArmyTraining.price(repo, state) + int(OrderCost.gold_of(repo, DRILL))),
		"goods_as_strategic_cost": int(OrderCost.metric_cost_of(repo, DRILL, "strategic"))}))


## What the drill does, in words.
static func drill_hint(repo: DataRepository) -> Dictionary:
	return Msg.make("order.army.drill.hint", {"training": int(repo.bal("drill_training")),
		"most": int(repo.bal("drill_training_most")), "unrest": int(repo.bal("drill_unrest"))})


## What the crown can have built in `province`, as its card offers it: a granary on a manor of its own there,
## and the province's road while it has none and the crown holds manors there that it would help.
static func works(repo: DataRepository, state: GameState, province: String) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = [granary(repo, state, province)]
	var gain := ProvinceRoads.gain_of(repo, state, province)
	if gain > 0 and not ProvinceRoads.stands(state, province):
		var price := Msg.grouped(ProvinceRoads.price_of(repo, state, province))
		var road := OrderOffer.make(WORKS, {"project": ProvinceRoads.PROJECT, "province": province},
			Msg.make("card.order.road_full", {"price": price, "gain": Msg.grouped(gain), "province": province}))
		road.short = Msg.make("card.order.road", {"price": price})
		out.append(road)
	return out


## The manor building `granary` begun on the crown's best manor for it, in `province` alone when one is named, at the
## building's own price and days. Where no manor can take one the request names none, and is refused with the reason.
static func granary(repo: DataRepository, state: GameState, province := "") -> OrderOffer:
	var rule := repo.manor_buildings[_GRANARY]
	var short := Msg.make("card.order.granary", {"civil_as_civil_cost": rule.civil_cost})
	var site := ManorBuildings.first_site(repo, state, _GRANARY, province)
	if site < 0:
		return OrderOffer.make("MANOR_BUILD", {"building": _GRANARY, "province": province}, short)
	var offer := OrderOffer.make("MANOR_BUILD", {"building": _GRANARY, "manor": MapManors.code_of(repo, site)},
		Msg.make("card.order.granary_full", {"manor": site, "civil_as_civil_cost": rule.civil_cost, "days": rule.build_days,
			"pct": roundi(rule.yields.output * 100.0), "share": roundi(rule.yields.lean / 10.0), "goods_as_civil_carts": int(rule.yields.grain)}))
	offer.short = short
	return offer


## The Spymaster's people sent among the talk of the taverns.
static func whispers() -> OrderOffer:
	return OrderOffer.make(WHISPERS, {"target": "rumors"}, Msg.make("card.order.whispers"))


## What the whispers cost and bring, in words.
static func whispers_hint(repo: DataRepository) -> Dictionary:
	return Msg.make("card.order.whispers_hint", {"gold": __gold_of(repo, WHISPERS), "legitimacy": int(repo.bal("spy_legitimacy_gain"))})


## All the gold an order of a fixed price takes: its own price and the fee of its row in order_costs.csv.
static func __gold_of(repo: DataRepository, code: String) -> int:
	return int(repo.actions[code].gold_cost(repo) + OrderCost.gold_of(repo, code))
