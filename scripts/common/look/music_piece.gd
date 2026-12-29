class_name MusicPiece
extends RefCounted
## One piece of the score: a row of data/screens/ui/music_pieces.csv.

const FOLDER := "res://assets/audio/music/"

var file := ""        ## its path in the project
var volume_db := 0.0
var gap_s := 0.0      ## the silence after it
var loops := false    ## it goes on without an end
var loop_from_s := 0.0  ## the second of itself that one that loops comes back to


static func of(line: CsvLine) -> MusicPiece:
	var out := MusicPiece.new()
	out.file = FOLDER + line.text("file")
	out.volume_db = line.number("volume_db")
	out.gap_s = line.number("gap_s")
	out.loops = line.text("loop_from_s") != ""
	if out.loops:
		out.loop_from_s = line.number("loop_from_s")
	return out
