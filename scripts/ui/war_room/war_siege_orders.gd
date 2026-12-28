class_name WarSiegeOrders
extends VBoxContainer
## The siege's block on the docked folio of a unit that lies before an enemy town (SiegePage): how it
## stands, the men's work with a figure each and what it buys, the orders to divide the men so, to storm
## and to lift the siege; in place of the work, on a click, the terms for the town (WarSiegeTerms). What the
## player has set but not sent is kept while the days go by.
## Its look is scenes/war_room/war_siege_orders.tscn.

## This view's session: the nearest provider above it (Session.of).
var session: Session

@onready var _title: Label = %SiegeTitle
@onready var _stands: Label = %Stands
@onready var _works: VBoxContainer = %Works
@onready var _proto: HBoxContainer = %WorkProto
@onready var _idle: Label = %Idle
@onready var _riding: Label = %Riding
@onready var _divide: Button = %Divide
@onready var _storm: Button = %Storm
@onready var _lift: Button = %Lift
@onready var _quote: Label = %SiegeQuote
@onready var _buttons: HFlowContainer = %SiegeButtons
@onready var _open_terms: Button = %OpenTerms
@onready var _terms: WarSiegeTerms = %Terms

var _town := ""
var _shown: Array = []                    # the words last laid
var _set: Dictionary[String, int] = {}    # tactic -> the men the player gave it; one not in it stands as it is now


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	_proto.visible = false
	_divide.pressed.connect(func() -> void: __send(__plan()))
	_storm.pressed.connect(func() -> void: __send(SiegePage.storm_quote(__data(), __state(), _town)))
	_lift.pressed.connect(func() -> void: __send(SiegePage.lift_quote(__data(), __state(), _town)))
	_open_terms.pressed.connect(__turn.bind(true))
	_terms.closed.connect(__turn.bind(false))


func __data() -> DataRepository:
	return session.kernel.data


func __state() -> GameState:
	return session.kernel.state


func __words(message: Variant) -> String:
	return Words.text(__data(), __state(), message)


func __say(key: String, params := {}) -> String:
	return Words.say(__data(), __state(), key, params)


## Shows the siege `code` lies in, or hides the block; false when it would be what stands already.
func show_for(code: String) -> bool:
	var page := SiegePage.of(__data(), __state(), code)
	var town := page.town if page != null else ""
	if town != _town:
		__turn(false)
		_set.clear()
		_terms.clear()
	_town = town
	visible = page != null
	if page == null:
		var was_shown := not _shown.is_empty()
		_shown = []
		return was_shown
	__lay(page)
	var now := [_title.text, _stands.text, _riding.text, _terms.said()]
	var moved := now != _shown
	_shown = now
	return moved


func __lay(page: SiegePage) -> void:
	_title.text = __say("ui.war.siege.title", {"town": page.town})
	BookTerm.mark(_title, session, "window:siege")
	_stands.text = " ".join(page.stands.map(__words))
	_riding.text = "\n".join(page.riding.map(__words))
	_riding.visible = not page.riding.is_empty()
	for i in page.works.size():
		var work := page.works[i]
		var row := __row(i)
		row.set_meta("tactic", work.tactic)
		var named := row.get_node("Work") as Label
		named.text = __words(work.label)
		BookTerm.mark(named, session, "tactic:" + work.tactic)
		var men := row.get_node("Men") as SpinBox
		var given: int = _set.get(work.tactic, work.men)
		men.set_value_no_signal(mini(given, page.men))   # first, or a lower maximum cuts the figure and tells of it as of the player's hand
		men.max_value = page.men
		men.set_value_no_signal(given)
	_open_terms.disabled = page.terms.is_empty()   # a town that has agreed is offered nothing more
	if _open_terms.disabled:
		__turn(false)
	_terms.lay(page)
	__price()


## Shows the terms, or the men's work.
func __turn(to_terms: bool) -> void:
	_terms.visible = to_terms
	for part: Control in [_works, _idle, _buttons, _quote]:
		part.visible = not to_terms


## The row of the `i`-th work, made once.
func __row(i: int) -> HBoxContainer:
	if i + 1 < _works.get_child_count():
		return _works.get_child(i + 1) as HBoxContainer
	var row := _proto.duplicate() as HBoxContainer
	row.visible = true
	_works.add_child(row)
	var men := row.get_node("Men") as SpinBox
	men.get_line_edit().theme_type_variation = &"FolioFigure"   # its own child, which no scene holds
	men.value_changed.connect(func(_men: float) -> void: __on_set(row))
	return row


func __rows() -> Array[Node]:
	return _works.get_children().slice(1)


## The men as the figures stand.
func division() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for row in __rows():
		out[String(row.get_meta("tactic"))] = int((row.get_node("Men") as SpinBox).value)
	return out


## The player has set the figure of `row`; the others follow the record.
func __on_set(row: HBoxContainer) -> void:
	_set[String(row.get_meta("tactic"))] = int((row.get_node("Men") as SpinBox).value)
	__price()


func __plan() -> SiegePage.Quote:
	return SiegePage.plan_quote(__data(), __state(), _town, division())


## What the figures buy, who is left idle, and what each order costs or why it cannot be given.
func __price() -> void:
	var given := 0
	var men := 0
	for row in __rows():
		var spin := row.get_node("Men") as SpinBox
		given += int(spin.value)
		men = int(spin.max_value)
		(row.get_node("Buys") as Label).text = __words(SiegePage.buys(__data(), __state(), _town, String(row.get_meta("tactic")), int(spin.value)))
	_idle.text = __say("ui.war.siege.idle", {"idle": maxi(men - given, 0), "men": men})
	var plan := __plan()
	__offer(_divide, plan)
	__offer(_storm, SiegePage.storm_quote(__data(), __state(), _town))
	__offer(_lift, SiegePage.lift_quote(__data(), __state(), _town))
	_quote.text = _divide.tooltip_text


func __offer(button: Button, quote: SiegePage.Quote) -> void:
	show_quote(session, button, quote)


## `button` as `quote` leaves it: what it costs, or why it cannot be pressed, is its tooltip.
static func show_quote(on: Session, button: Button, quote: SiegePage.Quote) -> void:
	button.disabled = not Msg.is_ok(quote.reason)
	button.tooltip_text = Words.text(on.kernel.data, on.kernel.state, quote.reason) if button.disabled \
		else WarFolioPanel.cost_words(on, quote)


## Gives the orders of `quote`, one after another; Msg.ok(), or why the first that failed was refused.
static func give(on: Session, quote: SiegePage.Quote) -> Dictionary:
	var why: Dictionary = quote.reason
	for request in quote.requests:
		if not Msg.is_ok(why):
			break
		var outcome: OrderOutcome = await on.ask(&"try_execute", [request])
		why = outcome.error
	return why


func __send(quote: SiegePage.Quote) -> void:
	var why: Dictionary = await give(session, quote)
	if not Msg.is_ok(why):
		_quote.text = __words(why)
		return
	_set.clear()
	if _town != "":
		_shown = []   # laid afresh with the folio's next refresh
