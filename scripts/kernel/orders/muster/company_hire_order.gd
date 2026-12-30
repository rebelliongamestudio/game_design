class_name CompanyHireOrder
extends CrownOrder
## MERCENARY_HIRE: a company of data/army/companies.csv is paid for, and comes to the capital some days later
## (Companies; docs/design/ECONOMY_SYSTEM.md §5.6). One at a time. params: company.


func refusal(_fee: float) -> Dictionary:
	var company := str(params.get("company", ""))
	if not data.companies.has(company):
		return Msg.make("order.refused.no_such_company")
	var rule := data.companies[company]
	var now := Companies.serving(state)
	if now == company:
		return Msg.make("order.refused.company_yours")
	if now != "":
		return Msg.make("order.refused.company_serving", {"company": data.companies[now].named()})
	if state.army.companies.has(company) and state.army.companies[company].left_why == CompanyService.UNPAID:
		return Msg.make("order.refused.company_was_unpaid", {"company": rule.named()})
	if not Companies.is_open(data, state):
		return Msg.make("order.refused.company_no_way_in", {"town": Companies.capital(data)})
	if Companies.home_of(data, state, rule) == "":
		return Msg.make("order.refused.company_no_men", {"company": rule.named()})
	if Purses.available_gold(state) < rule.gold:
		return Purses.too_dear(state, rule.gold, Msg.make("order.refused.company_gold", {"company": rule.named(), "gold": Msg.grouped(rule.gold)}))
	return Msg.ok()


func carry_out() -> void:
	var rule := data.companies[str(params["company"])]
	pay("treasury", -float(rule.gold), Msg.make("outcome.company.paid_down", {"company": rule.named()}))
	state.army.hire(rule.company, CompanyService.of(state.absolute_day(), rule.days))
	note("army", Msg.make("outcome.company.hired", {"company": rule.named(), "n": rule.days}))
