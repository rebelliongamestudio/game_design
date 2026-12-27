class_name CouncilSeats
extends RefCounted
## Filling an empty chair at the council: RECRUIT_COURTIER (COUNCIL_SYSTEM.md, "Filling a
## seat"). Who can be asked to which seat, from which month, when and for how much are the rows
## of data/council/candidates.csv: people the court already has. A seat without a row cannot be
## filled. Validated and executed through ActionSystem; no random number.

const RECRUIT := "RECRUIT_COURTIER"
const __IN_PROSE: Array[String] = ["marshal", "steward", "spymaster"]
const __OLD_STEWARD := "char_steward"


## The seats of the council that nobody holds, in council_seats.csv's order; one that it does not have
## from the first day is not missed.
static func vacant(repo: DataRepository, state: GameState) -> Array[CouncilSeat]:
	var out: Array[CouncilSeat] = []
	for seat: String in repo.seats:
		if repo.seats[seat].founding and not state.council.has(seat):
			out.append(repo.seats[seat])
	return out


## The empty seats that are on view: from the first month in which somebody can be asked to one, whether or
## not anybody can be today.
static func on_view(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for seat in vacant(repo, state):
		if repo.candidates.any(func(row: SeatCandidate) -> bool: return row.seat == seat.seat_code and state.tick >= row.from_tick):
			out.append(seat.seat_code)
	return out


## What the empty seats cost the crown of `metric`, 0 or less: points, or a share in percent.
static func vacancy_cost(repo: DataRepository, state: GameState, metric: String) -> float:
	return vacant(repo, state).reduce(func(sum: float, seat: CouncilSeat) -> float:
		return sum + (seat.vacancy_amount if seat.vacancy_of == metric else 0.0), 0.0)


## Who does the work of an office in the story's prose, by placeholder: {the_steward} is the Steward while
## somebody holds the seat, and the Steward's clerk while nobody does. {old_steward} is the one the reign
## began with, for a line that remembers its first years: the Steward while that very person sits there.
static func spoken_of(state: GameState) -> Dictionary:
	var out := {}
	for seat: String in __IN_PROSE:
		out["the_" + seat] = __in_prose(seat, state.council.has(seat))
	out["old_steward"] = __in_prose("steward", state.council.get("steward", "") == __OLD_STEWARD)
	return out


static func __in_prose(seat: String, held: bool) -> Dictionary:
	return Msg.make("story.seat.%s.%s" % [seat, "held" if held else "clerk"])


## The empty seats that somebody can be asked to now, in council_seats.csv's order.
static func to_fill(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for seat: String in repo.seats:
		if not open_rows(repo, state, seat).is_empty():
			out.append(seat)
	return out


## The rows of those who can be asked to the empty `seat` now, one who would refuse the king
## among them; [] for a seat that is held.
static func open_rows(repo: DataRepository, state: GameState, seat: String) -> Array[SeatCandidate]:
	if state.council.has(seat):
		return []
	return repo.candidates.filter(func(row: SeatCandidate) -> bool:
		return row.seat == seat and __is_open(repo, state, row))


## Why RECRUIT_COURTIER is refused, Msg.ok() when it may be given. The gold is the caller's to check.
static func refusal(repo: DataRepository, state: GameState, params: Dictionary) -> Dictionary:
	var seat := str(params.get("seat", ""))
	var who := str(params.get("candidate", ""))
	if not repo.seats.has(seat):
		return Msg.make("order.refused.no_such_seat")
	if state.council.has(seat):
		return Msg.make("order.refused.seat_held", {"seat": seat, "character": String(state.council[seat])})
	if not open_rows(repo, state, seat).any(func(row: SeatCandidate) -> bool: return row.candidate == who):
		return Msg.make("order.refused.no_candidate", {"seat": seat})
	if (state.characters[who] as Character).opinion < int(repo.bal("recruit_min_opinion")):
		return Msg.make("order.refused.will_not_serve", {"character": who})
	return Msg.ok()


## What the candidate asks for their service, beside the order's own cost.
static func price_of(repo: DataRepository, params: Dictionary) -> int:
	for row in repo.candidates:
		if row.candidate == params["candidate"] and row.seat == params["seat"]:
			return row.gold
	return 0


## The orders that would fill the empty `seat`, one for each who can be asked to it, each with all
## the gold it takes. Whether one is refused now is asked with ActionSystem.check_offers.
static func offers(repo: DataRepository, state: GameState, seat: String) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	for row in open_rows(repo, state, seat):
		out.append(OrderOffer.make(RECRUIT, {"seat": seat, "candidate": row.candidate},
			Msg.make("card.order.seat", {"character": row.candidate, "gold": row.gold + int(OrderCost.gold_of(repo, RECRUIT))})))
	return out


## Seats the candidate of a valid order: they think the better of the king, those who could
## have had the chair the worse. The treasury is charged by the caller. The ledger lines.
static func fill(repo: DataRepository, state: GameState, params: Dictionary) -> Array[Effect]:
	var seat := String(params["seat"])
	var who := String(params["candidate"])
	var passed_over := open_rows(repo, state, seat).filter(func(row: SeatCandidate) -> bool: return row.candidate != who)
	put(state, seat, who)
	var out: Array[Effect] = [Effect.Deed.new("seated", seat, who,
			Msg.make("outcome.council.seated", {"character": who, "seat": seat})),
		OpinionDrift.move(state, who, int(repo.bal("recruit_opinion")), Msg.make("opinion.reason.seated", {"seat": seat}))]
	for row in passed_over:
		out.append(OpinionDrift.move(state, row.candidate, int(repo.bal("recruit_passed_over_opinion")),
			Msg.make("opinion.reason.seat_went_to", {"seat": seat, "character": who})))
	return out


## `who` has `seat` from now on, and leaves the command and the seat they had. Whoever held it stays at
## court without one.
static func put(state: GameState, seat: String, who: String) -> void:
	var c: Character = state.characters[who]
	MilitaryCommanders.relieve(state, who, Msg.make("army.personnel.called_to_council"))
	if String(state.council.get(c.seat, "")) == who:
		state.council.erase(c.seat)
	if state.council.has(seat):
		(state.characters[state.council[seat]] as Character).seat = ""
	state.council[seat] = who
	c.seat = seat


## Takes `who` off the court (Character.LEFT_COURT) and out of the council; the
## seat that falls vacant, "" for none.
static func vacate(state: GameState, who: String) -> String:
	var c: Character = state.characters[who]
	var left := c.seat
	if not Character.LEFT_COURT in c.flags:
		c.flags.append(Character.LEFT_COURT)
	if String(state.council.get(left, "")) == who:
		state.council.erase(left)
	c.seat = ""
	return left


## `who` leaves the court to stand with a faction (Character.WENT_OVER).
static func go_over(state: GameState, who: String) -> void:
	@warning_ignore("return_value_discarded")  # the seat is a matter of its own
	vacate(state, who)
	var flags: Array = (state.characters[who] as Character).flags
	if not Character.WENT_OVER in flags:
		flags.append(Character.WENT_OVER)


## The way back from `vacate` and `go_over`: the court finds the person again. The seat they held
## stays as it is.
static func come_back(state: GameState, who: String) -> void:
	var flags: Array = (state.characters[who] as Character).flags
	flags.erase(Character.LEFT_COURT)
	flags.erase(Character.WENT_OVER)


## At court, free, without a seat, and the row's month and condition have come.
static func __is_open(repo: DataRepository, state: GameState, row: SeatCandidate) -> bool:
	var who := row.candidate
	return FactionSystem.at_court(state, who) and (state.characters[who] as Character).seat == "" \
		and not MilitaryIndex.is_captive(state, who) \
		and state.tick >= row.from_tick and TriggerDsl.evaluate(row.requires, state, repo)
