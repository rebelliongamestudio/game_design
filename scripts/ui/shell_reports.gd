class_name ShellReports
extends RefCounted
## The letters waiting to open: those that open themselves (MissiveBoard.opens_itself) and the end of a battle
## that was fought, but for a quiet one (BattleRecord.quiet), stop the clock and open, one at a time in id
## order, the first in the shell's report dialog, the last as the battle's result; every other letter
## flies an envelope to the MISSIVE tab. GameShell
## makes one (`reports`) and reaches its dialog, tab and news bar through `host`.

## The shell whose dialog, tab and news bar these are.
var host: GameShell
## Letters waiting to open, oldest first.
var pending: Array = []
## Letters that have come and are not shown yet, oldest first (show_new).
var __came: Array[int] = []
## Letters that open by themselves and that an order or an answer brought, oldest first: they wait until the talk
## is put away and nothing covers the map (open_held).
var __held: Array[int] = []


func _init(shell: GameShell) -> void:
	host = shell


## Asked again before each day of a frame: a spy's arrival (on_new_missives)
## can leave a report waiting mid-loop, and no further day runs once it does
## (two spies can land in one frame).
func none_waiting() -> bool:
	return __held.is_empty() and none_opens()


## Whether no report stands open or opens next. One that is held yet covers nothing: the talk goes on.
func none_opens() -> bool:
	return pending.is_empty() and not __one_stands()


func __one_stands() -> bool:
	return host.report_popup().visible or host.battles.result_of_the_day_stands()


## The battle whose end letter `m` tells and which opens by itself; -1 for any other letter. The letter of a
## quiet battle, or of a field left on the envoys' terms, is a letter like the rest, and so is a report that a
## rider of an older save brings: its result opens from it.
static func __fought_end(m: Missive) -> int:
	if m.kind != "battle" or m.battle == null:
		return -1
	var details := m.battle.details
	if details == null or details.quiet or details.outcome.why in BattleEnvoys.ENDS.values():
		return -1
	return m.battle.battle_id


## The kernel tells of a letter. One a day brought is shown after the day's other news (ShellDay.on_day_ended),
## one an order brought as the frame ends.
func on_letter_came(news: KernelEvent.LetterCame) -> void:
	__came.append(news.id)
	show_new.call_deferred(true)


## `in_talk`: a command brought them, and the player may still be reading what came of it.
func show_new(in_talk := false) -> void:
	if __came.is_empty():
		return
	var ids := __came
	__came = []
	on_new_missives(ids, in_talk)


## Each frame: the letters held open once the king is back over the map, one at a time.
func open_held() -> void:
	if __held.is_empty() or not host.current_screen is CourtScreen or host.is_covered() \
			or host.reign_screen().is_occupied() or host.session.clock.settling:
		return
	pending.append_array(__held)
	__held = []
	__next()


## Another reign's letters are not shown in this one.
func forget_new(_how := "") -> void:
	__came = []
	__held = []


## The MISSIVE tab's own rect, for both the receipt and the seal flight.
func __tab_rect() -> Rect2:
	return host.bottom_bar().button("MISSIVE").get_global_rect()


## New letters: one that opens itself (MissiveBoard) or a fought battle's end stops
## the clock and opens (one at a time, in id order); a receipt or a
## monthly report flies a small envelope from the news bar and interrupts
## nothing. Nothing here ever restarts the clock. Those that came `in_talk` open once it is put away (open_held).
func on_new_missives(ids: Array, in_talk := false) -> void:
	for id: int in ids:
		var m := host.session.kernel.letters.letter(id)
		if m == null:
			continue
		if m.kind == SiegeLetters.KIND and SiegeLetters.opens_itself(m):
			host.session.publish_news(m.facts[0].told())
		elif RealmLetters.tells_the_wars_end(m):
			host.session.publish_news(m.title)
		if in_talk and MissiveBoard.opens_itself(m):
			__held.append(id)
		elif MissiveBoard.opens_itself(m) or __fought_end(m) >= 0:
			host.session.clock.set_speed(0)
			host.session.clock.forget_banked()  # no day runs in a burst behind the report
			pending.append(id)
		else:
			if m.kind == "monthly":
				# its title carries the month's parts (letter.title.monthly)
				host.session.publish_news(Msg.make("ui.shell.report_in", (m.title as Dictionary)["params"]))
			elif m.kind in MissiveLog.NEWS_KINDS:
				host.session.publish_news(m.title)
			var from: Rect2 = host.news_ticker().get_global_rect() if host.news_ticker() != null \
				else Rect2(host.get_viewport_rect().size * 0.5, Vector2.ZERO)
			EnvelopeFlight.fly(host, from, __tab_rect(), false, host.session.kernel.data) \
				.landed.connect(host.tools.refresh_missive_badge)
	if not __one_stands():
		__next()


## Opens the oldest waiting report, if any; a sealed report calls back here.
## A restart or a fresh load can leave a stale id queued whose
## letter no longer exists, or exists under a coincidentally-reused id in a
## brand new state — skip any id that does not resolve, and do nothing at all
## once the state itself is gone (a reset always clears pending too,
## but this guard holds even if a caller somehow doesn't).
func __next() -> void:
	if host.session.kernel.state == null:
		return
	while not pending.is_empty():
		var m := host.session.kernel.letters.letter(int(pending.pop_front()))
		if m != null:
			# Centred on the map panel, not the window — the active screen's own %MapPanel rect.
			if host.reign_screen() != null:
				host.report_popup().center_on(host.reign_screen().map_panel().get_global_rect())
			# Play may have been pressed while the last one flew to the tab:
			# a report always opens on a stopped clock.
			host.session.clock.set_speed(0)
			host.session.clock.forget_banked()
			if __fought_end(m) >= 0:
				host.battles.open_result_of_the_day(__fought_end(m))
			else:
				host.report_popup().open(m)
			host.session.send(&"mark_missives_seen", [m.id])   # read in its dialog: the desk opens on another
			host.session.send(&"mark_missive_read", [m.id])
			return


## Seal: the dialog shrinks into an envelope and flies to
## the tab, then the next waiting report (if any) opens.
func on_sealed(from: Rect2) -> void:
	var f := EnvelopeFlight.fly(host, from, __tab_rect(), true, host.session.kernel.data)
	f.landed.connect(func() -> void:
		host.tools.refresh_missive_badge()
		__next())


## A restart, a load or a fresh campaign discards any spy report waiting or
## open: its id may no longer exist in the
## new state, or a fresh state's own id could coincidentally collide with a
## stale pending one. Called from every handler that replaces host.session.kernel.state.
func reset() -> void:
	pending = []
	forget_new()
	if host.report_popup() != null:
		host.report_popup().visible = false
	if host.battles.report_panel != null:
		host.battles.report_panel.hide()
