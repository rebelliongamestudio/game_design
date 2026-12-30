class_name SiegeAssaultOrder
extends SiegeOrder
## SIEGE_ASSAULT: the men before a town are to storm it, the day after the order reaches them (SiegeStorm). params: town.


func siege_refusal(town: String) -> Dictionary:
	return SiegeOrders.storm_refusal(data, state, town)


func carried(town: String) -> CourierOrder:
	return CourierOrder.Assault.new(town)


func said(town: String) -> Dictionary:
	return Msg.make("outcome.carry.siege_assault", {"town": town})
