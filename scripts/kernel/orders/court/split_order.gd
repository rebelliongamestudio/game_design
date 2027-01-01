class_name SplitOrder
extends CrownOrder
## FACTION_SPLIT: a member of a faction is bought out of it (docs/design/COUNCIL_SYSTEM.md, "Factions"; FactionOrders). An
## inquiry's letter offers the same purchase, so why it is refused and its price are FactionOrders' own.
## params: faction, character.


func refusal(fee: float) -> Dictionary:
	var shut := FactionOrders.split_refusal(data, state, params)
	return shut if not Msg.is_ok(shut) else _short_of(fee + __price())


## His house has the gold; his leader takes it ill, of the king and of him.
func carry_out() -> void:
	var faction := __faction()
	var who := String(params["character"])
	var gold := __price()
	pay("treasury", -gold, Msg.make("outcome.faction.price", {"character": who}))
	var leader := FactionSystem.leader_of(data, state, faction)
	var family := (state.people.characters[who] as Character).family_name
	if family != MapManors.crown(state):   # the crown's own purse does not pay itself
		HouseContract.pay_in(data, state, family, gold)
	FactionSystem.leave(data, state, faction, who, Msg.make("faction.reason.bought", {"gold": gold}))
	var tie := int(data.bal("faction_split_leader_tie"))
	var why := Msg.make("opinion.reason.left_for_gold", {"character": who})
	RelationshipGraph.adjust(state, leader, who, tie, why, state.tick)
	effects.append(Effect.Deed.new("departure", "", who,
		Msg.make("outcome.faction.bought", {"character": who, "faction": data.factions[faction].named()})))
	effects.append(OpinionDrift.move(state, who, int(data.bal("faction_split_opinion")), Msg.make("opinion.reason.bought")))
	effects.append(OpinionDrift.move(state, leader, int(data.bal("faction_split_leader_opinion")), Msg.make("opinion.reason.friend_bought", {"character": who})))
	effects.append(Change.OfRelationship.new(leader, who, tie, why, true))


func __faction() -> String:
	return FactionOrders.find(data, state, str(params["faction"]))


func __price() -> int:
	return FactionOrders.price_of(data, state, __faction(), str(params["character"]))
