class_name Errand
extends RefCounted
## One kind of order that rides with a courier, whole in one class: what his card and the receipt say of it, and what
## happens when he arrives. A new one extends this and takes one line in Errands; what it saves is a class of
## CourierOrder. This class is the order that says no more than to stand.

var data: DataRepository
var state: GameState
var courier: Courier
var order: CourierOrder
## What the realm paid as it was done (`close`), for the caller to tell.
var paid: Array[Change.OfMetric] = []


func setup(repo: DataRepository, live: GameState, c: Courier, p_order: CourierOrder) -> Errand:
	data = repo
	state = live
	courier = c
	order = p_order
	return self


## The courier's title on his card.
func title() -> Dictionary:
	return Msg.make("courier.title.to_regiment", {"regiment": CourierNews.recipient(courier.target)})


## What his card says that he carries.
func carried() -> Dictionary:
	return Msg.make("courier.order.stand")


## The line of the regiment's receipt for it: what the regiment now does.
func said() -> Dictionary:
	return Msg.make("letter.order.stand")


## Whether a receipt tells of it.
func has_receipt() -> bool:
	return true


## He is there with an errand of his own, no order of a regiment's: it is done, and this is what the day brought. Null for
## an order that a regiment takes (`arrive`).
func close() -> CourierRide:
	return null


## The regiment `courier.target` has it; `local`: the king gave it himself, and no courier brought it.
func arrive(_local: bool) -> Delivery:
	return Delivery.new(Delivery.DELIVERED, said())


## The king gives it himself: what else is done as its courier sets out is done now.
func give_here() -> void:
	pass


## It never arrives, and `why`.
func lapse(_why: Dictionary) -> void:
	pass


## A newer order came first.
static func stale() -> Delivery:
	return Delivery.new(Delivery.STALE, Msg.make("courier.said.stale"))
