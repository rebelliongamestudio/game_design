class_name TickEngine
extends RefCounted

## A day the engine ran, or how far it came.
class Day:
	extends Progress

	## What happened in it.
	var journal := DayJournal.new()
	## The day that ended, counted from the reign's first.
	var ended := 0
	## It was its month's last; `report` is the month's.
	var ticked := false
	var report: TickReport = null


	static func blocked(at: DayResolution) -> Day:
		var day := Day.new(Progress.BLOCKED, at.pending_decision.duplicate(true))
		day.journal = at.journal.clone() as DayJournal
		return day


	static func stopped(why: Variant) -> Day:
		var day := Day.new(Progress.FAILED)
		day.error = why
		return day


var data: DataRepository
var actions: ActionSystem
var suggestions: SuggestionGenerator
var events: EventSystem
var last_month_report: TickReport
## The day running in parts (resolve_day's `parts`), as its last part left it; null between days.
var __in_parts: DayResolution = null
## The next piece of the phase under way (__run_pieces); 0 between phases.
var __piece := 0
## Every province's wealth rate is worked out in that many pieces of the month's end.
const WEALTH_SHARES := 4
## As many columns walk their substep in one part of the day, and as many roads are laid in one: a
## few milliseconds, whatever the number on the march.
const COLUMNS_A_PART := 12
const ROADS_A_PART := 2
## What one piece of the month's end leaves for the next: the month split by purse, and the wealth
## rates so far. Empty between days: a day in parts always ends before anything else is asked.
var __month_split: RealmEconomy.PurseSplit = null
var __wealth_rates := {}
## What the day's supply leaves for the rest of the day.
var __supply := SupplyToday.new()
## The march of the substep under way (ArmyMarch.march_columns), null between two, and the roads the
## day's last substep has still to lay (ArmyMarch.lay_roads).
var __march: MarchStep = null
var __roads_due: Dictionary[String, bool] = {}
## The hosts that have still to decide today (__think_next).
var __thinkers: Array[String] = []
## The days to the horse fair, by horse and on foot, as the pieces before its letter found them.
var __fair_horse := 0
var __fair_foot := 0

func _init(d: DataRepository) -> void:
	data = d
	actions = ActionSystem.new(d)
	suggestions = SuggestionGenerator.new(d, actions)
	events = EventSystem.new(d)

## One day (the smallest unit of time): the day now
## running (`state.day`) ENDS, and the next one begins. The thirtieth day's
## end is a tick. This compatibility adapter leaves an unstarted thirtieth
## day for advance(); the game itself uses resolve_day for every boundary.
## Returns the works finished today, [{cell, building}], or [] when blocked.
func advance_day(state: GameState) -> Array:
	if state.day >= Calendar.DAYS_PER_TICK and state.day_resolution == null:
		return []
	var out := resolve_day(state)
	return out.journal.works if out.status == Progress.COMPLETE else []


func resolve_decision(state: GameState, token: String, choice: String) -> DecisionReply:
	if state.day_resolution == null:
		return DecisionReply.new(DecisionReply.STALE)
	var refusal: Variant = state.day_resolution.refusal()
	if not refusal.is_empty():
		return DecisionReply.new(DecisionReply.FAILED, refusal)
	var pending := state.day_resolution.pending_decision
	var asked := String(pending.get("kind", "")) if pending.get("token", "") == token else ""
	if asked == BattleParley.KIND:
		var talked := BattleParley.choose(data, state, token, choice)
		if not talked.is_ok():
			return talked
		var today := DayResolution.edit_of(state)
		today.journal.battles.append_array(talked.events)
		var answered := today.acknowledge(token, choice)
		talked.status = answered.status
		talked.kind = answered.kind
		return talked   # with the envoys' talk: the battle it may have ended is no longer there to ask
	if asked == BattleTacticChoice.KIND:
		var taken := BattleTacticChoice.choose(data, state, token, choice)
		if not taken.is_ok():
			return taken
		DayResolution.edit_of(state).journal.battles.append_array(taken.events)
		DayResolution.edit_of(state).allow(choice)
	elif asked == "battle_event" or asked in [SiegeTerms.KIND, SiegeMine.KIND]:
		var result: DecisionReply = BattleEvents.choose(data, state, token, choice) if asked == "battle_event" \
			else SiegeTerms.choose(data, state, pending, choice) if asked == SiegeTerms.KIND \
			else SiegeMine.choose(data, state, pending, choice)
		if not result.is_ok():
			return result
		DayResolution.edit_of(state).allow(choice)
	return DayResolution.edit_of(state).acknowledge(token, choice)


## close_month retains advance()'s one-day-plus-month snapshot contract.
## Once begun, the saved transaction decides whether this day closes a month.
## `parts` > 0 runs that many parts (a phase, a piece of a long one, or of a tactical substep the march with its contacts, then each battle) and
## replies RUNNING while the day has more; 0 runs it to its end.
## A day run in parts ends as the same day run whole.
func resolve_day(state: GameState, close_month := false, parts := 0) -> Day:
	if __in_parts != null and is_same(__in_parts, state.day_resolution):
		return __run_phases(state, parts)   # what opens a day is not run again between its parts
	__in_parts = null
	__piece = 0
	__march = null
	__roads_due.clear()
	__thinkers.clear()
	# Where a fresh day starts, before anything moves: kept in the day's own
	# journal, so the day's news (works crossing a milestone, the
	# letters that came) is measured from it even across a pause and a save.
	var start: DayStart = DayStart.of(state) if state.day_resolution == null else null
	if state.day_resolution != null:
		var refusal: Variant = state.day_resolution.refusal()
		if not refusal.is_empty():
			return Day.stopped(refusal)
	var custody := PrisonerSystem.migrate_legacy(data, state)
	if not custody.is_ok():
		return Day.stopped(custody.error)
	custody = PrisonerSystem.settle_unguarded(data, state)
	if not custody.is_ok():
		return Day.stopped(custody.error)
	last_month_report = null
	if state.day_resolution != null and state.day_resolution.is_legacy():
		return _resolve_legacy_day(state)
	if state.day_resolution == null:
		var reorg := MilitaryReorganization.reconcile(data, state)
		if not reorg.is_ok():
			return Day.stopped(reorg.error)
		state.day_resolution = DayResolution.begin(state.day,
			close_month or state.day >= Calendar.DAYS_PER_TICK, state.absolute_day(), int(data.bal("battle_substeps")))
		state.day_resolution.journal.start = start
	__restore_day(state.day_resolution.journal)
	return __run_phases(state, parts)


## The day's phases from its cursor on: to the end, to a decision, or for `parts` parts.
func __run_phases(state: GameState, parts: int) -> Day:
	__in_parts = null
	var left := parts
	while state.day_resolution.phase_cursor < DayResolution.PHASES.size():
		if not state.day_resolution.pending_decision.is_empty():
			return Day.blocked(state.day_resolution)
		var cursor := state.day_resolution.phase_cursor
		var outcome := _resolve_phase(state, DayResolution.PHASES[cursor], parts > 0)
		if outcome.status != Progress.RUNNING:   # a phase under way keeps what it gathered
			__restore_day(state.day_resolution.journal)
		if not outcome.is_ok():
			return Day.stopped(outcome.error)
		if outcome.status == Progress.BLOCKED:
			ArmyMarch.lay_roads(data, state, __roads_due, __roads_due.size())   # what waits on the king is saved and shown
			return Day.blocked(state.day_resolution)
		if outcome.status != Progress.RUNNING:
			var today := DayResolution.edit_of(state)
			today.phase_cursor = cursor + 1
			today.phase = DayResolution.PHASES[mini(cursor + 1, DayResolution.PHASES.size() - 1)]
		left -= 1
		if left == 0 and state.day_resolution.phase_cursor < DayResolution.PHASES.size():
			__in_parts = state.day_resolution
			return Day.new(Progress.RUNNING)
	return __end_day(state, state.day_resolution.absolute_day, last_month_report)


## The day is over: what it leaves to tell, and the regiments that must be divided.
func __end_day(state: GameState, ended: int, report: TickReport) -> Day:
	var over := state.day_resolution
	state.day_resolution = null
	var organization := MilitaryReorganization.reconcile(data, state)
	if not organization.is_ok():
		return Day.stopped(organization.error)
	var out := Day.new()
	out.journal = over.journal
	out.ended = ended
	out.ticked = over.closes_month()
	out.report = report
	return out


func _offer_battle_event(state: GameState, id: int) -> Progress:
	var offer := BattleEvents.offer(data, state, id)
	if offer.status == Progress.BLOCKED:
		DayResolution.edit_of(state).pending_decision = offer.decision
		return offer
	if offer.status == Progress.COMPLETE:
		var event := offer.event
		var battle := Battle.by_id(state, id)
		if battle == null:
			battle = Battle.new()
		var today := DayResolution.edit_of(state)
		if not today.journal.has_battle_token(event.token):
			var decided := BattleNews.Decision.new(BattleNews.DECISION, id, BattleNews.Field.of(battle))
			decided.token = event.token
			decided.event_id = event.event_id
			decided.unit = event.unit
			if event.receipt != null:
				decided.receipt = event.receipt.clone() as BattleEvent.Receipt
			today.journal.battles.append(decided)
		today.pending_decision = {}
	return offer


## The battle's parley once its lines stand (BattleParley.offer): the player's choice blocks
## the day; an answered challenge goes into the day's battles once when it is news
## (BattleParley.is_news, as in its report). The talk with the envoys went in as it was
## answered (resolve_decision).
func _offer_parley(state: GameState, id: int) -> Progress:
	var offer := BattleParley.offer(data, state, id)
	if offer.status == Progress.BLOCKED:
		DayResolution.edit_of(state).pending_decision = offer.decision
		return offer
	if offer.status == Progress.COMPLETE:
		var battle := Battle.by_id(state, id)
		var token := battle.talk.rites.token
		var today := DayResolution.edit_of(state)
		if BattleParley.is_news(offer.duel) and not today.journal.has_battle_token(token):
			today.journal.battles.append(BattleNews.Duel.of(battle, token, BattleParley.crown_side(state, battle), offer.duel,
				BattleNews.Field.of(battle)))
		today.pending_decision = {}
	return offer


## The day's work on the manors' buildings and the towns' walls, and what the realm learns. Returns the
## buildings finished; a wall that stands and a thing mastered are told by letter.
func __work_day(state: GameState) -> Array:
	for thing in Learnings.settle_day(data, state):
		MissiveLog.add(data, state, RealmLetters.mastered(data, state, thing))
	for town in TownWalls.work_day(data, state):
		MissiveLog.add(data, state, RealmLetters.wall_stands(state, town))
	return ManorBuildings.advance_works(data, state)


## The day's lists as its journal has them.
func __restore_day(journal: DayJournal) -> void:
	day_arrivals = journal.arrivals.duplicate(true)
	day_couriers = journal.couriers.duplicate(true)
	day_battles = BattleNews.copy_of(journal.battles)
	day_siege = WarNews.copies_of(journal.sieges)
	day_raid = journal.raids.duplicate(true)
	day_supply = journal.supply.duplicate(true)
	day_conduct = journal.conduct.duplicate(true)
	day_ai = HostNews.copy_of(journal.host_events)


## One phase; with `in_parts` the pieces of a long phase and of a tactical substep run one a call (RUNNING while more are left).
func _resolve_phase(state: GameState, phase: String, in_parts := false) -> Progress:
	match phase:
		"WORKS":
			var finished := __work_day(state)
			DayResolution.edit_of(state).journal.works = finished
		"MARCH_ORDERS_AND_ROUTE_SETUP":
			ArmySystem.ensure(data, state)
			for said: Dictionary in ArmyAttack.follow_day(data, state):
				DayResolution.edit_of(state).journal.attacks_ended.append(said)
				MissiveLog.add(data, state, OrderLetters.attack_ended(data, state, said))
			BattleTaskSystem.track_day(data, state)
			ArmyTasks.step_day(data, state)
			var columns: Dictionary[String, DayColumn] = {}
			for table: Dictionary in [state.regiments, state.foes]:
				var codes: Array = table.keys()
				codes.sort()
				for code_value: Variant in codes:
					var code := String(code_value)
					if Units.may_withdraw(state, code):
						ArmyMarch.resume_departure(data, state, code, table[code])
						BattleWayRound.look_ahead(data, state, code)
					var unit: Regiment = table[code]
					if unit.order == ArmySystem.ORDER_MARCH:
						var column := DayColumn.of_unit(unit, ArmyMarch.day_walk_budget(data, state, code),
							CampSystem.steps_to_come_down(data, unit, state.day_resolution.substep_count))
						column.finish_today = column.day_budget_m >= int(ceil(MarchRoute.length_from(unit.at(),
							ArmyRoute.path_of(unit))))
						columns[code] = column
			DayResolution.edit_of(state).march_entries = columns
		"COURIERS":
			var rode := CourierArrivals.ride_day(data, state)
			DayResolution.edit_of(state).journal.couriers = rode
		"AI_AND_SCOUT":
			return __run_pieces([
				func() -> void:
					day_ai = EnemyAi.step_day(data, state)
					__thinkers = EnemyAi.thinkers(data, state),
				func() -> bool: return __think_next(state),
				func() -> void: HouseLevies.defend_day(data, state),
				func() -> void:
					for m in EnemyAi.warnings(data, state):
						MissiveLog.add(data, state, m)
					__keep_host_events(state),
			], in_parts)
		"SIGHTING_AND_INTEL_REFRESH":
			BorderWatch.day(data, state)
			Sight.scout_day(data, state)
		"FIXED_TACTICAL_SUBSTEPS":
			return _resolve_battles(state, in_parts)
		"SIEGES":
			# a town of the crown's that is offered terms, or a mine of the crown's that gives way, is put to
			# the player first; once he has answered, the phase begins again
			var asked := SiegeTerms.question(data, state)
			if asked.is_empty():
				asked = SiegeMine.question(data, state)
			if not asked.is_empty():
				DayResolution.edit_of(state).pending_decision = asked
				return Progress.new(Progress.BLOCKED, asked)
			day_siege = HostSieges.settle_day(data, state, day_battles)
			DayResolution.edit_of(state).journal.sieges = WarNews.copies_of(day_siege)
		"RAIDS":
			var raids := RaidSystem.settle_day(data, state, day_battles)
			DayResolution.edit_of(state).journal.raids = raids
			day_raid = raids.duplicate(true)
			day_ai.append_array(HostNews.among(day_siege))
			day_ai.append_array(HostNews.of_rows(day_raid.filter(func(e: Dictionary) -> bool: return e.has("type"))))
			__keep_host_events(state)
			# a raiding host that has left the crown's land leaves its beat
			WarBeats.settle_day(data, state, day_battles)
		"CAMPS_AND_SIGHTING":
			CampSystem.finish_day(data, state, state.absolute_day())
			ArmyTraining.camp_day(data, state)
			Sight.update(data, state)
			TownMilitia.send_back(data, state)
			for said in CampBurning.day_step(data, state):
				DayResolution.edit_of(state).journal.attacks_ended.append(said)
				MissiveLog.add(data, state, OrderLetters.camp_burning(data, state, said))
		"SUPPLY_AND_CONDUCT":
			return __run_pieces([
				func() -> void:
					day_supply = SupplyLines.delivered_events(day_couriers)
					__supply = SupplyToday.new()
					day_supply.append_array(SupplyLines.day_step(data, state, __supply)),
				func() -> void:
					ArmyStores.eat_day(data, state, __supply)
					day_ai.append_array(EnemyHostMarch.eat_day(data, state))
					__keep_host_events(state),
				func() -> void: ArmyStores.hunger_day(data, state, __supply),
				func() -> void:
					day_conduct = ArmyConduct.day_step(data, state, __supply)
					RecruitmentSystem.step_day(data, state),
				func() -> void:
					day_supply.append_array(SupplyLines.warn_day(data, state, __supply))
					var today := DayResolution.edit_of(state)
					today.journal.supply = day_supply.duplicate(true)
					today.journal.conduct = day_conduct.duplicate(true),
			], in_parts)
		"DAILY_ECONOMY":
			return __run_pieces([
				func() -> void: RealmEconomy.step_day(data, state),
				func() -> void: HouseMen.step_day(data, state),
				func() -> void: ForeignCourts.step_day(data, state),
				func() -> void: ArmyPay.step_day(data, state),
				func() -> void: HouseLevies.step_day(data, state),
				func() -> void: ArmyPay.unpaid_leave(data, state),
				func() -> void: Companies.step_day(data, state),
				func() -> void: Revolts.step_day(data, state),
				func() -> void: __bring_defeat(state),
			], in_parts)
		"REPORTS":
			day_ai.append_array(EnemyFood.from_spies(day_couriers) + EnemyFood.note_day(data, state))
			var host_news := MissiveWriter.host_news(data, state, day_ai)
			if host_news != null:
				MissiveLog.add(data, state, host_news)
			CapitalLetters.route(data, state, day_siege)
			var sieges := SiegeSystem.news(day_siege).filter(func(e: SiegeNews) -> bool: return not CapitalLetters.tells(data, e))
			BattleLetters.route(data, state, day_battles + SiegeSystem.battles_called_off(day_siege), sieges, RaidSystem.news(day_raid))
			SiegeLetters.route(data, state, day_siege)
			TownLetters.route(data, state, day_siege)
			ArmyLetters.file(data, state, day_supply + day_conduct)
			Inquiries.step_day(data, state)
		"MONTH_END_IF_NEEDED":
			if state.day_resolution.closes_month():
				var pieces := __month_pieces(state)
				pieces.append(func() -> void: last_month_report.finished_works = state.day_resolution.journal.works.duplicate(true))
				return __run_pieces(pieces, in_parts)
		"CALENDAR":
			if not state.day_resolution.closes_month():
				state.day = mini(state.day_resolution.day + 1, Calendar.DAYS_PER_TICK)
		"COMPLETE":
			return __run_pieces([
				func() -> void: events.open_day(state),
				func() -> void: FirstMonthLetters.settle_works(data, state),
				func() -> void: __fair_horse = FirstMonthLetters.horse_fair_days(data, state, "cavalry"),
				func() -> void: __fair_foot = FirstMonthLetters.horse_fair_days(data, state, "infantry"),
				func() -> void:
					FirstMonthLetters.settle_horse_fair(data, state, __fair_horse, __fair_foot)
					for rule in Learnings.newly_open(data, state):   # whatever moved the score today
						MissiveLog.add(data, state, RealmLetters.learning_open(data, state, rule)),
			], in_parts)
	return Progress.new()


## The next host's decision of the day; whether another has still to decide. Each may search long roads.
func __think_next(state: GameState) -> bool:
	if not __thinkers.is_empty():
		day_ai.append_array(EnemyAi.decide(data, state, __thinkers.pop_front()))
	return not __thinkers.is_empty()


## Runs a phase's pieces in order from the one it is at; with `in_parts` one a call. A piece that answers true
## has more of the same to do and is called again before the next.
func __run_pieces(pieces: Array[Callable], in_parts: bool) -> Progress:
	while __piece < pieces.size():
		var more: Variant = pieces[__piece].call()
		if not (more is bool and more):
			__piece += 1
		if in_parts and __piece < pieces.size():
			return Progress.new(Progress.RUNNING)
	__piece = 0
	return Progress.new()


func _resolve_battles(state: GameState, in_parts := false) -> Progress:
	while state.day_resolution.substep_index < state.day_resolution.substep_count:
		if state.day_resolution.battle_step == "":
			if not __march_on(state, in_parts):
				return Progress.new(Progress.RUNNING)
			__open_substep(state)
		if state.day_resolution.protocol_version == 3:
			for battle_id in state.day_resolution.substep_battle_ids:
				if battle_id in state.day_resolution.acknowledged_encounters:
					continue
				if state.day_resolution.pending_decision.is_empty():
					DayResolution.edit_of(state).block_on_encounter(battle_id)
				return Progress.new(Progress.BLOCKED, state.day_resolution.pending_decision)
		if state.day_resolution.battle_step != "fighting":
			var ids: Array[int] = []
			for battle: Battle in state.battles:
				if not battle.id in state.day_resolution.over_battle_ids \
						and not battle.id in state.day_resolution.processed_battle_ids:
					ids.append(battle.id)
			ids.sort()
			var today := DayResolution.edit_of(state)
			today.battle_ids = ids
			today.battle_index = 0
			today.battle_step = "fighting"
			if in_parts and not ids.is_empty():
				return Progress.new(Progress.RUNNING)
		while state.day_resolution.battle_index < state.day_resolution.battle_ids.size():
			var fought := __fight_next(state)
			if fought.status != Progress.COMPLETE:
				return fought
			if in_parts and state.day_resolution.battle_index < state.day_resolution.battle_ids.size():
				return Progress.new(Progress.RUNNING)
		for camp in CampSystem.work_substep(data, state, state.day_resolution.substep_count):
			MissiveLog.add(data, state, OrderLetters.no_camp(data, state, camp))
		var over := state.day_resolution.over_battle_ids
		if not over.is_empty():
			state.battles = state.battles.filter(func(b: Battle) -> bool: return not b.id in over)
		DayResolution.edit_of(state).end_substep()
		if in_parts and state.day_resolution.substep_index < state.day_resolution.substep_count:
			return Progress.new(Progress.RUNNING)
	BattleSystem.finish_day(data, state)
	return Progress.new()


## The columns' share of the substep; whether they have all walked it. With `in_parts` COLUMNS_A_PART
## of them a call: with more on the march, what follows (__open_substep) has a part of its own. After
## the day's last the roads of those that were sent another way are laid.
func __march_on(state: GameState, in_parts: bool) -> bool:
	var today := DayResolution.edit_of(state)
	if __march == null:
		__march = ArmyMarch.begin_step(data, state, today.substep_count, today.substep_index, today.march_entries, __roads_due)
	__march.columns = today.march_entries   # taken to write anew in each part
	var some := COLUMNS_A_PART if in_parts else __march.codes.size()
	var last := today.substep_index == today.substep_count - 1
	if not __march.is_over():
		ArmyMarch.march_columns(data, state, __march, some)
		if in_parts and (__march.codes.size() > some or (last and not __roads_due.is_empty())):
			return false
	if last and not __roads_due.is_empty():
		ArmyMarch.lay_roads(data, state, __roads_due, ROADS_A_PART if in_parts else __roads_due.size())
		return not in_parts
	return true


## The rest of a substep up to its contacts, once its columns have walked: the hosts
## arrive, and who has met whom is found.
func __open_substep(state: GameState) -> void:
	var today := DayResolution.edit_of(state)
	var index := today.substep_index
	var arrivals := ArmyMarch.untold_arrivals(data, state, __march.arrived)
	__march = null
	DayResolution.edit_of(state).journal.arrivals.append_array(arrivals)
	ArmyGround.reconcile(data, state)
	CampLaws.reconcile(data, state)
	var host_arrivals := EnemyAi.arrival_substep(data, state, DayResolution.edit_of(state).march_entries)
	if not host_arrivals.is_empty():
		day_ai.append_array(host_arrivals)
		__keep_host_events(state)
	if index == 0 or not state.day_resolution.march_entries.is_empty():   # nobody comes in sight while nobody marches
		Sight.meet(data, state)
	var contacts := BattleDay.prepare_day(data, state) if index == 0 \
		else BattleContacts.discover_contacts(data, state, ArmyTasks.besiegers(state))
	var paused := ArmyTasks.pause_battles(state)
	today = DayResolution.edit_of(state)
	for code: String in paused:
		today.march_entries.erase(code)
	__keep_battle_events(today, contacts)
	today.substep_battle_ids = []
	for event in contacts:
		if event.kind != BattleNews.START:
			continue
		var begun := Battle.by_id(state, event.battle_id)
		if BattleStruggle.stops_the_clock(data, state, begun, SiegeStorm.crown_odds(data, state, begun)):
			today.substep_battle_ids.append(begun.id)
		else:
			Battle.edit_of(state, begun.id).conduct.quiet = true
	today.battle_step = "contacted"


## The next battle's step in this substep, or the question that comes before it.
func __fight_next(state: GameState) -> Progress:
	var today := state.day_resolution
	var battle_id := today.battle_ids[today.battle_index]
	if battle_id in today.substep_battle_ids and not battle_id in today.acknowledged_encounters:
		return Progress.new(Progress.BLOCKED, DayResolution.edit_of(state).block_on_encounter(battle_id))
	var parley := _offer_parley(state, battle_id)
	if parley.status == Progress.BLOCKED:
		return parley
	var tactics := BattleTacticChoice.offer(data, state, battle_id)
	if tactics.status == Progress.BLOCKED:
		DayResolution.edit_of(state).pending_decision = tactics.decision
		return tactics
	var offer := _offer_battle_event(state, battle_id)
	if offer.status == Progress.BLOCKED:
		return offer
	var result := BattleDay.step(data, state, battle_id)
	if not result.is_ok():
		return result
	today = DayResolution.edit_of(state)
	__keep_battle_events(today, result.events)
	today.processed_battle_ids.append(battle_id)
	today.battle_index += 1
	return Progress.new()


func __keep_host_events(state: GameState) -> void:
	DayResolution.edit_of(state).journal.host_events = HostNews.copy_of(day_ai)


func __keep_battle_events(today: DayResolution, battle_events: Array[BattleNews]) -> void:
	for event in battle_events:
		var recorded := event.clone() as BattleNews
		recorded.substep_index = today.substep_index
		today.journal.battles.append(recorded)


## A day an older save began without a protocol, by its own phases (DayResolution.LEGACY_PHASES).
func _resolve_legacy_day(state: GameState) -> Day:
	if state.day_resolution.phase == "prepare":
		var done := _before_battles(state)
		__capture_day(state)
		var contacts := BattleDay.prepare_day(data, state)
		var today := DayResolution.edit_of(state)
		today.journal.works = done
		today.journal.battles = contacts
		today.battle_ids.assign(state.battles.map(func(b: Battle) -> int: return b.id))
		today.battle_ids.sort()
		today.phase = "encounters"
	if state.day_resolution.phase == "encounters":
		var today := DayResolution.edit_of(state)
		for event in today.journal.battles:
			if event.kind != BattleNews.START:
				continue
			var token := "%d:encounter:%d" % [today.day, event.battle_id]
			if token in today.consumed_tokens:
				continue
			today.pending_decision = {"token": token, "kind": "encounter",
				"battle_id": event.battle_id, "choices": ["continue"], "selected": ""}
			return Day.blocked(today)
		today.pending_decision = {}
		today.phase = "battles"
	if state.day_resolution.phase == "battles":
		while state.day_resolution.battle_index < state.day_resolution.battle_ids.size():
			var id := state.day_resolution.battle_ids[state.day_resolution.battle_index]
			if _offer_battle_event(state, id).status == Progress.BLOCKED:
				return Day.blocked(state.day_resolution)
			var step := BattleDay.step(data, state, id)
			if not step.is_ok():
				return Day.stopped(step.error)
			var today := DayResolution.edit_of(state)
			today.journal.battles.append_array(step.events)
			today.battle_index += 1
		BattleSystem.finish_day(data, state)
		DayResolution.edit_of(state).phase = "finish"
	__restore_day(state.day_resolution.journal)
	_after_battles(state)
	__capture_day(state)
	var report: TickReport = null
	if state.day_resolution.month_end:
		report = _settle_month(state)
		report.finished_works = state.day_resolution.journal.works.duplicate(true)
	else:
		state.day += 1
	return __end_day(state, state.day_resolution.day, report)


func __capture_day(state: GameState) -> void:
	var journal := DayResolution.edit_of(state).journal
	journal.arrivals = day_arrivals.duplicate(true)
	journal.couriers = day_couriers.duplicate(true)
	journal.supply = day_supply.duplicate(true)
	journal.conduct = day_conduct.duplicate(true)
	journal.host_events = HostNews.copy_of(day_ai)
	journal.sieges = WarNews.copies_of(day_siege)
	journal.raids = day_raid.duplicate(true)


## The day `state.day` ends (the date shown
## is the day being played, and all of it happens as that day ends): works
## step, the columns march, the couriers ride, the host eats. Returns the
## works finished.
func _before_battles(state: GameState) -> Array:
	day_supply = []
	day_conduct = []
	day_siege = []
	day_raid = []
	var done := __work_day(state)
	# A day on the road for every regiment under a march order.
	# The arrivals go on day_arrivals rather than into the
	# return value, which is the finished WORKS and is asserted as such by
	# tests/kernel/month/test_tick_engine.gd.
	day_arrivals = ArmyMarch.untold_arrivals(data, state, ArmyMarch.march_day(data, state))
	# A seat whose town has fallen is cleared.
	ArmyGround.reconcile(data, state)
	# A province or a camp the realm lost, or a camp left empty, forgets its
	# laws.
	CampLaws.reconcile(data, state)
	# The couriers ride AFTER the columns march (a one-day
	# courier arrives as the day ENDS): he reaches the column where its day
	# left it, and the order he delivers is marched on from tomorrow.
	day_couriers = CourierArrivals.ride_day(data, state)
	# The raider realm's hosts, ONCE
	# a day: after the march and the couriers, so a host reads the places and
	# the garrisons the day's battles will read; BEFORE the battles, so a column
	# that marched into a garrisoned town's reach today has put its host in
	# SIEGE before the contacts are taken. step_day (the meal, retreat, arrival,
	# the columns sent on) then think_day the same day, so a host that set out
	# or stood aside today chooses before its columns march tomorrow.
	day_ai = EnemyAi.step_day(data, state)
	day_ai.append_array(EnemyAi.think_day(data, state))
	for m in EnemyAi.warnings(data, state):
		MissiveLog.add(data, state, m)
	var news := MissiveWriter.host_news(data, state, day_ai)
	if news != null:
		MissiveLog.add(data, state, news)
	# The scouts' and contact letters, once a day after the hosts have moved and before the battles: a
	# foe at hand of a column of ours is told BEFORE the battle letter that its
	# contact may start.
	BorderWatch.day(data, state)
	Sight.scout_day(data, state)
	return done


func _after_battles(state: GameState) -> void:
	# The sieges' day right AFTER the battles, once: an assault is that day's
	# town battle, and its outcome moves the siege. The siege's news rides in
	# the same battle letter, after the fighting.
	day_siege = HostSieges.settle_day(data, state, day_battles)
	# The raids' day right after the sieges, once: a host the day's battles
	# beat pays its spoils, a raiding host takes its day (a siege whose
	# garrison left has just turned its host RAID), one that stripped its manor
	# sets out again. Its own events (TickEngine.day_raid); its news rides in
	# the same battle letter, after the siege's.
	day_raid = RaidSystem.settle_day(data, state, day_battles)
	# A line held another day, read after the stances have settled.
	CampSystem.finish_day(data, state, state.absolute_day())
	ArmyTraining.camp_day(data, state)
	# the sieges' and the raids' mode changes (HostMind.set_mode's host_mode
	# events) join the day's record of the hosts; their news is the battle letter's
	day_ai.append_array(HostNews.among(day_siege))
	day_ai.append_array(HostNews.of_rows(day_raid.filter(func(e: Dictionary) -> bool: return e.has("type"))))
	BattleLetters.route(data, state, day_battles + SiegeSystem.battles_called_off(day_siege),
		SiegeSystem.news(day_siege), RaidSystem.news(day_raid))
	SiegeLetters.route(data, state, day_siege)
	TownLetters.route(data, state, day_siege)
	# The crown's sight, once a day
	# when every column has marched and fought: the rumour's host ghost on its
	# day, each foe the crown sees refreshed where it stands, the stale and
	# the destroyed forgotten.
	Sight.update(data, state)
	# The supply lines' day: the towns
	# refill their garrisons, the wagons roll, before the host eats.
	# a supply warrant a courier delivered today sets its wagons out: said first
	day_supply = SupplyLines.delivered_events(day_couriers)
	__supply = SupplyToday.new()
	day_supply.append_array(SupplyLines.day_step(data, state, __supply))
	# The host eats a day of its month.
	ArmyStores.eat_day(data, state, __supply)
	var foes_food := EnemyHostMarch.eat_day(data, state) + EnemyFood.from_spies(day_couriers) + EnemyFood.note_day(data, state)
	var food_news := MissiveWriter.host_news(data, state, foes_food)
	if food_news != null:
		MissiveLog.add(data, state, food_news)
	day_ai.append_array(foes_food)
	# A hungry host loses heart every day.
	ArmyStores.hunger_day(data, state, __supply)
	# Living off the land and desertion: after the meal, so the warnings below
	# read what foraging left.
	day_conduct = ArmyConduct.day_step(data, state, __supply)
	# Assembly completes at the day-end; the new unit first acts tomorrow.
	RecruitmentSystem.step_day(data, state)
	# The day's supply warnings, read off what the host has left after eating.
	day_supply.append_array(SupplyLines.warn_day(data, state, __supply))
	# The month's economy is computed a bucket a day.
	RealmEconomy.step_day(data, state)
	HouseMen.step_day(data, state)
	# a foreign host across the border drops its realm's standing
	ForeignCourts.step_day(data, state)
	ArmyPay.step_day(data, state)
	# after the day's pay, so the last free day is still the house's
	HouseLevies.step_day(data, state)
	# a house's unpaid regiment held by a battle goes home the day it is free
	ArmyPay.unpaid_leave(data, state)
	Companies.step_day(data, state)
	Revolts.step_day(data, state)
	__bring_defeat(state)
	# day_supply holds all of the day's supply news now
	ArmyLetters.file(data, state, day_supply + day_conduct)
	Inquiries.step_day(data, state)

## A war lost today has its scene today.
func __bring_defeat(state: GameState) -> void:
	var scene := FactionCourse.bring_defeat(data, state)
	if scene != "":
		events.open_beat(state, scene)

## The regiments that came to rest on the last day and were not told of before
## (ArmyMarch.untold_arrivals), for the news bar.
var day_arrivals: Array = []

## The couriers' events of the last day (CourierArrivals.ride_day), for the news bar.
var day_couriers: Array = []

## The supply lines' events of the last day (SupplyLines.day_step), for the
## marshal's dispatches.
var day_supply: Array = []

## The foraging and desertion events of the last day (ArmyConduct.day_step),
## for the marshal's report.
var day_conduct: Array = []

## The battles' events of the last day (BattleDay.settle_day), for the
## battle report.
var day_battles: Array[BattleNews] = []

## The sieges' events of the last day (HostSieges.settle_day), the quiet
## siege_day included; the battle letter carries SiegeSystem.news of them.
var day_siege: Array[WarNews] = []

## The raids' events of the last day (RaidSystem.settle_day: raid_spoils,
## raid_begin, the quiet raid_day, host_mode); the battle letter carries
## RaidSystem.news of them.
var day_raid: Array = []

## The hosts' events of the last day (EnemyAi.step_day then think_day:
## host_advance, host_mode), for the host-news letter.
var day_ai: Array[HostNews] = []

## The buildings the last advance() left idle that were working the month before,
## [{cell, building, missing}] in cell then code order, for
## the news bar, ONCE per spell idle; never in the TickReport.
var newly_idle: Array = []

## The families that began to withhold dues in the month last settled
## (HouseContract.settle_month), read by _settle_month after the tick has moved;
## never saved.
var began_withholding: Array[String] = []

## The steward's report on the month being settled, from its figures (__month_towns) to its
## filing (__month_concerns); null in the opening tick. Never saved.
var steward_letter: Missive = null

## The month's hazard news (Hazards: the toll, then the endings), for the news bar.
var month_hazard_news: Array = []

func _newly_idle(state: GameState, was_idle: Dictionary) -> Array:
	var out: Array = []
	var keys: Array = state.idle_buildings.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for key: String in keys:
		var codes: Array = (state.idle_buildings[key] as Array).duplicate()
		codes.sort()
		for code: String in codes:
			if not code in (was_idle.get(key, []) as Array):
				out.append({"cell": int(key), "building": code,
					"missing": IndustrySystem.missing_of(data, state, int(key), code)})
	return out


func advance(state: GameState) -> TickReport:
	if state.tick == 0 and state.day_resolution == null:
		__restore_day(DayJournal.new())
		return _settle_month(state)
	var out := resolve_day(state, true)
	return out.report if out.status == Progress.COMPLETE else null


## What moves a purse at the month's end, as the month settles it (__month_pieces), a piece at a time: for
## a copy of the state and an engine of its own (MonthAhead), since it writes this one's report.
func purse_pieces(work: GameState) -> Array[Callable]:
	last_month_report = TickReport.new()
	var pieces: Array[Callable] = [
		func() -> void: __month_income(work, last_month_report),
		func() -> void: __month_costs(work, last_month_report),
		func() -> void: __month_goods(work, last_month_report),
		func() -> void: ArmyPay.settle_month(data, work),
		func() -> void: ForeignCourts.settle_month(data, work),
	]
	# the camp laws a law a piece: all at once they are a frame's worth
	var laws: Dictionary[String, bool] = {}
	for row in data.law_effects:
		if not row.once:
			laws[row.law_code] = true
	# lambdas, which keep this engine alive as the caller drops it; a bound method would not
	for law: String in laws:
		pieces.append(func() -> void: __month_camp_laws(work, last_month_report, law))
	pieces.append(func() -> void: __month_development(work, last_month_report))
	return pieces


func _settle_month(state: GameState) -> TickReport:
	for piece: Callable in __month_pieces(state):
		piece.call()
	return last_month_report


## The month's settlement, in order, into a new `last_month_report`.
func __month_pieces(state: GameState) -> Array[Callable]:
	var pieces: Array[Callable] = [
		# the month that just ended is settled BEFORE the tick moves: its lines are the month's own
		# (growth of tick t), and the ledger reasons carry its tick
		func() -> void:
			last_month_report = TickReport.new()
			__month_income(state, last_month_report),
		# the same goods into the towns that hold them: the metrics just raised are the towns' sums
		func() -> void: TownStores.deposit_month(data, state),
		func() -> void: __month_costs(state, last_month_report),
		func() -> void: __month_goods(state, last_month_report),
	]
	for share in WEALTH_SHARES:
		pieces.append(__month_wealth.bind(state, share))
	pieces.append_array([
		func() -> void: __month_towns(state),
		func() -> void:
			ArmyPay.settle_month(data, state)
			ArmyPay.settle_arrears(data, state)
			Companies.settle_month(data, state)
			ArmySystem.settle_month(data, state, __supply),   # wounded return, morale drifts toward what the stores just refilled allow
		func() -> void: __month_houses(state, last_month_report),
		func() -> void: __month_laws(state, last_month_report),
		func() -> void: __month_supply(state),
		func() -> void: __month_turn(state, last_month_report),
		func() -> void: __month_concerns(state, last_month_report),
		func() -> void: __month_offers(state, last_month_report),
	])
	return pieces


## Share `share` of the provinces' wealth rates (WEALTH_SHARES); the last settles the tiers.
func __month_wealth(state: GameState, share: int) -> void:
	if share == 0:
		__wealth_rates = {}
	__wealth_rates.merge(Intel.wealth_rates(data, state, share, WEALTH_SHARES))
	if share == WEALTH_SHARES - 1:
		# The provinces' wealth tiers are settled with the month: state, so
		# no reader's timing can decide what a spy's report says.
		state.wealth_tiers = Intel.tiers_of(__wealth_rates)
		__wealth_rates = {}


func __month_goods(state: GameState, r: TickReport) -> void:
	# Buildings eat: with this month's goods in, the lord's input buildings buy
	# next month's inputs, or stand idle. The province key and
	# the realm signature carry idle_buildings, so only a
	# province whose idle set moved goes stale — and the tick below stales them
	# all anyway, to be recomputed by the day buckets, not in one lump at the
	# month's turn.
	var was_idle: Dictionary = state.idle_buildings.duplicate(true)
	for line in IndustrySystem.settle_month(data, state):
		_apply(r, state, line.metric, line.delta, line.reason)
	newly_idle = _newly_idle(state, was_idle)
	# The war workshops: this
	# month's civil goods are in; turn the lord's share into arms before the
	# supply lines ship.
	for line in WorkshopSystem.settle_month(data, state):
		_apply(r, state, line.metric, line.delta, line.reason)
	# The trade tolls: after the workshops, with the month's other flows. A
	# toll reads only ownership, the deals and the steward, and pays into the
	# TREASURY, which neither the workshops (the lord's goods) nor the supply
	# lines (the strategic goods) touch — so its place among them changes no
	# figure; it stands here, before the supply lines. The month's dues and
	# the loans due and salaries (_settle_economy) are settled before it, so a
	# toll is in the treasury for the month's tribute
	# (ForeignCourts.settle_month) and for next month's loans.
	for line in MarketSystem.settle_month(data, state):
		_apply(r, state, line.metric, line.delta, line.reason)
	GoodsFactor.settle_month(data, state)


func __month_towns(state: GameState) -> void:
	# Whatever else moved the strategic pools this month (the workshops'
	# lines, the industry's inputs) is settled into the towns.
	TownStores.reconcile(data, state)
	# The steward's report on the month just settled: ground
	# truth. Its figures are taken here, and it is filed once the council's
	# concerns are known (__month_concerns), which say whether anything is wrong. The reign's OPENING tick (tick 0, run once at the
	# start before any day is played) settles no real month, so it files no
	# report — tick is 0 here only on that one call;
	# every later settled month has already been incremented past it.
	steward_letter = null
	if state.tick > 0:
		steward_letter = MonthLetters.steward(data, state, state.tick)
	# The houses that began to withhold are told in ONE letter, the opening
	# tick's too: a house may open the reign ill-disposed.
	if not began_withholding.is_empty():
		MissiveLog.add(data, state, MonthLetters.dues_withheld(data, state, began_withholding))


func __month_houses(state: GameState, r: TickReport) -> void:
	# What a house remembers of the month's service and pay, after the pay.
	HouseLevies.settle_month(data, state)
	# A house's regiments pass with the province they were raised from
	# (ECONOMY_SYSTEM.md §5.1), after the month's pay, so the days a house kept
	# a regiment are charged to that house.
	HouseLevies.settle_owners(data, state)
	# The month abroad (ECONOMY_SYSTEM.md §7): trade moves each foreign realm's
	# standing and its treasury refills, after the men's pay (§8); the tribute's
	# treasury lines are the month's report's.
	r.metric_deltas.append_array(ForeignCourts.settle_month(data, state))
	# The columns that lived off the land settle their month right after it, so
	# the drift and the wound recovery above do not undo the foraging's gain
	# and wounds. Once per advance: once a month, the reign's opening tick
	# included (no unit has foraged then).
	ArmyConduct.settle_units(data, state)


func __month_laws(state: GameState, r: TickReport) -> void:
	__month_camp_laws(state, r)
	__month_development(state, r)


## The camp laws' month (`only`: that law's alone): each realm line scaled by the share of the
## host's men under its value.
func __month_camp_laws(state: GameState, r: TickReport, only := "") -> void:
	for line in LawEffects.month_lines(data, state, only):
		_apply(r, state, line.metric, line.delta, line.reason)


func __month_development(state: GameState, r: TickReport) -> void:
	# The development axes' month: the
	# laws' drift and the untended decay, one DEVELOPMENT outcome.
	DevelopmentSystem.settle_month(data, state)
	# Their tier effects pay AFTER the settlement, so a tier reached this month
	# pays this month.
	for line in DevelopmentSystem.month_lines(data, state,
			Units.cavalry_heads(data, data.resolve_realm("player_realm"), state)):
		_apply(r, state, line.metric, line.delta, line.reason)


func __month_supply(state: GameState) -> void:
	# The marshal's month: his
	# report, his skims banked, the lines' counters reset.
	var supply_rows := SupplyLines.settle_month(data, state)
	if state.tick > 0:
		MissiveLog.add(data, state, MonthLetters.marshal(data, state, state.tick, supply_rows))
	# The hazards take their month's toll.
	month_hazard_news = ArmySystem.settle_hazards(data, state)
	# The enemy's realm brings the month's food to the camps of its hosts.
	HostDepots.settle_month(data, state)


## The tick moves; what follows belongs to the month that begins.
func __month_turn(state: GameState, r: TickReport) -> void:
	state.tick += 1
	state.day = 1
	month_hazard_news.append_array(Hazards.settle_month(data, state))
	r.tick = state.tick
	r.season = state.season()
	r.year = state.year()
	r.outcomes = state.recent_outcomes
	state.recent_outcomes = []
	_drift(state, r)
	r.relationship_deltas = RelationshipGraph.drift(state, data)
	r.claim_resolutions = ClaimLedger.resolve_due(data, state, state.tick)
	for at in state.promises.size():
		if state.promises[at].is_open() and state.promises[at].months_left(state) < 0:
			var promise := RoyalPromise.settle(state, at, RoyalPromise.BROKEN)
			var who := promise.to
			if state.characters.has(who):
				var c: Character = state.characters[who]
				c.change_opinion(int(data.bal("promise_broken_opinion")),
					Msg.make("opinion.reason.promise_broken", {"code": promise.order}), state.tick)
				if not "grudge" in c.flags:
					c.flags.append("grudge")
			r.promise_events.append(promise)
	r.relationship_deltas.append_array(CouncilDebates.settle_month(data, state))
	# After the month's opinions have moved, before the council's matter is chosen; the new
	# tie first, since a faction holds together by its members' ties.
	r.relationship_deltas.append_array(CourtTies.settle_month(data, state))
	FactionFounding.end_spent(data, state)
	FactionCourse.settle_month(data, state)
	FactionFounding.settle_month(data, state)
	ChapterArcs.settle_month(data, state)
	Bond.open_month(data, state)
	CapitalGuard.settle_month(data, state)


## What the council finds grave as the new month begins, and the Steward's report, which says whether anything is.
func __month_concerns(state: GameState, r: TickReport) -> void:
	r.concerns = ConcernScanner.today(state, data, r)
	if steward_letter != null:
		MonthLetters.steward_judges(state, steward_letter, r.concerns)
		MissiveLog.add(data, state, steward_letter)


## What the council proposes about it, and the month's books closed.
func __month_offers(state: GameState, r: TickReport) -> void:
	r.suggestions = suggestions.generate(state, r.concerns, r.income("treasury"))
	SuggestionGenerator.remember(state, r.suggestions)
	Remarks.settle_month(data, state, r)
	r.event = events.roll(state)
	MilitaryRoster.forget_spent(state)
	FirstMonthLetters.settle_month(data, state, state.tick - 1)
	r.purses = Purses.close_month(state)

## The month's money at once, as its three pieces settle it (__month_pieces).
func _settle_economy(state: GameState, r: TickReport) -> void:
	__month_income(state, r)
	TownStores.deposit_month(data, state)
	__month_costs(state, r)


## The month's settlement: the tax of the crown's own manors to the lord's
## purse, the dues of every house of the realm to the crown's treasury
## (HouseContract.settle_month moves the houses' purses), the crown's share of
## the other goods. Whole gold, from RealmEconomy's sums. Fills
## `began_withholding` with the families that began to withhold this month.
func __month_income(state: GameState, r: TickReport) -> void:
	# Every key is there: GameState.default_metrics is the one place a
	# metric's presence is settled, for a fresh campaign and an old save alike.
	HouseContract.ensure(data, state)
	var p := RealmEconomy.purses(data, state)
	__month_split = p
	began_withholding = HouseContract.settle_month(data, state, p.houses)
	# Two purses. The LORD's: the tax of the manors the player's house holds and
	# the goods of the provinces it controls, in full.
	_apply(r, state, "lord_gold", float(p.lord.tax + p.lord_uncounted), Msg.make("world.month.lord_tax"))
	_apply(r, state, "lord_gold", float(-p.lord_uncounted), Msg.make("world.month.empty_seat"))
	_apply(r, state, "lord_strategic", float(p.lord.strategic), Msg.make("world.month.lord_strategic"))
	_apply(r, state, "lord_civil", float(p.lord.civil), Msg.make("world.month.lord_civil"))
	# The CROWN's treasury and stores: the houses' dues, and its share of every
	# other province's goods.
	_apply(r, state, "treasury", float(p.crown.tax + p.crown_uncounted), Msg.make("world.month.crown_tax"))
	_apply(r, state, "treasury", float(-p.crown_uncounted), Msg.make("world.month.empty_seat"))
	_apply(r, state, "strategic", float(p.crown.strategic),
		Msg.make("world.month.crown_strategic"))
	_apply(r, state, "grain", float(p.crown.civil), Msg.make("world.month.crown_civil"))


## What the month costs: the loans due (CrownLoans.settle_month), the ministers' salaries and the
## court's ration; and what the lord's own fields and walls bring, the harvest in autumn.
func __month_costs(state: GameState, r: TickReport) -> void:
	var m := state.metrics
	var p := __month_split
	__month_split = null
	_set_metric(r, m, "tax_income", float(p.lord.tax + p.crown.tax), Msg.make("world.month.tax_income"))
	# The court is the crown's: its ministers and its table.
	var paid := RealmEconomy.salaries(data, state)
	# Loans due are paid before the ministers (ECONOMY_SYSTEM.md §8), weighed
	# against the month's income for the church, the tolls not yet in.
	r.metric_deltas.append_array(CrownLoans.settle_month(data, state, p.crown.tax - paid))
	_apply(r, state, "treasury", float(-paid), Msg.make("world.month.salaries"))
	var people := RealmEconomy.court_people(data, state)
	var ration := RealmEconomy.ration_of(data, state)
	_apply(r, state, "grain", float(-ration), Msg.make("world.month.ration"))
	# The harvest and the buildings are the lord's own fields and walls.
	if Calendar.season_name(state.tick + 1) == "Autumn":
		_apply(r, state, "lord_civil", float(int(roundf(float(people) / 1000.0 * data.bal("harvest_civil_per_1000")))),
			Msg.make("world.month.harvest"))
	var built := ManorBuildings.crown_building_effects(data, state)
	_apply(r, state, "lord_gold", float(int(built["treasury"])), Msg.make("world.month.rents"))
	_apply(r, state, "lord_civil", float(int(built["grain"])), Msg.make("world.month.mills"))
	# The floor is a line like any other (invariant 4): what could not be
	# eaten is written off with its reason, never cut silently.
	for pool: String in ["grain", "lord_civil"]:
		if m[pool] < 0.0:
			_apply(r, state, pool, -m[pool], Msg.make("world.month.floor"))
	if data.bal("economy_check_full") > 0.0:
		var bad := RealmEconomy.check_full(data, state)
		if not bad.is_empty():
			push_error("economy_check_full: %d province(s) differ from the cache: %s" % [bad.size(), str(bad[0])])


func _drift(state: GameState, r: TickReport) -> void:
	var m := state.metrics
	var cap := data.bal("admin_base")
	if state.council.has("chancellor"):
		var ch: Character = state.characters[state.council["chancellor"]]
		var capacity_bonus_per_skill: float = data.seats["chancellor"].capacity_per_skill
		cap += ch.skills["sk_admin"] * capacity_bonus_per_skill
	cap += EmptySeats.vacancy_cost(data, state, "admin_capacity")
	# an empty seat and a strong faction together may take more than there is
	cap = maxf(0.0, cap + FactionSystem.admin_capacity(data, state))
	_set_metric(r, m, "admin_capacity", cap, Msg.make("world.month.admin"))
	# What the crown's finished buildings do each tick: a
	# chapel's sermons, a hall's order, its walls (the gold and the goods
	# are settled with the month, in _settle_economy).
	var built := ManorBuildings.crown_building_effects(data, state)
	_apply(r, state, "church_opinion", float(built["church_opinion"]), Msg.make("world.month.chapels"))
	_apply(r, state, "peasant_contentment", float(built["peasant_contentment"]), Msg.make("world.month.lords_in_residence"))
	_apply(r, state, "unrest", float(built["unrest"]), Msg.make("world.month.walls"))
	# The hazards' toll on the realm (a lean year's hunger, PROLOGUE_ACTS.md §3.4).
	for toll in Hazards.realm_toll(data, state):
		_apply(r, state, toll.metric, toll.delta, toll.reason)
	var unrest_delta := RealmEconomy.tax_unrest(data, state)
	if m["grain"] <= 0.0:
		unrest_delta += data.bal("unrest_famine")
	_apply(r, state, "unrest", unrest_delta, Msg.make("world.month.tax_pressure"))
	_drift_toward(r, state, "peasant_contentment", data.bal("drift_baseline"), data.bal("contentment_drift"), Msg.make("world.month.life_goes_on"))
	var name_rate := "legitimacy_mend" if m["legitimacy"] < data.bal("drift_baseline") else "legitimacy_drift"
	_drift_toward(r, state, "legitimacy", data.bal("drift_baseline"), data.bal(name_rate), Msg.make("world.month.memory_settles"))
	_apply(r, state, "legitimacy", EmptySeats.vacancy_cost(data, state, "legitimacy"), Msg.make("world.month.empty_seat"))
	_drift_toward(r, state, "church_opinion", data.bal("drift_baseline"), data.bal("church_drift"), Msg.make("world.month.sermons_soften"))
	for moved: Change.OfMetric in [
			ArmyTraining.wear_month(data, state, Msg.make("world.month.drills_lapse")),
			ArmyTraining.untended_month(data, state, -EmptySeats.vacancy_cost(data, state, ArmyTraining.FIGURE), Msg.make("world.month.empty_seat"))]:
		if moved.delta != 0.0:
			r.metric_deltas.append(moved)
	# what the month's orders, laws and events summed to is cut only here, so that they weigh against one another
	for metric: String in m:
		if WorldLedger.in_points(data, metric):
			m[metric] = clampf(m[metric], 0.0, 100.0)

## `reason` is a sentence, or a message (Msg) — a law's month line is one.
func _apply(r: TickReport, state: GameState, metric: String, delta: float, reason: Variant) -> void:
	if is_zero_approx(delta):
		return
	Purses.move(state, metric, delta, reason)
	r.metric_deltas.append(Change.OfMetric.new(metric, delta, reason))

func _set_metric(r: TickReport, m: Dictionary, metric: String, value: float, reason: Variant) -> void:
	var delta: float = value - m[metric]
	m[metric] = value
	if not is_zero_approx(delta):
		r.metric_deltas.append(Change.OfMetric.new(metric, delta, reason))

func _drift_toward(r: TickReport, state: GameState, metric: String, baseline: float, rate: float, reason: Variant) -> void:
	var delta := clampf(baseline - float(state.metrics[metric]), -rate, rate)
	_apply(r, state, metric, delta, reason)
