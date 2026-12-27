class_name WarSiegeTerms
extends VBoxContainer
## The terms for a besieged town, on the siege's block (WarSiegeOrders) in place of the men's work: what speaks
## for them, how the garrison leaves, the town's fate, the days it may wait for help, gold, and what the offer
## costs or why it cannot be made. What the player has picked but not sent is kept while the days go by.
## Its look is scenes/war_room/war_siege_terms.tscn.

## The player goes back to the men's work.
signal closed

## This view's session: the nearest provider above it (Session.of).
var session: Session

@onready var _speaks: Label = %Speaks
@onready var _garrison: OptionButton = %Garrison
@onready var _town_fate: OptionButton = %TownFate
@onready var _respite: OptionButton = %Respite
@onready var _gold: SpinBox = %TermsGold
@onready var _offer: Button = %OfferTerms
@onready var _quote: Label = %TermsQuote

var _town := ""


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	(%CloseTerms as Button).pressed.connect(closed.emit)
	_offer.pressed.connect(__send)
	for pick: OptionButton in [_garrison, _town_fate, _respite]:
		pick.item_selected.connect(func(_i: int) -> void: __price())
	_gold.get_line_edit().theme_type_variation = &"FolioFigure"   # its own child, which no scene holds
	_gold.value_changed.connect(func(_gold_now: float) -> void: __price())


func __say(key: String, params := {}) -> String:
	return Words.say(session.kernel.data, session.kernel.state, key, params)


func __words(message: Variant) -> String:
	return Words.text(session.kernel.data, session.kernel.state, message)


## Forgets what was picked: another siege is to be shown.
func clear() -> void:
	_gold.set_value_no_signal(0)
	for pick: OptionButton in [_garrison, _town_fate, _respite]:
		pick.clear()


## What is said to speak for terms.
func said() -> String:
	return _speaks.text


func lay(page: SiegePage) -> void:
	_town = page.town
	_speaks.text = " ".join(page.terms.map(__words))
	__fill(_garrison, [[SiegeOffer.ARMED, __say("ui.war.siege.terms_armed")], [SiegeOffer.UNARMED, __say("ui.war.siege.terms_unarmed")],
		[SiegeOffer.CAPTIVE, __say("ui.war.siege.terms_captive")]])
	__fill(_town_fate, ([[false, __say("ui.war.siege.terms_no_promise")]] if page.may_sack else []) + [[true, __say("ui.war.siege.terms_spared")]])
	__fill(_respite, [[0, __say("ui.war.siege.terms_at_once")],
		[page.respite_days, __say("ui.war.siege.terms_respite", {"days": page.respite_days})]])
	_gold.max_value = page.most_gold
	__price()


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


func __order() -> SiegePage.Quote:
	return SiegePage.terms_quote(session.kernel.data, session.kernel.state, _town, {"garrison": _garrison.get_selected_metadata(),
		"spared": _town_fate.get_selected_metadata(), "respite": _respite.get_selected_metadata(), "gold": int(_gold.value)})


func __price() -> void:
	WarSiegeOrders.show_quote(session, _offer, __order())
	_quote.text = _offer.tooltip_text


func __send() -> void:
	var why: Dictionary = await WarSiegeOrders.give(session, __order())
	if not Msg.is_ok(why):
		_quote.text = __words(why)
