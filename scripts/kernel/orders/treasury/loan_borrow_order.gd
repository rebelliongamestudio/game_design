class_name LoanBorrowOrder
extends CrownOrder
## LOAN_BORROW: the crown borrows from a house of the realm, the guilds or a foreign realm (docs/design/ECONOMY_SYSTEM.md
## §6.1), against a manor or a town's tariff. It is answered at once, and the loan stands in CrownLoans. params: lender,
## gold, security ({manor: cell} or {tariff: burg}).


## A house lends only while it holds land in the realm. Only a house takes a manor: the guilds and a foreign lender
## take a tariff only, so a loan never moves a border.
func refusal(_fee: float) -> Dictionary:
	var lender := __lender()
	var gold: Variant = params.get("gold")
	var kind := CrownLoans.lender_kind(data, state, lender)
	if kind == "" or (kind == "house" and not lender in HouseContract.houses(data, state)):
		return Msg.make("order.refused.no_such_lender", {"lender": lender})
	var word := CrownLoans.lender_word(data, state, lender)
	if CrownLoans.gift_permille(data, CrownLoans.lender_regard(data, state, lender)) < 0:
		return Msg.make("order.refused.will_not_lend", {"lender": word})
	var have := CrownLoans.can_lend(data, state, lender)
	if have <= 0:
		return Msg.make("order.refused.lender_empty", {"lender": word})
	if not SavedValues.is_whole_count(gold) or int(gold) <= 0:
		return Msg.make("order.refused.bad_gold_amount")
	if int(gold) > have:
		return Msg.make("order.refused.lender_short", {"lender": word, "gold": have})
	var security := CrownLoan.Security.named(params.get("security"))
	if security == null or not CrownLoans.is_crowns(data, state, security) \
			or (kind != "house" and security.kind != CrownLoan.Security.TARIFF):
		return Msg.make("order.refused.bad_security")
	if CrownLoans.pledged(state, security):
		return Msg.make("order.refused.security_pledged")
	var worth := CrownLoans.security_worth(data, state, security)
	if worth < int(gold):
		return Msg.make("order.refused.security_short", {"gold": worth})
	return Msg.ok()


func carry_out() -> void:
	var lender := __lender()
	var gold := int(params["gold"])
	var loan := CrownLoans.borrow(data, state, lender, gold, params["security"])
	pay("treasury", float(gold), Msg.make("outcome.loan.borrowed", {"lender": CrownLoans.lender_word(data, state, lender),
		"gold": gold, "repay": loan.repay, "date": Calendar.date(loan.due_tick)}))


## The lender the order names, in whatever case; the name as it stands where it is nobody's.
func __lender() -> String:
	var named := str(params.get("lender", ""))
	var lender := CrownLoans.find_lender(data, state, named)
	return lender if lender != "" else named
