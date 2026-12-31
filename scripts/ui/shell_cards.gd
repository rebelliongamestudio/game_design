class_name ShellCards
extends RefCounted
## The chapter's full-screen cards over the court: the kernel says which is due
## (ChapterCards), and the card stands until the player goes on. The court asks as it is laid,
## so a card comes after the talk that brought it and after a save made under it is loaded.
## No day runs behind a card (ShellDay.time_may_run). GameShell makes one (`cards`).

## The shell the card stands in.
var host: GameShell
var __card: ChapterCard  ## null until the first card is due


func _init(shell: GameShell) -> void:
	host = shell


## The card that is due, over the court.
func show_due() -> void:
	var kernel := host.session.kernel
	if host.state != GameShell.State.COURT or not kernel.has_reign():
		return
	var due := kernel.court.title_card_due()
	if due == null:
		return
	if __card == null:
		__make()
	__card.open(kernel.names, due, not host.session.saves.is_empty())
	host.raise_from(__card)


func stands() -> bool:
	return __card != null and __card.visible


## Says on the card that stands why the saved reign would not open.
func say(said: Dictionary) -> void:
	if stands():
		__card.say(said)


## `page` is made while a card may stand, and lies over it.
func step_under(page: Control) -> void:
	if __card != null:
		__card.above.append(page)


## The card's screen, or null before the first.
func card() -> ChapterCard:
	return __card


func __make() -> void:
	__card = host.new_overlay("res://scenes/screens/chapter_card.tscn", "ChapterCard") as ChapterCard
	__card.above = [host.report_popup(), host.pause_menu(), host.saves_page()]
	__card.passed.connect(__on_passed)
	__card.load_asked.connect(host.open_saves_to_load)
	__card.title_asked.connect(host.restart_reign)
	host.place_overlay(__card, func(_s: GameShell.State) -> void: __card.close())


## One card may bring the next, which stands once the kernel has written the first down.
func __on_passed(card_id: String) -> void:
	host.session.send(&"mark_card_seen", [card_id], func(_marked: bool) -> void: show_due())
