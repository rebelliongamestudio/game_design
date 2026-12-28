extends RefCounted
## A battle's report on its way to the king, as a save from before every battle reported at once holds
## it: its rider goes on, and what he brings is filed.


static func send(repo: DataRepository, state: GameState, battle_id: int, report: KingReport, at: Vector2i) -> Courier:
	state.next_courier_id += 1
	var rider := Courier.new(state.next_courier_id, CourierKind.KING_REPORT, "", at, KingSystem.position(state), state.absolute_day())
	rider.path = RoadGraph.ride_between(repo, MapCoords.metres_to_pack(repo, at),
		MapCoords.metres_to_pack(repo, KingSystem.position(state)))
	rider.orders = [CourierOrder.Report.new(battle_id, report, MapManors.field_label(repo, state, "", at))]
	state.couriers.append(rider)
	return rider
