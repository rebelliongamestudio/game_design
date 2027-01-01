class_name LoanDefaulted
extends News
## The crown did not pay a loan back in full at its term (CrownLoans).

var paid := 0   ## what it did pay, whole gold
@export_group(_UNLESS_AT_REST)
var loan: CrownLoan = null
var taken: CrownLoan.Security = null   ## what the lender took for the rest, null for nothing


static func _of(p_loan: CrownLoan, p_paid: int, p_taken: CrownLoan.Security) -> LoanDefaulted:
	var out := LoanDefaulted.new()
	out.loan = p_loan.clone() as CrownLoan
	out.paid = p_paid
	out.taken = p_taken.clone() as CrownLoan.Security if p_taken != null else null
	return out


func _new_part(field: String) -> StateRecord:
	return CrownLoan.new() if field == "loan" else CrownLoan.Security.new()
