class_name HostNews
extends WarNews
## Something a host of the enemy's did, or that is learnt of its food: in the hosts' list of the day
## (DayJournal.host_events), and what a siege brought in the sieges' (WarNews). By itself: it crossed the border.
## The save calls the kind `type`.

const ADVANCE := "host_advance"
const TURN := "host_mode"
const FOOD := "host_food"

const ALWAYS: Array[String] = ["kind", "host", "day"]

var kind := ""
var host := ""
var day := 0


func _always() -> Array[String]:
	return ALWAYS


func to_dict() -> Dictionary:
	var row := super()
	row["type"] = row["kind"]
	row.erase("kind")
	return row


func read(d: Dictionary) -> void:
	var row := d.duplicate()
	row["kind"] = d.get("type", "")
	row.erase("type")
	super(row)


func _as_saved(row: Dictionary) -> StateRecord:
	return of_kind(String(row.get("type", "")))


## A new one of `p_kind`, of the kind's class.
static func of_kind(p_kind: String) -> HostNews:
	var news: HostNews = Turn.new() if p_kind == TURN else Food.new() if p_kind == FOOD else HostNews.new()
	news.kind = p_kind
	return news


static func of(p_kind: String, p_host: String, p_day: int) -> HostNews:
	var news := of_kind(p_kind)
	news.host = p_host
	news.day = p_day
	return news


static func of_rows(rows: Array) -> Array[HostNews]:
	var out: Array[HostNews] = []
	for row: Dictionary in rows:
		var news := of_kind(String(row.get("type", "")))
		news.read(row)
		out.append(news)
	return out


## What the hosts did among `news`.
static func among(news: Array[WarNews]) -> Array[HostNews]:
	var out: Array[HostNews] = []
	for one in news:
		if one is HostNews:
			out.append(one)
	return out


static func copy_of(news: Array[HostNews]) -> Array[HostNews]:
	var out: Array[HostNews] = []
	for one in news:
		out.append(one.clone() as HostNews)
	return out


## It turned to something else (HostMind.set_mode).
class Turn:
	extends HostNews
	const __ALWAYS: Array[String] = ["kind", "host", "day", "mode", "why"]
	const __SOMETIMES: Array[String] = ["left"]
	var mode := ""
	var why := ""
	var left := ""   ## the town it goes on from, a garrison in it; "" for none

	func _always() -> Array[String]:
		return __ALWAYS

	func _sometimes() -> Array[String]:
		return __SOMETIMES


## News of its food (EnemyFood).
class Food:
	extends HostNews
	const __ALWAYS: Array[String] = ["kind", "host", "day", "news"]
	const __SOMETIMES: Array[String] = ["by"]
	var news := ""   ## how it stands, or its road: cut, open
	var by := ""     ## the regiment that cut the road

	func _always() -> Array[String]:
		return __ALWAYS

	func _sometimes() -> Array[String]:
		return __SOMETIMES
