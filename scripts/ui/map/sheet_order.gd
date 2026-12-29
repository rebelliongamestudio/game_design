@abstract class_name SheetOrder
extends RefCounted
## An order that is chosen and given on a sheet of its own (OrderSheet): what the sheet says, whom it lets the king
## choose, and the request it sends. The figures are the kernel's. It holds no session: the sheet hands it its own.

## Who is chosen to carry it out, "" for nobody and for an order that needs none.
var chosen := ""


## What the order asks and what it brings: a card of facts under the headings of its kind.
@abstract func terms(session: Session) -> FactCard

## What would be sent now.
@abstract func request() -> ActionRequest

## The words of the button that gives it.
@abstract func label() -> Dictionary

## What the news says once it is given.
@abstract func news(session: Session, sent: ActionRequest, outcome: OrderOutcome) -> Array[Dictionary]


## Those who could carry it out, each {code, named, force} (messages); [] for an order that needs nobody chosen.
func choices(_session: Session) -> Array[Dictionary]:
	return []


## The heading over them.
func who() -> Dictionary:
	return Msg.ok()


## Why it cannot be given now, Msg.ok() when it can.
func refusal(session: Session) -> Dictionary:
	return session.kernel.engine.actions.validate(request(), session.kernel.state)


## The gold it takes from the treasury now.
func gold(session: Session) -> int:
	return int(OrderCost.gold_of(session.kernel.data, request().action_code))
