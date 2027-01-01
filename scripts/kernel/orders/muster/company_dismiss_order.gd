class_name CompanyDismissOrder
extends CrownOrder
## MERCENARY_DISMISS: the company in the crown's service is paid what it is owed and goes home
## (Companies; docs/design/ECONOMY_SYSTEM.md §5.6). No params.


func refusal(_fee: float) -> Dictionary:
	var company := Companies.serving(state)
	if company == "" or not state.force.regiments.has(Companies.unit_of(state, company)):
		return Msg.make("order.refused.company_none")
	var named: Variant = data.companies[company].named()
	if HouseLevies.engaged(data, state, Companies.unit_of(state, company)):
		return Msg.make("order.refused.company_engaged", {"company": named})
	var gold := Companies.farewell_gold(data, state)
	if Purses.available_gold(state) < gold:
		return Purses.too_dear(state, gold, Msg.make("order.refused.company_gold", {"company": named, "gold": Msg.grouped(gold)}))
	return Msg.ok()


func _may_fail() -> bool:
	return true


## It is paid once it can go: men who cannot be sent home leave everything as it was.
func carry_out() -> void:
	var company: Variant = data.companies[Companies.serving(state)].named()
	var due := Companies.farewell_gold(data, state)
	var gone := Companies.dismiss(data, state)
	if not gone.is_ok():
		failed = gone.error
		return
	if due > 0:
		pay("treasury", -float(due), Msg.make("outcome.company.paid_off", {"company": company}))
	note("army", Msg.make("outcome.company.dismissed", {"company": company}))
