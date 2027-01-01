class_name RealmGiftOrder
extends CrownOrder
## REALM_GIFT: gold paid once to a foreign realm, whose standing toward the crown rises by its worth
## (docs/design/ECONOMY_SYSTEM.md §7). params: kingdom, gold.


func refusal(_fee: float) -> Dictionary:
	var kingdom := str(params.get("kingdom", ""))
	var gold: Variant = params.get("gold")
	if not state.realm.realms.has(kingdom):
		return Msg.make("order.refused.no_such_realm", {"kingdom": kingdom})
	var have := Purses.available_gold(state)
	if not SavedValues.is_whole_count(gold) or int(gold) <= 0 or int(gold) > have:
		return Msg.make("order.refused.bad_gold", {"gold": maxi(have, 0)})
	return Msg.ok()


## The gold enters the realm's treasury, and the realm keeps the month of the gift.
func carry_out() -> void:
	var kingdom := str(params["kingdom"])
	var gold := int(params["gold"])
	pay("treasury", -float(gold), Msg.make("outcome.realm.gift", {"kingdom": kingdom, "gold": gold}))
	var points := _worth(data, state, kingdom, gold)
	var why := Msg.make("realm.reason.gift", {"kingdom": kingdom, "gold": gold})
	WorldLedger.apply(data, state, "economy.kingdoms.%s.treasury" % kingdom, float(gold), why, "realm:" + kingdom)
	var gifts := __in_last_year(state, kingdom)
	gifts.append(state.tick)
	ForeignRealm.edit_of(state, kingdom).gifts = gifts
	effects.append(Change.OfMetric.new("standing", float(ForeignCourts.move(data, state, kingdom, points, why)), why))


## The worth in standing of a gift of `gold`: gold x gift_points_per_month over the realm's month_income, at most
## gift_points_max (a realm with no income takes the most), cut by gift_repeat_cut_permille for each gift it took in
## the last year, never below nothing; floored once at each division.
@warning_ignore("integer_division")
static func _worth(repo: DataRepository, live: GameState, kingdom: String, gold: int) -> int:
	var income := ForeignCourts.month_income(repo, live, kingdom)
	var cap := int(repo.bal("gift_points_max"))
	var points := cap if income <= 0 else mini(gold * int(repo.bal("gift_points_per_month")) / income, cap)
	var keep := maxi(1000 - int(repo.bal("gift_repeat_cut_permille")) * __in_last_year(live, kingdom).size(), 0)
	return points * keep / 1000


static func __in_last_year(live: GameState, kingdom: String) -> Array[int]:
	return ForeignRealm.of(live, kingdom).gifts.filter(func(tick: int) -> bool: return live.tick - tick < Calendar.TICKS_PER_YEAR)
