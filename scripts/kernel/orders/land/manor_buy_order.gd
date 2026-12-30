class_name ManorBuyOrder
extends ManorOrder
## MANOR_BUY: a manor bought (docs/design/MANOR_SYSTEM.md §5; ManorPrice.purchase_of says from whom it can
## be). One in the king's own province or beside it is paid from his own purse and is the crown's; one that
## touches the realm from across the border is paid from the treasury, joins the richest province it touches
## and goes to that province's house. params: manor or cell.


func refusal(fee: float) -> Dictionary:
	var at := cell()
	if at < 0:
		return no_manor()
	if MapManors.is_crowns(data, state, at):
		return Msg.make("order.refused.manor_already_crowns", {"manor": at})
	var how := ManorPrice.purchase_of(data, state, at)
	if not how.is_ok():
		return how.error
	var price := ManorPrice.price_of(data, state, at)
	var asks := {"manor": at, "house": MapManors.owner_of(data, state, at), "price": int(price)}
	var kept := __house_keeps_province(at)
	if kept != "":
		return Msg.make("order.refused.house_keeps_province", {"manor": at, "house": asks["house"], "province": kept})
	if how.kind == "foreign":
		if Purses.available_gold(state) < price + fee:
			return Purses.too_dear(state, price + fee, Msg.make("order.refused.manor_treasury_short", asks))
	elif float(state.metrics.get("lord_gold", 0.0)) < price:
		return Msg.make("order.refused.manor_purse_short", asks)
	return Msg.ok()


func carry_out() -> void:
	var at := cell()
	var seller := MapManors.owner_of(data, state, at)
	var price := ManorPrice.price_of(data, state, at)
	var how := ManorPrice.purchase_of(data, state, at)
	if how.kind == "foreign":
		__buy_abroad(at, seller, price, how.province)
	else:
		pay("lord_gold", -price, Msg.make("outcome.manor.bought", {"manor": at, "family": seller}))
		HouseContract.pay_in(data, state, seller, int(price))
		MapManors.set_owner(data, state, at, MapManors.crown(state),
			Msg.make("manor.reason.bought", {"family": seller, "gold": int(price)}))
		effects.append(Change.OfMetric.new("manor", 1.0, Msg.make("outcome.manor.crowns", {"manor": at, "family": seller})))
	# A house paid well thinks better of the crown, and its councillor is the richer for it.
	for member in family_members(state, seller):
		var c := Character.edit_of(state, member.id)
		c.change_opinion(int(data.bal("manor_trade_goodwill")),
			Msg.make("opinion.reason.manor_bought", {"manor": at}), state.tick)
		if state.people.council.values().has(c.id):
			c.change_attribute("wealth", int(data.bal("manor_trade_wealth")),
				Msg.make("attribute.reason.manor_sold", {"manor": at}), state.tick)


func __buy_abroad(at: int, seller: String, price: float, into: String) -> void:
	pay("treasury", -price, Msg.make("outcome.manor.bought_abroad", {"manor": at, "family": seller}))
	Annexation.join(data, state, [at], into, Msg.make("manor.reason.bought_abroad", {"gold": int(price)}),
		MilitaryCohort.held_by_field(state, state.land.province_of(at)))
	var holder := MapManors.default_owner(data, state, at)
	MapManors.set_owner(data, state, at, holder,
		Msg.make("manor.reason.bought_joined", {"family": seller, "gold": int(price), "province": into}))
	effects.append(Change.OfMetric.new("manor", 1.0,
		Msg.make("outcome.manor.joins_crown", {"manor": at, "province": into, "family": seller}) if holder == MapManors.crown(state)
			else Msg.make("outcome.manor.joins_house", {"manor": at, "province": into, "house": holder, "family": seller})))


## docs/design/ECONOMY_SYSTEM.md §5.1: the province a house would lose control of by
## selling `at` to the crown, or "". A house of the realm keeps it unless its
## regard is house_sell_keep_regard or more, or its unpaid dues pass
## house_sell_keep_dues_months months of its dues.
func __house_keeps_province(at: int) -> String:
	var house := MapManors.owner_of(data, state, at)
	var province := state.land.province_of(at)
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
