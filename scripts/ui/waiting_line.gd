class_name WaitingLine
extends Control
## One line over an open page while the clock stands for a scene or a battle's question that waits behind it
## (ShellDay.bring_story): who or which battle waits, and that the page must be closed. It takes no click.

var __said := Msg.ok()


## Shows `said`; Msg.ok() takes the line away.
func say(said: Dictionary) -> void:
	visible = not Msg.is_ok(said)
	if said == __said:
		return
	__said = said
	__reword()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__reword()


func __reword() -> void:
	var session := Session.of(self)
	(%Line as Label).text = Words.text(session.kernel.names, __said)
