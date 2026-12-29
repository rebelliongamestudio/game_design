class_name OrderSheet
extends PanelContainer
## A sheet of vellum beside the card in the left column: one order, what it asks and what it brings, who is to carry it
## out, and the two buttons that give it or leave it (SheetOrder). It opens from the card's button (OrderOffer.sheet)
## and closes with the card, with Escape, with Cancel and once the order is given. The look is
## scenes/panels/order_sheet.tscn.

const SCENE := "res://scenes/panels/order_sheet.tscn"
## The gap to the column it stands beside, and to the window's edges, in design px.
const GAP := 14.0

## This view's session: the nearest provider above it, found once as the view enters the tree (Session.of).
var session: Session

var __order: SheetOrder = null
var __beside: Control = null
## Whether the clock ran as the sheet was drawn: a march is planned on a stopped one.
var __ran := false
## Why the kernel refused the order just given, a message; it stands until something else is chosen.
var __refused := Msg.ok()


static func create() -> OrderSheet:
	return (load(SCENE) as PackedScene).instantiate()


## The order an offer's sheet gives.
static func order_of(in_session: Session, offer: OrderOffer) -> SheetOrder:
	match offer.sheet:
		CampBurning.SHEET:
			return BurnCampOrder.new(in_session, String(offer.request.params["burn"]))
		ScorchedLand.SHEET:
			return WasteLandOrder.new(String(offer.request.params["province"]))
	push_error("no sheet of the kind %s" % offer.sheet)
	return null


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	hide()
	InterfaceSounds.watch(self)
	%Give.pressed.connect(__give)
	%Cancel.pressed.connect(close)
	session.on(&"revision", __draw_if_open)
	minimum_size_changed.connect(__stand)   # a wrapped line knows its height only once it has its width


func open(order: SheetOrder, beside: Control) -> void:
	__order = order
	__beside = beside
	__refused = Msg.ok()
	show()
	__draw()


func close() -> void:
	hide()
	__order = null
	__beside = null


func _process(_delta: float) -> void:
	if __order != null and __ran != (session.clock.speed > 0):
		__draw()


## A child's _unhandled_input runs before the flow's, so Escape shuts the sheet before it does anything else.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__draw_if_open()


func __draw_if_open() -> void:
	if __order != null and visible and session.kernel.state != null:
		__draw()


func __draw() -> void:
	__ran = session.clock.speed > 0
	var card := __order.terms(session)
	%Name.text = __words(card.title)
	%Sub.text = __words(card.subtitle)
	__draw_choices()
	__draw_facts(card)
	var why := __refused if not Msg.is_ok(__refused) else __order.refusal(session)
	var gold := __order.gold(session)
	%Why.text = __words(why)
	%Why.visible = %Why.text != ""
	%Give.text = __words(__order.label() if gold == 0 else Msg.make("order.foe.with_cost", {"order": __order.label(), "gold": gold}))
	%Give.disabled = not Msg.is_ok(why)
	%Give.tooltip_text = %Why.text
	%Cancel.text = __words(Msg.make("order.sheet.cancel"))
	__stand()


func __draw_choices() -> void:
	var rows := __order.choices(session)
	%Choice.visible = not rows.is_empty()
	%ChoiceHead.text = __words(__order.who())
	__clear(%Choices, %ChoiceProto)
	for row in rows:
		var line := %ChoiceProto.duplicate() as Button
		var code: String = row["code"]
		line.name = "Choice_" + code.validate_node_name()
		line.visible = true
		line.set_meta("code", code)
		line.set_pressed_no_signal(code == __order.chosen)
		(line.get_node("Row/Named") as Label).text = __words(row["named"])
		(line.get_node("Row/Force") as Label).text = __words(row["force"])
		line.pressed.connect(__choose.bind(code))
		%Choices.add_child(line)


func __choose(code: String) -> void:
	__order.chosen = code
	__refused = Msg.ok()
	__draw()


## The facts under the headings of the card's kind (data/screens/ui/fact_card_sections.csv).
func __draw_facts(card: FactCard) -> void:
	__clear(%Facts, %FactProto)
	for section in session.kernel.data.fact_card_sections:
		if not section.cards.has(card.kind):
			continue
		var mine := card.facts.filter(func(f: FactCard.Fact) -> bool: return f.code in section.fields)
		if mine.is_empty():
			continue
		var head := %ChoiceHead.duplicate() as Label
		head.name = "Section_" + section.section
		head.text = __words(section.named())
		%Facts.add_child(head)
		for fact: FactCard.Fact in mine:
			var line := %FactProto.duplicate() as Control
			line.name = "Fact_" + fact.code
			line.visible = true
			(line.get_node("Term") as Label).text = __words(Msg.make("card.field." + fact.code) if Msg.is_blank(fact.label) else fact.label)
			var value := line.get_node("Value") as Label
			value.text = __words(fact.text)
			if fact.warns:
				value.theme_type_variation = &"CardWarn"
			%Facts.add_child(line)


static func __clear(box: Container, proto: Control) -> void:
	for child in box.get_children():
		if child != proto:
			box.remove_child(child)
			child.queue_free()


## Beside the card's column, inside the window.
func __stand() -> void:
	if __beside == null:
		return
	reset_size()
	var column := __beside.get_global_rect()
	var room := get_viewport_rect().size - get_combined_minimum_size() - Vector2(GAP, GAP)
	global_position = Vector2(column.end.x + GAP * 2.0, column.position.y).clamp(Vector2(GAP, GAP), room.max(Vector2(GAP, GAP)))


func __give() -> void:
	var order := __order
	var sent := order.request()
	%Give.disabled = true   # one press, one order
	var outcome: OrderOutcome = await session.ask(&"try_execute", [sent])
	if not outcome.ok:
		if __order == order:
			__refused = outcome.error
			__draw()
		return
	if __order == order:
		close()
	for line in order.news(session, sent, outcome):
		session.publish_news(line)


func __words(said: Variant) -> String:
	return Words.text(session.kernel.data, session.kernel.state, said)
