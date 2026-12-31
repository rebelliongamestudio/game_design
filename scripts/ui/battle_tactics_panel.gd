class_name BattleTacticsPanel
extends Control
## The stand-off's choice of tactics: it stands at the left edge of the map and leaves the field in
## view. A row for each regiment of the crown with its arm's tactics as pictures, each starting with
## its commander's own pick, so "To battle" is one click; "Leave the rest to the commander" is too, and
## nothing later in this battle asks the player. The tactic pointed at is told below, and why
## it cannot be taken; the map lays its places on the ground and walks the men into a chosen one. It
## asks and shows; the kernel decides.
## A small force (SmallForce) has one row for all its men above those of its regiments, its four choices
## by name, and the tactics of its regiments are shown closed. In a larger army the four are the closed ones.
## A regiment faces one foe. One with a single candidate has it from the start; with more, the player clicks one on
## the map for the regiment aimed, the first without one or the one whose name he clicked, and "To battle" waits
## until each has its foe. Where no map stands to click on, it asks for none, and each faces the one opposite.

signal decision_selected(token: String, choice: String)
## The tactics as they stand chosen, unit -> tactic, and the one pointed at, {unit, tactic} or {}.
signal weighed(tactics: Dictionary, pointed: Dictionary)
## The foes the map is to ring for the regiment aimed and the one it faces ("" none); [] ends the choosing.
signal aimed(foes: Array[String], chosen: String)

## The code of the row of a whole small force, beside the regiments' own.
const FORCE := "force"
## How tall a tactic's picture stands, and how tall where the rows are as many as six regiments make: they
## are all in sight then, with nothing to scroll to.
const PICTURE_HEIGHT := 36.0
const CROWDED_HEIGHT := 30.0
const CROWDED_ROWS := 7
## ... and, in a row that names the unit's foe on a second line, how small both lines are there and how close.
const CROWDED_FONT := 12
const CROWDED_LINE_GAP := -3

## This view's session (Session.of), found as it enters the tree.
var session: Session
var __view: DecisionView.Tactics = null
var __token := ""
var __chosen: Dictionary = {}  ## unit -> its tactic
var __foes: Dictionary = {}  ## unit -> the foe it is set to face
var __aim := ""  ## the unit whose foe a click on the map sets, "" for none
var __on_map := true  ## whether a map stands on which a foe can be clicked
var __buttons: Dictionary = {}  ## unit -> {tactic: its Button}
var __told: Array = []  ## [unit, tactic] the lines below tell of
var __map_rect := Rect2()


func _enter_tree() -> void:
	session = Session.of(self)


func _ready() -> void:
	%ToBattle.pressed.connect(func() -> void: decision_selected.emit(__token, answer()))
	%Leave.pressed.connect(func() -> void: decision_selected.emit(__token, BattleTacticChoice.LEAVE + answer()))
	%AllAttack.pressed.connect(set_all.bind("attack"))
	%AllHold.pressed.connect(set_all.bind("hold"))
	for box: Control in [%Window, %Rows]:   # lines wrap only once laid out: fitted again when they have settled
		box.minimum_size_changed.connect(func() -> void: fit_to(__map_rect), CONNECT_DEFERRED)
	visibility_changed.connect(func() -> void:
		if not visible:
			weighed.emit({}, {})
			aimed.emit([] as Array[String], ""))


## A language change words this again: Godot tells every node in the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		__word()


func token() -> String:
	return __token


## The answer the kernel takes (BattleTacticChoice.choose): every regiment's tactic, or a small force's one
## choice.
func answer() -> String:
	if __view.small:
		return __chosen[FORCE]
	return ",".join(PackedStringArray(__chosen.keys().map(func(code: String) -> String:
		return "%s=%s" % [code, __chosen[code]] + ("@" + String(__foes[code]) if __foes.has(code) else ""))))


## A click on the map picked `foe`: the regiment aimed faces it, and the aim goes on to the next without one.
func pick_foe(foe: String) -> void:
	var unit := __unit(__aim)
	if not visible or unit == null or not foe in unit.foes:
		return
	__foes[__aim] = foe
	var next := __first_unfaced()
	if next != "":
		__aim = next
	__word_foes()
	__ring()


func __unit(code: String) -> DecisionView.TacticUnit:
	if __view != null and not __view.small:
		for unit in __view.units:
			if unit.code == code:
				return unit
	return null


## The first regiment that has a foe to choose and none yet, "" for none.
func __first_unfaced() -> String:
	if __on_map and not __view.small:
		for unit in __view.units:
			if unit.foes.size() > 1 and not __foes.has(unit.code):
				return unit.code
	return ""


## The player clicked a regiment's name: its foe is the one now chosen.
func __aim_at(code: String) -> void:
	var unit := __unit(code)
	if unit == null or unit.foes.size() < 2 or not __on_map:
		return
	__aim = code
	__word_foes()
	__ring()


func __ring() -> void:
	var unit := __unit(__aim)
	var none: Array[String] = []
	aimed.emit(unit.foes if unit != null else none, String(__foes.get(__aim, "")))


## Each row's foe, the line that asks for one, and whether the battle may begin.
func __word_foes() -> void:
	var names := session.kernel.names
	for unit in __view.units:
		var row := %Rows.get_node_or_null("unit_" + unit.code.validate_node_name())
		if row == null or __view.small or unit.foes.is_empty():
			continue
		var faces := row.find_child("Faces", true, false) as Label
		faces.text = Words.say(names, "ui.battle.tactics.faces", {"foe": names.unit(String(__foes[unit.code]))}) \
			if __foes.has(unit.code) else Words.say(names, "ui.battle.tactics.no_foe")
		faces.visible = __on_map or __foes.has(unit.code)
		var named := row.find_child("Unit", true, false) as Label
		if unit.code == __aim:
			named.add_theme_color_override("font_color", get_theme_color("font_color", "CardTitle"))
		else:
			named.remove_theme_color_override("font_color")
	var unit := __unit(__aim)
	var waiting := __first_unfaced() != ""
	%Aim.visible = waiting
	if __crowded():
		%Aim.add_theme_font_size_override("font_size", CROWDED_FONT)
	else:
		%Aim.remove_theme_font_size_override("font_size")
	%Aim.text = Words.say(names, "ui.battle.tactics.aim", {"unit": unit.label}) if waiting else ""
	%Final.visible = not waiting   # the line that asks stands in its place
	%ToBattle.disabled = waiting


## Why the kernel refused the answer; "" clears it.
func show_status(said: String) -> void:
	%Status.text = said
	%Status.visible = said != ""


## How far to the right of the map's middle the ground still in view beside the window has its own.
func aside() -> float:
	return (%Window.position.x + %Window.size.x - __map_rect.position.x) / 2.0


## Stands the window at the left edge of `map_rect` (global), as tall as it needs and the map allows.
func fit_to(map_rect: Rect2) -> void:
	__map_rect = map_rect
	if map_rect.size == Vector2.ZERO:
		return
	var margin := 16.0
	var map := get_global_transform().affine_inverse() * map_rect   # in this panel's own units
	var window: Control = %Window
	var room := map.size.y - 2.0 * margin
	var rows: float = %Rows.get_combined_minimum_size().y
	var rest: float = window.get_combined_minimum_size().y - (%Scroll as Control).custom_minimum_size.y
	(%Scroll as Control).custom_minimum_size.y = maxf(60.0, minf(rows, room - rest))
	window.size = Vector2(window.custom_minimum_size.x, 0)
	window.position = map.position + Vector2(margin, maxf(margin, (map.size.y - window.size.y) / 2.0))


## The waiting choice (BattleAnswers.decision for kind "tactics"). The same one shown again
## keeps what the player has chosen. `on_map`: whether the map can take the click that picks a foe.
func show_choice(view: DecisionView.Tactics, on_map := true) -> void:
	__view = view
	__on_map = on_map
	if __token != view.token:
		__token = view.token
		__chosen = {}
		__foes = {}
		for unit in view.units if not view.small else [__force_row()]:
			__chosen[unit.code] = unit.pick
			if not view.small and unit.foes.size() == 1:
				__foes[unit.code] = unit.foes[0]
		__aim = __first_unfaced()
		__told = __first_told()
	elif __aim == "":
		__aim = __first_unfaced()   # the map has come since
	show_status("")
	__word()
	show()
	fit_to(__map_rect)
	__weigh()
	__ring()


## The rows of the window: a small force's own first, else the regiments' and the closed four after them.
func __all_rows() -> Array[DecisionView.TacticUnit]:
	var out: Array[DecisionView.TacticUnit] = __view.units.duplicate()
	if __view.small:
		out.push_front(__force_row())
	else:
		out.append(__force_row())
	return out


## The four choices of a small force as a row like a regiment's.
func __force_row() -> DecisionView.TacticUnit:
	var out := DecisionView.TacticUnit.new()
	out.code = FORCE
	out.label = Msg.make("ui.battle.tactics.force_row", {"men": __force_men()})
	out.pick = __view.force_pick
	out.options = __view.force
	return out


func __force_men() -> int:
	return int(session.kernel.data.bal("small_force_men"))


func __first_told() -> Array:
	return [] if __chosen.is_empty() else [__chosen.keys()[0], __chosen.values()[0]]


## The map shows the men in what is chosen, and lays the places of the tactic `tactic` that `code`'s row
## points at. A small force's choice is every regiment's.
func __weigh(code := "", tactic := "") -> void:
	var tactics := __chosen.duplicate()
	if __view.small:
		tactics = {}
		for unit in __view.units:
			tactics[unit.code] = __chosen[FORCE]
	var unit := code
	if code == FORCE:
		unit = __view.units[0].code if __view.small and not __view.units.is_empty() else ""
	weighed.emit(tactics, {} if unit == "" or tactics.get(unit, "") == tactic else {"unit": unit, "tactic": tactic})


## Every regiment takes the tactic of its arm that attacks, or that holds: its commander's own pick
## where that is one, else the first it can take. One with none keeps what it has.
func set_all(stance: String) -> void:
	for unit in __view.units:
		var open := unit.options.filter(func(row: DecisionView.TacticOption) -> bool:
			return row.stance == stance and Msg.is_ok(row.reason))
		if not open.is_empty():
			var own := open.any(func(row: DecisionView.TacticOption) -> bool: return row.tactic == unit.pick)
			__chosen[unit.code] = unit.pick if own else open[0].tactic
	__mark()
	__weigh()


func __word() -> void:
	var d := session.kernel.data
	%Title.text = Words.say(session.kernel.names, "ui.battle.tactics.title", {"place": session.kernel.battles.name_of(__view.battle_id)})
	var hint := __view.hint
	%Hint.visible = hint != null
	if hint != null:
		%Portrait.texture = CharacterPortrait.texture_for(hint.portrait_id)
		%Said.text = Words.say(session.kernel.names, "ui.battle.tactics.hint_%d" % hint.sure,
			{"name": hint.name, "what": Msg.make("battle.tactic.foe." + hint.tactic)})
	%Small.visible = __view.small
	%Small.text = Words.say(session.kernel.names, "ui.battle.tactics.force_note", {"men": __force_men()})
	(%AllAttack.get_parent() as Control).visible = not __view.small
	for row: Node in %Rows.get_children():
		%Rows.remove_child(row)
		row.queue_free()
	__buttons = {}
	%Rows.add_theme_constant_override("separation", 2 if __crowded() else 4)
	for unit in __all_rows():
		%Rows.add_child(__row(unit) if unit.code != FORCE or not __view.small else __named_row(unit))
	__mark()
	__tell()
	__word_foes()


func __crowded() -> bool:
	return __all_rows().size() >= CROWDED_ROWS


func __row(unit: DecisionView.TacticUnit) -> Control:
	var code := unit.code
	var row := HBoxContainer.new()
	row.name = "unit_" + code
	row.add_theme_constant_override("separation", 6)
	var named := VBoxContainer.new()
	named.add_theme_constant_override("separation", 0)
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.name = "Unit"
	label.theme_type_variation = &"CardText"
	label.text = Words.text(session.kernel.names, unit.label)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	named.add_child(label)
	if not __view.small and not unit.foes.is_empty():
		var faces := Label.new()
		faces.name = "Faces"
		faces.theme_type_variation = &"CardHint"
		faces.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		named.add_child(faces)
		if __crowded():
			named.add_theme_constant_override("separation", CROWDED_LINE_GAP)
			label.add_theme_font_size_override("font_size", CROWDED_FONT)
			faces.add_theme_font_size_override("font_size", CROWDED_FONT)
		if unit.foes.size() > 1 and __on_map:
			for part: Label in [label, faces]:
				part.mouse_filter = Control.MOUSE_FILTER_STOP
				part.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				part.gui_input.connect(func(event: InputEvent) -> void:
					var press := event as InputEventMouseButton
					if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
						__aim_at(code))
	row.add_child(named)
	for button in __buttons_of(unit):
		row.add_child(button)
	return row


## A small force's four choices, two and two, each picture with its name beside it.
func __named_row(unit: DecisionView.TacticUnit) -> Control:
	var grid := GridContainer.new()
	grid.name = "unit_" + unit.code
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for button in __buttons_of(unit):
		button.custom_minimum_size.y = 46
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var picture: Control = button.get_node("Picture")
		picture.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE, Control.PRESET_MODE_MINSIZE, 5)
		picture.offset_right = 47
		var named := Label.new()
		named.name = "Named"
		named.theme_type_variation = &"CardText"
		named.text = button.accessibility_name
		named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		named.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		named.mouse_filter = Control.MOUSE_FILTER_IGNORE
		named.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		named.offset_left = 54
		named.offset_right = -6
		button.add_child(named)
		grid.add_child(button)
	return grid


## The buttons of a row, one for each of its tactics.
func __buttons_of(unit: DecisionView.TacticUnit) -> Array[Button]:
	var out: Array[Button] = []
	var code := unit.code
	__buttons[code] = {}
	var group := ButtonGroup.new()
	for option in unit.options:
		var button := __picture_button(option, group)
		var tactic := option.tactic
		button.pressed.connect(func() -> void: __choose(code, tactic))
		button.mouse_entered.connect(__point.bind(code, tactic))
		button.focus_entered.connect(__point.bind(code, tactic))
		button.mouse_exited.connect(__point_away)
		__buttons[code][tactic] = button
		out.append(button)
	return out


func __picture_button(option: DecisionView.TacticOption, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.name = option.tactic
	button.theme_type_variation = &"CardFilter"
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = Vector2(48, CROWDED_HEIGHT if __crowded() else PICTURE_HEIGHT)
	button.disabled = not Msg.is_ok(option.reason)
	button.accessibility_name = Words.say(session.kernel.names, "battle.tactic.name." + option.tactic)
	var picture := TacticPicture.new()
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.name = "Picture"
	picture.show_tactic(session.kernel.data, option.tactic, Color.WHITE)   # __mark inks it
	button.add_child(picture)
	return button


func __choose(code: String, tactic: String) -> void:
	__chosen[code] = tactic
	__told = [code, tactic]
	__mark()
	__tell()
	__weigh()


func __point(code: String, tactic: String) -> void:
	__told = [code, tactic]
	__tell()
	__weigh(code, tactic)


## Pointing at nothing: the lines go back to what the regiment last told of has chosen, or the first that
## has a choice.
func __point_away() -> void:
	if not __told.is_empty():
		__told = [__told[0], __chosen[__told[0]]] if __chosen.has(__told[0]) else __first_told()
	__tell()
	__weigh()


## The chosen tactic of each regiment pressed and in gold, the others pale, one it cannot take faint. A small
## force's choices stand by name: one it can take is as light as any other button's words.
func __mark() -> void:
	for code: String in __buttons:
		for tactic: String in __buttons[code]:
			var button: Button = __buttons[code][tactic]
			var chosen: bool = __chosen.get(code, "") == tactic
			button.set_pressed_no_signal(chosen)
			var named := button.get_node_or_null("Named") as Label
			var ink := get_theme_color("font_color", "CardTitle")
			if button.disabled:
				ink = get_theme_color("font_color", "CardHint") * Color(1, 1, 1, 0.4)
			elif not chosen:
				ink = get_theme_color("font_color", "CardText") * Color(1, 1, 1, 0.7 if named == null else 1.0)
			(button.get_node("Picture") as TacticPicture).set_ink(ink)
			if named != null:
				named.add_theme_color_override("font_color", ink if not button.disabled else Color(ink, 0.6))


## The lines below the rows: the tactic's name, what its men do, its figures, whom it beats and loses
## to, and why it cannot be taken; of a small force's choice the chance that it comes off, in words.
func __tell() -> void:
	if __told.is_empty():
		return
	for unit in __all_rows():
		for option in unit.options:
			if unit.code != __told[0] or option.tactic != __told[1]:
				continue
			var tactic := option.tactic
			%Name.text = Words.say(session.kernel.names, "battle.tactic.name." + tactic)
			BookTerm.mark(%Name, session, "tactic:" + tactic, Words.say(session.kernel.names, "ui.battle.tactics.pick") if unit.pick == tactic else "")
			%About.text = Words.say(session.kernel.names, "battle.tactic.about." + tactic)
			var lines: PackedStringArray = []
			if unit.code != FORCE or option.attack_permille != 1000 or option.defence_permille != 1000:
				lines.append(Words.say(session.kernel.names, "ui.battle.tactics.numbers", {
					"attack_signed": __percent(option.attack_permille), "defence_signed": __percent(option.defence_permille)}))
			if not Msg.is_ok(option.chance):
				lines.append(Words.say(session.kernel.names, "ui.battle.tactics.force_chance", {"chance": option.chance}))
			for side: String in ["strong", "weak"]:
				var against := option.strong if side == "strong" else option.weak
				if not against.is_empty():
					var names := against.map(func(other: String) -> Dictionary: return Msg.make("battle.tactic.name." + other))
					lines.append(Words.say(session.kernel.names, "ui.battle.tactics." + side, {"items": names}))
			if not Msg.is_ok(option.warning):
				lines.append(Words.text(session.kernel.names, option.warning))
			%Figures.text = "\n".join(lines)
			%Figures.visible = not lines.is_empty()
			%Refused.visible = not Msg.is_ok(option.reason)
			%Refused.text = Words.text(session.kernel.names, option.reason) if %Refused.visible else ""


static func __percent(permille: int) -> int:
	return roundi((permille - 1000) / 10.0)
