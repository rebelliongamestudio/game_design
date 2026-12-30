extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Explicit opt-in: the second wave on the pack's own dates, from the week before
## it crosses to the council of month 23, with no order given
## (docs/design/PROLOGUE_ACTS.md §4.1 and §9). C0-28 opens in the first council
## after the crossing, C0-29 once and by month 23, and what it says is what the
## map holds. test_foray.gd plays the first wave.

const START_TICK := 20
const START_DAY := 20
const SPEARS_TICK := 21
const LAST_TICK := 23

var repo: DataRepository


func before_all() -> void:
	repo = SuiteData.repo()


## The war with the river road open or closed: {beats: [[id, tick]], s}.
func _run(closed: bool) -> Dictionary:
	var engine := TickEngine.new(repo)
	var s := Play.opened(repo, engine, 7)
	s.court.event_state_to_write().scheduled.clear()
	s.court.close_event()
	s.tick = START_TICK
	s.day = START_DAY
	var foray: HostMind = s.ai_hosts[Play.host(repo, RaidHost.ROLE_RAIDER)]
	foray.mode = HostMind.MODE_WITHDRAW
	s.court.event_state_to_write().tell_of(Play.host(repo, RaidHost.ROLE_RAIDER), 1)
	for c: String in HostMind.regiments_of(s, Play.host(repo, RaidHost.ROLE_RAIDER)):
		Play.place(repo, s, c, HostMind.home_m(repo, s, Play.host(repo, RaidHost.ROLE_RAIDER)), ArmySystem.ORDER_STANDBY)
	if closed:
		s.court.event_state_to_write().flags.append("c0_smuggling_cut")
	var beats: Array = []
	while s.tick < LAST_TICK:
		var out := Play.day(engine, s, true)
		assert_eq(String(out.status), "complete", "day %d" % s.absolute_day())
		while s.court.pending_event != null:
			beats.append([s.court.pending_event.event_id, s.tick])
			engine.events.apply_choice(s.court.pending_event.choices[0].choice_id, s)
	return {"beats": beats, "s": s}


func _of(beats: Array, prefix: String) -> Array:
	return beats.filter(func(b: Array) -> bool: return String(b[0]).begins_with(prefix))


func test_the_war_is_told_when_it_comes_and_when_it_ends() -> void:
	for closed: bool in [false, true]:
		var run := _run(closed)
		var s: GameState = run["s"]
		gut.p("road closed: %s, %s, towns lost %s" % [closed, run["beats"], StateRecord.save_list(s.town_losses)])
		assert_eq(_of(run["beats"], "war_03"), [["war_03rs" if closed else "war_03r", SPEARS_TICK]], "the first council after the crossing")
		var after := _of(run["beats"], "war_04")
		assert_eq(after.size(), 1, "one aftermath by month %d" % LAST_TICK)
		var held := TriggerDsl.evaluate("town_held=" + RaidHost.INVASION, s, repo)
		assert_eq(after.size() == 1 and String(after[0][0]) == "war_04l", held, "a town still held is the border lost")
		assert_has(s.court.event_state.flags, "spears_rode", "the king rode, as he answered")
