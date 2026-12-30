class_name BattlePanel
extends Control
## A battle's question (BattleEvents): its picture, its scene and the authored choices, each with its
## cost and why it is refused. It stands until one is chosen.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

signal decision_selected(token: String, choice: String)
## The view as it was handed over, its messages not yet worded.
var _handed: BattleView = null
var _decision: DecisionView.Event = null
var __height := 0.0

func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	__height = $Panel.offset_bottom - $Panel.offset_top
	for index: int in %Choices.get_child_count():
		get_node("%%Choice%d" % (index + 1)).pressed.connect(_choose.bind(index))

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The open question in the current language.
func reword() -> void:
	if visible:
		show_view(_handed)

func show_view(view: BattleView) -> void:
	_handed = view
	_decision = view.decision as DecisionView.Event
	%Title.text = Words.say(session.kernel.names, "ui.battle.decision") if _decision == null else __title()
	%Sides.text = "" if _decision == null else __words(_decision.sides)
	%Sides.visible = %Sides.text != ""
	%Summary.text = "" if _decision == null else __words(_decision.scene)
	var path := GameArt.path(GameArt.BATTLE_EVENTS, "" if _decision == null else _decision.art_key)
	%Illustration.texture = load(path) if path != "" else null
	__fit(path != "")
	var options := __options()
	for index: int in %Choices.get_child_count():
		var button: Button = get_node("%%Choice%d" % (index + 1))
		button.get_parent().visible = index < options.size()
		if index >= options.size(): continue
		var row := options[index]
		button.text = __words(row.label) if row.gold == 0 \
			else Words.say(session.kernel.names, "ui.battle.choice_gold", {"choice": row.label, "gold": row.gold})
		var detail: Label = get_node("%%ChoiceDetails%d" % (index + 1))
		detail.text = __words(row.effects_text)
		var why := __words(row.reason)
		button.disabled = why != "" or not row.legal
		if why != "": detail.text += "\n" + why
	%Status.text = ""
	show()

## The window at its scene's height, and shorter by the picture's room when there is no picture.
func __fit(pictured: bool) -> void:
	%Illustration.visible = pictured
	var room: float = 0.0 if pictured else %Illustration.custom_minimum_size.y + $Panel/Body/Scroll/Content.get_theme_constant("separation")
	$Panel.offset_top = (room - __height) / 2.0
	$Panel.offset_bottom = -$Panel.offset_top

## The question's title with the place it is asked from, so that two battles are told apart.
func __title() -> String:
	return __words(_decision.title) if Msg.is_blank(_decision.place) \
		else Words.say(session.kernel.names, "ui.battle.question_at", {"place": _decision.place, "title": _decision.title})

func __options() -> Array[DecisionView.Option]:
	var none: Array[DecisionView.Option] = []
	return none if _decision == null else _decision.options

func __words(message: Variant) -> String:
	return Words.text(session.kernel.names, message)

func _choose(index: int) -> void:
	var options := __options()
	if index < options.size() and options[index].legal and not Words.refuses(options[index].reason):
		decision_selected.emit(_decision.token, options[index].id)

func show_refusal(why: Variant) -> void:
	%Status.text = Words.text(session.kernel.names, why)
