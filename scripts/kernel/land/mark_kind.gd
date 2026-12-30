class_name MarkKind
extends WordedRow
## A kind of place of the pack's map that the WAR ROOM knows: a row of data/army/war_marks.csv. How it is
## drawn is the screens' (MarkLook).

var type := ""    ## of the pack's marker
var note := ""


static func of(line: CsvLine) -> MarkKind:
	var out := MarkKind.new()
	out.type = line.text("type")
	out.note = line.text("note")
	return out


func noted() -> Variant:
	return said("note", note)
