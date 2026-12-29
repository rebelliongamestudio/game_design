class_name RaidNews
extends WarNews
## Something that happened in the raids of the enemy's hosts (RaidSystem.settle_day).

const BEGIN := "raid_begin"
const DAY := "raid_day"
const SPOILS := "raid_spoils"

var kind := ""
var host := ""
var day := 0


func _as_saved(row: Dictionary) -> StateRecord:
	return of_kind(String(row.get("kind", "")))


## A new one of `p_kind`, of the kind's class.
static func of_kind(p_kind: String) -> RaidNews:
	var news: RaidNews
	match p_kind:
		BEGIN: news = Begun.new()
		DAY: news = Taken.new()
		SPOILS: news = Spoils.new()
		_: news = RaidNews.new()
	news.kind = p_kind
	return news


static func of(p_kind: String, p_host: String, p_day: int) -> RaidNews:
	var news := of_kind(p_kind)
	news.host = p_host
	news.day = p_day
	return news


static func of_rows(rows: Array) -> Array[RaidNews]:
	var out: Array[RaidNews] = []
	for row: Dictionary in rows:
		var news := of_kind(String(row.get("kind", "")))
		news.read(row)
		out.append(news)
	return out


## A host begins to raid a manor.
class Begun:
	extends RaidNews
	var cell := -1
	var place: Variant = ""   ## its name, a message
	## Whole metres.
	var place_x_m := 0
	var place_y_m := 0


## What it took of the manor in a day.
class Taken:
	extends RaidNews
	var cell := -1
	var worth := 0     ## in gold, of all it took; the save calls it `take`
	var food := 0      ## units its columns loaded
	var plunder := 0   ## what it carries by now
	var debit := 0     ## gold that `purse` lost
	var purse := ""

	func to_dict() -> Dictionary:
		var row := super()
		row["take"] = row["worth"]
		row.erase("worth")
		return row

	func read(d: Dictionary) -> void:
		var row := d.duplicate()
		row["worth"] = d.get("take", 0)
		row.erase("take")
		super(row)


## The crown beat it and has a part of its plunder back.
class Spoils:
	extends RaidNews
	var battle_id := -1
	var spoils := 0
	var plunder := 0   ## what it carried
	var place: Variant = ""
	var place_x_m := 0
	var place_y_m := 0
