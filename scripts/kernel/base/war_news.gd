class_name WarNews
extends StateRecord
## Something the war brought on a day. Its classes are BattleNews, SiegeNews and HostNews; the sieges' day
## (DayJournal.sieges) holds all three, in the order it came. A saved row says by its keys
## whose it is.


func _always() -> Array[String]:
	return []


func _as_saved(row: Dictionary) -> StateRecord:
	if row.has("type"):
		return HostNews.of_kind(String(row["type"]))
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
