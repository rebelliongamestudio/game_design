class_name ShellTools
extends RefCounted
## The tools over the map, one at a time: LEDGER, WAR ROOM, MISSIVE, LAWS, LEARNING, ECONOMY and THE BOOKS,
## each toggled through one door that is shut on the title and goes round the
## WAR ROOM's question when it has drafts; laid over the map panel, they put
## the others and the info screen away. GameShell makes one (`tools`) and keeps
## the screens themselves, which this reaches through `host`.

## The shell these stand in.
var host: GameShell
## The card of the place the camera has just leapt to: a frame after the leap, whose own frame has
## the new place to draw.
var __card := FrameWork.new(FrameWork.For.NOW, __show_card)
var __card_of: MapTarget


func _init(shell: GameShell) -> void:
	host = shell
	__card.from_next = true


## The door every tool but the room itself passes: not on the title, and out
## of the WAR ROOM first — when the room must ask, `retry` runs once it is left.
func __door(retry: Callable) -> bool:
	if host.state == GameShell.State.MENU:
		return false
	if room_must_ask():
		leave_war_room(retry)
		return false
	return true


## Puts every tool but `keep` (null for none) away, and the info screen. True when THE BOOKS lay over `keep`, opened
## from a name on it (open_book): its tab then brings it back instead of shutting it.
func __step_aside_for(keep: Control) -> bool:
	var uncovered := keep != null and not keep is BooksScreen and keep.visible and host.books_are_open()
	if keep != host.missive_screen():
		host.missive_screen().visible = false
	shut_pages(keep)
	host.info_screen().hide()
	if keep != host.ledger_screen():
		host.ledger_screen().close()
	if not keep is WarRoomScreen:
		host.shut_war_room()
	return uncovered


## LEDGER: the realm's ontology,
## laid exactly over the map panel, the left column under it (its own card
## column does that one's work); the map stops rendering underneath it and resumes when it closes. It sits below
## the pause menu, above screens.
func toggle_ledger() -> void:
	if not __door(toggle_ledger):
		return
	__step_aside_for(host.ledger_screen())
	if host.ledger_screen().visible:
		host.ledger_screen().close()
		return
	var screen := host.reign_screen()
	if screen == null:
		return
	var map: Control = screen.map_panel()
	# The map panel narrows for the council column and moves with the left
	# column: the LEDGER follows it (the connection dies with the screen).
	if not map.item_rect_changed.is_connected(fit_ledger):
		map.item_rect_changed.connect(fit_ledger)
	fit_ledger()
	# The map stops rendering under the LEDGER. map3d_view() is null until the
	# map was first shown (and always in the suite, map3d_default 0), so the
	# view is put away directly rather than through set_map3d_view.
	var map_view := screen.map3d_view()
	if map_view != null:
		map_view.deactivate()
	host.ledger_screen().open()


func fit_ledger() -> void:
	var screen := host.reign_screen()
	if screen == null:
		return
	var map: Control = screen.map_panel()
	host.ledger_screen().position = map.global_position
	host.ledger_screen().size = map.size


## The one door out of the WAR ROOM:
## with drafts on the table the room asks first (Deploy / Discard / Keep /
## Stay); `then` runs once it is left — never if the player stays.
func leave_war_room(then: Callable) -> void:
	if not host.war_room_is_open():
		if then.is_valid():
			then.call()
		return
	if not host.session.kernel.orders.has_drafts():
		host.war_room_screen().close()
		if then.is_valid():
			then.call()
		return
	# the question must be seen: what lies over the room steps aside
	if host.pause_menu() != null and host.pause_menu().visible:
		host.toggle_pause_menu()
	host.missive_screen().visible = false
	shut_pages()
	host.war_room_screen().ask_leave(then)


## True when leaving the room must ask first: every door checks it and goes
## round through leave_war_room.
func room_must_ask() -> bool:
	return host.war_room_is_open() and host.session.kernel.orders.has_drafts()


## WAR ROOM: the plotting room, laid over the left column and
## the map panel (war_room_rect); the map stops rendering under it.
func toggle_war_room() -> void:
	if host.state == GameShell.State.MENU:
		return
	if host.war_room_is_open():
		leave_war_room(Callable())
		return
	__step_aside_for(host.war_room_screen())
	# the parley's window does not stand over the room: a pending choice opens again as it closes
	host.battles.parley.hide()
	host.battles.tactics.hide()
	var screen := host.reign_screen()
	if screen == null:
		return
	var map: Control = screen.map_panel()
	if not map.item_rect_changed.is_connected(fit_war_room):
		map.item_rect_changed.connect(fit_war_room)
	var wide := war_room_rect()
	var map_view := screen.map3d_view()
	var places := __places_of(map_view.selected_armies() if map_view != null else [])
	# the screen as it lies now: the scroll covers it as it comes down
	var cover := WarScrollReveal.capture(host.get_viewport(), wide)
	if map_view != null:
		map_view.deactivate()
	# An aim armed on the map's own menu (piece, MARCH…) must not survive into
	# the room: both menus would hold one.
	screen.army_orders().withdraw_aim()
	# The room is laid over the map and the left column at once and comes down
	# over them like a hanging scroll.
	host.war_room_screen().position = wide.position
	host.war_room_screen().size = wide.size
	host.war_room_screen().open(places)
	host.battles.refresh_encounter()
	WarScrollReveal.play(host, wide, cover, true, LookTables.number("war_unroll_s"), LookTables.number("war_unroll_roller_px"))


## Where the chosen `codes` stand and where each is bound for, pack px: the room opens on both.
func __places_of(codes: Array) -> Array[Vector2]:
	var units := host.session.kernel.units
	var out: Array[Vector2] = []
	for code: String in codes:
		if not units.has(code):
			continue
		out.append(units.position_of(code))
		if units.order_of(code) == ArmySystem.ORDER_MARCH:
			out.append(units.destination_of(code))
	return out


## "The siege": the WAR ROOM, open at the page the siege of `town` is commanded from.
func open_siege(town: String) -> void:
	if host.state == GameShell.State.MENU:
		return
	if not host.war_room_is_open():
		toggle_war_room()
	else:
		__step_aside_for(host.war_room_screen())
	host.war_room_screen().show_siege(town)


func fit_war_room() -> void:
	if host.reign_screen() == null:
		return
	var r := war_room_rect()
	host.war_room_screen().position = r.position
	host.war_room_screen().size = r.size


## The WAR ROOM's rect: from the left edge of the left column at rest to the map's
## right edge, the map's height.
func war_room_rect() -> Rect2:
	var map: Control = host.reign_screen().map_panel()
	var left := ScreenLayout.resting_left(host.reign_screen().left_column())
	return Rect2(Vector2(left, map.global_position.y),
		Vector2(map.global_position.x + map.size.x - left, map.size.y))


## An order that needs the map (LedgerScreen.show_requested): the LEDGER has
## already closed, and its `closed` ran GameShell.sync_map_view, which brought the map
## back before this centres it and opens the subject's card.
func on_ledger_show(subject: MapTarget) -> void:
	on_missive_show(subject)


## A star's card asks the council. The court's order box stands beside the LEDGER; the conversation
## stage's is on its sheet, which the LEDGER covers, so there the LEDGER closes on the question.
func on_ledger_ask(text: String) -> void:
	if host.reign_screen() is ConversationScene:
		host.ledger_screen().close()
	host.reign_screen().ask_about(text)


## A regiment's card in the LEDGER asks for the host's list: the LEDGER closes and the list
## stands in the screen's left column.
func on_ledger_host() -> void:
	host.ledger_screen().close()
	host.reign_screen().set_military_view(true)


func toggle_missives() -> void:
	if not __door(toggle_missives):
		return
	if __step_aside_for(host.missive_screen()):
		return   # only uncovered: the letter that was being read is still on the desk
	if host.missive_screen().visible:
		host.missive_screen().visible = false
	else:
		host.missive_screen().open()
		# The frame must clear the active screen's own top bar, not just the
		# fixed 48 px margin.
		host.missive_screen().set_top_inset(__top_bar_height())


## The active screen's own TopBar height, or 0.0 before one exists (MENU) —
## the Missive board's frame must never sit under it.
func __top_bar_height() -> float:
	if host.reign_screen() != null:
		var tb := host.reign_screen().top_bar()
		if tb != null:
			return tb.bar_height()
	return 0.0


## The MISSIVE tab's badge: how many letters the player has not yet SEEN
## (LetterAnswers.unseen). A letter landing calls it, so an
## OPEN board takes the letter in too and sees it — unless the board itself
## asked, having just redrawn.
func refresh_missive_badge(and_board := true) -> void:
	if host.session.kernel.state != null and missive_board_shown():
		host.session.send(&"mark_missives_seen")   # its signal comes back here once, then finds nothing new
	if host.bottom_bar() != null and host.session.kernel.state != null:
		host.bottom_bar().set_badge("MISSIVE", host.session.kernel.letters.unseen())
	if and_board and host.missive_screen() != null and host.missive_screen().visible and host.session.kernel.state != null:
		host.missive_screen().refresh()
	if and_board and host.war_room_is_open():
		host.war_room_screen().refresh_board()


## Whether a Missive board is in front of the player: the overlay, or the
## WAR ROOM's easel faced (WarRoomScreen.facing_board).
func missive_board_shown() -> bool:
	if host.missive_screen() != null and host.missive_screen().is_visible_in_tree():
		return true
	return host.war_room_is_open() and host.war_room_screen().facing_board()


func mark_seen_if_shown() -> void:
	if host.missive_screen().is_visible_in_tree():
		host.session.send(&"mark_missives_seen")


## A note on the WAR ROOM's easel: the
## Missive board opens on that letter OVER the room, which stays open, so
## closing the board returns to the easel.
func open_missive_over_war_room(id: int) -> void:
	host.info_screen().hide()
	shut_pages()
	host.missive_screen().visible = true
	host.missive_screen().set_top_inset(__top_bar_height())
	host.missive_screen().select(id)


## Shuts every page but `keep`.
func shut_pages(keep: Node = null) -> void:
	for page in host.pages_made():
		if page != keep:
			page.close()


func toggle_laws() -> void:
	__toggle_page(host.laws_screen())


## LAWS open on one law, taken in hand.
func open_law(law: String) -> void:
	if not host.laws_screen().visible:
		toggle_laws()
	host.laws_screen().take_in_hand(law)


func toggle_learning() -> void:
	__toggle_page(host.learning_screen())


func toggle_economy() -> void:
	__toggle_page(host.economy_screen())


## ECONOMY open on the province `province`, "" for the realm.
func open_economy(province: String) -> void:
	if not __door(open_economy.bind(province)):
		return
	if not host.economy_screen().visible:
		toggle_economy()
	host.economy_screen().show_place(province)


## The list of manors out and the map looking at the province `province`: what the ECONOMY page asks for when a
## mill is to be built (the list names every manor of the realm; it cannot be narrowed to one province).
func open_manors(province: String) -> void:
	host.economy_screen().close()
	host.set_manor_view(true)
	var screen := host.reign_screen()
	if screen == null:
		return
	var view := screen.map3d_view()
	if view != null:
		view.look_at_pack(host.session.kernel.data.provinces[province].at)


## The page of the player's own realm in the left column, whatever lay over the map.
func show_own_page() -> void:
	if not __door(show_own_page) or host.reign_screen() == null:
		return
	__step_aside_for(null)
	host.reign_screen().detail_panel().show_realm(host.session.kernel.data.resolve_realm("player_realm"))


## A letter's button: the page LEARNING, open whether it was or not.
func open_learning() -> void:
	if not host.learning_screen().visible:
		toggle_learning()


func toggle_books() -> void:
	if host.books_are_open():   # what it was opened over (open_book) stays
		host.books_screen().close()
		return
	__toggle_page(host.books_screen())


## THE BOOKS at `entry`, for a name on a screen was clicked (Session.book_requested). They lie over
## what is open, which stays as it is and is there again when they close.
func open_book(entry: String) -> void:
	if host.state == GameShell.State.MENU:
		return
	host.books_screen().show_entry(entry)
	host.books_screen().open()
	host.raise_books_over_windows()


## Opens or shuts `page` as MISSIVE is; the other tools step aside.
func __toggle_page(page: MapPage) -> void:
	if not __door(__toggle_page.bind(page)):
		return
	var uncovered := __step_aside_for(page)
	if page.visible and not uncovered:
		page.close()
	else:
		page.open()


## The LEARNING tab's badge: how many choices wait for the king (LearningAnswers.waiting).
func refresh_learning_badge() -> void:
	var state := host.session.kernel.state
	if state == null or host.bottom_bar() == null:
		return
	var waiting := host.session.kernel.learning.waiting()
	if waiting != host.bottom_bar().badge("LEARNING"):
		host.bottom_bar().set_badge("LEARNING", waiting)


## Show on map: the view looks at the letter's place and
## the left column opens its card, through the view's own signals.
func on_missive_show(subject: MapTarget) -> void:
	if subject.kind == MapTarget.Kind.LEDGER:
		__open_ledger_on(subject.code)
		return
	if room_must_ask():
		host.missive_screen().visible = false   # the question is asked in the room, over nothing
		leave_war_room(on_missive_show.bind(subject))
		return
	if host.war_room_is_open():
		host.war_room_screen().close(false)   # the board opened over the room: the place is on the map, not under the room (and the last frame is the board, not the room: no scroll)
		host.sync_map_view()
	if subject.kind == MapTarget.Kind.FACTION:   # it lies nowhere: its page alone
		if host.reign_screen() != null:
			host.reign_screen().detail_panel().show_target(subject)
		return
	var view: Map3DView = host.reign_screen().map3d_view() if host.reign_screen() != null else null
	if view == null:
		return
	view.look_at_pack(Vector2(subject.at))
	__card.drop()
	__card_of = subject
	FrameShare.soon(host.session.frame_share, __card)


## The left column shows what "Show on map" leapt to.
func __show_card() -> bool:
	var view: Map3DView = host.reign_screen().map3d_view() if host.reign_screen() != null else null
	if view == null:
		return true
	match __card_of.kind:
		MapTarget.Kind.MANOR, MapTarget.Kind.PROVINCE, MapTarget.Kind.BURG:
			view.object_selected.emit(__card_of)
		MapTarget.Kind.REGIMENT:  # a receipt: its regiment's card
			if host.session.kernel.units.has(__card_of.code):
				view.object_selected.emit(__card_of)
	return true


## An audit letter's "Open the LEDGER": the LEDGER opens
## on the cluster that holds the audited flow's type.
func __open_ledger_on(flow: String) -> void:
	if room_must_ask():
		leave_war_room(__open_ledger_on.bind(flow))
		return
	if not host.ledger_screen().visible:
		toggle_ledger()
	if not host.ledger_screen().visible:
		return
	var type := LedgerType.find(host.session.kernel.data, flow)
	for c in host.session.kernel.data.ledger_clusters:
		if type != null and c.cluster == type.cluster:
			host.ledger_screen().set_lens(c.lens)
			break


## A screen switch shuts the room (the old column is gone: nothing to unroll
## over the new screen); its drafts are kept and the news says so (an event's
## switch never asks), unless the reign goes too. A scroll still running over the old screen goes with it.
func war_room_on_switch(new_state: GameShell.State) -> void:
	if new_state != GameShell.State.MENU and host.war_room_screen().visible and host.session.kernel.orders.has_drafts():
		host.session.publish_news(Msg.make("ui.shell.drafts_kept"))
	host.war_room_screen().close(false)
	for n: Node in host.get_children():
		if n is WarScrollReveal:
			n.queue_free()
