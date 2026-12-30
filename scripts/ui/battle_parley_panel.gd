class_name BattleParleyPanel
extends Control
## The parley's window (docs/design/BATTLE_PARLEY.md §6): it stands in the lower third of
## the map and leaves the field in view, undimmed. The crown's man is on the left, the
## enemy's on the right; between them what was said and one button per answer. The envoys'
## step comes first: each answer has what follows from it and its price, the customs the law
## settles stand under them, and the talk's result ends in "Go on". Then the champions': a
## button for each man with his odds, the one pointed at told over them with his worst fate and his
## price, and in the window's head the answer that sends nobody, with its own. Last the king's rite:
## each has its gains and its price under it, a barred one says why, and raising a banneret asks which
## man, as the champions are asked for. The last result ends in "To battle". Every effect is shown
## under its reason. What the map acts out, the duel and the rite, is told only when it has been seen
## (show_watching). It asks and shows; the kernel decides.

signal decision_selected(token: String, choice: String)
signal to_battle
## A result is read and the parley goes on: to the champions, the rite, or a field with no battle on it.
signal go_on

const MAX_NAMED := 4  ## more people moved alike than this are counted, not named
const WIDTH := 1120.0  ## the window's, at most: five answers stand side by side in it

## This view's session (Session.of), found as it enters the tree.
var session: Session
var _token := ""
var _battle_id := -1
## The first champion offered: the left column shows him when no other is hovered.
var _first_man: BattleView.Man = null
## What stands over the men while none is pointed at: what is told of the first.
var __called := ""
var _map_rect := Rect2()
## The choice shown last and, once it is answered, its result, as they were handed over:
## their messages not yet worded.
var _asked: DecisionView.Called = null
var _result: BattleView.Duel = null
## The envoys' talk whose result is shown, as the kernel replied it; null for none.
var _talk: BattleNews.Talk = null
## The rite whose result is shown, as the kernel replied it; null for none.
var __rite: BattleNews.Rite = null
## Where the lines stand, a message: the battle is gone once the envoys agree.
var _where: Variant = ""
var __watching := false  ## the outcome is on the map still: the window is folded to one line

func _enter_tree() -> void:
	session = Session.of(self)

func _ready() -> void:
	%ToBattle.pressed.connect(func() -> void: to_battle.emit())
	%GoOn.pressed.connect(func() -> void: go_on.emit())
	# new lines wrap only once laid out: the window is fitted again as its content settles
	%Window.minimum_size_changed.connect(func() -> void: fit_to(_map_rect))

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The open parley, or its result, in the current language.
func reword() -> void:
	if not visible:
		return
	var result := _result
	var talk := _talk
	var rite := __rite
	if __watching:
		show_watching()
		return
	if _asked != null:
		show_parley(_asked)
	if result != null:
		show_result(result)
	elif talk != null:
		show_talk(talk)
	elif rite != null:
		show_rite(rite)

## The token of the parley shown last.
func token() -> String:
	return _token

## The battle of the parley shown last.
func battle_id() -> int:
	return _battle_id

## A line under the answers: why an answer was refused.
func show_status(text: String) -> void:
	%Status.text = text
	%Status.visible = text != ""

## Stands the window in the lower third of `map_rect` (global), centred.
func fit_to(map_rect: Rect2) -> void:
	_map_rect = map_rect
	if map_rect.size == Vector2.ZERO:
		return
	var margin := 16.0
	var map := get_global_transform().affine_inverse() * map_rect   # in this panel's own units
	var window: Control = %Window
	window.size = Vector2(minf(map.size.x - 2.0 * margin, WIDTH), floorf(map.size.y / 3.0) - margin)
	window.position = map.position + Vector2((map.size.x - window.size.x) / 2.0, map.size.y - window.size.y - margin)
	var line: Control = %Watching
	line.reset_size()
	line.position = map.position + Vector2((map.size.x - line.size.x) / 2.0, map.size.y - line.size.y - margin)

## The map acts out what was chosen: the window folds away but for a line that says how to skip it.
func show_watching() -> void:
	__fold(true)
	%WatchingText.text = __say("ui.battle.parley.watching")
	show()

func __fold(on: bool) -> void:
	__watching = on
	%Window.visible = not on
	%Watching.visible = on

## The waiting choice (BattleAnswers.decision for kind "parley").
func show_parley(view: DecisionView.Called) -> void:
	__fold(false)
	var s := session.kernel.state
	_asked = view
	_result = null
	_talk = null
	__rite = null
	_token = view.token
	_battle_id = view.battle_id
	_where = view.place
	if view is DecisionView.Envoys:
		__show_envoys(view)
		return
	if view is DecisionView.Rite:
		__show_rites(view)
		return
	%Title.text = Words.say(session.kernel.names, "ui.battle.parley.title", {"place": _place()})
	BookTerm.mark(%Title, session, "window:champions")
	var enemy := view.enemy
	%Call.text = Words.say(session.kernel.names, "ui.battle.parley.called", {"name": enemy.name, "house": enemy.house}) \
		if enemy != null else Words.say(session.kernel.names, "ui.battle.parley.uncalled")
	_clear_options()
	show_status("")
	%Call.show()
	%Champions.show()
	_first_man = null
	__called = ""
	for option in (view as DecisionView.Parley).options:
		var man := option.man
		var button := __answer_button(option.choice)
		if man == null:
			button.text = Words.say(session.kernel.names, "ui.battle.parley.refuse" if option.choice == "refuse" else "ui.battle.parley.pass")
			%Price.text = __joined(option.price)
			%Decline.add_child(button)
			%Decline.show()
			continue
		button.theme_type_variation = &"CardCommandSmall"
		button.text = Words.say(session.kernel.names, "ui.battle.parley.champion", {"name": man.name, "odds": option.odds_word})
		var told := Words.say(session.kernel.names, "ui.battle.parley.man", {"name": man.name, "house": man.house, "martial": man.martial,
			"boldness": man.boldness, "worst_lower": option.worst})
		if not option.price.is_empty():
			told += " " + __joined(option.price)
		told += " " + __joined(option.stake)   # the man he meets comes last: the rest is of him
		if _first_man == null:   # what is staked stands beside the odds before any man is pointed at
			__called = told
		__add_man(button, man, told)
	__open_choice(enemy)

## A man's button among the men to choose from; pointed at, he is told of over them.
func __add_man(button: Button, man: BattleView.Man, told: String) -> void:
	button.mouse_entered.connect(__point.bind(man, told))
	button.focus_entered.connect(__point.bind(man, told))
	button.mouse_exited.connect(_show_first)
	button.focus_exited.connect(_show_first)
	%Options.add_child(button)
	if _first_man == null:
		_first_man = man

## The step's answers stand: the window opens on them, `enemy` at its right.
func __open_choice(enemy: BattleView.Man) -> void:
	_show_first()
	_show_man(%Theirs, enemy)
	%ToBattle.hide()
	%GoOn.hide()
	show()
	fit_to(_map_rect)

## The envoys' step (BattleEnvoysView.asked): what the enemy opened with, the two sides'
## strength as the king knows it, and the answers side by side, so that all of them are in sight.
func __show_envoys(view: DecisionView.Envoys) -> void:
	%Title.text = Words.say(session.kernel.names, "ui.battle.parley.title_envoys", {"place": _place()})
	BookTerm.mark(%Title, session, "window:envoys")
	%Call.text = " ".join(__each(view.said))
	_clear_options()
	show_status("")
	%Answers.show()
	for option in view.options:
		__add_answer(option)
	%Customs.text = Words.say(session.kernel.names, "ui.battle.agreements", {"agreements": view.customs})
	%Customs.visible = __words(view.customs) != ""
	_first_man = view.crown
	__open_choice(view.enemy)

## The king's rite (BattleRiteView.asked): the rites side by side, the men who may be raised behind
## one button of their own, and in the head the answer that does nothing.
func __show_rites(view: DecisionView.Rite) -> void:
	%Title.text = __say("ui.battle.parley.title_rite", {"place": _place()})
	BookTerm.mark(%Title, session, "window:rite")
	%Call.text = __say("ui.battle.parley.rite_asked")
	_clear_options()
	show_status("")
	%Answers.show()
	var men := view.options.filter(func(o: DecisionView.RiteAnswer) -> bool: return o.man != null)
	if not men.is_empty():
		var raise := Button.new()
		raise.name = "raise"
		raise.theme_type_variation = &"CardCommand"
		raise.text = __say("battle.rite.answer.raise")
		raise.pressed.connect(__show_men.bind(view, men))
		__add_card(raise, [__say("battle.rite.gain.raise_any")])
	for option in view.options:
		if option.man != null:
			continue
		var button := __answer_button(option.choice)
		button.text = __say("battle.rite.answer." + option.choice)
		if option.choice == BattleKingsRite.PASS:
			%Price.text = ""
			%Decline.add_child(button)
			%Decline.show()
			continue
		button.disabled = not Msg.is_ok(option.refused)
		__add_card(button, __each([option.refused] if button.disabled else option.gains + option.price))
	_first_man = view.leader
	__called = ""
	__open_choice(view.enemy)

## The men who may be raised to banneret, the one pointed at told over them, else the first; "Back"
## returns to the rites.
func __show_men(view: DecisionView.Rite, men: Array) -> void:
	_clear_options()
	%Call.text = __say("ui.battle.parley.rite_whom")
	%Champions.show()
	var first: DecisionView.RiteAnswer = men[0]
	__called = __joined(first.gains + first.price)
	_first_man = first.man
	for option: DecisionView.RiteAnswer in men:
		var button := __answer_button(option.choice)
		button.theme_type_variation = &"CardCommandSmall"
		button.text = __words(option.man.name)
		__add_man(button, option.man, __joined(option.gains + option.price))
	var back := Button.new()
	back.name = "back"
	back.theme_type_variation = &"CardCommand"
	back.text = __say("ui.battle.parley.back")
	back.pressed.connect(__show_rites.bind(view))
	%Price.text = ""
	%Decline.add_child(back)
	%Decline.show()
	__open_choice(view.enemy)

## The rite that was done (`rite` of resolve_battle_decision's reply), with everything it moved.
func show_rite(rite: BattleNews.Rite) -> void:
	__fold(false)
	__rite = rite
	var view := session.kernel.battles.rite_result(rite)
	var lines := PackedStringArray([__words(view.said)])
	lines.append_array(__effect_lines(view.effects))
	%Call.text = "\n".join(lines)
	show_status("")
	_clear_options()
	_show_man(%Ours, view.man if view.man != null else view.leader)
	_show_man(%Theirs, null)
	%GoOn.hide()
	%ToBattle.show()
	show()

func __say(key: String, params := {}) -> String:
	return Words.say(session.kernel.names, key, params)

func __words(message: Variant) -> String:
	return Words.text(session.kernel.names, message)

func __each(messages: Array) -> PackedStringArray:
	return PackedStringArray(messages.map(__words))

func __joined(messages: Array) -> String:
	return " ".join(__each(messages))

## How the envoys' talk ended (`talk` of resolve_battle_decision's reply).
func show_talk(talk: BattleNews.Talk) -> void:
	__fold(false)
	_talk = talk
	var view := session.kernel.battles.talk_result(talk)
	var lines := __each(view.said)
	lines.append_array(__effect_lines(view.effects))
	%Call.text = "\n".join(lines)
	show_status("")
	_clear_options()
	_show_man(%Ours, view.crown)
	_show_man(%Theirs, view.enemy)
	%GoOn.show()
	show()

## One of the king's answers to the envoys: its button over what follows from it and its price.
func __add_answer(option: DecisionView.EnvoyAnswer) -> void:
	var button := __answer_button(option.choice)
	button.text = __words(option.label)
	__add_card(button, __each([option.detail] + option.price))

## A button over the lines that say what follows from it, beside the other answers.
func __add_card(button: Button, lines: PackedStringArray) -> void:
	var detail := Label.new()
	detail.theme_type_variation = &"CardText"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.text = "\n".join(lines)
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(button)
	card.add_child(detail)
	%Answers.add_child(card)

## The button that gives the answer `choice`, still blank.
func __answer_button(choice: String) -> Button:
	var button := Button.new()
	button.name = choice.replace(":", "_")
	button.theme_type_variation = &"CardCommand"
	button.pressed.connect(func() -> void: decision_selected.emit(_token, choice))
	return button

## The answer's result: the battle view's duel (BattlePresentation.duel_view), null when none stood.
func show_result(duel: BattleView.Duel) -> void:
	__fold(false)
	var s := session.kernel.state
	_result = duel
	if duel == null:
		duel = BattleView.Duel.new()
	var crown := duel.crown
	var enemy := duel.enemy
	var crown_id := crown.id if crown != null else ""
	var enemy_id := enemy.id if enemy != null else ""
	var lines: PackedStringArray = []
	var crown_side := duel.crown_side
	if duel.winner != "":
		var crown_won := duel.winner == crown_side
		lines.append(Words.say(session.kernel.names, "ui.battle.parley.duel_won", {"character": crown_id if crown_won else enemy_id,
			"character_to": enemy_id if crown_won else crown_id}))
		lines.append_array(__effect_lines(duel.effects.filter(__is_of_winning), false))   # that line is their reason
		if duel.fate == "unhorsed":   # it costs him nothing, so no effect below tells it
			lines.append(Words.say(session.kernel.names, "battle.reason.duel_fate", {"character": enemy_id if crown_won else crown_id,
				"fate": duel.fate}))
	elif duel.refused_by == crown_side and crown_side != "":
		lines.append(Words.say(session.kernel.names, "letter.battle.duel_refused_crown", {"character": enemy_id, "place": _place()}))
	elif duel.refused_by != "":
		lines.append(Words.say(session.kernel.names, "letter.battle.duel_refused_foe", {"character": enemy_id,
			"character_to": crown_id, "place": _place()}))
	else:
		lines.append(Words.say(session.kernel.names, "ui.battle.parley.no_duel"))
	lines.append_array(__effect_lines(duel.effects.filter(func(e: BattleRite.Moved) -> bool:
		return duel.winner == "" or not __is_of_winning(e))))
	%Call.text = "\n".join(lines)
	show_status("")
	_clear_options()
	_show_man(%Ours, crown)
	_show_man(%Theirs, enemy)
	%GoOn.visible = duel.rite_waits
	%ToBattle.visible = not duel.rite_waits
	show()

## Whether `e` came of the duel being won or lost, which the outcome's first line says.
static func __is_of_winning(e: BattleRite.Moved) -> bool:
	return Msg.key_of(e.reason) in ["battle.reason.duel_won", "battle.reason.duel_lost"]

## `effects` under their reasons: each reason once, on a line (none with `reasoned` false: the line above says
## it), and under it what it moved, the regiments and the people who moved alike together.
func __effect_lines(effects: Array[BattleRite.Moved], reasoned := true) -> PackedStringArray:
	var reasons: Array = []
	for e in effects:
		if not reasons.has(e.reason):
			reasons.append(e.reason)
	var out := PackedStringArray()
	for reason: Variant in reasons:
		if reasoned:
			out.append(__words(reason))
		var moved := PackedStringArray()
		for alike: Array[BattleRite.Moved] in __alike(effects.filter(func(e: BattleRite.Moved) -> bool: return e.reason == reason)):
			moved.append(__moved(alike))
		moved = PackedStringArray(Array(moved).filter(func(line: String) -> bool: return line != ""))
		if not moved.is_empty():
			out.append("    " + "   ·   ".join(moved))
	return out

## What moved alike, on one line.
func __moved(alike: Array[BattleRite.Moved]) -> String:
	if alike.size() == 1:
		return _effect_line(alike[0])
	var told := {"n": alike.size(), "delta_signed": alike[0].delta}
	if alike[0].kind == BattleRite.Moved.MORALE:
		return __say("ui.battle.parley.effect_morale_many", told)
	if alike.size() > MAX_NAMED:
		return __say("ui.battle.parley.effect_opinion_count", told)
	told.erase("n")   # they are named, not counted
	told["items"] = alike.map(func(e: BattleRite.Moved) -> Dictionary: return Msg.person(e.who))
	return __say("ui.battle.parley.effect_opinion_many", told)

## `effects` in their order, the regiments whose morale and the people whose opinion moved alike and
## for one reason together.
static func __alike(effects: Array) -> Array:
	var out: Array = []
	for e: BattleRite.Moved in effects:
		var with: Array = out.filter(func(group: Array[BattleRite.Moved]) -> bool:
			return e.kind in [BattleRite.Moved.MORALE, BattleRite.Moved.OPINION] and group[0].kind == e.kind and group[0].delta == e.delta and group[0].reason == e.reason)
		if with.is_empty():
			var group: Array[BattleRite.Moved] = [e]
			out.append(group)
		else:
			with[0].append(e)
	return out

## One effect: whose, what moved and by how much; "" for a fate, which its reason tells whole.
func _effect_line(e: BattleRite.Moved) -> String:
	var p := {"delta_signed": e.delta}
	match e.kind:
		BattleRite.Moved.MORALE:
			p["regiment"] = e.who
			return Words.say(session.kernel.names, "ui.battle.parley.effect_morale", p)
		BattleRite.Moved.OPINION:
			p["character"] = e.who
			return Words.say(session.kernel.names, "ui.battle.parley.effect_opinion", p)
		BattleRite.Moved.PRESTIGE:
			p["character"] = e.who
			return Words.say(session.kernel.names, "ui.battle.parley.effect_prestige", p)
		BattleRite.Moved.GOLD:
			return Words.say(session.kernel.names, "ui.battle.parley.effect_gold", p)
		BattleRite.Moved.LEGITIMACY:
			return Words.say(session.kernel.names, "ui.battle.parley.effect_legitimacy", p)
		BattleRite.Moved.CHURCH:
			return Words.say(session.kernel.names, "ui.battle.parley.effect_church", p)
		BattleRite.Moved.CHIVALRY:
			return Words.say(session.kernel.names, "ui.battle.parley.effect_chivalry", p)
	return ""

func _show_first() -> void:
	__point(_first_man, __called)

## The champion pointed at: his face on the left and what is told of him over the buttons.
func __point(man: BattleView.Man, told: String) -> void:
	_show_man(%Ours, man)
	%Detail.text = told

func _show_man(column: Control, man: BattleView.Man) -> void:
	column.modulate.a = 0.0 if man == null else 1.0
	if man == null:
		return
	(column.get_node("Portrait") as TextureRect).texture = CharacterPortrait.texture_for(man.portrait_id)
	(column.get_node("Name") as Label).text = __words(man.name)

func _clear_options() -> void:
	%Call.show()
	for box: Control in [%Customs, %Answers, %Champions, %Decline]:   # an empty box would still take its gap
		box.hide()
	for row: Node in %Options.get_children() + %Answers.get_children() + %Decline.find_children("*", "Button", false, false):
		row.get_parent().remove_child(row)
		row.queue_free()

func _place() -> String:
	return Words.text(session.kernel.names, _where)
