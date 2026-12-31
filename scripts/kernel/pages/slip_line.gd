class_name SlipLine
extends RefCounted
## A line of a slip the WAR ROOM lays by the pointer (WarGround, WarPieceSlip): what it says, a text or a message, and
## how it is set.

var text: Variant = ""
var kind := "line"   ## "title", "sub", "rubric" or "line"; "rule" is a stroke with no text


func _init(p_text: Variant, p_kind := "line") -> void:
	text = p_text
	kind = p_kind


static func rule() -> SlipLine:
	return SlipLine.new("", "rule")
