class_name WarNews
extends StateRecord
## Something the war brought on a day. Its classes are BattleNews and SiegeNews; the sieges' day
## (DayJournal.sieges) holds both and what its hosts did, in the order it came. A saved row says by its keys
## whose it is.


func _always() -> Array[String]:
	return []


func _as_saved(row: Dictionary) -> StateRecord:
	if row.has("type"):
		return HostTold.new()
	if String(row.get("kind", "")) == BattleNews.END:
		return BattleNews.of_kind(BattleNews.END)
	return SiegeNews.of_kind(String(row.get("kind", "")))


## The news saved `rows` hold, each of its own class.
static func of_saved(rows: Array) -> Array[WarNews]:
	var out: Array[WarNews] = []
	for row: Dictionary in rows:
		var news := WarNews.new()._as_saved(row) as WarNews
		news.read(row)
		out.append(news)
	return out


## Copies of `news`: neither list sees what is written in the other.
static func copies_of(news: Array[WarNews]) -> Array[WarNews]:
	var out: Array[WarNews] = []
	for one in news:
		out.append(one.clone() as WarNews)
	return out


## What a host did in the sieges' day, as the row the hosts' own list has of it (HostMind.set_mode).
class HostTold:
	extends WarNews
	const ALWAYS: Array[String] = ["row"]
	var row: Dictionary = {}

	func _always() -> Array[String]:
		return ALWAYS

	func _as_saved(_row: Dictionary) -> StateRecord:
		return self

	func to_dict() -> Dictionary:
		return row.duplicate(true)

	func read(d: Dictionary) -> void:
		row = d.duplicate(true)

	static func of_rows(rows: Array) -> Array[HostTold]:
		var out: Array[HostTold] = []
		for one: Dictionary in rows:
			var told := HostTold.new()
			told.read(one)
			out.append(told)
		return out

	## The rows of what the hosts did among `news`.
	static func rows_in(news: Array[WarNews]) -> Array:
		var out: Array = []
		for one in news:
			if one is HostTold:
				out.append(one.to_dict())
		return out
