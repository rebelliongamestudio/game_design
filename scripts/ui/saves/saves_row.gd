class_name SavesRow
extends PanelContainer
## One save in the list (scenes/screens/saves_row.tscn): its picture, its name where the player gave one, whose reign it
## is, where it stands and when it was written, and what can be done with it. What cannot be had back asks first, in the
## row itself; there too it is given another name.

signal chosen        ## to be loaded, or written over
signal thrown_away
signal named(given_name: String)
signal opened        ## it asks, or is being named

var head: SaveHead
var __order := ""      ## the row's order, by its line
var __question := ""   ## what the order asks first; "" where it asks nothing
var __yes_does := Callable()  ## what a yes to the question that stands does


func _ready() -> void:
	%Act.pressed.connect(__act)
	%Rename.pressed.connect(__take_a_name)
	%Delete.pressed.connect(func() -> void: __ask("ui.saves.ask_delete", "ui.saves.delete", thrown_away.emit))
	%Yes.pressed.connect(func() -> void: __yes_does.call())
	%No.pressed.connect(step_back)
	%Name.text_submitted.connect(func(_text: String) -> void: __name_it())


## `order`: what the row's button does, by its line; `question`: what it asks before, "" for nothing.
## `always`: also with a save that cannot be read.
func show_save(p_head: SaveHead, order: String, question: String, always: bool) -> void:
	head = p_head
	__order = order
	__question = question
	__reword()
	%Picture.texture = head.picture
	%Blank.visible = head.picture == null
	%Picture.modulate = Color.WHITE if head.is_readable() else Color(1.0, 1.0, 1.0, 0.35)
	%Act.visible = head.is_readable() or always


## Takes back the question or the naming that stands in the row; false where none does.
func step_back() -> bool:
	if not %Asking.visible:
		return false
	__yes_does = Callable()
	%Asking.visible = false
	%Orders.visible = true
	%Name.visible = false
	%Headline.visible = true
	__reword()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and head != null:
		if not step_back():   # a question is asked again in the other language
			__reword()


func __reword() -> void:
	var date := Words.text(null, Calendar.date(head.tick, head.day)) if head.tick >= 0 else Words.say(null, "ui.saves.unknown")
	var whose := Words.say(null, "ui.manors.house", {"family": head.house}) if head.house != "" else ""
	%Headline.text = head.given_name if head.given_name != "" else date
	%Headline.tooltip_text = head.given_name   # a long one is cut in the row
	%Reign.text = " · ".join(([date, whose] if head.given_name != "" or %Name.visible else [whose]).filter(func(s: String) -> bool: return s != ""))
	%Reign.visible = %Reign.text != ""
	%Written.text = Words.say(null, "ui.saves.written", {"when": head.written()})
	%Refused.text = Words.text(null, head.refused)
	%Refused.visible = not head.is_readable()
	%Act.text = Words.say(null, __order)
	%Rename.text = Words.say(null, "ui.saves.rename")
	%Delete.text = Words.say(null, "ui.saves.delete")
	%No.text = Words.say(null, "ui.saves.cancel")
	%Name.placeholder_text = Words.say(null, "ui.saves.name")


func __act() -> void:
	if __question != "":
		__ask(__question, __order, chosen.emit)
	else:
		chosen.emit()


func __ask(question: String, yes: String, does: Callable) -> void:
	__yes_does = does
	%Question.text = Words.say(null, question) if question != "" else ""
	%Question.visible = question != ""
	%Yes.text = Words.say(null, yes)
	%Asking.visible = true
	%Orders.visible = false
	opened.emit()


func __take_a_name() -> void:
	__ask("", "ui.saves.rename", __name_it)
	%Headline.visible = false
	%Name.visible = true
	%Name.text = head.given_name
	%Name.grab_focus()
	%Name.select_all()
	__reword()   # the date stays to be read under the name


func __name_it() -> void:
	named.emit(%Name.text.strip_edges())
	step_back()
