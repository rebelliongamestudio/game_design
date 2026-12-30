class_name MirroredTable
extends RefCounted
## A table whose player text the translation table mirrors: a row of data/words/words.csv
## (I18N.md §4, "Data"). Whoever holds the table's rows has them keyed as they are read: DataRepository,
## LookTables for the screens'.

var table := ""                  ## the table's name; a map pack's is "<domain>/<area>"
var field := ""                  ## the member of its holder with its rows, a list or a dictionary by code
var key: Array[String] = []      ## the columns its rows' keys are made of; "#" counts the rows alike
var columns: Array[String] = []  ## the columns mirrored whole
var prefix := ""                 ## what every key of it begins with
var ops := ""                    ## the column of effect ops whose reasons are mirrored; "" for none


static func of(line: CsvLine) -> MirroredTable:
	var out := MirroredTable.new()
	out.table = line.text("table")
	out.field = line.text("field")
	out.key = line.parts("key")
	out.columns = line.parts("columns")
	out.prefix = line.text("prefix")
	out.ops = line.text("ops")
	return out


## Whether a map pack holds it, not the game's own tables under data/.
func of_a_pack() -> bool:
	return table.contains("/")


## Whether it is a table the screens alone read, which LookTables holds.
func of_the_screens() -> bool:
	return not of_a_pack() and DataCsv.is_of_the_screens("res://data", table)


## The manifest's rows; none, with DataRepository.last_error, when it cannot be read.
static func all(dir: String) -> Array[MirroredTable]:
	var out: Array[MirroredTable] = []
	if not DataCsv.read_lines(DataCsv.table_path(dir, "words"), func(line: CsvLine) -> void: out.append(MirroredTable.of(line))):
		out.clear()
	return out


## Its rows in `holder`; null when that has no such member.
func rows_in(holder: Object) -> Variant:
	var held: Variant = holder.get(field)
	return (held as Dictionary).values() if held is Dictionary else held


## Gives each of its rows in `holder`, a WordedRow, its line's key: the prefix, then each key column's
## value in lower case ("any" when empty); `#` is the row's count among the rows before it with the same
## values. A cell is that key + "." + column (WordedRow.said). tools/words/data_words.py writes the same
## keys into locale/en.po. False with DataRepository.last_error when `holder` has no such rows or a row
## no such column.
func key_rows(holder: Object) -> bool:
	var rows: Variant = rows_in(holder)
	if not (rows is Array):
		DataRepository.last_error = "words.csv: %s is not a member holding rows" % field
		return false
	var seen := {}
	for row: WordedRow in rows:
		var parts: Array = [prefix]
		for col in key:
			if col == "#":
				var so_far := ".".join(parts)
				parts.append(str(int(seen.get(so_far, 0))))
				seen[so_far] = int(seen.get(so_far, 0)) + 1
			elif not col in row:
				DataRepository.last_error = "words.csv: %s has no column %s" % [table, col]
				return false
			else:
				parts.append(__part(str(row.get(col))))
		row.words_key = ".".join(parts)
	return true


## A key column's value as a part of a line's key: lower case, every other
## character than a-z, 0-9 and _ as _, "any" when empty.
static func __part(value: String) -> String:
	if value == "":
		return "any"
	var out := ""
	for ch: String in value.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" else "_"
	return out
