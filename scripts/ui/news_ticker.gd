class_name NewsTicker
extends Control
## The news bar: a paper slip between the two groups of bookmarks,
## where the realm's news crawls right to left, the newest headline first. It
## moves only while TIME RUNS — pausing the clock stops the crawl where it is —
## but a new headline is shown at once, clock or none, and every headline
## is kept, dated, in a history the LOG button opens. Purely presentational:
## it listens to session.news_published and never touches sim state or the
## campaign RNG. Crawl speed is balance data (news_ticker_speed). A headline is
## kept as its message, so the crawl and the log follow a change of language.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

const MAX_ITEMS := 12
const HISTORY_CAP := 60
const SEPARATOR := "      ·      "

var _label: Label
var _clip: Control
## The headlines in the crawl, newest first: the entries of _history.
var _items: Array = []
## Newest first: {said, on, text, date} — the headline and its date as messages, then
## both in the current language (__word_entry).
var _history: Array = []
var _speed := 18.0
var _log_button: Button
var _history_panel: PanelContainer
var _history_list: VBoxContainer
var _quiet: Label
## The way to the treasury's page, while the newest headline is a refusal that names the king's own purse.
var _give: Button

func _enter_tree() -> void:
	session = Session.of(self)


## The slip is the scene's (the look lives in the editor —
## scenes/hud/news_ticker.tscn: the paper slip news_slip.tres, the rubric LOG, the
## crawl and the quiet line in the paper's ink, the log window
## leather_news_log.tres). _ready finds and wires it.
func _ready() -> void:
	_log_button = $Row/LogButton
	_clip = $Row/Crawl
	_label = $Row/Crawl/CrawlLabel
	_quiet = $Row/Crawl/Quiet
	_give = $Row/GiveButton
	_give.pressed.connect(func() -> void:
		_give.hide()
		session.own_page_requested.emit())
	__word_way()
	_history_panel = $History
	_history_list = $History/Scroll/Entries
	if session.kernel.data != null:
		_speed = session.kernel.data.bal("news_ticker_speed")
	_log_button.toggled.connect(func(on: bool) -> void: show_history(on))
	_clip.resized.connect(_centre_label)
	session.news_published.connect(add_item)
	session.on(&"reign_began", func(_how: String) -> void: __clear())

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## Another reign, begun, loaded or ended: the strip and its log tell only of the one that is played.
func __clear() -> void:
	_items.clear()
	_history.clear()
	_show_crawl()
	_label.position.x = 0.0
	_quiet.visible = true
	_give.hide()
	if _history_panel.visible:
		_fill_history()


## Every headline in the current language, in the crawl (which stays where it is) and
## in the open log.
func reword() -> void:
	for entry: Dictionary in _history:
		__word_entry(entry)
	__word_way()
	_show_crawl()
	if _history_panel.visible:
		_fill_history()


## The headline with each regiment by its name, the messages inside it too. A town's militia
## goes off the roster when its siege ends, and a code with no row is worded as it stands. So
## is a person the data does not author, who is known only while the state holds them; an
## authored one stays an id, and is named anew in each language.
func __named(said: Dictionary) -> Dictionary:
	var out := said.duplicate(true)
	var params: Dictionary = out["params"]
	for name: String in params:
		if Msg.is_message(params[name]):
			params[name] = __named(params[name])
		elif name == "regiment":
			params[name] = Units.label_of(session.kernel.data, String(params[name]), session.kernel.state, String(params[name]))
		elif name == "character" and session.kernel.data.authored_person(String(params[name])) == null:
			params[name] = Words.person_name(session.kernel.data, session.kernel.state, String(params[name]))
		elif params[name] is Array:
			params[name] = (params[name] as Array).map(func(v: Variant) -> Variant: return __named(v) if Msg.is_message(v) else v)
	return out


## A headline's text and date in the current language, from their messages.
func __word_entry(entry: Dictionary) -> void:
	entry["text"] = Words.text(session.kernel.data, session.kernel.state, entry["said"])
	entry["date"] = Words.text(session.kernel.data, session.kernel.state, entry["on"])


## The way's words; its hint begins with the whole refusal, of which a paused strip shows only the head.
func __word_way() -> void:
	_give.text = Words.say(session.kernel.data, session.kernel.state, "ui.own_gold.go")
	_give.tooltip_text = Words.say(session.kernel.data, session.kernel.state, "ui.own_gold.go_hint")
	if _give.visible:
		_give.tooltip_text = "%s\n%s" % [_history[0]["text"], _give.tooltip_text]


## The crawl's line from its headlines, its place left alone.
func _show_crawl() -> void:
	_label.text = SEPARATOR.join(items())
	_label.reset_size()
	_centre_label()

## Lie in `on_screen` (a global rect: the gap between the bookmark groups,
## BottomBar.slip_band), centred and ui_slip_width_px wide at most, just
## under the sheet's edge.
func place_on_table(on_screen: Rect2) -> void:
	var parent := get_parent() as Control   # it may be drawn larger than it is laid out (a picture tool's)
	var band := parent.get_global_transform().affine_inverse() * on_screen if parent != null else on_screen
	var w := minf(WarTable.num("ui_slip_width_px", 380.0), band.size.x)
	var h := WarTable.num("ui_slip_height_px", 32.0)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(band.get_center().x - w * 0.5, band.position.y + WarTable.num("ui_slip_drop_px", 6.0))
	size = Vector2(maxf(w, 0.0), h)

## One headline: dated, put at the head of the crawl (the oldest falls off past
## MAX_ITEMS) and of the history. The line starts over at the slip's left edge,
## so the newest is read first and the older ones follow it.
func add_item(said: Dictionary) -> void:
	if Msg.is_ok(said):
		return
	var entry := {"said": __named(said), "on": Msg.ok()}
	if session.kernel.state != null:
		entry["on"] = Calendar.date_of_day(NewsDate.day(session.kernel.state, session.news_day))
	__word_entry(entry)
	_items.push_front(entry)
	while _items.size() > MAX_ITEMS:
		_items.pop_back()
	_show_crawl()
	if _quiet != null:
		_quiet.visible = false
	_label.position.x = 0.0
	_give.visible = Purses.own_would_do(said)
	_history.push_front(entry)
	__word_way()
	while _history.size() > HISTORY_CAP:
		_history.pop_back()
	if _history_panel.visible:
		_fill_history()

func _centre_label() -> void:
	if _label == null:
		return
	_label.position.y = maxf((_clip.size.y - _label.size.y) * 0.5, 0.0)

## The crawl moves only while time runs: a paused clock
## holds the line where it is.
func _process(delta: float) -> void:
	if _label.text == "" or session.clock.speed <= 0:
		return
	_label.position.x -= _speed * delta
	if _label.position.x + _label.size.x < 0.0:
		_label.position.x = _clip.size.x

## Open or close the history of headlines.
func show_history(on: bool) -> void:
	_history_panel.visible = on
	_log_button.set_pressed_no_signal(on)
	if on:
		_fill_history()

func _fill_history() -> void:
	for child in _history_list.get_children():
		child.queue_free()
	if _history.is_empty():
		var none := Label.new()
		none.text = Words.say(session.kernel.data, session.kernel.state, "ui.ticker.none")
		none.theme_type_variation = &"LogEmpty"
		_history_list.add_child(none)
		return
	for entry: Dictionary in _history:
		var l := Label.new()
		l.text = ("%s — %s" % [entry["date"], entry["text"]]) if String(entry["date"]) != "" else String(entry["text"])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.theme_type_variation = &"LogEntry"
		_history_list.add_child(l)

## Test seams: the crawl's headlines and the history as they read now.
func give_button() -> Button:
	return _give

func crawl_label() -> Label:
	return _label

func items() -> Array:
	return _items.map(func(entry: Dictionary) -> String: return entry["text"])

func history() -> Array:
	return _history.duplicate(true)

func history_panel() -> PanelContainer:
	return _history_panel

func speed() -> float:
	return _speed
