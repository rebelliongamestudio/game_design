class_name LetterAnswers
extends KernelAnswers
## What the kernel answers about the crown's letters (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.letters`.
## A view asks and gets the kernel's own letters: it reads them and never writes them. The king opens one by a
## command (mark_missive_read, mark_missives_seen). The rules are MissiveLog's. Worked out when asked.


func __letters() -> Array[Missive]:
	var state := _state()
	return state.missives if state != null else [] as Array[Missive]


## The letter `id`; null when it is not kept, or none came under it.
func letter(id: int) -> Missive:
	var state := _state()
	return MissiveLog.find(state, id) if state != null else null


## The ids of the letters that came after the letter `id`, the oldest first, kept or not.
func ids_after(id: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(id + 1, _state().next_missive_id + 1))
	return out


## The letters of one of MissiveLog.COLUMNS as they hang on the board: the page of a bond that stands first, so
## that newer letters never sink it; the rest as they came, newest first.
func on_board(column: String) -> Array[Missive]:
	if __letters().is_empty():
		return []
	var came := MissiveLog.column(_state(), column)
	var hung := came.filter(func(m: Missive) -> bool: return m.bond != null)
	hung.append_array(came.filter(func(m: Missive) -> bool: return m.bond == null))
	return hung


## The letter the desk opens on: the newest unopened one, a receipt only when nothing else is; null for none.
func first_unread() -> Missive:
	return MissiveLog.first_unread(_state()) if not __letters().is_empty() else null


## How many letters the player has not yet seen.
func unseen() -> int:
	return MissiveLog.unseen(_state()) if not __letters().is_empty() else 0


## The newest report of a spy about each place he was sent to, newest first.
func spy_reports() -> Array[Missive]:
	var out: Array[Missive] = []
	if __letters().is_empty():
		return out
	var told := {}  # the points already told of
	for m in MissiveLog.newest_first(_state(), func(one: Missive) -> bool: return one.kind == "spy"):
		if not told.has(m.subject.at):
			told[m.subject.at] = true
			out.append(m)
	return out


## The newest report of a spy who counted foreign troops in the land `realm` holds now, and the line that counts
## them (a Missive.Span); null for none. He counts the heads near one point, whoever's they are: it is never the
## strength of the realm.
func sighting_in(realm: String) -> Missive.Found:
	if __letters().is_empty():
		return null
	var state := _state()
	return MissiveLog.newest_with(state, "troops_foreign", func(m: Missive, _fact: Missive.Fact) -> bool:
		if m.kind != "spy":
			return false
		var province := MapManors.province_at(_repo, m.subject, state)
		return province != "" and MapOwnership.owner_of(_repo, state, province) == realm)


## The news bar's lines for a day that ended, messages in the order they are said (DayNews).
func headlines_of(day: DayReply) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(DayNews.lines(_repo, _state(), day))
	return out


## The page of `letter` as the king opens it (MissiveBoard.Page). With `in_parts` it is read from a copy of the
## state, so that days may pass before `read_on` has made it whole.
func page_of(letter: Missive, in_parts := false) -> MissiveBoard.Page:
	return MissiveBoard.Page.new(_repo, StateTx.trial(_state()) if in_parts and letter.supply != null else _state(), letter)


## Works out a little more of `page`; true once it is whole.
func read_on(page: MissiveBoard.Page) -> bool:
	return page.work(_repo, _state())
