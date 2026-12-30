class_name CouncilSeats
extends RefCounted
## The chairs at the council, and who can be asked to an empty one (COUNCIL_SYSTEM.md, "Filling a
## seat"; the order is SeatFillOrder). Who can be asked to which seat, from which month, when and for how much are the rows
## of data/council/candidates.csv: people the court already has. A seat without a row cannot be
## filled. No random number.

const RECRUIT := "RECRUIT_COURTIER"
const __IN_PROSE: Array[String] = ["marshal", "steward", "spymaster"]
const __OLD_STEWARD := "char_steward"


## The empty seats that are on view: from the first month in which somebody can be asked to one, whether or
## not anybody can be today.
static func on_view(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for seat in EmptySeats.vacant(repo, state):
		if repo.candidates.any(func(row: SeatCandidate) -> bool: return row.seat == seat.seat_code and state.tick >= row.from_tick):
			out.append(seat.seat_code)
	return out


## Who does the work of an office in the story's prose, by placeholder: {the_steward} is the Steward while
## somebody holds the seat, and the Steward's clerk while nobody does. {old_steward} is the one the reign
## began with, for a line that remembers its first years: the Steward while that very person sits there.
static func spoken_of(state: GameState) -> Dictionary:
	var out := {}
	for seat: String in __IN_PROSE:
		out["the_" + seat] = __in_prose(seat, state.people.council.has(seat))
	out["old_steward"] = __in_prose("steward", state.people.council.get("steward", "") == __OLD_STEWARD)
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
	if state.people.council.has(seat):
		return []
	return repo.candidates.filter(func(row: SeatCandidate) -> bool:
		return row.seat == seat and __is_open(repo, state, row))


## The orders that would fill the empty `seat`, one for each who can be asked to it, each with all
## the gold it takes. Whether one is refused now is asked with ActionSystem.check_offers.
static func offers(repo: DataRepository, state: GameState, seat: String) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	for row in open_rows(repo, state, seat):
		out.append(OrderOffer.make(RECRUIT, {"seat": seat, "candidate": row.candidate},
			Msg.make("card.order.seat", {"character": row.candidate, "gold": row.gold + int(OrderCost.gold_of(repo, RECRUIT))})))
	return out


## `who` has `seat` from now on, and leaves the command and the seat they had. Whoever held it stays at
## court without one.
static func put(state: GameState, seat: String, who: String) -> void:
	MilitaryCommanders.relieve(state, who, Msg.make("army.personnel.called_to_council"))
	var c := Character.edit_of(state, who)
	if String(state.people.council.get(c.seat, "")) == who:
		state.people.empty_seat(c.seat)
	if state.people.council.has(seat):
		Character.edit_of(state, state.people.council[seat]).seat = ""
	state.people.fill_seat(seat, who)
	c.seat = seat


## Takes `who` off the court (Character.LEFT_COURT) and out of the council; the
## seat that falls vacant, "" for none.
static func vacate(state: GameState, who: String) -> String:
	var c := Character.edit_of(state, who)
	var left := c.seat
	if not Character.LEFT_COURT in c.flags:
		c.flags.append(Character.LEFT_COURT)
	if String(state.people.council.get(left, "")) == who:
		state.people.empty_seat(left)
	c.seat = ""
	return left


## `who` leaves the court to stand with a faction (Character.WENT_OVER).
static func _go_over(state: GameState, who: String) -> void:
	@warning_ignore("return_value_discarded")  # the seat is a matter of its own
	vacate(state, who)
	var flags: Array = Character.edit_of(state, who).flags
	if not Character.WENT_OVER in flags:
		flags.append(Character.WENT_OVER)


## The way back from `vacate` and `_go_over`: the court finds the person again. The seat they held
## stays as it is.
static func come_back(state: GameState, who: String) -> void:
	var flags: Array = Character.edit_of(state, who).flags
	flags.erase(Character.LEFT_COURT)
	flags.erase(Character.WENT_OVER)


## At court, free, without a seat, and the row's month and condition have come.
static func __is_open(repo: DataRepository, state: GameState, row: SeatCandidate) -> bool:
	var who := row.candidate
	return FactionSystem.at_court(state, who) and (state.people.characters[who] as Character).seat == "" \
		and not MilitaryIndex.is_captive(state, who) \
		and state.tick >= row.from_tick and TriggerDsl.evaluate(row.requires, state, repo)
