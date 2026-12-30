class_name DuesForgiveOrder
extends CrownOrder
## DUES_FORGIVE: a house's unpaid dues are struck out, and it remembers that by what it owed
## (HouseContract.forgive, which an answer to a house's bargain does too; docs/design/ECONOMY_SYSTEM.md §4). params: house.


func refusal(_fee: float) -> Dictionary:
	var named := str(params.get("house", ""))
	var family := HouseContract.find(data, state, named)
	if family == "":
		return Msg.make("order.refused.no_such_house", {"house": named})
	return Msg.ok() if HouseBook.of(state, family).unpaid > 0 else Msg.make("order.refused.nothing_owed", {"house": family})


func carry_out() -> void:
	var family := HouseContract.find(data, state, str(params["house"]))
	var worth := HouseContract.forgive_worth(data, state, family)
	var forgiven := Msg.make("outcome.dues.forgiven", {"house": family, "gold": HouseContract.forgive(data, state, family)})
	effects.append(Change.OfMetric.new("regard", float(worth), forgiven) if worth > 0 else Effect.Note.new("regard", forgiven))
