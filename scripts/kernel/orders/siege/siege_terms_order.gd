class_name SiegeTermsOrder
extends SiegeOrder
## SIEGE_TERMS: what a besieged town is offered to open its gates (SiegeTerms). params: town, and those of a SiegeOffer:
## garrison, spared, respite, gold.


func siege_refusal(town: String) -> Dictionary:
	return SiegeOrders.terms_refusal(data, state, town, SiegeOrders.offer_of(data, params))


func carried(town: String) -> CourierOrder:
	return CourierOrder.Terms.new(town, SiegeOrders.offer_of(data, params))


func said(town: String) -> Dictionary:
	return Msg.make("outcome.carry.siege_terms", {"town": town})
