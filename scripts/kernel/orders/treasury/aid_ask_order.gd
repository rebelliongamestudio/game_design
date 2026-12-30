class_name AidAskOrder
extends CrownOrder
## AID_ASK: the king asks every house of the realm for a special payment (docs/design/ECONOMY_SYSTEM.md §6.2), on an
## occasion of custom, once each in a reign, or outside custom, which every house remembers. params: occasion, one of
## HouseContract.AID_OCCASIONS.


## Ransom and marriage are not open: the game has no event for either.
func refusal(_fee: float) -> Dictionary:
	var occasion := str(params.get("occasion", ""))
	var word := HouseContract.aid_occasion_word(occasion)
	if not occasion in HouseContract.AID_OCCASIONS:
		return Msg.make("order.refused.bad_occasion", {"occasion": occasion})
	if occasion in state.realm.aids_asked:
		return Msg.make("order.refused.aid_asked", {"occasion": word})
	if occasion == "ransom" or occasion == "marriage" \
			or (occasion == "knight" and state.tick < int(data.bal("aid_knight_from_tick"))):
		return Msg.make("order.refused.aid_not_yet", {"occasion": word})
	if occasion == "other" and not state.realm.aids_outside.is_empty():
		var free := state.realm.aids_outside[-1] + int(data.bal("aid_rest_months"))
		if state.tick < free:
			return Msg.make("order.refused.aid_too_soon", {"date": Calendar.date(free, 1)})
	return Msg.ok()


func carry_out() -> void:
	var occasion := str(params["occasion"])
	HouseContract.ensure(data, state)
	var word := HouseContract.aid_occasion_word(occasion)
	var price := HouseContract.aid_price(data, state)
	var total := 0
	for family: String in HouseContract.houses(data, state):
		total += __collect(family, word)
		if occasion == "other":
			HouseContract.remember(data, state, family, price, Msg.make("house.reason.aid_outside", {"occasion": word}))
	if occasion == "other":
		state.realm.ask_outside_custom(state.tick)
	else:
		state.realm.ask_by_custom(occasion)
	effects.append(Change.OfMetric.new("treasury", float(total), Msg.make("outcome.aid.asked", {"occasion": word, "gold": total})))


## `family` pays aid_permille of its year's tax, floored, as far as its purse goes. It gives what the ledger's line put
## into the treasury, so what the chest cannot take stays in its purse. Returns the gold.
@warning_ignore("integer_division")  # whole gold, floored once
func __collect(family: String, word: Dictionary) -> int:
	var year := RealmEconomy.tax_of_house(data, state, family) * Calendar.TICKS_PER_YEAR
	var due := mini(year * int(data.bal("aid_permille")) / 1000, HouseContract.purse_of(state, family))
	if due <= 0:
		return 0
	var why := Msg.make("world.reason.aid", {"house": family, "occasion": word})
	var line := WorldLedger.apply(data, state, "metrics.treasury", float(due), why, "aid:" + family, true)
	var gold := HouseContract.pay_out(data, state, family, int(line.delta))
	if gold > 0:
		HouseContract.log_line(data, state, family, HouseBook.AID, -gold, why)
	return gold
