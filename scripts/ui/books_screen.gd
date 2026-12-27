class_name BooksScreen
extends Control
## THE BOOKS: the game's reference (BookEntry). BOOKS in the bottom bar opens it over the map; it
## does not hold the clock. The entries stand on the left under their sections, the open one on the
## right: its rule, its figures as the tables hold them now, what somebody of the realm wrote of it,
## what is true of our own Middle Ages, and the entries it points at. Esc closes it before the pause
## menu. The look is scenes/screens/books_screen.tscn; the screen changes nothing.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

## What stands above the screen (the pause menu and a spy's report): while one shows, Esc is its.
var above: Array[Control] = []

var __open_entry := ""
var __rows: Dictionary[String, Button] = {}     ## an entry's code -> its line in the list
var __heads: Dictionary[String, Label] = {}     ## a section -> its head in the list


func _enter_tree() -> void:
	session = Session.of(self)


## Its nodes are the scene's: this wires them and makes a line for each entry.
func _ready() -> void:
	%Close.pressed.connect(close)
	(%Find as LineEdit).text_changed.connect(func(_text: String) -> void: __sift())
	(%Find as LineEdit).text_submitted.connect(func(_text: String) -> void: __open_first())
	__make_list()
	if not __rows.is_empty():
		show_entry(session.kernel.data.book_entries[0].code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()


## The list and the open entry in the current language.
func reword() -> void:
	for section: String in __heads:
		__heads[section].text = Words.word("ui.book.section", section)
	for entry in session.kernel.data.book_entries:
		__rows[entry.code].text = __said(entry, "title")
	__sift()
	show_entry(__open_entry)


func open() -> void:
	visible = true
	show_entry(__open_entry)


func close() -> void:
	visible = false


## Opens the entry `code` on the page; one there is none of changes nothing.
func show_entry(code: String) -> void:
	var entry := entry_of(code)
	if entry == null:
		return
	__open_entry = code
	__rows[code].button_pressed = true   # its group lets the last one go
	%Title.text = __said(entry, "title")
	%Section.text = Words.word("ui.book.section", entry.section)
	%Rule.text = __said(entry, "rule")
	%Lines.text = __said(entry, "lines").replace("|", "\n")
	%Lines.visible = entry.lines != ""
	%Quotation.visible = entry.quote != ""
	if entry.quote != "":
		%Quote.text = __say("ui.book.quote", {"words": __said(entry, "quote")})
		%QuotedFrom.text = __say("ui.book.quoted_from", {"book": Words.word("ui.book.from", entry.quoted_from)})
	%History.visible = entry.history != ""
	%HistoryText.text = __said(entry, "history")
	var art := __art(entry.picture)
	%Picture.texture = art
	%Picture.visible = art != null
	if art != null:   # an icon stands at its own size: drawn larger it would blur
		%Picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED \
			if art.get_width() < %Picture.custom_minimum_size.x else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	__point_at(entry.see)
	(%PageScroll as ScrollContainer).scroll_vertical = 0
	__bring_up(code)


## Scrolls the list until the line of `code` stands in it, in its middle when it did not: a frame
## later, for a list that has just been opened or sifted has its places only then.
func __bring_up(code: String) -> void:
	if not is_visible_in_tree():
		return
	await get_tree().process_frame
	if code != __open_entry or not is_visible_in_tree():
		return
	var line := __rows[code]
	var list: ScrollContainer = %ListScroll
	var under := line.position.y - list.scroll_vertical
	if line.visible and (under < 0.0 or under + line.size.y > list.size.y - UiPalette.data().bal("ui_card_scroll_fade_px")):
		list.scroll_vertical = int(line.position.y - list.size.y / 2.0)


## The entry `code`, or null.
func entry_of(code: String) -> BookEntry:
	for entry in session.kernel.data.book_entries:
		if entry.code == code:
			return entry
	return null


func __make_list() -> void:
	var one_open := ButtonGroup.new()
	for section: String in BookEntry.SECTIONS:
		var head := Label.new()
		head.theme_type_variation = &"CardSection"
		head.text = Words.word("ui.book.section", section)
		%List.add_child(head)
		__heads[section] = head
		for entry in session.kernel.data.book_entries:
			if entry.section == section:
				var line := Button.new()
				line.theme_type_variation = &"BookRow"
				line.toggle_mode = true
				line.button_group = one_open
				line.focus_mode = Control.FOCUS_NONE
				line.alignment = HORIZONTAL_ALIGNMENT_LEFT
				line.text = __said(entry, "title")
				line.pressed.connect(show_entry.bind(entry.code))
				%List.add_child(line)
				__rows[entry.code] = line


## Only the entries whose name or rule holds what is typed stand in the list, and their sections.
func __sift() -> void:
	var wanted := (%Find as LineEdit).text.strip_edges().to_lower()
	var held: Dictionary[String, bool] = {}
	for entry in session.kernel.data.book_entries:
		var fits := wanted == "" or __said(entry, "title").to_lower().contains(wanted) \
			or __said(entry, "rule").to_lower().contains(wanted)
		__rows[entry.code].visible = fits
		if fits:
			held[entry.section] = true
	for section: String in __heads:
		__heads[section].visible = held.has(section)
	%Nothing.visible = held.is_empty()


## Enter opens the first entry found, one whose name fits before one whose rule does.
func __open_first() -> void:
	var wanted := (%Find as LineEdit).text.strip_edges().to_lower()
	var found := session.kernel.data.book_entries.filter(func(e: BookEntry) -> bool: return __rows[e.code].visible)
	if wanted == "" or found.is_empty():
		return
	var named := found.filter(func(e: BookEntry) -> bool: return __said(e, "title").to_lower().contains(wanted))
	show_entry((found if named.is_empty() else named)[0].code)


func __point_at(codes: Array[String]) -> void:
	for link in %Links.get_children():
		%Links.remove_child(link)
		link.queue_free()
	for code in codes:
		var link := Button.new()
		link.theme_type_variation = &"BookLink"
		link.focus_mode = Control.FOCUS_NONE
		link.text = __said(entry_of(code), "title")
		link.pressed.connect(show_entry.bind(code))
		%Links.add_child(link)
	%See.visible = not codes.is_empty()


## The art `picture` names: "army:<piece>", "estate:<focus>_<tier>" or "building:<code>".
func __art(picture: String) -> Texture2D:
	var key := picture.get_slice(":", 1)
	match picture.get_slice(":", 0):
		"army":
			return GameArt.table(GameArt.ARMY_PAINTINGS).of(key) as Texture2D
		"estate":
			return GameArt.table(GameArt.ESTATE_PAINTINGS).of(key) as Texture2D
		"building":
			return ResourceIconSet.texture_of("bld_" + key)
	return null


func __said(entry: BookEntry, column: String) -> String:
	return Words.text(session.kernel.data, session.kernel.state, entry.told(session.kernel.data, column))


func __say(key: String, params: Dictionary) -> String:
	return Words.say(session.kernel.data, session.kernel.state, key, params)


## Esc closes it, before the pause menu (a child's _unhandled_input runs first), unless something
## above it shows.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	for c: Control in above:
		if c != null and c.visible:
			return
	close()
	get_viewport().set_input_as_handled()


## Test seams.
func row(code: String) -> Button:
	return __rows.get(code)


func open_entry() -> String:
	return __open_entry
