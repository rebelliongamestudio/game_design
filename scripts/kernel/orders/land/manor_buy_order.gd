class_name ManorBuyOrder
extends CrownOrder
## MANOR_BUY: a manor bought (docs/design/MANOR_SYSTEM.md §5; ManorPrice.purchase_of says from whom it can
## be). One in the king's own province or beside it is paid from his own purse and is the crown's; one that
## touches the realm from across the border is paid from the treasury, joins the richest province it touches
## and goes to that province's house. params: manor or cell.


func refusal(fee: float) -> Dictionary:
	var cell := ActionValidators.manor_of(data, request)
	if cell < 0:
		return ActionValidators.no_manor(request)
	if MapManors.is_crowns(data, state, cell):
		return Msg.make("order.refused.manor_already_crowns", {"manor": cell})
	var how := ManorPrice.purchase_of(data, state, cell)
	if not how.is_ok():
		return how.error
	var price := ManorPrice.price_of(data, state, cell)
	var asks := {"manor": cell, "house": MapManors.owner_of(data, state, cell), "price": int(price)}
	var kept := __house_keeps_province(cell)
	if kept != "":
		return Msg.make("order.refused.house_keeps_province", {"manor": cell, "house": asks["house"], "province": kept})
	if how.kind == "foreign":
		if Purses.available_gold(state) < price + fee:
			return Purses.too_dear(state, price + fee, Msg.make("order.refused.manor_treasury_short", asks))
	elif float(state.metrics.get("lord_gold", 0.0)) < price:
		return Msg.make("order.refused.manor_purse_short", asks)
	return Msg.ok()


func carry_out() -> void:
	var cell := ActionValidators.manor_of(data, request)
	var seller := MapManors.owner_of(data, state, cell)
	var price := ManorPrice.price_of(data, state, cell)
	var how := ManorPrice.purchase_of(data, state, cell)
	if how.kind == "foreign":
		__buy_abroad(cell, seller, price, how.province)
	else:
		pay("lord_gold", -price, Msg.make("outcome.manor.bought", {"manor": cell, "family": seller}))
		HouseContract.pay_in(data, state, seller, int(price))
		MapManors.set_owner(data, state, cell, MapManors.crown(state),
			Msg.make("manor.reason.bought", {"family": seller, "gold": int(price)}))
		effects.append(Change.OfMetric.new("manor", 1.0, Msg.make("outcome.manor.crowns", {"manor": cell, "family": seller})))
	# A house paid well thinks better of the crown, and its councillor is the richer for it.
	for member in family_members(state, seller):
		var c := Character.edit_of(state, member.id)
		c.change_opinion(int(data.bal("manor_trade_goodwill")),
			Msg.make("opinion.reason.manor_bought", {"manor": cell}), state.tick)
		if state.council.values().has(c.id):
			c.change_attribute("wealth", int(data.bal("manor_trade_wealth")),
				Msg.make("attribute.reason.manor_sold", {"manor": cell}), state.tick)


func __buy_abroad(cell: int, seller: String, price: float, into: String) -> void:
	pay("treasury", -price, Msg.make("outcome.manor.bought_abroad", {"manor": cell, "family": seller}))
	Annexation.join(data, state, [cell], into, Msg.make("manor.reason.bought_abroad", {"gold": int(price)}))
	var holder := MapManors.default_owner(data, state, cell)
	MapManors.set_owner(data, state, cell, holder,
		Msg.make("manor.reason.bought_joined", {"family": seller, "gold": int(price), "province": into}))
	effects.append(Change.OfMetric.new("manor", 1.0,
		Msg.make("outcome.manor.joins_crown", {"manor": cell, "province": into, "family": seller}) if holder == MapManors.crown(state)
			else Msg.make("outcome.manor.joins_house", {"manor": cell, "province": into, "house": holder, "family": seller})))


## docs/design/ECONOMY_SYSTEM.md §5.1: the province a house would lose control of by
## selling `cell` to the crown, or "". A house of the realm keeps it unless its
## regard is house_sell_keep_regard or more, or its unpaid dues pass
## house_sell_keep_dues_months months of its dues.
func __house_keeps_province(cell: int) -> String:
	var house := MapManors.owner_of(data, state, cell)
	var province := state.land.province_of(cell)
	if not house in HouseContract.houses(data, state) or MapManors.controller_of(data, state, province) != house:
		return ""
	var counts := MapManors.holdings_of_province(data, state, province)
	var crown := MapManors.crown(state)
	counts[house] = int(counts[house]) - 1
	counts[crown] = int(counts.get(crown, 0)) + 1
	if MapManors.controller_among(data, state, province, counts) == house:
		return ""
	if HouseContract.regard(data, state, house) >= int(data.bal("house_sell_keep_regard")):
		return ""
	var tax := RealmEconomy.tax_of_house(data, state, house)
	var dues := HouseContract.month(data, tax, 0, 0).dues
	if HouseBook.of(state, house).unpaid > dues * int(data.bal("house_sell_keep_dues_months")):
		return ""
	return province
