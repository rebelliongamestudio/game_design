class_name LawsScreen
extends MapPage
## The laws: LAWS in the bottom bar opens it over the map. Three pages (economy, politics, military), a row a law (LawRow,
## scenes/panels/law_row.tscn), the military rows under their group titles. One law is in the king's hand, the
## page's first until he takes another: the sheet beside the rows (LawSheet) says what it is worth now and at
## the value he chose, the foot what the decree costs or why it cannot be sent, and Decree gives LAW_SET
## through the kernel's try_execute. Places opens the list of places not yet told, a lost one offered again.
## Esc closes it before the pause menu. The look is scenes/screens/laws_screen.tscn; the screen reads the
## state and computes nothing.

## A decree was given (Decree or Send again): the result of the kernel's try_execute.
signal decreed(outcome: OrderOutcome)

const ROW := preload("res://scenes/panels/law_row.tscn")
const PAGES := ["economy", "politics", "military"]

var _page := "economy"
var _rows: Array = []
## The law whose places the detail lists ("" while it is shut).
var _detail_law := ""
## The law in the king's hand.
var __held := ""
## What the sheet says of it, kept until what a month's figures are read from changes: the kernel works a
## month out twice for it, too much for every day of a running clock. Kept beside it, what it was asked of: the
## value, and apart from that the rest, under which a sheet hands its look at the markets to the next.
var __ahead: LawAhead
var __ahead_for: Array = []
## The steps of the figures that take longer than a frame has (LawAhead.step).
var __look_later := FrameWork.new(FrameWork.For.NOW, __look_step)
## What the decree would take, kept for the day: every courier's ride is worked out for it.
var __quote: LawDecrees.Quote
var __quote_for: Array = []
## Who minds the decree just given and their words (a TemplateVoicer.line), until the king takes up another matter.
var __against: LawJudgement.Objection
var __said: Variant = ""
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
	%Decree.pressed.connect(func() -> void: _decree(__held, row(__held).chosen()))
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
	if visible and __held != "":
		__write_sheet()


func __word_heads() -> void:
	%Title.text = _word("title")
	for head: Array in [["LawHead", _word("law")], ["DecreedHead", _word("decreed")],
			["DeliveryHead", _word("delivered")]]:
		(get_node("%" + String(head[0])) as Label).text = String(head[1])
	%SendAgain.text = _word("send_again")
	%Decree.text = _word("decree")
	for pg: String in PAGES:
		page_button(pg).text = _word("page_" + pg)


## A row a law, in each page's file order; a military row titled when it is
## the first of its group.
func _build_rows() -> void:
	var repo := session.kernel.data
	for pg: String in PAGES:
		var last := ""
		for law: String in LawRule.codes_on(repo, pg):
			var group := LawRule.def(repo, law).group
			var rw: LawRow = ROW.instantiate()
			rw.name = "Law_" + law
			%Rows.add_child(rw)
			rw.setup(law, group != last, last != "")
			last = group
			rw.taken.connect(__take)
			rw.places_pressed.connect(_show_places)
			_rows.append(rw)


## Closing forgets each row's chosen value: it opens again on the decrees.
func _put_away() -> void:
	_close_detail()
	__lay_down()
	__ahead = null   # what was still being told is dropped with it
	__ahead_for = []


## Nothing is chosen any more, and nobody speaks; the page's first law is in hand.
func __lay_down() -> void:
	for rw: LawRow in _rows:
		rw.reset()
	__against = null
	__hold(String(LawRule.codes_on(session.kernel.data, _page)[0]))


func __hold(law: String) -> void:
	__held = law
	for rw: LawRow in _rows:
		rw.hold(rw.law() == law)


## The page of `law`, with the law in hand.
func take_in_hand(law: String) -> void:
	show_page(LawRule.def(session.kernel.data, law).tab)
	if __held != law:
		__take(law)


## The king takes a law in hand, or chooses a value of the one he has: the value chosen for another is
## forgotten, and whoever spoke has been heard.
func __take(law: String) -> void:
	if law != __held:
		row(__held).reset()
		__hold(law)
		__against = null
	elif row(law).chosen() != session.kernel.laws.decreed(law):
		__against = null
	_refresh()


## Show `page`'s rows; the others hide.
func show_page(pg: String) -> void:
	_page = pg
	for p: String in PAGES:
		page_button(p).set_pressed_no_signal(p == pg)
	for rw: LawRow in _rows:
		rw.visible = LawRule.def(session.kernel.data, rw.law()).tab == pg
	_close_detail()
	__lay_down()
	%Scroll.scroll_vertical = 0
	if visible:
		_refresh()


## The shown page's rows read the state again (a hidden page's when shown),
## and the open list of places.
func _refresh() -> void:
	if not session.kernel.has_reign():
		return
	if session.kernel.time.reign() != _reign:
		_reign = session.kernel.time.reign()
		__lay_down()
	var places := _places_signature()
	for rw: LawRow in _rows:
		if rw.visible:
			rw.refresh()
	__write_sheet(places)
	if _detail_law != "":
		_fill_detail()


## The sheet of the law in hand, and the foot under it.
func __write_sheet(places := _places_signature()) -> void:
	var value := row(__held).chosen()
	var about := [__held, session.kernel.laws.decree_id(__held), places, session.kernel.laws.ahead_key(__held)]
	var month := [value, about]
	if month != __ahead_for:
		var before := __ahead if not __ahead_for.is_empty() and __ahead_for[1] == about else null
		__ahead_for = month
		__ahead = session.kernel.laws.ahead(__held, value, before)
	var day := [__held, value, session.kernel.couriers.decree_key()]
	if day != __quote_for:
		__quote_for = day
		__quote = session.kernel.couriers.decree_quote(__held, value)
	__show_sheet()
	if __quote.key == "unchanged":
		%Price.text = _word("choose")
	else:
		%Price.text = LawWords.price(__quote) if __quote.is_ok() else LawWords.refusal(session.kernel.names, __quote)
	%Decree.disabled = not __quote.is_ok()
	%Decree.tooltip_text = LawWords.refusal(session.kernel.names, __quote) if __quote.key == "unchanged" else ""
	if not __ahead.is_known():
		FrameShare.soon(session.frame_share, __look_later)


func __show_sheet() -> void:
	%Sheet.show_law(session.kernel.names, __ahead, __against, Words.text(session.kernel.names, __said))


## A step a frame's share, then the sheet again with what it told.
func __look_step() -> bool:
	if __ahead == null or __ahead.is_known():   # the page was shut, or the sheet now needs nothing
		return true
	if not __ahead.step():
		return false
	__show_sheet()
	return true


## Who a decree would be sent to, cheaply: the realm's provinces and land
## units counted (an owner or a unit changing on a paused clock moves it).
func _places_signature() -> String:
	var repo := session.kernel.data
	var realm := repo.resolve_realm("player_realm")
	var land := 0
	for r: Unit in session.kernel.units.of_realm(realm):
		if not r.is_naval:
			land += 1
	return "%d|%d" % [session.kernel.land.provinces_of(realm).size(), land]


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
	else:
		InterfaceSounds.play(self, "seal")
	__hear(outcome)
	decreed.emit(outcome)


## The councillor who minds the decree most says so on the sheet, once, in a line of the templates.
func __hear(outcome: OrderOutcome) -> void:
	__against = session.kernel.laws.objection(outcome)
	if __against != null:
		var who := session.kernel.people.person(__against.speaker)
		__said = TemplateVoicer.line(session.kernel.data, "law_minds_" + __against.why, who.traits, session.kernel.time.tick(),
			{"law": outcome.params["law"]})
	_refresh()


func _show_places(law: String) -> void:
	_detail_law = law
	_fill_detail()
	%Detail.visible = true


## Each place not yet told, a line: "Name — 4 days", a lost one "Name — lost",
## one its house lays aside "Name — laid aside";
## Send again while a place is lost and the decree may ride again.
func _fill_detail() -> void:
	%DetailTitle.text = "%s — %s" % [_word("not_told"), Words.law_label(session.kernel.names, _detail_law)]
	var lines: PackedStringArray = []
	var any_lost := false
	for place in session.kernel.couriers.decree_untold(_detail_law):
		if place.lost:
			any_lost = true
			lines.append("%s — %s" % [place.label, _word("laid_aside") if place.laid_aside
				else _word("lost" if place.sent else "not_sent")])
		else:
			var d := place.days
			lines.append("%s — %d %s" % [place.label, d, _word("day") if d == 1 else _word("days")])
	%DetailList.text = "\n".join(lines) if not lines.is_empty() else _word("all_told")
	var again := session.kernel.couriers.decree_quote(_detail_law, session.kernel.laws.decreed(_detail_law))
	%SendAgain.disabled = not any_lost or not again.is_ok()


func _send_again() -> void:
	if _detail_law != "":
		_decree(_detail_law, session.kernel.laws.decreed(_detail_law))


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

## The law in the king's hand.
func held() -> String:
	return __held

func sheet() -> LawSheet:
	return %Sheet

func decree_button() -> Button:
	return %Decree

func price_text() -> String:
	return %Price.text

func detail() -> Control:
	return %Detail

func detail_text() -> String:
	return %DetailList.text

func send_again_button() -> Button:
	return %SendAgain
