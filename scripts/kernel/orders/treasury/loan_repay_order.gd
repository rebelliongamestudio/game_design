class_name LoanRepayOrder
extends CrownOrder
## LOAN_REPAY: the crown pays all it owes on a loan, one in default included (docs/design/ECONOMY_SYSTEM.md §6.1). The
## story asks the same question before a lender's scene (TriggerDsl), so why it cannot is CrownLoans.repay_refusal.
## params: loan, its id.


func refusal(_fee: float) -> Dictionary:
	return CrownLoans.repay_refusal(data, state, params.get("loan"))


func carry_out() -> void:
	var loan := CrownLoans.repay(data, state, int(params["loan"]))
	var gold := loan.owed()
	pay("treasury", -float(gold), Msg.make("outcome.loan.repaid",
		{"lender": CrownLoans.lender_word(data, state, loan.to), "gold": gold}))
