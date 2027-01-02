class_name LoanComesDue
extends News
## A loan of the crown's falls due in a few months (CrownLoans).

var months := 0   ## until its term
@export_group(_UNLESS_AT_REST)
var loan: CrownLoan = null


static func _of(p_loan: CrownLoan, p_months: int) -> LoanComesDue:
	var out := LoanComesDue.new()
	out.loan = p_loan.clone() as CrownLoan
	out.months = p_months
	return out


func _new_part(_field: String) -> StateRecord:
	return CrownLoan.new()
