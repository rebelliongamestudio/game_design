class_name ManorMasterPanel
extends VBoxContainer
## The Manor Master (MANOR_SYSTEM.md §6): every manor on
## the map in one sortable table — name, house, value, and on hover its
## province, people, tax and buildings — in the LEFT column
## while the MANORS layer is lit.
## Scope is the crown's realm by default (a few hundred rows) or the whole
## map; a house filter narrows it; the table is capped at
## manor_master_max_rows and says how many it left out. Clicking a row
## centres the map on the manor and rings it; activating (double click or
## Enter) opens its card. The rows are the kernel's (LandAnswers.manors), which
## gives of foreign land only what the king was told.

## This view's session: the nearest provider above it, found once as the view
## enters the tree (Session.of). A node used before it enters is handed it.
var session: Session

signal manor_chosen(cell: int)
signal manor_activated(cell: int)

## The columns' codes, each headed ui.manors.column.<code>.
const COLUMNS := ["manor", "house", "value"]
const TABLE_HEIGHT := 330.0
## The house column's arms, design px (the table's 13 px text).
const ARMS_PX := 16

var _title: Label
var _summary: Label
var _scope: Button
var _house: OptionButton
var _tree: Tree
var _all := false
var _house_filter := ""
var _sort_column := 2
var _sort_descending := true
var _rows: Array = []
var _left_out := 0

func _enter_tree() -> void:
	session = Session.of(self)


static func attach(column: BoxContainer) -> ManorMasterPanel:
	var p: ManorMasterPanel = create()
	column.add_child(p)
	return p

## The table as the game makes it: scenes/panels/manor_master_panel.tscn 
## (the look lives in the editor) — the table wears the theme's
## ManorTable kind, written in the column's ink — hidden until MANORS is lit.
static func create() -> ManorMasterPanel:
	return (load("res://scenes/panels/manor_master_panel.tscn") as PackedScene).instantiate()

func _ready() -> void:
	_title = $Title
	_summary = $Summary
	_scope = $Filters/Scope
	_scope.toggled.connect(func(on: bool) -> void: set_scope(on))
	_house = $Filters/House
	_house.item_selected.connect(func(index: int) -> void:
		set_house(String(_house.get_item_metadata(index))))
	_tree = $Table
	for i in COLUMNS.size():
		_tree.set_column_expand(i, i != 2)
		_tree.set_column_clip_content(i, true)
	__title_columns()
	_tree.set_column_custom_minimum_width(2, 52)
	_tree.column_title_clicked.connect(func(column: int, _mouse: int) -> void: sort_by(column))
	_tree.item_selected.connect(func() -> void:
		var item := _tree.get_selected()
		if item != null:
			manor_chosen.emit(int(item.get_metadata(0))))
	_tree.item_activated.connect(func() -> void:
		var item := _tree.get_selected()
		if item != null:
			manor_activated.emit(int(item.get_metadata(0))))
	_scope_text()
	session.on(&"month_closed", func(_r: TickReport) -> void: _settled_frame = Engine.get_process_frames())
	session.on(&"revision", func() -> void:
		if visible:
			refresh())

func _scope_text() -> void:
	_scope.text = UiPalette.command_label(Words.say(session.kernel.data, session.kernel.state, "ui.manors.all_realms") if _all else Words.say(session.kernel.data, session.kernel.state, "ui.manors.the_realm"))

## The realm's manors or the map's.
func set_scope(all_realms: bool) -> void:
	_all = all_realms
	_scope.set_pressed_no_signal(_all)
	_scope_text()
	refresh()

func scope_all() -> bool:
	return _all

## Only one house's manors ("" for every house).
func set_house(family: String) -> void:
	_house_filter = family
	refresh()

func house_filter() -> String:
	return _house_filter

## Sort by a column; the same column again flips the order.
func sort_by(column: int) -> void:
	if column == _sort_column:
		_sort_descending = not _sort_descending
	else:
		_sort_column = column
		_sort_descending = column == 2
	refresh()

func __title_columns() -> void:
	for i in COLUMNS.size():
		_tree.set_column_title(i, Words.word("ui.manors.column", COLUMNS[i]))

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The columns and the rows in the current language.
func reword() -> void:
	__title_columns()
	_sig = []
	refresh()

## Rebuild the rows from the live state — only when something the table
## shows can have moved (a rebuild of the realm's rows takes about 0.17 s in a development
## build): the economy's own signature (the
## month, holdings, buildings, focus, idle works, ledger figures, borders,
## tax rates), the letters that tell a manor's people or tax, DEV MODE, and the table's
## scope, filter and sort. Right after a month's settlement every line is
## cold; that read waits for the next frame, off the tick's own.
func refresh() -> void:
	if session.kernel.state == null or session.kernel.data == null:
		return
	var sig := [session.kernel.time.reign(), session.kernel.realm.month_key(),
		session.kernel.land.manors_told_key(), DevMode.on, _all, _house_filter, _sort_column, _sort_descending]
	if sig == _sig:
		return
	if not _read_now and is_inside_tree() and Engine.get_process_frames() == _settled_frame \
			and not session.kernel.realm.is_reckoned():
		if not _waiting:
			_waiting = true
			get_tree().process_frame.connect(_refresh_later, CONNECT_ONE_SHOT)
		return
	_sig = sig
	rebuilds += 1
	_rebuild()


## What the rows were last built under (refresh()), and a test seam counting rebuilds.
var _sig: Array = []
var rebuilds := 0
var _waiting := false
var _read_now := false
## The frame a month was settled on (the kernel's month_closed event): only then is a cold
## read left for the next frame.
var _settled_frame := -1


func _refresh_later() -> void:
	_waiting = false
	if is_inside_tree() and visible:
		_read_now = true
		refresh()
		_read_now = false


func _rebuild() -> void:
	var repo := session.kernel.data
	var state := session.kernel.state
	var crown := session.kernel.land.crown()
	var list := session.kernel.land.manors(_all, _house_filter)
	var table_rows: Array = []
	for row in list.rows:
		var crowns := row.house == crown
		table_rows.append({"cell": row.cell, "label": ManorPlace.label_of(repo, row.cell),
			"house": Words.say(session.kernel.data, session.kernel.state, "ui.manors.the_crown") if crowns else row.house, "family": row.house, "crowns": crowns,
			"province": repo.province_label(row.province),
			"people_text": str(row.people) if row.full else Words.text(repo, state, row.people),
			"rent": row.tax if row.full else "—" if row.tax is String and row.tax == "" else Words.text(repo, state, row.tax),
			"value": row.value if row.full else "—", "full": row.full,
			"buildings": row.buildings, "focus": Words.focus_name(repo, row.focus)})
	table_rows.sort_custom(_compare)
	var cap := int(repo.bal("manor_master_max_rows"))
	_left_out = maxi(table_rows.size() - cap, 0)
	_rows = table_rows.slice(0, cap)
	_fill_houses(list.houses, crown)
	_fill_tree()
	var scope := Words.say(session.kernel.data, session.kernel.state, "ui.manors.scope_realm") if not _all else Words.say(session.kernel.data, session.kernel.state, "ui.manors.scope_map")
	# Two figures side by side read as one ("holds 12, 364 gold"):
	# each says what it counts.
	_summary.text = Words.say(session.kernel.data, session.kernel.state, "ui.manors.summary", {"count": list.count, "scope": scope, "crown": list.houses.get(crown, 0), "gold": UiPalette.format_int(list.crown_tax)}) + (Words.say(session.kernel.data, session.kernel.state, "ui.manors.left_out", {"count": _left_out}) if _left_out > 0 else "")

func _compare(a: Dictionary, b: Dictionary) -> bool:
	# A fogged row (Intel: not full) carries no true value to sort by, so it
	# always falls after every full row, whatever column or direction is
	# chosen.
	var a_full := bool(a.get("full", true))
	var b_full := bool(b.get("full", true))
	if a_full != b_full:
		return a_full
	var less := false
	match _sort_column:
		0:
			less = String(a["label"]) < String(b["label"])
		1:
			less = String(a["house"]) < String(b["house"]) \
				or (String(a["house"]) == String(b["house"]) and _value_num(a) > _value_num(b))
		_:
			less = _value_num(a) < _value_num(b) \
				or (_value_num(a) == _value_num(b) and String(a["label"]) < String(b["label"]))
	return not less if _sort_descending else less

## The row's numeric value, or 0.0 for a fogged row whose "value" is text.
static func _value_num(r: Dictionary) -> float:
	var v: Variant = r["value"]
	return float(v) if (v is float or v is int) else 0.0

func _fill_houses(houses: Dictionary, crown: String) -> void:
	_house.clear()
	_house.add_item(Words.say(session.kernel.data, session.kernel.state, "ui.manors.every_house"))
	_house.set_item_metadata(0, "")
	var names: Array = houses.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(houses[a]) > int(houses[b]) or (int(houses[a]) == int(houses[b]) and a < b))
	var selected := 0
	for i in names.size():
		var family: String = names[i]
		_house.add_item(Words.say(session.kernel.data, session.kernel.state, "ui.manors.house_item", {"house": Words.say(session.kernel.data, session.kernel.state, "ui.manors.the_crown") if family == crown else Words.say(session.kernel.data, session.kernel.state, "ui.manors.house", {"family": family}), "count": int(houses[family])}))
		_house.set_item_metadata(i + 1, family)
		if family == _house_filter:
			selected = i + 1
	_house.select(selected)
	if selected == 0 and _house_filter != "":
		_house_filter = ""

func _fill_tree() -> void:
	_tree.clear()
	var root := _tree.create_item()
	for r: Dictionary in _rows:
		var item := _tree.create_item(root)
		# The column is narrow: the table drops a trailing
		# "Manor" and says "Crown"; the tooltip carries every word.
		item.set_text(0, String(r["label"]).trim_suffix(" Manor"))
		item.set_text(1, Words.say(session.kernel.data, session.kernel.state, "ui.manors.crown_short") if bool(r["crowns"]) else String(r["house"]))
		# The holding house's arms before its name.
		var arms := HouseArms.texture_of_house(session.kernel.data, session.kernel.land, String(r["family"]))
		if arms != null:
			item.set_icon(1, arms)
			item.set_icon_max_width(1, ARMS_PX)
		item.set_text(2, _shown(r["value"]))
		item.set_text_alignment(2, HORIZONTAL_ALIGNMENT_RIGHT)
		item.set_metadata(0, int(r["cell"]))
		var focus := String(r["focus"])
		var works := Words.say(session.kernel.data, session.kernel.state, "ui.manors.works", {"work": focus.to_lower()}) if focus != "" else Words.say(session.kernel.data, session.kernel.state, "ui.manors.subsistence")
		# a manor not known in full has a wording without its buildings and its work, as its card has none
		var params := {"name": String(r["label"]), "province_name": String(r["province"]),
			"people": String(r["people_text"]), "tax": _shown(r["rent"]), "value": _shown(r["value"])}
		var key := "ui.manors.tip_unseen"
		if r["full"]:
			key = "ui.manors.tip"
			params.merge({"n": int(r["buildings"]), "works": works})   # `n` asks for a plural message
		var tip := Words.say(session.kernel.data, session.kernel.state, key, params)
		for i in COLUMNS.size():
			item.set_tooltip_text(i, tip)

## A fogged figure (Intel: "—", or an estimate's text) prints as itself; a
## true one rounds like the table always has.
static func _shown(v: Variant) -> String:
	return String(v) if v is String else UiPalette.format_int(roundi(float(v)))

## Test seams.
func rows() -> Array:
	return _rows

func left_out() -> int:
	return _left_out

func summary_text() -> String:
	return _summary.text

func table() -> Tree:
	return _tree

func house_button() -> OptionButton:
	return _house

func scope_button() -> Button:
	return _scope

## Select a row by cell, as a click would.
func choose(cell: int) -> bool:
	var item := _tree.get_root().get_first_child() if _tree.get_root() != null else null
	while item != null:
		if int(item.get_metadata(0)) == cell:
			item.select(0)
			return true
		item = item.get_next()
	return false
