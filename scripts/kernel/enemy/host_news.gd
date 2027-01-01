class_name HostNews
extends StateRecord
## Something a host of the enemy's did, or that is learnt of its food, told on the bus (HostTold). By itself: it
## crossed the border.
## The save calls the kind `type`.

const _ADVANCE := "host_advance"
const TURN := "host_mode"
const FOOD := "host_food"


var kind := ""
var host := ""
var day := 0


## As the save and the day's journal keep it.
func to_dict() -> Dictionary:
	var row := super()
	row["type"] = row["kind"]
	row.erase("kind")
	return row


## Takes the fields of the saved row `d`.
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


## A piece of news of the kind `p_kind` about `p_host`; its own fields are the caller's to fill in.
static func of(p_kind: String, p_host: String, p_day: int) -> HostNews:
	var news := of_kind(p_kind)
	news.host = p_host
	news.day = p_day
	return news


## The news of the saved `rows`, in their order.
static func of_rows(rows: Array) -> Array[HostNews]:
	var out: Array[HostNews] = []
	for row: Dictionary in rows:
		var news := of_kind(String(row.get("type", "")))
		news.read(row)
		out.append(news)
	return out


## It turned to something else (HostIntent).
class Turn:
	extends HostNews
	## The causes that are noted: what the king knows already, for he was there.
	const TERMS := "terms"         ## its commander agreed to it (BattleEnvoys)
	const WAR_OVER := "war_over"   ## the revolt is over (Revolts._end)

	var mode := ""
	var why := ""
	@export_group(_UNLESS_AT_REST)
	var left := ""   ## the town it goes on from, a garrison in it; "" for none
	var cause := ""  ## one of those above, "" for any other


## News of its food (EnemyFood).
class Food:
	extends HostNews
	var news := ""   ## how it stands, or its road: cut, open
	@export_group(_UNLESS_AT_REST)
	var by := ""     ## the regiment that cut the road
