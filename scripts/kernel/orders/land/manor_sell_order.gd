class_name ManorSellOrder
extends ManorOrder
## MANOR_SELL: a manor of the crown's goes to the house of its province at the sell-back price (ManorPrice.sell_price_of),
## into the king's own purse.


func unfit(at: int) -> Dictionary:
	var why := _not_crowns(at)
	if not Msg.is_ok(why):
		return why
	if CrownLoans.pledged(state, CrownLoan.Security.of_manor(at)):
		return Msg.make("order.refused.security_pledged")
	var buyer := MapManors.default_owner(data, state, at)
	if buyer == "" or buyer == MapManors.crown(state):
		return Msg.make("order.refused.manor_no_buyer", {"manor": at})
	var asked := int(ManorPrice.sell_price_of(data, state, at))
	if HouseContract.has_purse(data, state, buyer) and HouseContract.purse_of(state, buyer) < asked:
		return Msg.make("order.refused.house_cannot_pay", {"house": buyer, "price": asked})
	return Msg.ok()


func carry_out() -> void:
	var at := cell()
	var buyer := MapManors.default_owner(data, state, at)
	var price := ManorPrice.sell_price_of(data, state, at)
	pay("lord_gold", price, Msg.make("outcome.manor.sold", {"manor": at, "family": buyer}))
	HouseContract.pay_out(data, state, buyer, int(price))
	MapManors.set_owner(data, state, at, buyer, Msg.make("manor.reason.sold", {"family": buyer, "gold": int(price)}))
	effects.append(Change.OfMetric.new("manor", -1.0, Msg.make("outcome.manor.passed", {"manor": at, "family": buyer})))
