class_name DevNumbersPanel
extends PanelContainer
## The panel on the other side of the pause menu from DevTools, only while DEV MODE is on: any number of a realm,
## a province, a house, a regiment, a person or a law, set to what is written (DevNumbers). What it shows is the
## truth, asked of `kernel.dev`; what it sets is an order of the kernel's (`dev_set`).

const __ROW := preload("res://scenes/panels/dev_number_row.tscn")

var session: Session
var __named: Dictionary[String, String] = {}   ## what is shown for each subject of the kind, by its code

@onready var __kind: OptionButton = %Kind
@onready var __find: LineEdit = %Find
@onready var __subject: OptionButton = %Subject
@onready var __rows: VBoxContainer = %Rows
@onready var __said: Label = %Said


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	__kind.item_selected.connect(__take_kind.unbind(1))
	__find.text_changed.connect(__list_subjects.unbind(1))
	__subject.item_selected.connect(__take_subject.unbind(1))


## Shown or not, and its lists and numbers as the reign stands: asked as the menu opens, as DEV MODE turns and
## when the reign was run on.
func refresh() -> void:
	visible = DevMode.on and session.kernel.state != null and session.kernel.time.tick() > 0
	if not visible:
		return
	__said.text = ""
	var chosen := maxi(__kind.selected, 0)
	__kind.clear()   # named anew: the language may have changed
	for kind in DevNumbers.KINDS:
		__kind.add_item(Words.word("dev.kind", kind))
	__kind.select(chosen)
	__name_subjects()


func __take_subject() -> void:
	__said.text = ""
	__show_figures()


func __take_kind() -> void:
	__said.text = ""
	__find.text = ""
	__name_subjects()


func __name_subjects() -> void:
	__named.clear()
	for code in session.kernel.dev.subjects(__kind_now()):
		__named[code] = __name_of(code)
	__list_subjects()


## Those whose name or code holds what is written in the search, by name; the realms and the laws in their own order.
func __list_subjects() -> void:
	var before := __subject_now()
	var part := __find.text.strip_edges()
	var codes := __named.keys().filter(func(code: String) -> bool:
		return part == "" or __named[code].containsn(part) or code.containsn(part))
	if not __kind_now() in [DevNumbers.REALM, DevNumbers.LAW]:
		codes.sort_custom(func(a: String, b: String) -> bool: return __named[a].naturalnocasecmp_to(__named[b]) < 0)
	__subject.clear()
	for code: String in codes:
		__subject.add_item(__named[code])
		__subject.set_item_metadata(-1, code)
	__subject.disabled = codes.is_empty()
	if not codes.is_empty():
		__subject.select(maxi(codes.find(before), 0))
	__show_figures()


func __show_figures() -> void:
	var figures := session.kernel.dev.figures(__kind_now(), __subject_now())
	while __rows.get_child_count() > figures.size():
		var spare := __rows.get_child(-1)
		__rows.remove_child(spare)
		spare.queue_free()
	while __rows.get_child_count() < figures.size():
		var row: DevNumberRow = __ROW.instantiate()
		row.asked.connect(__set_number)
		__rows.add_child(row)
	for i in figures.size():
		(__rows.get_child(i) as DevNumberRow).show_figure(session.kernel.names, figures[i])


func __set_number(path: String, value: Variant) -> void:
	var answer: Answer = await session.ask(&"dev_set", [path, value])
	__said.text = Words.say(null, "dev.panel.set") if answer.is_ok() else Words.text(session.kernel.names, answer.error)
	if answer.is_ok():
		__show_figures()


func __kind_now() -> String:
	return DevNumbers.KINDS[maxi(__kind.selected, 0)]


func __subject_now() -> String:
	return "" if __subject.selected < 0 else String(__subject.get_selected_metadata())


func __name_of(code: String) -> String:
	var names := session.kernel.names
	match __kind_now():
		DevNumbers.REALM:
			return Words.realm_name(names, code)
		DevNumbers.PROVINCE:
			return Words.say(names, "dev.subject.province", {"province": code})
		DevNumbers.REGIMENT:
			return Words.say(names, "dev.subject.regiment", {"regiment": code, "kingdom": session.kernel.units.realm_of(code)})
		DevNumbers.PERSON:
			return Words.person_name(names, code)
		DevNumbers.LAW:
			return Words.law_label(names, code)
	return code
