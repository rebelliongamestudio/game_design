class_name InquiryOrder
extends CrownOrder
## CHARACTER_INVESTIGATE: the Spymaster is set on one person (docs/design/COUNCIL_SYSTEM.md, "The Spymaster's
## inquiry"), and his letter comes `inquiry_days` later (Inquiries). One stands at a time. Its target is the person;
## no params.

const __KING := "you"


## It says nothing of what an inquiry would find.
func refusal(_fee: float) -> Dictionary:
	var who := request.target
	var spymaster := Inquiries.spymaster_of(state)
	if spymaster == "":
		return Msg.make("order.refused.inquiry_no_spymaster")
	if state.court.inquiry != null:
		return Msg.make("order.refused.inquiry_under_way", {"character": state.court.inquiry.who})
	if who == __KING:
		return Msg.make("order.refused.inquiry_king")
	if who == spymaster:
		return Msg.make("order.refused.inquiry_himself", {"character": who})
	if not FactionSystem.at_kings_court(data, state, who):
		return Msg.make("order.refused.inquiry_out_of_reach", {"character": who})
	return Msg.ok()


func carry_out() -> void:
	state.court.begin_inquiry(Inquiry.of(request.target, state.absolute_day() + int(data.bal("inquiry_days"))))
	note("intel", Inquiries.begun(state))
