class_name MarkLook
extends RefCounted
## How the WAR ROOM draws a kind of mark (WarMarks): a row of data/screens/war_room/war_mark_looks.csv.

var type := ""    ## the kind's (MarkKind)
var glyph := ""   ## one of WarMarkGlyph.GLYPHS
var layer := ""   ## "sheet", with the ink, or "fine", with the fine print


static func of(line: CsvLine) -> MarkLook:
	var out := MarkLook.new()
	out.type = line.text("type")
	out.glyph = line.text("glyph")
	out.layer = line.text("layer")
	return out


## A mark and how it is drawn.
class Inked:
	extends RefCounted
	var mark: WarMarks.Mark
	var look: MarkLook

	func _init(p_mark: WarMarks.Mark, p_look: MarkLook) -> void:
		mark = p_mark
		look = p_look


## The marks drawn on `layer` ("" for both), in code order.
static func inked(repo: DataRepository, layer: String) -> Array[Inked]:
	var out: Array[Inked] = []
	var looks := LookTables.all().war_mark_looks
	for m in WarMarks.all(repo):
		var look: MarkLook = looks.get(m.type)
		if look != null and layer in ["", look.layer]:
			out.append(Inked.new(m, look))
	return out
