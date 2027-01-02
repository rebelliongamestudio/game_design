class_name NegotiateOrder
extends DecreeingOrder
## FACTION_NEGOTIATE: the king gives a faction the law it demands, all or half of the way (docs/design/COUNCIL_SYSTEM.md,
## "Factions"; FactionOrders). The decree is one like any other, its fees with it. params: faction, terms, one of
## FactionOrders.ALL and PART.


func refusal(_fee: float) -> Dictionary:
	var named := str(params.get("faction", ""))
	var faction := FactionOrders.find(data, state, named)
	var shut := FactionOrders.deal_refusal(data, state, faction, named)
	if not Msg.is_ok(shut):
		return shut
	var terms := str(params.get("terms", ""))
	if not terms in [FactionOrders.ALL, FactionOrders.PART]:
		return Msg.make("order.refused.faction_bad_terms")
	var asked := FactionOrders.demand(data, state, faction)
	if asked == null:
		return Msg.make("order.refused.faction_asks_nothing", {"faction": data.factions[faction].named()})
	if terms == FactionOrders.PART and asked.half == "":
		return Msg.make("order.refused.faction_no_half", {"faction": data.factions[faction].named()})
	return LawDecrees.refusal_of(data, state, asked.law, asked.granted(terms)).error


func carry_out() -> void:
	var asked := FactionOrders.decree_params(data, state, params)   # before the members cool, which may meet the demand
	var in_full := String(params["terms"]) == FactionOrders.ALL
	effects.append_array(OrderCosts.charge(data, state, CourierOrder.Decree.ACTION, ""))
	__concede(in_full)
	_send_decree(asked["law"], asked["value"])
	pay("legitimacy", data.bal("faction_concede_all_legitimacy" if in_full else "faction_concede_part_legitimacy"),
		Msg.make("outcome.faction.gave_way" if in_full else "outcome.faction.gave_half"))


## All of it cools every member; half of it cools the moderate ones and hardens the others. The king reads nothing of a
## member he does not see.
func __concede(in_full: bool) -> void:
	var faction := FactionOrders.find(data, state, str(params["faction"]))
	var f := state.realm.factions[faction]
	for who: String in f.member_ids():
		var moderate := FactionOrders.is_moderate(data, f.members[who])
		var by := int(data.bal("faction_concede_all_commitment"))
		var why := Msg.make("faction.reason.conceded")
		if not in_full:
			by = int(data.bal("faction_concede_part_commitment" if moderate else "faction_concede_part_hardens"))
			why = Msg.make("faction.reason.conceded_half" if moderate else "faction.reason.half_is_nothing")
		var moved := FactionSystem.commit(state, faction, who, by, why)
		if f.members[who].hidden:
			continue
		if moved.has(who):
			effects.append(Change.OfCommitment.new(who, int(moved[who]), why))
		if who != FactionSystem.leader_of(data, state, faction) and (in_full or moderate):
			effects.append(OpinionDrift.move(state, who, int(data.bal("faction_concede_all_opinion" if in_full else "faction_concede_part_opinion")),
				Msg.make("opinion.reason.faction_conceded" if in_full else "opinion.reason.faction_conceded_half")))
