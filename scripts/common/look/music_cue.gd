class_name MusicCue
extends RefCounted
## When a part of the score is heard: a row of data/screens/ui/music_cues.csv, whose first line
## says what each column means. MusicScore reads them from the top: the first that holds is played.

const ON_TITLE := "title"
const ON_RESULT := "result"
const ON_DECISION := "decision"
const ON_EVENT := "event"
const ON_ANSWERED := "answered"
const ON_CARD := "card"
const ON_TALK := "talk"
const ON_BATTLE := "battle"
const ON_HAZARD := "hazard"
const ON_SEASON := "season"
const ON_YEAR := "year"
const ON_HEARD := "heard"
const ALWAYS := "always"
const WHENS: Array[String] = [ON_TITLE, ON_RESULT, ON_DECISION, ON_EVENT, ON_ANSWERED, ON_CARD, ON_TALK, ON_BATTLE, ON_HAZARD,
	ON_SEASON, ON_YEAR, ON_HEARD, ALWAYS]

var code := ""
var when := ""             ## one of WHENS
var of_which: Array[String] = []  ## the results, the decisions' kinds, the events, the hazards, the seasons, the years, the scenes or the cards it means
var rank := 0              ## its row: the lower goes before the higher
var fade_in_s := 0.0
var fade_out_s := 0.0
var hush_s := -1.0         ## how fast what was heard before makes room; -1: by its own fade_out_s
var linger_s := 0.0
var plays_out := false
var gives_way_to: Array[String] = []  ## the lower cues that cut it short although it plays out
var pieces: Array[MusicPiece] = []  ## music_pieces.csv, in its order; none: a silence


static func of(line: CsvLine) -> MusicCue:
	var out := MusicCue.new()
	out.code = line.text("cue")
	out.when = line.text("when")
	if not out.when in WHENS:
		line.wrong("when", "\"%s\" is none of %s" % [out.when, ", ".join(WHENS)])
	out.of_which = line.parts("of")
	out.fade_in_s = line.number("fade_in_s")
	out.fade_out_s = line.number("fade_out_s")
	if line.text("hush_s") != "":
		out.hush_s = line.number("hush_s")
	out.linger_s = line.number("linger_s")
	out.plays_out = line.flag("plays_out")
	out.gives_way_to = line.parts("gives_way_to")
	return out
