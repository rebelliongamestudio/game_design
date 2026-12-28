class_name CharacterDossier
extends ConversationScene
## Reuse the original character's dossier without starting an audience or moving.
var inspected_id: String = ""

func _ready() -> void:
	dossier = SpeakerDossier.new(self)
	dossier.build()
	%DossierClose.pressed.connect(hide)
	session.on(&"revision", func() -> void:
		if visible:
			dossier.orders.refresh())

## Esc closes the window before it reaches the pause menu (Godot asks the last child first).
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


func show_character(id: String) -> void:
	if session.kernel.state == null or not session.kernel.state.characters.has(id): return
	inspected_id = id
	dossier.show_speaker(id, id)
	__word_title()
	if dossier.tab_index != 0: dossier.select_tab(0)
	show()

## The window's title and its pages in the current language (again on a language change).
func reword() -> void:
	dossier.reword()
	if inspected_id != "" and session.kernel.state != null:
		__word_title()

func __word_title() -> void:
	%AudienceTitle.text = Words.say(session.kernel.data, session.kernel.state, "ui.dossier.title", {"name": Msg.person(inspected_id)})
