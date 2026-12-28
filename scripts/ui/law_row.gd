class_name LawRow
extends VBoxContainer
## One law on the laws screen: its name, the decreed value, how far the decree has got, one menu of the law's
## values (a toggle's two, a choice's names, a range's levels), and Places (the list of places not yet told,
## the screen's). The row in the king's hand is gilded; what its chosen value would do stands on the sheet
## beside the rows (LawSheet). The look is scenes/panels/law_row.tscn; this fills it from the kernel and
## computes nothing.
##
## The delivery counts every place and ride, so it is kept until what it reads changes (the day, the
## couriers, the decree, and the screen's signature of who would be sent to).

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

## The row was pressed, or a value chosen in its menu: the king takes the law in hand.
signal taken(law: String)
## Places pressed: the screen opens the list of places not yet told.
signal places_pressed(law: String)

## The gilt of the row in hand: its ground and the edge at its left.
@export var held_ground := Color(0.878, 0.733, 0.416, 0.1)
@export var held_edge := Color("e0bb6a")
@export var held_edge_px := 3.0

var _law := ""
var __held := false
## The row's group heading as setup last placed it (reword places it again).
var __titled := false
var __gapped := false
## The value chosen in the menu (a law's String); the decreed one until the
## player picks another.
var _chosen := ""
var _delivery_key := ""
var _delivery: LawDecrees.Reach


func _enter_tree() -> void:
	session = Session.of(self)


## Its nodes are the scene's; the row and Places speak through the signals.
func _ready() -> void:
	%Line.gui_input.connect(__on_line_input)
	%Line.item_rect_changed.connect(queue_redraw)
	%Choice.pressed.connect(func() -> void: taken.emit(_law))
	%Places.pressed.connect(func() -> void: places_pressed.emit(_law))
	%Choice.item_selected.connect(_on_chosen)


## Fill the row for `law`: its name, its group's title when it is the first
## row of its group (`titled`) with the scene's gap above it when another group
## stands before it (`gapped`), its words, and the menu of its values. The
## menu's popup wears the LawMenuPopup kind (a popup is no scene node, so it
## cannot be authored; CardSlots' build menu does the same).
func setup(law_id: String, titled: bool, gapped := false) -> void:
	_law = law_id
	__titled = titled
	__gapped = gapped
	var repo := session.kernel.data
	var d := LawSystem.def(repo, law_id)
	%Label.text = Words.law_label(repo, law_id)
	BookTerm.mark(%Label, session, "law:" + law_id)
	var group := d.group
	%GroupTitle.visible = titled and group != ""
	%GroupGap.visible = titled and gapped and group != ""
	%GroupTitle.text = _word("group_" + group) if group != "" else ""
	%Places.text = _word("places")
	var menu: OptionButton = %Choice
	menu.get_popup().theme_type_variation = &"LawMenuPopup"
	menu.clear()
	for v: String in d.values():
		menu.add_item(Words.value_word(v))
		menu.set_item_metadata(menu.item_count - 1, v)


## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The row's words in the current language, the chosen value kept (again on a
## language change).
func reword() -> void:
	if _law == "":
		return
	setup(_law, __titled, __gapped)
	_delivery_key = ""
	refresh()


## Forget the chosen value and the kept delivery (the king took another law in
## hand, the screen closed, or a new reign): the next refresh starts from the decree.
func reset() -> void:
	_chosen = ""
	_delivery_key = ""


## Whether this is the law in the king's hand.
func hold(held: bool) -> void:
	__held = held
	queue_redraw()


func _draw() -> void:
	if __held:
		var line: Control = %Line
		draw_rect(Rect2(line.position, line.size), held_ground)
		draw_rect(Rect2(line.position, Vector2(held_edge_px, line.size.y)), held_edge)


## Read the state again: the decreed value and the delivery.
## `places` is the screen's signature of the realm's recipients (provinces and
## land units held now), so a same-day change of either is read again.
func refresh(places := "") -> void:
	var repo := session.kernel.data
	var state := session.kernel.state
	if state == null or _law == "":
		return
	var decreed := LawSystem.decreed(repo, state, _law)
	if _chosen == "":
		_chosen = decreed
	_select(_chosen)
	%Decreed.text = Words.value_word(decreed)
	var id := LawDecree.id_of(state, _law)
	var dkey := "%d|%d|%d|%d|%s" % [state.tick, state.day, state.couriers.size(), id, places]
	if dkey != _delivery_key:
		_delivery_key = dkey
		_delivery = LawDecrees.delivery(repo, state, _law)
	%Delivery.text = _delivery_words(_delivery)
	# Places only while something is outstanding: a courier riding, a place
	# lost or not sent
	%Places.visible = _delivery.riding.size() + _delivery.missing.size() > 0
	queue_redraw()


## "20 / 20 provinces"; "8 / 10 camps and 3 / 5 units in the field"; then
## " · 6 couriers riding · the last in 5 days" while any ride, " · 1 lost",
## " · 2 laid aside".
func _delivery_words(d: LawDecrees.Reach) -> String:
	var parts: PackedStringArray = []
	for kind: String in ["province", "town", "unit"]:
		if d.kinds.has(kind):
			var told: Array = d.kinds[kind]
			parts.append("%d / %d %s" % [told[0], told[1],
				{"province": _word("provinces"), "town": _word("camps"), "unit": _word("units_in_the_field")}[kind]])
	var text := (" %s " % _word("and")).join(parts) if not parts.is_empty() \
		else "0 / 0 %s" % (_word("provinces") if not LawSystem.def(session.kernel.data, _law).for_camps else _word("camps"))
	var riding := d.riding.size()
	if riding > 0:
		var last := d.last_days
		text += " · %d %s · %s %d %s" % [riding, _word("couriers_riding"), _word("last_in"), last,
			_word("day") if last == 1 else _word("days")]
	if d.lost > 0:
		text += " · %d %s" % [d.lost, _word("lost")]
	if d.laid_aside > 0:
		text += " · %d %s" % [d.laid_aside, _word("laid_aside_places")]
	if d.not_sent > 0:
		text += " · %d %s" % [d.not_sent, _word("not_sent")]
	return text


func _on_chosen(index: int) -> void:
	_chosen = String(%Choice.get_item_metadata(index))
	taken.emit(_law)


## A press anywhere on the row but its buttons.
func __on_line_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		taken.emit(_law)


func _select(value: String) -> void:
	var menu: OptionButton = %Choice
	for i in menu.item_count:
		if String(menu.get_item_metadata(i)) == value:
			if menu.selected != i:
				menu.select(i)
			return


static func _word(key: String) -> String:
	return Words.word("law", key)


func law() -> String:
	return _law


## The value chosen in the menu, the decreed one until the king picks another.
func chosen() -> String:
	return _chosen


## Test seams.

func choice() -> OptionButton:
	return %Choice

func places_button() -> Button:
	return %Places

func group_title() -> Label:
	return %GroupTitle

func decreed_text() -> String:
	return %Decreed.text

func delivery_text() -> String:
	return %Delivery.text
