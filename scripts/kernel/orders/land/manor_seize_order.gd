class_name ManorSeizeOrder
extends ManorOrder
## MANOR_SEIZE: the crown takes a manor from the house that holds it, and pays in legitimacy, unrest and the house's
## outrage. It always succeeds, for the military system does not roll a defence; `manor_seize_enabled` keeps it shut until
## it does.


func unfit(at: int) -> Dictionary:
	if data.bal("manor_seize_enabled") <= 0.0:
		return Msg.make("order.refused.seize_disabled")
	return Msg.make("order.refused.manor_already_crowns", {"manor": at}) if MapManors.is_crowns(data, state, at) else Msg.ok()


func carry_out() -> void:
	var at := cell()
	var victim := MapManors.owner_of(data, state, at)
	MapManors.set_owner(data, state, at, MapManors.crown(state), Msg.make("manor.reason.seized", {"family": victim}))
	pay("legitimacy", -data.bal("manor_seize_legitimacy"), Msg.make("outcome.manor.seized_paid", {"manor": at}))
	pay("unrest", data.bal("manor_seize_unrest"), Msg.make("outcome.manor.seizure", {"manor": at}))
	for c in _family_members(state, victim):
		Character.edit_of(state, c.id).change_opinion(-int(data.bal("manor_seize_outrage")), Msg.make("opinion.reason.manor_seized", {"manor": at}), state.tick)
	effects.append(Change.OfMetric.new("manor", 1.0, Msg.make("outcome.manor.seized", {"manor": at, "family": victim})))
