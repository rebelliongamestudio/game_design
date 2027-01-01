class_name CourierKind
extends RefCounted
## A kind of rider: a row of data/intel/courier_kinds.csv.

## The kinds the kernel itself sends.
const ORDINARY := "ordinary"
const _SECRET := "secret"
const SPY := "spy"
const _KING_REPORT := "king_report"

var kind := ""
var speed_permille := 1000   ## of courier_base_km_per_day
var fee_gold := 0
var offered := false         ## the crown can choose it


## A row of the table of couriers.
static func of(line: CsvLine) -> CourierKind:
	var out := CourierKind.new()
	out.kind = line.text("kind")
	out.speed_permille = line.whole("speed_permille")
	out.fee_gold = line.whole("fee_gold")
	out.offered = line.flag("offered")
	return out


## A kind's row; one the table lacks is a blank one: the ordinary pace, no fee.
static func _find(repo: DataRepository, kind: String) -> CourierKind:
	var known: CourierKind = repo.courier_kinds.get(kind)
	return known if known != null else CourierKind.new()


## What a rider of `kind` costs in gold.
static func fee_of(repo: DataRepository, kind: String) -> int:
	return _find(repo, kind).fee_gold
