class_name LedgerType
extends WordedRow
## A kind of thing the LEDGER draws a star for: a row of data/ledger/ledger_object_types.csv.

var type_id := ""
var layer := ""                  ## one of Ledger.__LAYERS
var lenses: Array[String] = []   ## the lenses that show it
var label := ""                  ## the kind, "Manors"
var label_one := ""              ## one of it, "Manor"
var short_name := ""             ## a rule for a star's short name, or ""
var instances := ""              ## the list LedgerResolvers reads its stars from; "" for a pool, one star
var status := ""                 ## one of Ledger.__STATUSES
var milestone := ""              ## the developers' code of the step that builds a planned one; no screen shows it
var cluster := ""
var fold_to := ""                ## the type its stars fold into from afar, or ""
var star := ""                   ## "pool" or "instance"
var hub := false


static func of(line: CsvLine) -> LedgerType:
	var out := LedgerType.new()
	out.type_id = line.text("type_id")
	out.layer = line.text("layer")
	out.lenses = line.parts("lenses")
	out.label = line.text("label")
	out.label_one = line.text("label_one")
	out.short_name = line.text("short_name")
	out.instances = line.text("instances")
	out.status = line.text("status")
	out.milestone = line.text("milestone")
	out.cluster = line.text("cluster")
	out.fold_to = line.text("fold_to")
	out.star = line.text("star")
	out.hub = line.flag("hub")
	return out


## Whether the LEDGER has none of it yet: it stays out of the picture (Ledger._galaxy).
func _planned() -> bool:
	return status == "planned"


func named() -> Variant:
	return said("label", label)


## One of it, "Manor"; the kind's own name where the table gives none.
func one() -> Variant:
	return said("label_one", label_one) if label_one != "" else named()


## What its star's short name keeps of the label (LedgerNames.drawn_name).
func shortened() -> Variant:
	return said("short_name", short_name)


## The type of the star `node_id`: "type:<type>" is a pool's, "<type>:<code>" one thing's; "" for a link.
static func id_of(node_id: String) -> String:
	if node_id.contains("|"):
		return ""
	if node_id.begins_with("type:"):
		return node_id.substr(5)
	return node_id.get_slice(":", 0)


## The type `type_id`, or null for one the table does not name.
static func find(repo: DataRepository, type_id: String) -> LedgerType:
	for r in repo.ledger_types:
		if r.type_id == type_id:
			return r
	return null
