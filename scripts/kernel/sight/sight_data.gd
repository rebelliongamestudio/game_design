class_name SightData
extends SubjectData
## What the crown knows of the enemy. How it comes to know it, and what follows: Sight, EnemyFood.

## What the crown last knew of the enemy's men: a foe unit's code, or Sighting.HOST_KEY + a host's code for the
## border rumour.
var sightings: Dictionary[String, Sighting] = {}
## A foe unit's code -> when it was last touched and last in the scouts' sight (Sight.scout_day).
var scout_log: Dictionary[String, ScoutedOn] = {}
@export_group(_UNLESS_AT_REST)
## What the crown was last told of each enemy host's food (EnemyFood), in the order in which they were first heard of.
var enemy_food_news: Array[EnemyFoodNews] = []


## Puts `ghost` under `key` unless the one there is newer, or as new and of a better source
## (Sighting.beats). Returns whether it did.
func see(key: String, ghost: Sighting) -> bool:
	if sightings.has(key) and not ghost.beats(sightings[key]):
		return false
	_put(sightings, key, ghost)
	return true


## The sighting under `key` is struck.
func forget_sighting(key: String) -> void:
	_drop(sightings, key)


## The entry of `foe` in the scouts' log, to be written; made with the first.
func scouted(foe: String) -> ScoutedOn:
	if not scout_log.has(foe):
		_put(scout_log, foe, ScoutedOn.new())
	return _edit(scout_log, foe) as ScoutedOn


## The scouts' entry of `foe` is struck.
func forget_scouted(foe: String) -> void:
	_drop(scout_log, foe)


## What was last told of the food of `host`, null for nothing.
func food_of(host: String) -> EnemyFoodNews:
	var at := __food_at(host)
	return enemy_food_news[at] if at >= 0 else null


## `news` in the place of what was told of its host before, or at the end.
func hear_of_food(news: EnemyFoodNews) -> void:
	var at := __food_at(news.host)
	if at < 0:
		_add(enemy_food_news, news)
	else:
		_put_at(enemy_food_news, at, news)


## Keeps the news of a host's food for which `stands` says so.
func keep_food_news(stands: Callable) -> void:
	var kept := enemy_food_news.filter(stands)
	if kept.size() < enemy_food_news.size():
		touch()
		enemy_food_news.assign(kept)


func __food_at(host: String) -> int:
	return enemy_food_news.find_custom(func(news: EnemyFoodNews) -> bool: return news.host == host)
