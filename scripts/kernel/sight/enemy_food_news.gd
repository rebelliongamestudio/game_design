class_name EnemyFoodNews
extends StateRecord
## What the crown was last told of an enemy host's food, never the truth (EnemyHost, HostRoad): a row of
## SightData.enemy_food_news, one a host, in the order in which they were first heard of. A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4). A newer row takes an older one's place whole: EnemyFood writes them.

const ALWAYS: Array[String] = ["host", "day", "source", "word", "x_m", "y_m"]
const SOMETIMES: Array[String] = ["town"]

var host := ""
## The absolute day of the news, and who brought it (Sighting.SEEN or Sighting.SPY).
var day := 0
var source := ""
## How well it is fed: EnemyFood._AMPLE, TIGHT or STARVING.
var word := ""
## Where the host's wagons went to that day, whole metres.
var x_m := 0
var y_m := 0
## The town it had taken and was fed through, "" for none.
var town := ""


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


static func _make(of_host: String, on_day: int, from: String, food: String, at: Vector2i, through: String) -> EnemyFoodNews:
	var news := EnemyFoodNews.new()
	news.host = of_host
	news.day = on_day
	news.source = from
	news.word = food
	news.x_m = at.x
	news.y_m = at.y
	news.town = through
	return news
