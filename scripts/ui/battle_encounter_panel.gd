class_name BattleEncounterPanel
extends Control

signal decision_selected(token: String, choice: String)
signal deployment_requested

@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _continue: Button = %Continue
var _token := ""
var _map_rect := Rect2()
## This view's session (Session.of), found as it enters the tree.
var session: Session
## What `open` was last asked for, to word it again.
var _decision: DecisionView = null

func _enter_tree() -> void:
	session = Session.of(self)

func _ready() -> void:
	_continue.pressed.connect(func() -> void: decision_selected.emit(_token, "continue"))
	%Deploy.pressed.connect(func() -> void: deployment_requested.emit())
	%Center.minimum_size_changed.connect(_fit_center)

## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		reword()

## The open encounter in the current language.
func reword() -> void:
	if visible and _decision != null:
		open(_decision)

func open(decision: DecisionView) -> void:
	_decision = decision
	var contact := session.kernel.battles.contact(decision.battle_id)
	if contact == null:
		hide()
		return
	var own: Array[String] = []
	var enemy: Array[String] = []
	var own_realms: Array[String] = []
	var enemy_realms: Array[String] = []
	for code in contact.att + contact.def:
		var brief: Dictionary = Words.worded(session.kernel.names, session.kernel.war_room.brief_of(code))
		var rows: Array = brief.get("rows", [])
		var strength := Words.text(session.kernel.names, rows[0]["text"]) if not rows.is_empty() else Words.say(session.kernel.names, "ui.battle.strength_unknown")
		var line := "%s — %s" % [String(brief.get("title", Words.say(session.kernel.names, "ui.battle.troops"))), strength]
		var ours := session.kernel.units.is_ours(code)
		(own if ours else enemy).append(line)
		var realm := Words.realm_name(session.kernel.names, session.kernel.units.realm_of(code))
		var realms := own_realms if ours else enemy_realms
		if not realm in realms:
			realms.append(realm)
	%OwnHeading.text = Words.say(session.kernel.names, "ui.battle.contact_ours", {"items": own_realms})
	%EnemyHeading.text = Words.say(session.kernel.names, "ui.battle.contact_theirs", {"items": enemy_realms})
	%Notice.text = Words.say(session.kernel.names, "ui.battle.contact_we_attack" if contact.ours_attack \
		else "ui.battle.contact_they_attack", {"items": enemy_realms})
	var storm := decision as DecisionView.Encounter
	if storm != null and not Msg.is_blank(storm.storm):
		%Notice.text = Words.text(session.kernel.names, storm.storm)
		if not Msg.is_blank(storm.odds):
			%Notice.text += "\n" + Words.text(session.kernel.names, storm.odds)
	%OwnForces.text = "\n".join(own)
	%EnemyForces.text = "\n".join(enemy)
	show_decision(decision, Words.text(session.kernel.names, contact.place), contact.agreements)

func center_on(map_rect: Rect2) -> void:
	_map_rect = map_rect
	_fit_center()

func _fit_center() -> void:
	if _map_rect.size == Vector2.ZERO:
		return
	%Center.position = _map_rect.position - global_position
	%Center.size = _map_rect.size

func show_decision(decision: DecisionView, place: String, agreements: Variant = "") -> void:
	_token = decision.token
	var storm := decision as DecisionView.Encounter
	_title.text = Words.say(null, "ui.battle.storm_of" if storm != null and not Msg.is_blank(storm.storm) \
		else "ui.battle.contact_at", {"place": place})
	_summary.text = ""
	if not Msg.is_blank(agreements):
		_summary.text = Words.say(null, "ui.battle.agreements", {"agreements": agreements})
	show()
