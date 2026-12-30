extends RefCounted
## Whole campaigns played for the ambient event pool: every event answered by a
## seeded random choice, and what the pool did each month. Used by
## tools/balance/ambient_events.gd, which prints the runs, and
## tests/simulation/test_ambient_pool.gd, which holds the pool to them.

const Policies := preload("res://tools/balance/chapter0_policies.gd")
## The months in which a king who gives orders moves the tariff and commissions
## a road, which EV-07 and EV-09 wait for.
const ORDER_MONTHS := [10, 22, 34]
## How the ids of the pool's events begin.
const POOL := "ev_"

var repo: DataRepository
var months := 36
## The real day loop (armies, raids and battles) through the whole reign, instead of the month's
## settlement alone wherever no scene waits for its day (__go_on).
var by_day := false
var with_orders := false


func _init(data: DataRepository) -> void:
	repo = data


## An empty story beat in `month`: one choice, no effect.
func add_beat(month: int) -> void:
	var id := "beat_%d" % month
	var beat := StoryEvent.new()
	beat.event_id = id
	beat.category = "chapter"
	beat.trigger = "never"
	beat.once = true
	beat.voice = "template"
	beat.title_key = "event_c0_01"
	beat.start_tick = month
	repo.chapter_events.append(beat)
	repo.events_by_id[id] = beat
	var choice := EventChoice.new()
	choice.event_id = id
	choice.choice_id = "on"
	repo.chapter_event_choices.append(choice)


## One campaign: {fired: [[month, event_id]] of the pool, open: the months the
## story left to the pool, dry: the months whose forced roll found nothing
## eligible, eligible: quiet month -> how many events still could fire,
## longest_quiet: the most months in a row with no event, finished: whether the
## campaign was played to its last month}.
func play(seed_value: int) -> Dictionary:
	var player := Policies.new(repo)
	var events := EventSystem.new(repo)
	player.start(seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := {"fired": [], "open": [], "dry": [], "eligible": {}, "longest_quiet": 0, "finished": false}
	var quiet := 0
	__hear(player, rng, out)
	while player.state().tick < months:
		var before := player.state().tick
		var spoke := false
		while player.state().tick == before:
			if not __go_on(player):
				push_error("ambient_run: seed %d stopped in month %d" % [seed_value, before])
				return out
			if player.state().tick == before:
				spoke = not __hear(player, rng, out).is_empty() or spoke
		var month := player.state().tick
		if player.state().court.pending_event == null:
			out["eligible"][month] = events.eligible(player.state()).size()
			if player.state().court.event_state.pity > int(repo.bal("event_pity_ticks")):
				(out["dry"] as Array).append(month)
		var heard := __hear(player, rng, out)
		if heard.all(func(id: String) -> bool: return id.begins_with(POOL)):
			(out["open"] as Array).append(month)
		quiet = 0 if spoke or not heard.is_empty() else quiet + 1
		out["longest_quiet"] = maxi(int(out["longest_quiet"]), quiet)
		if with_orders and month in ORDER_MONTHS:
			player.run(&"try_execute", [ActionRequest.make(CourierOrder.Decree.ACTION, {"law": "tariff_rate",
				"value": str(4 + ORDER_MONTHS.find(month))})])
			player.run(&"try_execute", [RealmOrders.granary(player.kernel.data, player.state()).request])
	out["finished"] = true
	return out


## The next day, or the rest of the month at once. While a scene of the story waits for its day
## (`schedule_day:`) the days are played: a month at once opens one such scene at most, and the others
## would come a month each, in the months the story leaves to the pool. False when the kernel stopped.
func __go_on(player: Policies) -> bool:
	if by_day or player.state().court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.due_day > 0):
		return player.play_day().status == Progress.COMPLETE
	return player.play_month() != null


## Answers whatever waits for the king, those of the pool noted in `out`: the ids, in order.
func __hear(player: Policies, rng: RandomNumberGenerator, out: Dictionary) -> Array[String]:
	var heard: Array[String] = []
	while player.state().court.pending_event != null:
		var ev := player.state().court.pending_event
		heard.append(ev.event_id)
		if ev.event_id.begins_with(POOL):
			(out["fired"] as Array).append([player.state().tick, ev.event_id])
		player.run(&"apply_event_choice", [ev.choices[rng.randi_range(0, ev.choices.size() - 1)].choice_id])
	return heard


## The events of `fired` that had already come once, as [months since, id].
static func repeats(fired: Array) -> Array:
	var last := {}
	var out: Array = []
	for f: Array in fired:
		if last.has(f[1]):
			out.append([int(f[0]) - int(last[f[1]]), f[1]])
		last[f[1]] = f[0]
	return out
