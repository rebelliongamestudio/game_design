class_name LettersData
extends SubjectData
## What those who write to the king keep: the battles' reports as they reached him, what no letter has told yet, and
## whether the reeve has written. Asked from elsewhere through BattleReports.

## The newest last, one a day of a battle.
var battle_reports: Array[KingReport] = []
## Battle id -> its news since its last letter (BattleLetters). It is not kept with the battle: that letter is written at
## the end of the day, when a battle that ended is already gone.
var battle_untold: Dictionary[String, BattleNews.Untold] = {}
## Whether the reeve has written of the first works (FirstMonthLetters).
var works_told := false


func receive_report(report: KingReport) -> void:
	_add(battle_reports, report)


## `news` waits for the next letter of battle `id`.
func hold_news(id: int, news: Array[BattleNews]) -> void:
	_put(battle_untold, str(id), BattleNews.Untold.new(news))


func drop_news(id: int) -> void:
	_drop(battle_untold, str(id))


func tell_of_works() -> void:
	touch()
	works_told = true
