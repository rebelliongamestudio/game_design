class_name DuesPressOrder
extends CrownOrder
## DUES_PRESS: a house hands over at once what its purse holds of its unpaid dues; the rest stays owed, and it
## remembers by `house_memory_press` (docs/design/ECONOMY_SYSTEM.md §4). params: house.


func refusal(_fee: float) -> Dictionary:
	var named := str(params.get("house", ""))
	var family := HouseContract.find(data, state, named)
	if family == "":
		return Msg.make("order.refused.no_such_house", {"house": named})
	var book := HouseBook.of(state, family)
	if book.unpaid <= 0:
		return Msg.make("order.refused.nothing_owed", {"house": family})
	return Msg.ok() if book.purse > 0 else Msg.make("order.refused.house_purse_empty", {"house": family})


func carry_out() -> void:
	var family := HouseContract.find(data, state, str(params["house"]))
	HouseContract.ensure(data, state)
	var book := HouseBook.edit_of(state, family)
	var gold := mini(book.unpaid, book.purse)
	book.purse -= gold
	book.unpaid -= gold
	var pressed := Msg.make("house.reason.pressed", {"gold": gold})
	HouseContract.remember(data, state, family, int(data.bal("house_memory_press")), pressed)
	pay("treasury", float(gold), Msg.make("outcome.dues.pressed", {"house": family, "gold": gold}))
	effects.append(Change.OfMetric.new("regard", data.bal("house_memory_press"), pressed))
