class_name GroundLetters
extends RefCounted
## The letters on what the subjects below the post tell of (PostListener): a loan's term and its default, a plot found, a
## wall that stands.


## The master of works' letter on the day a wall the crown paid for stands (TownWalls).
static func _wall_stands(state: GameState, town: String) -> Missive:
	var facts: Array[Missive.Fact] = [
		Missive.Said.new("wall", Msg.make("letter.label.wall_stands"), Msg.make("letter.text.wall_stands", {"town": town}))]
	return Missive.new("wall", "truth", state.absolute_day(), MapTarget.burg(town),
		Msg.make("letter.title.wall_stands", {"town": town}), facts)


## The lender's letter `months` before a loan's term (CrownLoans.settle_month):
## what the crown owes, the day it is due, the months to it and the security. It offers the
## repayment. About a house's province, else the realm's home province.
static func _loan_due(repo: DataRepository, state: GameState, loan: CrownLoan, months: int) -> Missive:
	var lender := loan.to
	var word := CrownLoans.lender_word(repo, state, lender)
	var gold := loan.owed()
	var facts: Array[Missive.Fact] = [Missive.Exact.new("owed", Msg.make("letter.label.loan_owed"), gold),
		Missive.Said.new("due", Msg.make("letter.label.loan_due_date"), Calendar.date(loan.due_tick)),
		Missive.Exact.new("months", Msg.make("letter.label.loan_months_left"), months),
		Missive.Said.new("security", Msg.make("letter.label.loan_security"), loan.security.said())]
	var actions: Array[OrderOffer] = [OrderOffer.make("LOAN_REPAY", {"loan": loan.id},
		Msg.make("letter.order.loan_repay", {"gold": gold}))]
	return Missive.new("loan", "truth", state.absolute_day(), __lender_subject(repo, state, lender),
		Msg.make("letter.title.loan_due", {"lender": word}), facts, actions)


## The lender's letter as a loan defaults (CrownLoans.settle_month): what the
## crown paid at the term, what it still owes on a tariff (a manor's default
## strikes the rest out) and what was `taken` for it, null for nothing.
static func _loan_defaulted(repo: DataRepository, state: GameState, loan: CrownLoan, paid: int,
		taken: CrownLoan.Security) -> Missive:
	var lender := loan.to
	var said := Msg.make("letter.loan.taken_nothing")
	if taken != null:
		said = Msg.make("letter.loan.taken_manor", {"manor": taken.cell}) if taken.kind == CrownLoan.Security.MANOR \
			else Msg.make("letter.loan.taken_tariff", {"town": taken.burg})
	var facts: Array[Missive.Fact] = [Missive.Exact.new("paid", Msg.make("letter.label.loan_paid"), paid)]
	if loan.security.kind == CrownLoan.Security.TARIFF:
		facts.append(Missive.Exact.new("left", Msg.make("letter.label.loan_left"), loan.repay - paid))
	facts.append(Missive.Said.new("taken", Msg.make("letter.label.loan_taken"), said))
	return Missive.new("loan", "truth", state.absolute_day(), __lender_subject(repo, state, lender),
		Msg.make("letter.title.loan_defaulted", {"lender": CrownLoans.lender_word(repo, state, lender)}), facts)


## The spymaster's letter as he learns a hostile realm paid a house
## (ForeignCourts.settle_month): who paid, who was paid and how much.
static func _plot_found(repo: DataRepository, state: GameState, kingdom: String, family: String,
		gold: int) -> Missive:
	var facts: Array[Missive.Fact] = [Missive.Said.new("paid", Msg.make("letter.label.plot_paid"),
			Msg.make("letter.plot.paid_house", {"house": family})),
		Missive.Exact.new("gold", Msg.make("letter.label.plot_gold"), gold)]
	return Missive.new("plot", "truth", state.absolute_day(), HouseContract.seat_of(repo, state, family),
		Msg.make("letter.title.plot_found", {"kingdom": kingdom}), facts)


## A house lender's province; any other lender's, the realm's home province.
static func __lender_subject(repo: DataRepository, state: GameState, lender: String) -> MapTarget:
	if CrownLoans.lender_kind(repo, state, lender) == "house":
		return HouseContract.seat_of(repo, state, lender)
	return MapManors.home_target(repo, state)
