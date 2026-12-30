extends GutTest
## What a day brought, as the kernel tells it (KernelEvent.OF_A_DAY, DayEvents): each thing once, in the order of
## the day, with the reply that tells of the day.

const SuiteData := preload("res://tests/suite_data.gd")
const RunDir := preload("res://tests/run_dir.gd")

var k: Kernel


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	__out(&"start_campaign", [44])


func __out(kind: StringName, args: Array = []) -> Array[Dictionary]:
	k.post(kind, args)
	k.step()
	return k.drain_outbox()


func __told(out: Array[Dictionary]) -> Array:
	return out.filter(func(m: Dictionary) -> bool: return m["kind"] in KernelEvent.OF_A_DAY).map(
		func(m: Dictionary) -> KernelEvent: return m["payload"])


## A day that finishes a building.
func __build_until_tomorrow() -> void:
	__out(&"fixture", [func(s: GameState) -> void:
		var cell: int = k.data.cells.keys().filter(func(c: int) -> bool:
			return MapManors.is_manor(k.data, c) and MapManors.is_crowns(k.data, s, c))[0]
		ManorBuildings.start_work(k.data, s, cell, "granary", "a test")
		s.land.work_to_write(cell, "granary").days = 0])


func test_a_day_is_told_in_the_order_it_went() -> void:
	var journal := DayJournal.new()
	journal.works = [{"cell": 3, "building": "granary"}]
	journal.attacks_ended = [Msg.make("news.army.attack_lost"), Msg.make(CampBurning.EMPTY)]
	journal.couriers = [CourierRide.Orders.new()]
	journal.arrivals = ["a"]
	var over := BattleNews.of_kind(BattleNews.END) as BattleNews.Over
	over.battle_id = 7
	over.winner = "att"
	journal.sieges = WarNews.of_saved([{"kind": "siege_day", "host": "H1", "town": "t", "day": 5},
		{"kind": "siege_fallen", "host": "H1", "town": "t", "day": 5},
		{"kind": "siege_ours_taken", "host": "", "town": "u", "day": 5}])
	journal.raids = WarNews.of_saved([{"kind": "raid_day", "host": "H1"}, {"kind": "raid_begin", "host": "H1", "place": "P"}])
	var outside := OutsideListener.Heard.new()
	outside.battles_over = [over]
	outside.of_supply = [FedOnTheWay.of("a", "t", 5), RegimentTold.of(RegimentNews.of_supply(RegimentNews.CUT, "a", "t")),
		RegimentTold.of(RegimentNews.of_supply(RegimentNews.FRONT, "a", "t"))]
	var told := DayEvents.of(journal, 5, [{"cell": 3, "building": "smithy", "missing": ["iron"]}], [Msg.make("hazard.news.over")],
		[], outside)
	assert_eq(told.map(func(event: KernelEvent) -> StringName: return event.kind), [&"work_finished", &"attack_ended",
		&"courier_news", &"column_arrived", &"battle_ended", &"town_lost", &"town_taken", &"raid_began", &"attack_ended",
		&"column_fed", &"supply_barred", &"building_idle", &"hazard_news"])
	assert_true(told.all(func(event: KernelEvent) -> bool: return event.day == 5))
	assert_eq((told[4] as KernelEvent.BattleEnded).winner, "att")
	assert_eq((told[5] as KernelEvent.TownLost).town, "t")


func test_every_kind_is_listed() -> void:
	for event: KernelEvent in [KernelEvent.WorkFinished.new(1, "x"), KernelEvent.ColumnArrived.new("a"), KernelEvent.AttackEnded.new({}),
			KernelEvent.OfCourier.new(CourierRide.new()), KernelEvent.WorkAdvanced.new(1, "x", 30), KernelEvent.BattleEnded.new(1, "", ""), KernelEvent.RaidBegan.new(""),
			KernelEvent.RaidSpoils.new("", 1), KernelEvent.ColumnFed.new("a", "t", 1), KernelEvent.SupplyBarred.new("a", "t"),
			KernelEvent.SupplyOpenAgain.new("a", "t"), KernelEvent.TownBesieged.new("t", ""), KernelEvent.StormRepulsed.new("t", ""),
			KernelEvent.SiegeLifted.new("t", ""), KernelEvent.TownLost.new("t", ""), KernelEvent.TownFreed.new("t", ""),
			KernelEvent.TownTaken.new("t", ""), KernelEvent.TownGivenUp.new("t", ""), KernelEvent.BuildingIdle.new(1, "x", []),
			KernelEvent.HazardNews.new({})]:
		assert_has(KernelEvent.OF_A_DAY, event.kind)


func test_a_finished_work_is_told_with_the_days_own_reply() -> void:
	__build_until_tomorrow()
	var today := k.state.absolute_day()
	var first := __out(&"advance_day", [1])
	assert_eq((first.back()["reply"] as DayReply).status, Progress.RUNNING)
	assert_eq(__told(first), [])
	assert_eq(__told(__out(&"mark_missives_seen")), [], "another command ended the day: not told yet")
	var out := __out(&"advance_day", [1])
	var works := __told(out).filter(func(event: KernelEvent) -> bool: return event is KernelEvent.WorkFinished)
	assert_eq(works.map(func(event: KernelEvent.WorkFinished) -> Array: return [event.building, event.day]), [["granary", today]])
	assert_eq(int(out.back()["id"]) != 0, true, "before the reply")
	assert_eq(__told(__out(&"mark_missives_seen")), [], "and once")


func test_a_reign_that_is_over_tells_nothing_of_its_day() -> void:
	__build_until_tomorrow()
	k.post(&"advance_day")
	k.post(&"restart")
	k.step()
	assert_eq(__told(k.drain_outbox()), [])


## A courier is told to set out once: with the order that sent him, after a load that finds him waiting, and never
## when he is on the road.
func test_a_courier_sets_out_once() -> void:
	var out := __out(&"try_execute", [__march()])
	assert_true((out.back()["reply"] as OrderOutcome).ok)
	var left := __set_out(out)
	assert_eq(left.map(func(event: KernelEvent.OfCourier) -> int: return event.ride.courier), [k.state.couriers.back().id])
	assert_eq(__set_out(__out(&"mark_missives_seen")), [])
	var path := RunDir.dir("day_events").path_join("reign.json")
	__out(&"save_campaign", [path])
	assert_eq(__set_out(__out(&"load_campaign", [path])).size(), 1, "he waits there still")
	assert_eq(__set_out(__out(&"advance_day")), [])
	__out(&"save_campaign", [path])
	assert_eq(__set_out(__out(&"load_campaign", [path])), [], "on the road he leaves no more")


func __set_out(out: Array[Dictionary]) -> Array:
	return out.filter(func(m: Dictionary) -> bool: return m["kind"] == &"courier_set_out").map(
		func(m: Dictionary) -> KernelEvent: return m["payload"])


func __march() -> ActionRequest:
	for code: String in k.state.regiments:
		var at := Units.position_of(k.data, k.state, Units.row(k.data, code, k.state))
		var asked := ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": at.x + 9, "y": at.y})
		if CourierSystem.carries_orders(Units.row(k.data, code, k.state)) and not CourierSystem.needs_none(k.state, code) \
				and Msg.is_ok(k.engine.actions.validate(asked, k.state)):
			return asked
	return null


## A work is news as it passes a mark, once each, and as it is finished never as a share.
func test_a_work_is_told_as_it_passes_its_marks() -> void:
	__build_until_tomorrow()
	__out(&"fixture", [func(s: GameState) -> void: s.land.work_to_write(s.land.works_under_way()[0].cell, s.land.works_under_way()[0].building).days = 10])
	var marks: Array = []
	for day in 14:
		for event: KernelEvent in __told(__out(&"advance_day")):
			if event is KernelEvent.WorkAdvanced:
				marks.append(event.percent)
			elif event is KernelEvent.WorkFinished:
				marks.append("done")
	assert_eq(marks, [30, 70, "done"])


## Whoever hears what a day brought knows already that the state is another.
func test_that_the_state_has_changed_is_told_first() -> void:
	__build_until_tomorrow()
	var kinds := __out(&"advance_day").map(func(m: Dictionary) -> StringName: return m["kind"])
	assert_eq(kinds.count(&"state_changed"), 1)
	assert_lt(kinds.find(&"state_changed"), kinds.find(&"work_finished"))
	assert_eq(__out(&"mark_matters_heard", [[]]).size(), 1, "a command that changes nothing has its reply alone")
