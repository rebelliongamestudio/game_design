class_name WasteLandOrder
extends SheetOrder
## The order to lay one of the crown's provinces waste (ScorchedLand) on its sheet.

var province := ""


func _init(p_province: String) -> void:
	province = p_province


func terms(session: Session) -> FactCard:
	return ScorchedLand.terms(session.kernel.data, session.kernel.state, province)


func request() -> ActionRequest:
	return ActionRequest.make(ScorchedLand.ORDER, {"province": province})


func label() -> Dictionary:
	return Msg.make("order.waste.give")


func news(session: Session, sent: ActionRequest, _outcome: OrderOutcome) -> Array[Dictionary]:
	return [CourtWords.done(session.kernel.data, session.kernel.state, sent.action_code)]


## The gold of the courier.
func gold(session: Session) -> int:
	return super(session) + CourierSystem.fee_gold(session.kernel.data, CourierKind.ORDINARY)
