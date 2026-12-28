class_name BookTerm
extends RefCounted
## A name on a screen that leads to its entry in THE BOOKS (data/screens/ui/book_terms.csv). It has
## a dotted line under it and the hand cursor, its tooltip says where it leads, and a click asks the
## shell for the entry (Session.book_requested). A name the table does not hold stays as it is.

const ENTRY := &"book_entry"   ## the metadata that holds the entry the control leads to, "" for none
const DOT_PX := 2.0


## Makes `control` lead where `term` ("<kind>:<code>") does. `tip` is its own tooltip. A control
## marked again (its words changed) leads where the new term does.
static func mark(control: Control, session: Session, term: String, tip := "") -> void:
	var entry: String = session.kernel.data.book_terms.get(term, "")
	control.tooltip_text = tip
	if entry == "" and not control.has_meta(ENTRY):
		return
	if not control.has_meta(ENTRY):
		control.gui_input.connect(__clicked.bind(control, session))
		if control is Label:
			control.draw.connect(__underline.bind(control))
			control.mouse_entered.connect(control.queue_redraw)
			control.mouse_exited.connect(control.queue_redraw)
	control.set_meta(ENTRY, entry)
	# the wheel goes on to the scroll it stands in; a label that leads nowhere now is no longer in the mouse's way
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE if entry == "" and tip == "" and control is Label else Control.MOUSE_FILTER_PASS
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if entry != "" else Control.CURSOR_ARROW
	control.queue_redraw()
	if entry != "":
		var title: Variant = BookEntry.by_code(session.kernel.data, entry).told(session.kernel.data, "title")
		var said := Words.say(session.kernel.data, session.kernel.state, "ui.book.open_tip", {"title": title})
		control.tooltip_text = said if tip == "" else "%s\n%s" % [tip, said]


## The entry `control` leads to, "" for none.
static func entry_of(control: Control) -> String:
	return String(control.get_meta(ENTRY, ""))


static func __clicked(event: InputEvent, control: Control, session: Session) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or entry_of(control) == "":
		return
	control.accept_event()
	session.book_requested.emit(entry_of(control))


## A dotted line under the words themselves, in their own ink, full while the mouse is on them.
static func __underline(label: Label) -> void:
	if entry_of(label) == "" or label.text == "":
		return
	var on := Rect2(Vector2.ZERO, label.size).has_point(label.get_local_mouse_position())
	var ink := Color(label.get_theme_color("font_color"), 0.95 if on else 0.6)
	for row in __rows(label):
		var y := row.end.y + 1.0   # clear of the feet of the letters
		if label.clip_text:   # which cuts what is drawn, too
			y = minf(y, label.size.y - 0.5)
		label.draw_dashed_line(Vector2(row.position.x, y), Vector2(minf(row.end.x, label.size.x), y), ink, 1.0, DOT_PX)


## Where each line of the words stands in the label, wherever it is aligned.
static func __rows(label: Label) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for at in label.text.length():
		var one := label.get_character_bounds(at)
		if one.size.x <= 0.0 or label.text[at] == " ":
			continue
		if not out.is_empty() and is_equal_approx(out[-1].position.y, one.position.y):
			out[-1] = out[-1].merge(one)
		else:
			out.append(one)
	return out
