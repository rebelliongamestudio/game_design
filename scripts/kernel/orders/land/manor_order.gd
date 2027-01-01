@abstract
class_name ManorOrder
extends CrownOrder
## An order about one manor, by its code, its label in any case or its cell (docs/design/MANOR_SYSTEM.md §5). params: manor
## or cell.


## Its cell; -1 for none.
func cell() -> int:
	return cell_of(data, params)


func _no_manor() -> Dictionary:
	return Msg.make("order.refused.no_manor", {"name": __named(params)})


## Why the crown cannot give it of the manor `at`, which lies in the king's realm; Msg.ok() when it can.
func unfit(_at: int) -> Dictionary:
	return Msg.ok()


func refusal(_fee: float) -> Dictionary:
	var at := cell()
	if at < 0:
		return _no_manor()
	return unfit(at) if MapManors.in_players_realm(data, state, at) else Msg.make("order.refused.manor_outside_realm", {"manor": at})


## Msg.ok(), or that the manor is not the crown's.
func _not_crowns(at: int) -> Dictionary:
	return Msg.ok() if MapManors.is_crowns(data, state, at) else Msg.make("order.refused.manor_not_crowns", {"manor": at})


## The cell of the manor an order's `given` params name; -1 for none.
static func cell_of(repo: DataRepository, given: Dictionary) -> int:
	return MapManors.find(repo, __named(given))


static func __named(given: Dictionary) -> String:
	return str(given.get("manor", given.get("cell", "")))
