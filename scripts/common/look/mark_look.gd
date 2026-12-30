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


## The marks drawn on `layer` ("" for both), in code order: a mark as WarMarks.all has it, with its `glyph` and `layer`.
static func inked(repo: DataRepository, layer: String) -> Array:
	var out: Array = []
	var looks := LookTables.all().war_mark_looks
	for m: Dictionary in WarMarks.all(repo):
		var look: MarkLook = looks.get(m["type"])
		if look != null and layer in ["", look.layer]:
			out.append(m.merged({"glyph": look.glyph, "layer": look.layer}))
	return out
