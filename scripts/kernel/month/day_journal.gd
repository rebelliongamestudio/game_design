class_name DayJournal
extends StateRecord
## What happened in a day, by the phase that wrote it: a part of the day under way
## (DayResolution), and the news of one that ended (TickEngine.Day). A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4).

var works: Array = []  ## finished: {cell, building}
var battles: Array[BattleNews] = []  ## each with the `substep_index` it came in
var sieges: Array[WarNews] = []  ## HostSieges.settle_day's
@export_group(UNLESS_AT_REST)
var start: DayStart = null  ## null until the day begins


func _new_part(_field: String) -> StateRecord:
	return DayStart.new()


func has_battle_token(token: String) -> bool:
	return battles.any(func(news: BattleNews) -> bool: return news.answers(token))
