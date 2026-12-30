class_name DayStart
extends StateRecord
## Where a day began, before anything moved: the date, the last letter there was, and how far each
## work had come. The day's news is measured from it, across a pause and a save. A part of
## DayJournal, made once and never written. A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).


var tick := 0
var day := 1
var missive_id := 0  ## PostData.next_missive_id: a later letter came with the day
var works: Array[ManorWork] = []


static func of(state: GameState, last_missive: int) -> DayStart:
	var start := DayStart.new()
	start.tick = state.tick
	start.day = state.day
	start.missive_id = last_missive
	for work in state.land.works_under_way():
		start.works.append(work.clone() as ManorWork)
	return start
