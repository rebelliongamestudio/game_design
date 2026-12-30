class_name RegimentNews
extends StateRecord
## What the Marshal hears of a regiment in a day: its food (SupplyLines, TownsOnTheWay), its deserters and its
## plunder (ArmyConduct). In the day's lists DayJournal.supply and conduct; ArmyLetters writes it to the king. By
## itself: so many of its men are gone that it is news again. The save calls the kind `type`.

const LOW := "low"
const EMPTY := "empty"
const OPENED := "opened"
const RESTORED := "restored"
const CANCELLED := "cancelled"
const ORDER_LOST := "order_lost"
const ORDER_VOID := "order_void"
const FRONT := "front"
const FRONT_CLEARED := "front_cleared"
const SET_OUT := "set_out"
const TOWN_LOW := "town_low"
const TOWN_DRY := "town_dry"
const CUT := "cut"
const FED := "fed_on_way"  ## the map shows it, no letter tells it
const UNLAWFUL := "forage_unlawful"
const INCIDENT := "forage_incident"
const HAVOC := "forage_havoc"
const BARE := "stripped_bare"
const DESERTING := "deserting"
const DESERTING_BIG := "deserting_big"

var kind := ""
var regiment := ""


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
static func of_kind(p_kind: String) -> RegimentNews:
	var news: RegimentNews
	match p_kind:
		LOW, EMPTY, OPENED, RESTORED, CANCELLED, ORDER_LOST, FRONT, FRONT_CLEARED: news = Supply.new()
		SET_OUT, TOWN_LOW: news = Lasts.new()
		CUT: news = Cut.new()
		ORDER_VOID: news = Void.new()
		TOWN_DRY: news = Dry.new()
		FED: news = Fed.new()
		HAVOC, BARE: news = Conduct.new()
		UNLAWFUL, INCIDENT: news = Plunder.new()
		DESERTING: news = Deserted.new()
		_: news = RegimentNews.new()
	news.kind = p_kind
	return news


static func of(p_kind: String, p_regiment: String) -> RegimentNews:
	var news := of_kind(p_kind)
	news.regiment = p_regiment
	return news


static func of_supply(p_kind: String, p_regiment: String, p_town: String) -> Supply:
	var news: Supply = of(p_kind, p_regiment)
	news.town = p_town
	return news


static func of_conduct(p_kind: String, p_regiment: String, p_province: String) -> Conduct:
	var news: Conduct = of(p_kind, p_regiment)
	news.province = p_province
	return news


static func of_rows(rows: Array) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	StateRecord.load_list(rows, out)
	return out


## Copies of `news`: neither list sees what is written in the other.
static func copies_of(news: Array[RegimentNews]) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	for one in news:
		out.append(one.clone() as RegimentNews)
	return out


## Of its food, and of the town that feeds it, "" where none does.
class Supply:
	extends RegimentNews
	var town := ""


## So many days: the wagons' from the town, or those the town can feed it yet.
class Lasts:
	extends Supply
	var days := 0


## An enemy stands on the road.
class Cut:
	extends Supply
	var by := ""   ## his realm, or his host
	@export_group(UNLESS_AT_REST)
	## Where, in whole metres.
	var place_x_m := 0
	var place_y_m := 0
	var host := ""   ## the besieger's, where a siege cuts it

	func at() -> Vector2i:
		return Vector2i(place_x_m, place_y_m)


## An order to draw on `town` came too late: it goes on drawing on `from`.
class Void:
	extends Supply
	var from := ""


## Its town's stores are empty: the depot feeds it, or the realm's other towns do.
class Dry:
	extends Supply
	var depot := ""
	var realm := false


## A town on its way gave it food.
class Fed:
	extends Supply
	var units := 0


## What it did to a province it stood in.
class Conduct:
	extends RegimentNews
	var province := ""


class Plunder:
	extends Conduct
	var kingdom := ""
	var legitimacy := 0   ## what the crown's name fell by for it


class Deserted:
	extends RegimentNews
	var lost := 0
