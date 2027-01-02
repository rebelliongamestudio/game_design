class_name CompanyHireOrder
extends CrownOrder
## MERCENARY_HIRE: a company of data/army/companies.csv is paid for, and comes to the capital some days later
## (Companies; docs/design/ECONOMY_SYSTEM.md §5.6). One at a time. params: company.


func refusal(_fee: float) -> Dictionary:
	return Companies.hire_refusal(data, state, str(params.get("company", "")))


## The companies that can be hired now.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = []
	for offer in Companies.offers(data):
		var company := String(offer.request.params["company"])
		if Msg.is_ok(Companies.hire_refusal(data, state, company)):
			out.append(OrderChoice.new("Company for %s: %s, " % [request.action_code, company], offer.label))
	return out


func carry_out() -> void:
	var rule := data.companies[str(params["company"])]
	pay("treasury", -float(rule.gold), Msg.make("outcome.company.paid_down", {"company": rule.named()}))
	Companies.hire(state, rule)
	note("army", Msg.make("outcome.company.hired", {"company": rule.named(), "n": rule.days}))
