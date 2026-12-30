class_name RecruitOrder
extends CrownOrder
## ARMY_RECRUIT: a levy is called up and paid for, to fill a regiment or to raise a new one
## (docs/design/GAME_RULES.md, "Recruitment"); it assembles day by day (RecruitmentSystem). It names no target;
## params: those of RecruitmentProject.Request, its request_id among them.


## The levy that stands under the request's id keeps its receipt. A form that cannot be read, or one that comes under
## the id of another levy, is refused before anything else is asked.
func answered_before() -> OrderOutcome:
	if request.target != "":
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.recruit_has_no_target"))
	var form := RecruitmentProject.Request.of(params)
	var refused := RecruitmentSystem.form_refusal(state, form)
	if not Msg.is_ok(refused):
		return OrderOutcome.refused(request.action_code, refused)
	var levy := RecruitmentSystem.paid_for(state, form)
	return OrderOutcome.of_row(levy.action_outcome) if levy != null else null


func refusal(_fee: float) -> Dictionary:
	var offer := RecruitmentSystem.quote(data, state, RecruitmentProject.Request.of(params))
	if Purses.available_gold(state) < offer.gold:
		return Purses.too_dear(state, offer.gold, Msg.make("order.refused.recruit_reserved_rewards"))
	return offer.error


func may_fail() -> bool:
	return true


## The people and the gold move in one transaction (RecruitmentSystem.recruit).
func carry_out() -> void:
	var form := RecruitmentProject.Request.of(params)
	var enlisted := RecruitmentSystem.recruit(data, state, form)
	if not enlisted.is_ok():
		failed = enlisted.error
		return
	effects.append(RecruitmentSystem.paid_for(state, form).payment.clone())


func file(outcome: OrderOutcome) -> OrderOutcome:
	state.army.project_to_write(String(params["request_id"])).file_receipt(outcome)
	return outcome
