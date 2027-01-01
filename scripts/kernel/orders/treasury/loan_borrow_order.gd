class_name LoanBorrowOrder
extends CrownOrder
## LOAN_BORROW: the crown borrows from a house of the realm, the guilds or a foreign realm (docs/design/ECONOMY_SYSTEM.md
## §6.1), against a manor or a town's tariff. It is answered at once, and the loan stands in CrownLoans. params: lender,
## gold, security ({manor: cell} or {tariff: burg}).


func refusal(_fee: float) -> Dictionary:
	return CrownLoans.refusal(data, state, __lender(), params.get("gold"), params.get("security"))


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
