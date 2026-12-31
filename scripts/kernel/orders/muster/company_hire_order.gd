class_name CompanyHireOrder
extends CrownOrder
## MERCENARY_HIRE: a company of data/army/companies.csv is paid for, and comes to the capital some days later
## (Companies; docs/design/ECONOMY_SYSTEM.md §5.6). One at a time. params: company.


func refusal(_fee: float) -> Dictionary:
	return __refusal_of(str(params.get("company", "")))


## The companies that can be hired now.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = []
	for offer in Companies.offers(data):
		var company := String(offer.request.params["company"])
		if Msg.is_ok(__refusal_of(company)):
			out.append(OrderChoice.new("Company for %s: %s, " % [request.action_code, company], offer.label))
	return out


func carry_out() -> void:
	var rule := data.companies[str(params["company"])]
	pay("treasury", -float(rule.gold), Msg.make("outcome.company.paid_down", {"company": rule.named()}))
	Companies.hire(state, rule)
	note("army", Msg.make("outcome.company.hired", {"company": rule.named(), "n": rule.days}))


## Why `company` cannot be hired now.
func __refusal_of(company: String) -> Dictionary:
	if not data.companies.has(company):
		return Msg.make("order.refused.no_such_company")
	var rule := data.companies[company]
	var now := Companies.serving(state)
	if now == company:
		return Msg.make("order.refused.company_yours")
	if now != "":
		return Msg.make("order.refused.company_serving", {"company": data.companies[now].named()})
	if Companies.left_unpaid(state, company):
		return Msg.make("order.refused.company_was_unpaid", {"company": rule.named()})
	if not Companies.is_open(data, state):
		return Msg.make("order.refused.company_no_way_in", {"town": Companies.capital(data)})
	if Companies.home_of(data, state, rule) == "":
		return Msg.make("order.refused.company_no_men", {"company": rule.named()})
	if Purses.available_gold(state) < rule.gold:
		return Purses.too_dear(state, rule.gold, Msg.make("order.refused.company_gold", {"company": rule.named(), "gold": Msg.grouped(rule.gold)}))
	return Msg.ok()
