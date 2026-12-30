class_name LedgerLens
extends WordedRow
## A way to look at the LEDGER: a row of data/screens/ledger/ledger_lenses.csv.

var lens := ""
var label := ""


static func of(line: CsvLine) -> LedgerLens:
	var out := LedgerLens.new()
	out.lens = line.text("lens")
	out.label = line.text("label")
	return out


func named() -> Variant:
	return said("label", label)


## The lenses and colours that the LEDGER's rows in `repo` name and the screens have not; none when all is well.
static func misnamed(repo: DataRepository) -> Array[String]:
	var errors: Array[String] = []
	var lenses := LookTables.all().ledger_lenses.map(func(one: LedgerLens) -> String: return one.lens)
	var shown_by := {}
	for r in repo.ledger_types:
		shown_by[r.type_id] = r.lenses
	for r in repo.ledger_links:
		shown_by[r.link_id] = r.lenses
	for id: String in shown_by:
		for one: String in shown_by[id]:
			if not one in lenses:
				errors.append("%s: unknown lens %s" % [id, one])
	for c in repo.ledger_clusters:
		if not LookTables.all().ledger_palette.has(c.colour):
			errors.append("cluster %s: unknown colour %s" % [c.cluster, c.colour])
		if not c.lens in lenses:
			errors.append("cluster %s: unknown lens %s" % [c.cluster, c.lens])
	return errors
