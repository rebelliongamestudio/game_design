extends RefCounted
## The months of a reign as the random pool sees them: each month's turn rolls, the days that the cell of `chance_event`
## names draw, and every event is answered as it comes.

const MONTHS := 30


class Month:
	extends RefCounted
	var opened_by_the_turn := false   ## its turn opened an event, a scene of the story or one of the pool
	var at_the_turn := 0              ## events of the pool that came with the turn
	var on_the_days := 0              ## and on the days after it


## `one` is a reign as it begins.
static func of_a_reign(data: DataRepository, one: GameState) -> Array[Month]:
	var out: Array[Month] = []
	var events := EventSystem.new(data)
	for i in MONTHS:
		var month := Month.new()
		one.tick += 1
		one.day = 1
		one.month_report = TickReport.new()
		one.month_report.event = events.roll(one)
		month.opened_by_the_turn = one.month_report.event != null
		month.at_the_turn = __answered(data, events, one)
		for day in range(1, Calendar.DAYS_PER_TICK):
			one.day = day
			if data.happenings["chance_event"]._comes_on(day):
				events.draw_in(one)
				month.on_the_days += __answered(data, events, one)
		out.append(month)
	return out


## Every event that waits is answered; how many of them were the pool's.
static func __answered(data: DataRepository, events: EventSystem, one: GameState) -> int:
	var count := 0
	while one.court.pending_event != null:
		count += int(not StoryEvent.is_beat(data, one.court.pending_event.event_id))
		events.apply_choice(one.court.pending_event.choices[0].choice_id, one)
	return count
