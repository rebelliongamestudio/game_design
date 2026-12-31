class_name BookEntry
extends WordedRow
## An entry of THE BOOKS, the game's reference: a row of data/screens/ui/book_entries.csv, with the
## figures its text names (book_figures.csv). The entries stand in the file's order.

const SECTIONS: Array[String] = ["battle", "arms", "laws", "learning", "manor", "customs"]
## The books of the realm a quotation can come from.
const BOOKS: Array[String] = ["armoury", "steward", "monastery", "soldier", "court"]

var code := ""
var section := ""          ## one of SECTIONS
var picture := ""          ## "<table>:<key>" of the art it wears, or "" (BooksScreen)
var title := ""
var rule := ""             ## what it means for the player
var lines := ""            ## its figures, a line each, split by "|"
var quote := ""            ## what somebody of the realm wrote of it, or ""
var quoted_from := ""      ## one of BOOKS
var history := ""          ## what is true of our own Middle Ages, or ""
var history_source := ""   ## where that was read; never shown
var see: Array[String] = []             ## the entries it points at
var figures: Array[BookFigure] = []


static func of(line: CsvLine) -> BookEntry:
	var out := BookEntry.new()
	out.code = line.text("code")
	out.section = line.text("section")
	out.picture = line.text("picture")
	out.title = line.text("title")
	out.rule = line.text("rule")
	out.lines = line.text("lines")
	out.quote = line.text("quote")
	out.quoted_from = line.text("quoted_from")
	out.history = line.text("history")
	out.history_source = line.text("history_source")
	out.see = line.parts("see")
	if not out.section in SECTIONS:
		line.wrong("section", "\"%s\" is no section" % out.section)
	if out.quote != "" and not out.quoted_from in BOOKS:
		line.wrong("quoted_from", "\"%s\" is no book" % out.quoted_from)
	return out


## The entry `code`, or null.
static func by_code(code: String) -> BookEntry:
	for entry in LookTables.all().book_entries:
		if entry.code == code:
			return entry
	return null


## The text of `column` as a message, with the figures as the rules' tables hold them now.
func told(repo: DataRepository, column: String) -> Variant:
	var params := {}
	for figure in figures:
		var value: Variant = figure.shown(repo)
		# goods stay numbers: Words writes their carts
		var plain := not (figure.name.ends_with("_signed") or figure.name.ends_with("_tenths")
			or figure.name.ends_with("_carts") or figure.name.ends_with("_civil_cost") or figure.name.ends_with("_strategic_cost"))
		params[figure.name] = Msg.grouped(value) if plain and value is int and value >= 1000 else value
	return said(column, get(column), params)
