class_name WarSiegeOrders
extends VBoxContainer
## The siege's block on the docked folio of a unit that lies before an enemy town (SiegePage): how it
## stands, the men's work with a figure each and what it buys, the orders to divide the men so, to storm
## and to lift the siege; in place of the work, on a click, the terms the town can be offered. What the player has set but not sent is kept while the days go by.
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
@onready var _terms: VBoxContainer = %Terms
@onready var _speaks: Label = %Speaks
@onready var _garrison: OptionButton = %Garrison
@onready var _town_fate: OptionButton = %TownFate
@onready var _respite: OptionButton = %Respite
@onready var _gold: SpinBox = %TermsGold
@onready var _offer_terms: Button = %OfferTerms
@onready var _terms_quote: Label = %TermsQuote

var _town := ""
var _shown: Array = []                    # the words last laid
var _set: Dictionary[String, int] = {}    # tactic -> the men the player gave it; empty: as they are divided now


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	_proto.visible = false
	_divide.pressed.connect(func() -> void: __send(__plan()))
	_storm.pressed.connect(func() -> void: __send(SiegePage.storm_quote(__data(), __state(), _town)))
	_lift.pressed.connect(func() -> void: __send(SiegePage.lift_quote(__data(), __state(), _town)))
	_open_terms.pressed.connect(__turn.bind(true))
	(%CloseTerms as Button).pressed.connect(__turn.bind(false))
	_offer_terms.pressed.connect(func() -> void: __send(__terms_order()))
	for pick: OptionButton in [_garrison, _town_fate, _respite]:
		pick.item_selected.connect(func(_i: int) -> void: __price_terms())
	_gold.get_line_edit().theme_type_variation = &"FolioFigure"
	_gold.value_changed.connect(func(_gold_now: float) -> void: __price_terms())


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
		_gold.set_value_no_signal(0)
		for pick: OptionButton in [_garrison, _town_fate, _respite]:
			pick.clear()
	_town = town
	visible = page != null
	if page == null:
		var was_shown := not _shown.is_empty()
		_shown = []
		return was_shown
	__lay(page)
	var now := [_title.text, _stands.text, _riding.text, _speaks.text]
	var moved := now != _shown
	_shown = now
	return moved


func __lay(page: SiegePage) -> void:
	_title.text = __say("ui.war.siege.title", {"town": page.town})
	_stands.text = " ".join(page.stands.map(__words))
	_riding.text = "\n".join(page.riding.map(__words))
	_riding.visible = not page.riding.is_empty()
	for i in page.works.size():
		var work := page.works[i]
		var row := __row(i)
		row.set_meta("tactic", work.tactic)
		(row.get_node("Work") as Label).text = __words(work.label)
		var men := row.get_node("Men") as SpinBox
		men.max_value = page.men
		men.set_value_no_signal(_set.get(work.tactic, work.men))
	__lay_terms(page)
	__price()


## Shows the terms, or the men's work.
func __turn(to_terms: bool) -> void:
	_terms.visible = to_terms
	for part: Control in [_works, _idle, _buttons, _quote]:
		part.visible = not to_terms


## What speaks for terms, and what can be offered: how the garrison leaves, the town's fate, the days it may
## wait for help, and gold.
func __lay_terms(page: SiegePage) -> void:
	_open_terms.disabled = page.terms.is_empty()   # a town that has agreed is offered nothing more
	if _open_terms.disabled:
		__turn(false)
	_speaks.text = " ".join(page.terms.map(__words))
	__fill(_garrison, [[SiegeOffer.ARMED, __say("ui.war.siege.terms_armed")], [SiegeOffer.UNARMED, __say("ui.war.siege.terms_unarmed")],
		[SiegeOffer.CAPTIVE, __say("ui.war.siege.terms_captive")]])
	__fill(_town_fate, ([[false, __say("ui.war.siege.terms_no_promise")]] if page.may_sack else []) + [[true, __say("ui.war.siege.terms_spared")]])
	__fill(_respite, [[0, __say("ui.war.siege.terms_at_once")],
		[page.respite_days, __say("ui.war.siege.terms_respite", {"days": page.respite_days})]])
	_gold.max_value = page.most_gold


## Lays `rows`, [value, words] each, in `pick`; the value picked stays. The same rows are left alone, for its
## list may be open.
func __fill(pick: OptionButton, rows: Array) -> void:
	if pick.item_count > 0 and pick.get_meta("rows", []) == rows:
		return
	pick.set_meta("rows", rows)
	var was: Variant = pick.get_selected_metadata()
	pick.clear()
	for row: Array in rows:
		pick.add_item(String(row[1]))
		pick.set_item_metadata(pick.item_count - 1, row[0])
		if typeof(was) == typeof(row[0]) and was == row[0]:
			pick.select(pick.item_count - 1)


## The row of the `i`-th work, made once.
func __row(i: int) -> HBoxContainer:
	if i + 1 < _works.get_child_count():
		return _works.get_child(i + 1) as HBoxContainer
	var row := _proto.duplicate() as HBoxContainer
	row.visible = true
	_works.add_child(row)
	var men := row.get_node("Men") as SpinBox
	men.get_line_edit().theme_type_variation = &"FolioFigure"   # its own child, which no scene holds
	men.value_changed.connect(func(_men: float) -> void: __on_set())
	return row


func __rows() -> Array[Node]:
	return _works.get_children().slice(1)


## The men as the figures stand.
func division() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for row in __rows():
		out[String(row.get_meta("tactic"))] = int((row.get_node("Men") as SpinBox).value)
	return out


func __on_set() -> void:
	_set = division()
	__price()


func __plan() -> SiegePage.Quote:
	return SiegePage.plan_quote(__data(), __state(), _town, division())


func __terms_order() -> SiegePage.Quote:
	return SiegePage.terms_quote(__data(), __state(), _town, {"garrison": _garrison.get_selected_metadata(),
		"spared": _town_fate.get_selected_metadata(), "respite": _respite.get_selected_metadata(), "gold": int(_gold.value)})


## What the offer costs, or why it cannot be made.
func __price_terms() -> void:
	__offer(_offer_terms, __terms_order())
	_terms_quote.text = _offer_terms.tooltip_text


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
	__price_terms()


func __offer(button: Button, quote: SiegePage.Quote) -> void:
	button.disabled = not Msg.is_ok(quote.reason)
	button.tooltip_text = __words(quote.reason) if button.disabled else WarFolioPanel.cost_words(session, quote)


func __send(quote: SiegePage.Quote) -> void:
	var why: Variant = quote.reason
	for request in quote.requests:
		if not Msg.is_ok(why):
			break
		var outcome: OrderOutcome = await session.ask(&"try_execute", [request])
		why = outcome.error
	if not Msg.is_ok(why):
		_quote.text = __words(why)
		return
	_set.clear()
	if _town != "":
		_shown = []   # laid afresh with the folio's next refresh
