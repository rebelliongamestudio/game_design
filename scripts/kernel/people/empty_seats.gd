class_name EmptySeats
extends RefCounted
## The seats of the council that stand empty, and what they cost the crown until somebody is asked to
## them (CouncilSeats; COUNCIL_SYSTEM.md, "Filling a seat"), and who speaks for one meanwhile.


## The seats of the council that nobody holds, in council_seats.csv's order; one that it does not have
## from the first day is not missed.
static func vacant(repo: DataRepository, state: GameState) -> Array[CouncilSeat]:
	var out: Array[CouncilSeat] = []
	for seat: String in repo.seats:
		if repo.seats[seat].founding and not state.people.council.has(seat):
			out.append(repo.seats[seat])
	return out


## What the empty seats cost the crown of `metric`, 0 or less: points, or a share in percent.
static func vacancy_cost(repo: DataRepository, state: GameState, metric: String) -> float:
	return vacant(repo, state).reduce(func(sum: float, seat: CouncilSeat) -> float:
		return sum + (seat.vacancy_amount if seat.vacancy_of == metric else 0.0), 0.0)


## Who speaks for `seat`: its own minister, or with the chair empty the first filled seat
## of council_seats.csv. `seat` itself when nobody sits.
static func speaker(repo: DataRepository, state: GameState, seat: String) -> String:
	if state.people.council.has(seat):
		return seat
	for other: String in repo.seats:
		if state.people.council.has(other):
			return other
	return seat
