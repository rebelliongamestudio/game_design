class_name Remarks
extends RefCounted
## What a councillor lets fall about a deed of the king's while he speaks of something else
## (COUNCIL_SYSTEM.md, "Deeds remembered"): one line at the month's close, or none. No random number.
## What was said is CourtData.remarks: about which deed (Deeds), by whom (`source`), and the line
## itself, a message, as the reason. Figures: the `deed_*` rows of data/council/balance.csv.

## Whoever sits in the chair the exiled left has a line of their own.
const __SUCCESSOR := "own_seat"


## Chooses the remark of the month that begins and writes it down: about the largest deed that is
## neither too fresh nor too old, one nobody has spoken of before any other, by somebody who has a matter to bring this month.
static func settle_month(repo: DataRepository, state: GameState, report: TickReport) -> void:
	__forget_unheard(state)
	if not state.court.remarks.is_empty() and state.tick - state.court.remarks.back().tick < int(repo.bal("deed_rest_months")):
		return
	var seats := __with_a_matter(repo, state, report)
	if seats.is_empty():
		return
	var deeds := Deeds._standing(repo, state).filter(func(deed: Deeds.Deed) -> bool:
		var age := state.tick - deed.tick
		return age >= int(repo.bal("deed_from_months")) and age <= int(repo.bal("deed_until_months")))
	for often in int(repo.bal("deed_most_remarks")):   # those nobody has spoken of yet come first
		for deed: Deeds.Deed in deeds:
			var said := state.court.remarks.filter(func(e: Change.Entry) -> bool: return e.about == deed.id)
			if said.size() == often and __is_told(repo, state, deed, seats, said):
				return


## Whether one of `seats` has something new to say of `deed`, of which `said` was said before: it is
## written down.
static func __is_told(repo: DataRepository, state: GameState, deed: Deeds.Deed, seats: Array[String],
		said: Array[Change.Entry]) -> bool:
	for seat in seats:
		var who := state.people.council[seat] as String
		var line := __line(repo, state, deed, seat)
		if line == "" or said.any(func(e: Change.Entry) -> bool: return e.source == who):
			continue
		var entry := Change.Entry.of(state.tick, deed.id, deed.kind, Msg.make(line, deed.params))
		entry.source = who
		state.court.note_remark(entry)
		return true
	return false


## What `who` adds to their matter in the month `tick`, a message; "" for nothing, and once the deed
## holds no longer (Deeds._standing).
static func of(repo: DataRepository, state: GameState, tick: int, who: String) -> Variant:
	for entry in state.court.remarks:
		if entry.tick == tick and entry.source == who \
				and Deeds._standing(repo, state).any(func(deed: Deeds.Deed) -> bool: return deed.id == entry.about):
			return entry.reason
	return ""


## The remark of the month that ends was never made when the king did not hear its speaker: the line,
## the deed and the court's rest are as they were. Asked before the new month forgets who was heard.
static func __forget_unheard(state: GameState) -> void:
	if state.court.remarks.is_empty():
		return
	var last: Change.Entry = state.court.remarks.back()
	if last.tick == state.tick - 1 and not MattersHeard.was_heard(state, last.source):
		state.court.take_back_remark()


## The filled seats that speak this month, in the seats' order: with a concern, or an order to
## propose that answers one.
static func __with_a_matter(repo: DataRepository, state: GameState, report: TickReport) -> Array[String]:
	var speak := {}
	for concern: Dictionary in report.concerns:
		speak[concern["seat"]] = true
	for sug: Dictionary in report.suggestions:
		if String(sug.get("source", "concern")) != "standing":
			speak[sug["seat"]] = true
	var out: Array[String] = []
	for seat: String in repo.seats:
		if speak.has(seat) and state.people.characters.has(String(state.people.council.get(seat, ""))):
			out.append(seat)
	return out


## The key of the first line `seat` has about `deed` that nobody has said yet; "" for none.
static func __line(repo: DataRepository, state: GameState, deed: Deeds.Deed, seat: String) -> String:
	var keys: Array[String] = [Deeds._LINE % deed.kind + seat]
	if deed.seat == seat:
		keys.push_front(Deeds._LINE % deed.kind + __SUCCESSOR)
	for key in keys:
		for row: TemplateLine in repo.templates:
			if row.key == key:
				var line := Msg.key_of(row.spoken())
				if not state.court.remarks.any(func(e: Change.Entry) -> bool: return Msg.key_of(e.reason) == line):
					return line
	return ""
