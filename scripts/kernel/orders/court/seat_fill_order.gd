class_name SeatFillOrder
extends CrownOrder
## RECRUIT_COURTIER: an empty chair at the council is filled (docs/design/COUNCIL_SYSTEM.md, "Filling a seat")
## with one of those who can be asked to it (CouncilSeats.open_rows), for what they ask. They think the better of
## the king, those who could have had the chair the worse. No random number. params: seat, candidate.


func refusal(fee: float) -> Dictionary:
	var seat := str(params.get("seat", ""))
	var who := str(params.get("candidate", ""))
	if not data.seats.has(seat):
		return Msg.make("order.refused.no_such_seat")
	if state.people.council.has(seat):
		return Msg.make("order.refused.seat_held", {"seat": seat, "character": String(state.people.council[seat])})
	if not CouncilSeats.open_rows(data, state, seat).any(func(row: SeatCandidate) -> bool: return row.candidate == who):
		return Msg.make("order.refused.no_candidate", {"seat": seat})
	if (state.people.characters[who] as Character).opinion < int(data.bal("recruit_min_opinion")):
		return Msg.make("order.refused.will_not_serve", {"character": who})
	return _short_of(fee + __asked())


## Who can be asked to each empty seat.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = []
	for seat in data.seats:
		var asked := CouncilSeats.open_rows(data, state, seat).map(func(row: SeatCandidate) -> String: return row.candidate)
		if not asked.is_empty():
			out.append(OrderChoice.new("Candidates for %s, seat %s: %s" % [request.action_code, seat, ", ".join(PackedStringArray(asked))]))
	return out


func carry_out() -> void:
	var seat := String(params["seat"])
	var who := String(params["candidate"])
	pay("treasury", -__asked(), Msg.make("outcome.council.price", {"character": who}))
	var passed_over := CouncilSeats.open_rows(data, state, seat).filter(func(row: SeatCandidate) -> bool: return row.candidate != who)
	CouncilSeats.put(state, seat, who)
	effects.append(Effect.Deed.new("seated", seat, who, Msg.make("outcome.council.seated", {"character": who, "seat": seat})))
	effects.append(OpinionDrift.move(state, who, int(data.bal("recruit_opinion")), Msg.make("opinion.reason.seated", {"seat": seat})))
	for row in passed_over:
		effects.append(OpinionDrift.move(state, row.candidate, int(data.bal("recruit_passed_over_opinion")),
			Msg.make("opinion.reason.seat_went_to", {"seat": seat, "character": who})))


## The gold the candidate asks for their service, beside the order's fee.
func __asked() -> int:
	for row in data.candidates:
		if row.candidate == params["candidate"] and row.seat == params["seat"]:
			return row.gold
	return 0
