class_name LawsScreen
extends MapPage
## The laws: LAWS in the bottom bar
## opens it over the map; it does NOT hold the clock — a decree may be given
## while time runs. Three pages (economy, politics, military), a row a law
## (LawRow, scenes/panels/law_row.tscn), the military rows under their group
## titles. Decree gives LAW_SET through the kernel's try_execute; Places opens the list
## of places not yet told, a lost one offered again. Esc
## closes it before the pause menu. The look is scenes/screens/laws_screen.tscn;
## the screen reads the state and computes nothing.

## A decree was given (Decree or Send again): the result of the kernel's try_execute.
signal decreed(outcome: OrderOutcome)

const ROW := preload("res://scenes/panels/law_row.tscn")
const PAGES := ["economy", "politics", "military"]

var _page := "economy"
var _rows: Array = []
## The law whose places the detail lists ("" while it is shut).
var _detail_law := ""
## The reign the rows last read (its instance id): a new one forgets their
## chosen values and kept previews.
var _reign := 0


## Its nodes are the scene's: this wires them, puts in its words (locale
## law.*) and instances a row a law.
func _ready() -> void:
	super()
	__word_heads()
	%Close.pressed.connect(close)
	%DetailClose.pressed.connect(_close_detail)
	%SendAgain.pressed.connect(_send_again)
	for pg: String in PAGES:
		var b := page_button(pg)
		b.pressed.connect(show_page.bind(pg))
	_build_rows()
	show_page(_page)


## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The screen's own words in the current language; its rows word themselves (LawRow).
func reword() -> void:
	__word_heads()
	if _detail_law != "":
		_fill_detail()


func __word_heads() -> void:
	%Title.text = _word("title")
	for head: Array in [["LawHead", _word("law")], ["DecreedHead", _word("decreed")],
			["DeliveryHead", _word("delivered")]]:
		(get_node("Frame/Col/Heads/" + String(head[0])) as Label).text = String(head[1])
	%SendAgain.text = _word("send_again")
	for pg: String in PAGES:
		page_button(pg).text = _word("page_" + pg)


## A row a law, in each page's file order; a military row titled when it is
## the first of its group.
func _build_rows() -> void:
	var repo := session.kernel.data
	for pg: String in PAGES:
		var last := ""
		for law: String in LawSystem.codes_on(repo, pg):
			var group := LawSystem.def(repo, law).group
			var rw: LawRow = ROW.instantiate()
			rw.name = "Law_" + law
			%Rows.add_child(rw)
			rw.setup(law, group != last, last != "")
			last = group
			rw.decree_pressed.connect(_decree)
			rw.places_pressed.connect(_show_places)
			_rows.append(rw)


## Closing forgets each row's chosen value: it opens again on the decrees.
func _put_away() -> void:
	_close_detail()
	for rw: LawRow in _rows:
		rw.reset()


## Show `page`'s rows; the others hide.
func show_page(pg: String) -> void:
	_page = pg
	for p: String in PAGES:
		page_button(p).set_pressed_no_signal(p == pg)
	for rw: LawRow in _rows:
		rw.visible = LawSystem.def(session.kernel.data, rw.law()).tab == pg
	_close_detail()
	if visible:
		_refresh()


## The shown page's rows read the state again (a hidden page's when shown),
## and the open list of places.
func _refresh() -> void:
	if session.kernel.state == null:
		return
	if session.kernel.state.get_instance_id() != _reign:
		_reign = session.kernel.state.get_instance_id()
		for rw: LawRow in _rows:
			rw.reset()
	var places := _places_signature()
	for rw: LawRow in _rows:
		if rw.visible:
			rw.refresh(places)
	if _detail_law != "":
		_fill_detail()


## Who a decree would be sent to, cheaply: the realm's provinces and land
## units counted (an owner or a unit changing on a paused clock moves it).
func _places_signature() -> String:
	var repo := session.kernel.data
	var realm := repo.resolve_realm("player_realm")
	var land := 0
	for r: Unit in Units.regiments_of(repo, realm, session.kernel.state):
		if not r.is_naval:
			land += 1
	return "%d|%d" % [MapOwnership.provinces_of(repo, session.kernel.state, realm).size(), land]


## Esc closes the list of places, else the page.
func _step_back() -> void:
	if _detail_law != "":
		_close_detail()
	else:
		close()


## Give the order; a refusal is said in the news bar. A decree given is said
## once, by its couriers as they set out (CourierNews.news), not here.
func _decree(law: String, value: String) -> void:
	var outcome: OrderOutcome = await session.ask(&"try_execute", [ActionRequest.make(CourierOrder.Decree.ACTION, {"law": law, "value": value})])
	if not outcome.ok:
		session.publish_news(outcome.error)
	decreed.emit(outcome)


func _show_places(law: String) -> void:
	_detail_law = law
	_fill_detail()
	%Detail.visible = true


## Each place not yet told, a line: "Name — 4 days", a lost one "Name — lost",
## one its house lays aside "Name — laid aside";
## Send again while a place is lost and the decree may ride again.
func _fill_detail() -> void:
	%DetailTitle.text = "%s — %s" % [_word("not_told"), Words.law_label(session.kernel.data, _detail_law)]
	var lines: PackedStringArray = []
	var any_lost := false
	for place in LawDecrees.untold(session.kernel.data, session.kernel.state, _detail_law):
		if place.lost:
			any_lost = true
			lines.append("%s — %s" % [place.label, _word("laid_aside") if place.laid_aside
				else _word("lost" if place.sent else "not_sent")])
		else:
			var d := place.days
			lines.append("%s — %d %s" % [place.label, d, _word("day") if d == 1 else _word("days")])
	%DetailList.text = "\n".join(lines) if not lines.is_empty() else _word("all_told")
	var again := LawDecrees.preview(session.kernel.data, session.kernel.state, _detail_law,
		LawSystem.decreed(session.kernel.data, session.kernel.state, _detail_law))
	%SendAgain.disabled = not any_lost or not again.is_ok()


func _send_again() -> void:
	if _detail_law != "":
		_decree(_detail_law, LawSystem.decreed(session.kernel.data, session.kernel.state, _detail_law))


func _close_detail() -> void:
	_detail_law = ""
	%Detail.visible = false


static func _word(key: String) -> String:
	return Words.word("law", key)


## Test seams.
func page() -> String:
	return _page

func page_button(p: String) -> Button:
	return get_node("%" + p.capitalize())

func rows() -> Array:
	return _rows

func row(law: String) -> LawRow:
	for r: LawRow in _rows:
		if r.law() == law:
			return r
	return null

func detail() -> Control:
	return %Detail

func detail_text() -> String:
	return %DetailList.text

func send_again_button() -> Button:
	return %SendAgain
