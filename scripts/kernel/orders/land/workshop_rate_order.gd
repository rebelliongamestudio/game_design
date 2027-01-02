class_name WorkshopRateOrder
extends ManorOrder
## WORKSHOP_RATE: how much of the king's own civil goods the war workshop on a manor of the crown's turns into strategic
## goods (WorkshopSystem). params besides the manor: rate, one of WorkshopSystem.rates.


func unfit(at: int) -> Dictionary:
	var why := _not_crowns(at)
	if not Msg.is_ok(why):
		return why
	if not ManorBuildings.WORKSHOP in ManorBuildings.buildings_of(state, at):
		return Msg.make("order.refused.no_workshop", {"manor": at})
	var rate := int(params.get("rate", -1))
	if not rate in WorkshopSystem.rates(data):
		return Msg.make("order.refused.bad_workshop_rate",
			{"rates": ",".join(WorkshopSystem.rates(data).map(func(r: int) -> String: return str(r)))})
	return Msg.ok() if rate != WorkshopSystem.rate_of(state, at) \
		else Msg.make("order.refused.workshop_rate_already", {"manor": at, "rate": rate})


func carry_out() -> void:
	var at := cell()
	var rate := int(params["rate"])
	WorkshopSystem.set_rate(state, at, rate)
	note("manor", Msg.make("outcome.workshop.rate", {"manor": at, "rate_word": WorkshopRate.word_of(data, rate)}))
