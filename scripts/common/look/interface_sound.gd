class_name InterfaceSound
extends RefCounted
## One kind of the interface's sounds: a row of data/screens/ui/interface_sounds.csv, whose first
## line says what each column means.

const FOLDER := "res://assets/audio/ui/"

var kind := ""
var takes: Array[String] = []  ## their paths in the project
var volume_db := 0.0
var priority := 0


static func of(line: CsvLine) -> InterfaceSound:
	var out := InterfaceSound.new()
	out.kind = line.text("kind")
	for file: String in line.parts("takes"):
		out.takes.append(FOLDER + file)
	out.volume_db = line.number("volume_db")
	out.priority = line.whole("priority")
	return out
