class_name MissiveScreen
extends Control
## The Missive board (layout B): four credibility columns on the left
## two-thirds, the reading desk on the right third. Letters come from
## MissiveLog; selecting one reads it; Show on map hands the subject to
## the shell. Columns are the letters' own — nothing is dragged.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

signal show_requested(subject: MapTarget)
## A letter that tells a battle's end asks for its result.
signal result_requested(battle_id: int)
## The siege a camp's letter tells of was asked for.
signal siege_requested(town: String)
## A letter on what the realm learns asks for the page LEARNING.
signal learning_requested
## A note's press on the WAR ROOM's easel (board-only mode): the room opens
## the letter on the full board; the easel's own board never reads it.
signal note_chosen(id: int)

const HEADERS := ["truth", "credible", "consult", "rumour"]
## An empty column is simply empty: no column carries a description.

## The pin astride a note's top edge, design px (at 12 it reads as a speck).
const PIN_PX := 18.0
## A note's width, design px: a slip pinned in its column, not the column's
## full width.
const NOTE_WIDTH := 150.0

## The frame's fixed corner margin (left/right/bottom, and the floor for its
## top edge before any screen's top bar height is known).
const FRAME_MARGIN := 48.0
## Clearance kept between the top bar's bottom edge and the frame.
const FRAME_TOP_GAP := 8.0

## A note's slips (aged, ruled, the desk's ruled in gold)
## and the pin astride it — edited in the inspector.
const NOTE := preload("res://assets/2D/ui/missive_board/styles/note.tres")
const NOTE_LIT := preload("res://assets/2D/ui/missive_board/styles/note_lit.tres")
const NOTE_HOVER := preload("res://assets/2D/ui/missive_board/styles/note_hover.tres")
const NOTE_PRESSED := preload("res://assets/2D/ui/missive_board/styles/note_pressed.tres")
const PIN := preload("res://assets/2D/ui/missive_board/pin.png")
## The crown's wax, unbroken on a letter that has not been opened, astride the note's lower right corner.
const SEAL := preload("res://assets/2D/ui/war_table/council_seal.png")
const SEAL_PX := 26.0

var _selected := -1
var _board_only := false

@onready var _columns: Dictionary = {
	"truth": %TruthNotes, "credible": %CredibleNotes, "consult": %ConsultNotes, "rumour": %RumourNotes}


func _enter_tree() -> void:
	session = Session.of(self)


## The board's look is scenes/screens/missive_screen.tscn (the look
## lives in the editor): the carved frame over the wood (frame.tres, its fill
## board_wood.tres), the plaques, the desk's parchment casting its shadow
## (desk.tres), the letter's ink (the MissiveLetter* kinds); the notes made
## here wear note*.tres and the MissiveNote kind, the desk's facts MissiveFact.
func _ready() -> void:
	%Close.pressed.connect(func() -> void: visible = false)
	%ShowOnMap.pressed.connect(_show_on_map)
	%OpenResult.pressed.connect(func() -> void:
		result_requested.emit(MissiveLog.find(session.kernel.state, _selected).battle.battle_id))
	%OpenSiege.pressed.connect(func() -> void:
		siege_requested.emit(MissiveLog.find(session.kernel.state, _selected).subject.code))
	# The desk's painting follows its OWN width at
	# ui_missive_desk_painting_aspect, recomputed live as the column changes.
	%DeskPainting.resized.connect(_fit_desk_painting)
	%Letter.resized.connect(_fit_desk_painting)
	%Letter.resized.connect(__fit_orders)
	%LetterOrders.minimum_size_changed.connect(__fit_orders)
	%LetterFacts.minimum_size_changed.connect(__fit_orders)
	visibility_changed.connect(func() -> void:
		if visible:
			refresh()
		else:
			__page = null)   # opened again, the letter tells what is so then
	# the bond's page tells the realm as it stands (MissiveBoard.Page)
	session.on(&"revision", func() -> void:
		if not visible or session.kernel.state == null:
			return
		var m := MissiveLog.find(session.kernel.state, _selected)
		if m != null and m.bond != null:
			_fill_desk())


## A soft shadow cast by a piece lying on the board (drawn under it as its
## ScaledNineSlice.fill): nothing but the shadow — the art covers the rest.
static func _shadow(sz: int, offset: Vector2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = sz
	s.shadow_offset = offset
	return s


## width / ui_missive_desk_painting_aspect = height, so a wider desk column
## still shows the whole rider, not a taller crop of the same slice. On a window wide for its
## height it stops at ui_missive_desk_painting_share of the desk's, shown whole in the middle, so
## that the letter under it keeps its room.
func _fit_desk_painting() -> void:
	var aspect := session.kernel.data.bal("ui_missive_desk_painting_aspect")
	if aspect <= 0.0:
		return
	var h: float = %DeskPainting.size.x / aspect
	var most: float = %Letter.size.y * session.kernel.data.bal("ui_missive_desk_painting_share")
	%DeskPainting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if h > most else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	h = minf(h, most)
	if not is_equal_approx(%DeskPainting.custom_minimum_size.y, h):
		%DeskPainting.custom_minimum_size.y = h


## The orders stand under the letter's lines, not at the end of them, so that nobody has to scroll to learn
## what he is asked for: as tall as they are, up to what the lines leave free, or ui_missive_orders_share
## of the desk's height where that is more, and the rest scrolls.
func __fit_orders() -> void:
	%OrdersScroll.visible = %LetterOrders.get_child_count() > 0
	var free: float = %Letter.size.y + %OrdersScroll.custom_minimum_size.y - %Letter.get_combined_minimum_size().y \
		- %LetterFacts.get_combined_minimum_size().y
	var h := minf(%LetterOrders.get_combined_minimum_size().y,
		maxf(free, %Letter.size.y * session.kernel.data.bal("ui_missive_orders_share")))
	if not is_equal_approx(%OrdersScroll.custom_minimum_size.y, h):
		%OrdersScroll.custom_minimum_size.y = h


## Esc closes the board before it reaches the pause menu (Godot asks the last child first); the WAR ROOM
## answers for the one on its easel.
func _unhandled_input(event: InputEvent) -> void:
	if not _board_only and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()


## The board alone, filling this control, for the WAR ROOM's easel: no
## desk, no close, no dim.
func set_board_only(on: bool) -> void:
	_board_only = on
	%Desk.visible = not on
	%Close.visible = not on
	get_node("Dim").visible = not on
	if on:
		%Frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	refresh()


func board_only() -> bool:
	return _board_only


## The frame's top edge, at least the fixed corner margin and never above
## the active screen's own top bar (the fixed 48 px margin alone is shorter
## than a two-line TopBar and sits under the purse row's lower half).
## ShellTools calls this with that screen's TopBar.bar_height() —
## 0.0 before one is known, which keeps the fixed margin.
func set_top_inset(top_bar_bottom: float) -> void:
	%Frame.offset_top = maxf(FRAME_MARGIN, top_bar_bottom + FRAME_TOP_GAP)


func refresh() -> void:
	if MissiveLog.find(session.kernel.state, _selected) == null:
		_selected = -1
	for col: String in _columns:
		var box: VBoxContainer = _columns[col]
		for c in box.get_children():
			box.remove_child(c)  # gone now, not at the frame's end
			c.queue_free()
		for m in __board_order(MissiveLog.column(session.kernel.state, col)):
			box.add_child(_note(m))
	_fill_desk()


## A column's notes as they hang: the page of a bond that stands first, so that newer
## letters never sink it; the rest as they came, newest first.
func __board_order(letters: Array[Missive]) -> Array[Missive]:
	var hung := letters.filter(func(m: Missive) -> bool: return m.bond != null)
	hung.append_array(letters.filter(func(m: Missive) -> bool: return m.bond == null))
	return hung


## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The notes and the letter on the desk in the current language.
func reword() -> void:
	if visible and session.kernel.state != null:
		refresh()


func notes_in(col: String) -> int:
	return MissiveLog.column(session.kernel.state, col).size()


## Shows the board, on the desk the first letter that has not been read (MissiveLog.first_unread), or,
## all of them read, the one that lay there last.
func open() -> void:
	var first := MissiveLog.first_unread(session.kernel.state)
	if first != null:
		__take(first.id)
	visible = true


func __take(id: int) -> void:
	_selected = id
	session.send(&"mark_missive_read", [id])


func select(id: int) -> void:
	__take(id)
	refresh()
	var root := get_parent() as GameShell
	if root != null:
		root.tools.refresh_missive_badge(false)


func selected() -> int:
	return _selected


func desk_text() -> String:
	var out := String(%LetterTitle.text) + "\n" + String(%LetterMeta.text)
	for c in %LetterFacts.get_children():
		out += "\n" + String((c as Label).text)
	return out


func show_on_map_button() -> Button:
	return %ShowOnMap


func desk_painting() -> TextureRect:
	return %DeskPainting


func _note(m: Missive) -> Button:
	var b := Button.new()
	b.name = "Note%d" % m.id
	# the date is one unbreakable unit: a narrow column breaks it "Year / 1"
	b.text = "%s\n%s" % [Words.text(session.kernel.data, session.kernel.state, m.title), Words.text(session.kernel.data, session.kernel.state, Calendar.date_of_day(m.day)).replace(" ", "\u00a0")]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = NOTE_WIDTH
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	var id := m.id
	# Every note is an AGED SLIP with its own ruled border:
	# the one on the desk wears the gold-ruled
	# slip, hover and press a shade darker, all in the letter's dark ink.
	b.theme_type_variation = &"MissiveNote"
	b.add_theme_stylebox_override("normal", NOTE_LIT if id == _selected else NOTE)
	b.add_theme_stylebox_override("hover", NOTE_HOVER)
	b.add_theme_stylebox_override("pressed", NOTE_PRESSED)
	b.pressed.connect(func() -> void:
		if _board_only:
			note_chosen.emit(id)
		else:
			select(id))
	b.add_child(__chip(PIN, PIN_PX, Vector2(0.5, 0.0), Vector2.ZERO))
	if not m.opened and id != _selected:
		var seal := __chip(SEAL, SEAL_PX, Vector2.ONE, Vector2(-SEAL_PX * 0.45, -SEAL_PX * 0.2))
		seal.name = "Seal"
		b.add_child(seal)
	return b


## A small piece lying on a note, `px` across, its middle `off` px from the point `at` of the note (shares
## of its size).
static func __chip(art: Texture2D, px: float, at: Vector2, off: Vector2) -> TextureRect:
	var chip := TextureRect.new()
	chip.texture = art
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.anchor_left = at.x
	chip.anchor_right = at.x
	chip.anchor_top = at.y
	chip.anchor_bottom = at.y
	chip.offset_left = off.x - px * 0.5
	chip.offset_right = off.x + px * 0.5
	chip.offset_top = off.y - px * 0.5
	chip.offset_bottom = off.y + px * 0.5
	return chip


func _fill_desk() -> void:
	__clear_page()
	%LetterHint.visible = false
	var m := MissiveLog.find(session.kernel.state, _selected)
	%ShowOnMap.visible = m != null
	%OpenResult.visible = m != null and m.battle != null and m.battle.details != null
	%OpenSiege.visible = m != null and m.kind == SiegeLetters.KIND \
		and SiegeOrders.of(session.kernel.data, session.kernel.state, m.subject.code) != null
	if m == null:
		%LetterTitle.text = Words.say(session.kernel.data, session.kernel.state, "ui.missive.choose")
		%LetterMeta.text = ""
		%DeskPainting.visible = false
		__page = null
		return
	# A letter about the LEDGER's books (an audit) has no place on the map:
	# its button opens the LEDGER instead; one about a faction, the faction's page;
	# one on what the realm learns, the page LEARNING.
	var opens := "ui.missive.show_on_map"
	match m.subject.kind:
		MapTarget.Kind.LEDGER:
			opens = "ui.missive.open_ledger"
		MapTarget.Kind.FACTION:
			opens = "ui.missive.open_faction"
	if m.kind in MissiveLog.LEARNING_KINDS:
		opens = "ui.missive.open_learning"
	%ShowOnMap.text = Words.say(session.kernel.data, session.kernel.state, opens)
	%LetterTitle.text = Words.text(session.kernel.data, session.kernel.state, m.title)
	%LetterMeta.text = "%s · %s" % [Words.text(session.kernel.data, session.kernel.state, Calendar.date_of_day(m.day)), Words.say(session.kernel.data, session.kernel.state, "ui.missive.column." + m.column)]
	var tex: Texture2D = GameArt.table(GameArt.COURIER_PAINTINGS).of("delivered") as Texture2D \
		if m.kind == "receipt" else null
	%DeskPainting.texture = tex
	%DeskPainting.visible = tex != null
	__open_page(m)


## What the letter on the desk says and offers, null for none. A letter on supplies takes longer to work out than a
## frame has: it opens with what was written, and the towns that can take over follow with the orders some frames
## later. The same letter read again shows till then what it showed before.
var __page: MissiveBoard.Page
var __page_id := -1
var __read_on := FrameWork.new(FrameWork.For.NOW, __read_step)


func __open_page(m: Missive) -> void:
	var state := session.kernel.state
	if m.supply != null and FrameShare.shares(session.frame_share):
		state = StateTx.trial(state)   # days may pass before it is whole
	var before := __page if __page_id == m.id else null
	__page = MissiveBoard.Page.new(session.kernel.data, state, m)
	__page_id = m.id
	__lay_page(before if before != null and before.whole and not __page.whole else __page)
	if not __page.whole:
		FrameShare.soon(session.frame_share, __read_on)


## The least that a turn of `__read_step` works (usec). A page has up to some 1,600 steps, most of them far shorter,
## and a frame that is late gives one turn only.
const READ_USEC := 2000


## A little more of the letter on the desk; laid out once it is whole.
func __read_step() -> bool:
	if __page == null or session.kernel.state == null:
		return true
	var until := Time.get_ticks_usec() + READ_USEC
	while not __page.work(session.kernel.data, session.kernel.state):
		if Time.get_ticks_usec() >= until:
			return false
	__lay_page(__page)
	return true


func __lay_page(page: MissiveBoard.Page) -> void:
	__clear_page()
	# the facts in the letter's dark ink (the MissiveFact kind)
	for f in page.facts:
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = Words.fact_line(session.kernel.data, session.kernel.state, f)
		l.theme_type_variation = &"MissiveFact"
		%LetterFacts.add_child(l)
	_fill_orders(page.orders)


func __clear_page() -> void:
	# remove_child() BEFORE queue_free(), as
	# refresh()'s note-clearing loop already does — a queue_free() alone
	# leaves the old label in the tree (and in get_children()) until the
	# deferred free actually runs, so get_child(0) right after a re-fill can
	# still read the PREVIOUS call's label.
	for box: Control in [%LetterFacts, %LetterOrders]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()


## The letter's orders (MissiveBoard.Page), a button each below its facts (__fit_orders), as a card's
## orders are drawn (MapDetailPanel._fill_orders): grey with the refusal as its
## tooltip when the kernel would refuse it now.
func _fill_orders(offers: Array[OrderOffer]) -> void:
	var data := session.kernel.data
	var state := session.kernel.state
	for i in offers.size():
		var offer := offers[i]
		var b := Button.new()
		b.name = "LetterOrder_%d" % i
		b.text = UiPalette.command_label(Words.text(data, state, offer.label))
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = &"Command"
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not offer.allowed()
		b.tooltip_text = Words.text(data, state, offer.hint if offer.allowed() and not offer.hint.is_empty() else offer.error)
		b.pressed.connect(func() -> void: _give_order(offer.request))
		%LetterOrders.add_child(b)
	%OrdersScroll.scroll_vertical = 0
	__fit_orders()


## A letter's order: through the session to the kernel, which validates and
## executes it; then the desk is drawn again, so an order now refused is grey
## with its reason. What came of this one stands under the orders until the desk is next drawn
## (_fill_desk): who rides with it and for how long, or the refusal of an order that something
## has forbidden since the desk was drawn.
func _give_order(request: ActionRequest) -> void:
	var outcome: OrderOutcome = await session.ask(&"try_execute", [request])
	refresh()
	var told := outcome.reasons_under("army") if outcome.ok else [outcome.error]
	%LetterHint.text = "\n".join(told.map(func(line: Variant) -> String: return Words.text(session.kernel.data, session.kernel.state, line)))
	%LetterHint.visible = %LetterHint.text != ""


func _show_on_map() -> void:
	var m := MissiveLog.find(session.kernel.state, _selected)
	if m == null:
		return
	visible = false
	if m.kind in MissiveLog.LEARNING_KINDS:
		learning_requested.emit()
	else:
		show_requested.emit(m.subject)
