class_name Kernel
extends RefCounted
## The kernel: the one object that holds a running
## campaign — `data`, `state`, the `TickEngine` — and the only code that
## changes it. docs/architecture/KERNEL_INTERFACE.md is its interface.
##
## Writes are queued. `post(kind, args)` puts a command on the inbound
## queue and returns its id. `step()` takes the whole inbound queue and runs
## it in order; each command's reply goes on the outbound queue under the
## same id, and so does every event the step raised (id 0). `drain_outbox()`
## hands the outbound queue over and empties it.
##
## Reads are synchronous. `state` and `data` are read directly; a computed
## read goes through `query(kind, args)`. Nothing outside this folder writes
## what the kernel holds, by any route (the write seal, below, checks it).
##
## The kernel sees no seconds and no threads: time advances only by the
## `advance_day` / `next_tick` commands, and every caller is on the main
## thread.

## What start_campaign / load_campaign reply. OK is 0: test a reply with
## `== Kernel.Result.OK`, never as a bool.
enum Result { OK = 0, NO_SAVE = -1, MAP_MISSING = -2, PERSONNEL = -3, ORGANIZATION = -4,
	OUTDATED = -5, CAMPAIGN_INVALID = -6,
	NEWER_SAVE = -7, DAMAGED_SAVE = -8 }

## The static design data (the tables under data/ and the map pack).
var data: DataRepository
## The running campaign's state; null before a campaign and after a restart.
var state: GameState
## The day and month machinery of the running campaign; null with no state.
var engine: TickEngine
## What the views ask about the units.
var units: UnitAnswers
## What the player's words ask: what a person and a unit are called.
var names: NameAnswers
## ... about the land, its month and its realm, its laws, what it learns, and the crown's sieges.
var land: LandAnswers
var realm: RealmAnswers
var laws: LawAnswers
var learning: LearningAnswers
var sieges: SiegeAnswers
## What the views ask about the people at court, who is where and who hears.
var people: PeopleAnswers
## What the views ask about the couriers and the decrees they carry.
var couriers: CourierAnswers
## What the views ask about what the king knows.
var sight: SightAnswers
## What the views ask about the supply lines.
var supply: SupplyAnswers
## What the views ask about the battles.
var battles: BattleAnswers
## What the views ask about the letters.
var letters: LetterAnswers
## What the views ask about the council and the story before the crown.
var court: CourtAnswers
## What the views ask about orders before they are given, the WAR ROOM's drafts among them.
var orders: OrderAnswers
## The WAR ROOM's plans.
var plans: PlanAnswers
## What the views ask about raising units.
var muster: MusterAnswers
## What the WAR ROOM's table asks: its pieces, pennants and hints.
var war_room: WarRoomAnswers
## The cards of the LEFT column.
var cards: CardAnswers
## What the views ask about the time of the reign.
var time: TimeAnswers
## What the views ask about the month under way.
var month: MonthAnswers
## What the LEDGER asks.
var ledger: LedgerAnswers
## The month's report, from the last month that closed.
var current_report: TickReport
## Makes a new campaign from (data, seed): CampaignFactory.new_campaign unless
## the test suite hands its cached copier here (tests/session_test.gd).
var campaign_maker: Callable = CampaignFactory.new_campaign
## The campaign preview_campaign made, until a reign begins.
var __preview: GameState
var __preview_seed := 0

## The kernel's own reason behind the last non-OK Result ("" after an OK): a
## message, or a String that is itself data (SaveLoad's code, a map id);
## data for CampaignMessages, not player wording.
var last_error_detail: Variant:
	get: return __last_error_detail
var __last_error_detail: Variant = ""

## Counts the commands that changed the state the views mirror, for the kernel's own answers (KernelAnswers): who is
## outside hears `state_changed`. The war room's
## plans are kept apart: a plans write raises the `plans_changed` event and
## does not move `revision`, so a crayon stroke redraws nothing else.
var revision: int:
	get: return __revision
var __revision := 0

## Whether the reign holds anything its last save or load does not: what quitting would lose. The
## war room's plans count; the marks of what the player has seen do not.
var unsaved: bool:
	get: return __unsaved
var __unsaved := false

## Whether the write seal runs. Off in release: it hashes the whole state twice a step.
static var check_writes := OS.is_debug_build()

var __inbound: Array[Dictionary] = []
var __outbound: Array[Dictionary] = []
var __next_id := 1
var __steps := 0
var __commands: Dictionary = {}
var __queries: Dictionary = {}
## Set by a command that changed the state the views mirror.
var __changed := false
## The pending decision as last announced (the `decision` event).
var __announced_decision: Dictionary = {}
## What the day that ended last brought, until the reply that tells of it goes out.
var __day_events: Array[KernelEvent] = []
## The last letter told by a `letter_came` event, or older than all that are to be told.
var __letters_told := 0
## The last courier's number when it was last told who sets out.
var __couriers_told := 0
## Whether a day is part-way through (advance_day with `parts`).
var __day_running := false
## The reply of a day another command ran to its end, for the next `advance_day`.
var __day_ended: DayReply = null
## The state's fingerprints (GameState.fingerprints) as the last step left them.
var __seal: Dictionary[String, int] = {}
var __sealed := false
var __sealed_at := 0
## Each subject's `revision` then (SubjectData).
var __sealed_revisions: Array[int] = []
## Whether the next seal reads every record: a reign began, or a fixture ran.
var __seal_in_full := false


func _init(repo: DataRepository) -> void:
	NewsRegister.open()
	data = repo
	sight = SightAnswers.new(data, __state_now, __revision_now)
	units = UnitAnswers.new(data, __state_now, __revision_now, sight)
	names = NameAnswers.new(data, __state_now)
	land = LandAnswers.new(data, __state_now)
	realm = RealmAnswers.new(data, __state_now)
	laws = LawAnswers.new(data, __state_now)
	learning = LearningAnswers.new(data, __state_now)
	sieges = SiegeAnswers.new(data, __state_now)
	people = PeopleAnswers.new(data, __state_now)
	couriers = CourierAnswers.new(data, __state_now, __revision_now)
	supply = SupplyAnswers.new(data, __state_now, __revision_now)
	battles = BattleAnswers.new(data, __state_now, __revision_now)
	letters = LetterAnswers.new(data, __state_now)
	court = CourtAnswers.new(data, __state_now)
	orders = OrderAnswers.new(data, __state_now)
	plans = PlanAnswers.new(data, __state_now)
	muster = MusterAnswers.new(data, __state_now)
	war_room = WarRoomAnswers.new(data, __state_now)
	cards = CardAnswers.new(data, __state_now)
	time = TimeAnswers.new(data, __state_now)
	month = MonthAnswers.new(data, __state_now)
	ledger = LedgerAnswers.new(data, __state_now)
	__commands = {
		&"start_campaign": __start_campaign, &"load_campaign": __load_campaign,
		&"save_campaign": __save_campaign, &"restart": __restart,
		&"advance_day": __advance_day, &"next_tick": __next_tick,
		&"resolve_battle_decision": __resolve_battle_decision,
		&"apply_event_choice": __apply_event_choice, &"try_execute": __try_execute,
		&"form_army_group": __form_army_group, &"disband_army_group": __disband_army_group,
		&"plant_draft": __plant_draft, &"plant_front": __plant_front,
		&"restore_drafts": __restore_drafts, &"strike_draft": __strike_draft,
		&"discard_drafts": __discard_drafts, &"deploy_drafts": __deploy_drafts,
		&"place_plan_piece": __place_plan_piece, &"move_plan_piece": __move_plan_piece,
		&"edit_plan_piece": __edit_plan_piece, &"remove_plan": __remove_plan,
		&"clear_plans": __clear_plans, &"draw_plan": __draw_plan,
		&"reshape_plan": __reshape_plan, &"shift_plan": __shift_plan,
		&"restyle_plan": __restyle_plan, &"restore_plans": __restore_plans,
		&"move_to": __move_to, &"mark_missive_read": __mark_missive_read,
		&"mark_missives_seen": __mark_missives_seen, &"mark_card_seen": __mark_card_seen, &"mark_matters_heard": __mark_matters_heard, &"keep_council_phase": __keep_council_phase, &"hear": __hear,
		&"apply_order": __apply_order,
		&"dev_run_on": __dev_run_on, &"dev_gold": __dev_gold, &"dev_event": __dev_event,
		&"hold_day_before_month_end": __hold_day_before_month_end, &"fixture": __fixture,
		&"adopt_state": __adopt_state,
	}
	__queries = {
		&"pending_decision": __pending_decision, &"battle_view": __battle_view,
		&"review_drafts": __review_drafts, &"event_costs": __event_costs,
		&"order_cost": __order_cost,
	}


# --- The answers ---------------------------------------------------------------

## What the objects that answer for a subject read; methods, since a lambda would keep the kernel alive.
func __state_now() -> GameState: return state
func __revision_now() -> int: return __revision


# --- The queues ---------------------------------------------------------------

## Puts one command on the inbound queue; returns its id (1, 2, 3 … within this
## kernel). Nothing runs until the next step.
func post(kind: StringName, args: Array = []) -> int:
	assert(__commands.has(kind), "unknown kernel command: %s" % kind)
	var id := __next_id
	__next_id += 1
	__inbound.append({"id": id, "kind": kind, "args": args})
	return id

## Runs every command queued so far, in the order posted. A command posted
## while the step runs waits for the next step.
func step() -> void:
	if not __day_running:
		__check_seal()
	__steps += 1
	var batch := __inbound
	__inbound = []
	for cmd: Dictionary in batch:
		__changed = false
		if __day_running and cmd["kind"] != &"advance_day":
			__day_ended = __advance_day()
			__unsaved = true
		var reply: Variant = (__commands[cmd["kind"]] as Callable).callv(cmd["args"])
		if __changed and state != null:
			StoryWatch.settle(data, state)
		# A command's events go out before its reply, so whoever handles the
		# reply already sees what the events changed (the clock's holds).
		# That the state has changed goes first: whoever hears the others reads it as it is now.
		if __changed:
			__event(&"state_changed")
		__announce_decision()
		__announce_day(cmd["kind"])
		__announce_letters(cmd["kind"])
		__announce_couriers()
		__outbound.append({"id": cmd["id"], "kind": cmd["kind"], "reply": reply})
		if __changed:
			__revision += 1
		__note_unsaved(cmd["kind"], reply)
	if not __day_running:
		__seal_state()

## What the command that replied `reply` leaves unsaved (`unsaved`).
func __note_unsaved(kind: StringName, reply: Variant) -> void:
	match kind:
		&"save_campaign":
			if reply:
				__unsaved = false
		&"load_campaign":
			if reply == Result.OK:
				__unsaved = false
		&"restart":
			__unsaved = false
		&"mark_missive_read", &"mark_missives_seen", &"mark_card_seen", &"mark_matters_heard":
			pass
		_:
			if __changed:
				__unsaved = true

## The outbound queue, emptied: replies `{id, kind, reply}` in the order their
## commands ran, and events `{id: 0, kind, payload}` where they were raised.
func drain_outbox() -> Array[Dictionary]:
	var out := __outbound
	__outbound = []
	return out

## Whether commands wait for the next step.
func has_pending() -> bool:
	return not __inbound.is_empty()

## A computed read: changes nothing, returns copies or values, never a
## reference into the state.
func query(kind: StringName, args: Array = []) -> Variant:
	assert(__queries.has(kind), "unknown kernel query: %s" % kind)
	return (__queries[kind] as Callable).callv(args)

## The command kinds `post` accepts.
func command_kinds() -> Array:
	return __commands.keys()

## The query kinds `query` accepts.
func query_kinds() -> Array:
	return __queries.keys()


func __event(kind: StringName, payload: Variant = null) -> void:
	__outbound.append({"id": 0, "kind": kind, "payload": payload})

## The `decision` event: the pending decision changed ({} when none is left).
func __announce_decision() -> void:
	var pending := __pending_decision()
	if pending.hash() == __announced_decision.hash():
		return
	__announced_decision = pending.duplicate(true)
	__event(&"decision", pending.duplicate(true))

## The events of a day that is over, with the reply that tells of it; none of the days played at once (dev_run_on).
func __announce_day(kind: StringName) -> void:
	if __day_ended != null:
		return
	if kind == &"advance_day":
		for event in __day_events:
			__tell(event)
	__day_events = []

func __tell(event: KernelEvent) -> void:
	__event(event.kind, event)


## The commands whose letters are not told as new: they begin a reign, arrange one, or play many days at once.
const __UNTOLD: Array[StringName] = [&"start_campaign", &"load_campaign", &"restart", &"adopt_state", &"fixture",
	&"next_tick", &"dev_run_on"]

## The `letter_came` events of the letters written since the last, in the order they were written: those of an
## order as it is given, those of a day once it is over, with the reply that tells of it, and with them those of
## an order given meanwhile.
func __announce_letters(kind: StringName) -> void:
	if state == null or __day_ended != null:
		return
	if kind in __UNTOLD:
		__letters_told = __letters_before_the_day()
	elif state.day_resolution == null:
		while __letters_told < state.next_missive_id:
			__letters_told += 1
			__tell(KernelEvent.LetterCame.new(__letters_told))

## The `courier_set_out` events of those whose first day on the road is still to come, each once: with the command
## that sent them, or with the day that did; as a reign begins, of all who wait.
func __announce_couriers() -> void:
	if state == null or __day_running or __day_ended != null or __couriers_told == state.next_courier_id:
		return
	for ride in CourierSystem.setting_out(data, state, __couriers_told):
		__tell(KernelEvent.OfCourier.new(ride))
	__couriers_told = state.next_courier_id

## The last letter there was as the day under way began, or now when none is.
func __letters_before_the_day() -> int:
	var day := state.day_resolution
	return day.journal.start.missive_id if day != null and day.journal.start != null else state.next_missive_id


# --- The write seal -------------------------------------------------------------
# Catches code outside the kernel writing the state without a command: the state
# is hashed as a step ends and compared as the next begins. The comparing pass reads every
# record. The pass that ends a step reads again only the records the step took to write
# (StateRecord), so a kernel write that called no touch() is also found as the next begins. A
# fixture and whoever built a reign may have set any field: after them every record is read.

func __seal_state() -> void:
	__sealed = check_writes and state != null
	if __sealed:
		var was := __seal
		__seal = state.fingerprints(not __seal_in_full)
		if not __seal_in_full:
			__check_subjects(was)
		__sealed_revisions.assign(state.subjects().map(func(subject: SubjectData) -> int: return subject.revision))
		__seal_in_full = false
		__sealed_at = __steps

## A subject whose data the step changed while its `revision` stood still was written past its own methods (SubjectData):
## its table through a variable, or a record of it by the record's own method. A fixture may do that.
func __check_subjects(was: Dictionary[String, int]) -> void:
	var subjects := state.subjects()
	for i in mini(subjects.size(), __sealed_revisions.size()):
		if subjects[i].revision != __sealed_revisions[i]:
			continue
		for field in subjects[i].row_keys():
			if was.has(field) and was[field] != __seal[field]:
				StateRecord.report_shared_write("%s.%s was written in step %d by none of the subject's own methods" \
					% [(subjects[i].get_script() as Script).get_global_name(), field, __steps])


## The fields written since the seal; empty when it holds or none was set.
func __changed_fields() -> Array[String]:
	if not __sealed or state == null:
		return []
	return state.changed_since(__seal)

## For tests: the check without the assertion.
func seal_broken() -> bool:
	return not __changed_fields().is_empty()

func __check_seal() -> void:
	var changed := __changed_fields()
	if changed.is_empty():
		return
	assert(false, ("kernel state written from outside the kernel between step %d and step %d, "
		+ "or in step %d to a record without touch() (StateRecord): "
		+ "only kernel commands may write it (KERNEL_INTERFACE.md §1); changed: %s") % [__sealed_at, __steps + 1, __sealed_at, changed])
	push_error("kernel state written from outside the kernel after step %d; changed: %s" % [__sealed_at, changed])
	__seal_state()   # so one outside write is reported once


# --- Campaign -------------------------------------------------------------------

## The campaign `start_campaign(seed_value)` would begin, to be looked at and never
## written (the title shows it): made once, and the start then takes this very state.
## Null when it cannot be made (CampaignFactory.last_error).
func preview_campaign(seed_value: int) -> GameState:
	if __preview == null or __preview_seed != seed_value or __preview.map_id != data.map_id:
		__preview = campaign_maker.call(data, seed_value)
		__preview_seed = seed_value
	return __preview

## A new reign from `seed_value`. OK, or CAMPAIGN_INVALID with last_error_detail.
func __start_campaign(seed_value: int = 42) -> Result:
	var candidate := preview_campaign(seed_value)
	if candidate == null:
		__last_error_detail = CampaignFactory.last_error
		return Result.CAMPAIGN_INVALID
	__begin_reign(candidate, "new")
	return Result.OK

## Every way a reign begins or ends goes through here, so a new campaign, a
## loaded one and a restart (`reign` null) start from the same clean kernel.
## The caller has validated `reign`. The `reign_began` event says `how`:
## "new", "loaded" or "ended". What the reign before still had to tell is dropped.
func __begin_reign(reign: GameState, how: String) -> void:
	state = reign
	for waiting in __outbound:
		if waiting["id"] == 0 and waiting["kind"] == &"decision":
			__announced_decision = {"dropped": true}   # nobody heard it: told anew
	__outbound = __outbound.filter(func(waiting: Dictionary) -> bool: return waiting["id"] != 0)
	if reign != null:   # a preview is of the reign to come; the title may have made it before a restart ran
		reign.land.lay(LandMap.of(data))   # one built elsewhere, or under another repository
		__preview = null
	engine = TickEngine.new(data) if reign != null else null
	current_report = reign.month_report if reign != null else null
	__day_running = false
	__day_ended = null
	__day_events = []
	__couriers_told = 0
	__last_error_detail = ""
	__changed = true
	__seal_in_full = true
	__event(&"reign_began", how)

## Writes the campaign to `path`, with the speed the clock resumes at.
func __save_campaign(path: String, resume_speed: int = 1) -> bool:
	state.resume_speed = resume_speed
	__changed = true
	return SaveLoad.save_game(state, path)

## Reads the campaign at `path` and makes it the running one. OK, or the
## Result that stopped it (last_error_detail says why); a refused load leaves
## the running campaign and the map pack as they were.
func __load_campaign(path: String) -> Result:
	var loaded := SaveLoad.load_game(path)
	if loaded == null:
		__last_error_detail = SaveLoad.last_error
		match SaveLoad.last_error:
			"outdated": return Result.OUTDATED
			"newer": return Result.NEWER_SAVE
			"corrupt": return Result.DAMAGED_SAVE
		return Result.NO_SAVE
	# The save names its world. Swap the pack in before the state goes live,
	# and refuse rather than silently drop the player into a different map
	# than the one they saved in. Pre-map_id saves ("") keep the default.
	var previous_map := data.map_id
	if loaded.map_id != "" and loaded.map_id != data.map_id:
		if not MapPackLoader.load_map(data, loaded.map_id):
			push_error("load_campaign: save needs map '%s' which is not installed" % loaded.map_id)
			__last_error_detail = loaded.map_id
			return Result.MAP_MISSING
	loaded.land.lay(LandMap.of(data))
	var personnel := MilitaryBootstrap.migrate(data, loaded)
	if not personnel.is_ok():
		if data.map_id != previous_map:
			MapPackLoader.load_map(data, previous_map)
		__last_error_detail = personnel.error
		return Result.PERSONNEL
	ArmyGroups.reconcile(data, loaded)
	var organization := MilitaryReorganization.reconcile(data, loaded)
	if not organization.is_ok():
		if data.map_id != previous_map:
			MapPackLoader.load_map(data, previous_map)
		__last_error_detail = organization.error
		return Result.ORGANIZATION
	__begin_reign(loaded, "loaded")
	# Older saves: what each system added since is computed once from the
	# state that loaded.
	Intel.ensure_wealth_tiers(data, state)  # the wealth tiers
	ArmySystem.ensure(data, state)  # a save from before the carried load: its load and cap now
	EnemyHostMarch.ensure_deployments(data, state)  # restore actual siege deployment without replaying the day
	TownStores.ensure(data, state)  # a save from before the town stores
	MilitaryReorganization.ensure_part_labels(state)  # a save from before the parts of a regiment were numbered
	BattleReport.ensure(state)  # a save from before a battle's entries named their units
	HouseContract.ensure(data, state)  # a save from before the house purses
	ForeignCourts.ensure(data, state)  # a save from before the foreign standing
	HouseLevies.ensure(data, state)  # a save from before the house regiments: their houses, the ones in the field serving
	Hazards.ensure(data, state)
	LawSystem.ensure(data, state)  # a save from before the laws
	DevelopmentSystem.ensure(data, state)  # a save from before the development axes
	KnowledgeBase.ensure(data, state)  # a save from before some of the authored facts
	PrisonerSystem.close_dead(state)  # a save in which a captive died and was still held
	return Result.OK

## Ends the reign: no state, no engine, no report.
func __restart() -> void:
	__begin_reign(null, "ended")


# --- Day ------------------------------------------------------------------------

## One day. Works step; when the day is the tick's last, the tick itself runs
## and the `month_closed` event carries its report. A day that stops short replies
## its status, error and the raw pending `decision`; a kernel error also
## raises `day_stopped`.
##
## With `parts` > 0 it runs that many parts of the day (TickEngine.resolve_day)
## and replies RUNNING until the last; the revision moves only then.
## Any other command first runs the rest of the day, so no order and no save
## meets half a day; the next `advance_day` then gives that day's reply.
func __advance_day(parts := 0) -> DayReply:
	if __day_ended != null:
		var held := __day_ended
		__day_ended = null
		return held
	var ended := state.absolute_day()
	var now := DayStart.of(state)
	var result := engine.resolve_day(state, false, parts)
	__day_running = result.status == Progress.RUNNING
	var reply := DayReply.new(result.status)
	reply.error = result.error
	reply.ended = ended
	if __day_running:
		return reply
	__changed = true
	if result.status != Progress.COMPLETE:
		if not result.is_ok():
			__event(&"day_stopped", result.error)   # a message
		reply.decision = __pending_decision()
		return reply
	if result.ticked:
		__close_month(result.report)
	var journal := result.journal
	# Where the day began (its journal keeps it across a pause and a
	# save); a day begun before the journal kept it reads from here.
	var start := journal.start if journal.start != null else now
	reply.ticked = result.ticked
	reply.ended = result.ended
	__day_events = DayEvents.of(journal, result.ended, engine.newly_idle if result.ticked else [],
		engine.month_hazard_news if result.ticked else [], DayEvents.advanced(data, state, start), engine.battles_over)
	return reply

## A whole month at once (tests, tools, the opening month): its report, or
## null when a decision blocks it.
func __next_tick() -> TickReport:
	if engine == null:
		return null
	var report := engine.advance(state)
	__changed = true
	if report == null:
		return null
	__close_month(report)
	return report

func __close_month(report: TickReport) -> void:
	current_report = report
	state.month_report = report
	state.heard_ids.clear()   # a new month's matters, none heard
	state.heard_all = false
	__event(&"month_closed", report)

## The battle decision the day waits on ({token, kind, battle_id, ...}), or {}
## when none is open.
func __pending_decision() -> Dictionary:
	if state == null or state.day_resolution == null:
		return {}
	var pending := state.day_resolution.pending_decision
	if pending.is_empty() or String(pending.get("selected", "")) != "":
		return {}
	return pending.duplicate(true)

## The player's answer to the pending decision.
func __resolve_battle_decision(token: String, choice: String) -> DecisionReply:
	if state == null or engine == null:
		return DecisionReply.new(DecisionReply.STALE)
	var result := engine.resolve_decision(state, token, choice)
	if result.status == DecisionReply.ACCEPTED:
		__changed = true
	return result

func __battle_view() -> BattleView:
	return BattlePresentation.snapshot(data, state, data.resolve_realm("player_realm"))

## What each answer to the pending event would take (EventSystem.costs): a what-if.
func __event_costs() -> Dictionary:
	return engine.events.costs(state, func(after: GameState, answer: OrderOutcome.OfEvent) -> void:
		AnswerOrders.carry_out(engine.actions, after, answer)) if state != null else {}

## What an order would take now (ActionSystem.cost_of): a what-if. null when it is refused.
func __order_cost(req: ActionRequest) -> EventSystem.Cost:
	return engine.actions.cost_of(req, state) if state != null else null

func __apply_event_choice(choice_id: String) -> OrderOutcome.OfEvent:
	var out := engine.events.apply_choice(choice_id, state)
	if out != null:
		AnswerOrders.carry_out(engine.actions, state, out)
		__changed = true
	return out

## DEV MODE (DevOrders): plays the days on, the whole of each, until the month turns; `tick` is the month that is
## wanted, so a caller asks again until it has come and shows the months go by meanwhile. What waits for an
## answer gets one: an event its first, a battle's decision the commander's.
func __dev_run_on(tick: int) -> Answer:
	var refused := DevOrders.run_refusal(state, tick)
	if not Msg.is_ok(refused):
		return Answer.refused(refused)
	__changed = true
	DevOrders.answer_events(engine.events, engine.actions, state)
	var month := state.tick
	while state.tick == month:
		var day := __advance_day()
		if day.status == Progress.COMPLETE:
			continue
		if day.status != Progress.BLOCKED:
			return Answer.refused(day.error)
		var asked := day.decision
		var answered := __resolve_battle_decision(String(asked["token"]), DevOrders.unattended_choice(data, state, asked))
		if answered.status != DecisionReply.ACCEPTED:
			return Answer.refused(Msg.make("dev.refused.no_answers", {"code": String(asked["kind"])}))
	return Answer.new()

## DEV MODE: `gold` for the treasury.
func __dev_gold(gold: int) -> Answer:
	return __dev_answer(DevOrders.give_gold(state, gold))

## DEV MODE: the story's event `id`, now.
func __dev_event(id: String) -> Answer:
	return __dev_answer(DevOrders.open_event(engine.events, state, id) if engine != null else DevOrders.refusal(state))

func __dev_answer(refused: Dictionary) -> Answer:
	__changed = __changed or Msg.is_ok(refused)
	return Answer.refused(refused)

## Tools only (tools/map3d/bench.gd): roll the day back to 1 once it passes
## `day_ceiling`, so a timed run never reaches the month's end. Replies
## whether it rolled back.
func __hold_day_before_month_end(day_ceiling: int) -> bool:
	if state == null or state.day <= day_ceiling:
		return false
	state.day = 1
	__changed = true
	return true


## Tests and tools only (a scan keeps scripts/ from posting it): `edit` gets
## the state and arranges a fixture, inside a step like every other write.
## With no `edit`, it only counts as a change (the views redraw). Replies
## what `edit` returned.
func __fixture(edit: Callable = Callable()) -> Variant:
	__changed = true
	__seal_in_full = true
	return edit.call(state) if edit.is_valid() else null


## Tests and tools only: begin a reign on a state built elsewhere (a
## scenario fixture), with a fresh TickEngine, as a load would.
func __adopt_state(reign: GameState) -> void:
	__begin_reign(reign, "loaded" if reign != null else "ended")


# --- Orders ---------------------------------------------------------------------

## One order: what it did, or why ActionSystem.validate refused it.
func __try_execute(req: ActionRequest) -> OrderOutcome:
	var err := engine.actions.validate(req, state)
	if not Msg.is_ok(err):
		return OrderOutcome.refused(req.action_code, err)
	var known := state.event_state.last_action_tick.duplicate()
	var outcome := engine.actions.execute(req, state)
	engine.events.withdraw_settled(state)
	__changed = true
	__explain(known, [outcome])
	return outcome

## The `order_explained` events of orders just carried out (OrderLessons); `known` is when each kind
## was last given before them.
func __explain(known: Dictionary, outcomes: Array[OrderOutcome]) -> void:
	for outcome in outcomes:
		var lesson := OrderLessons.of(data, state, current_report, known, outcome)
		if lesson != null:
			known[lesson.kind] = state.tick
			__event(&"order_explained", lesson)

## Armies as selection groups: the
## crown's bookkeeping, not an order.
func __form_army_group(codes: Array) -> ArmyGroups.Formed:
	var out := ArmyGroups.form(data, state, codes, Msg.make("army.group.reason.formed_by_crown"))
	if out.is_ok():
		__changed = true
	return out

func __disband_army_group(id: String) -> bool:
	var done := ArmyGroups.disband(data, state, id, Msg.make("army.group.reason.disbanded_by_crown"))
	__changed = __changed or done
	return done

## Free movement within the current region (no time
## cost). False (and nothing moves) for an unknown or out-of-region location.
func __move_to(location_code: String) -> bool:
	if state == null or not LocationSystem.can_move(data, state, location_code):
		return false
	state.current_location = location_code
	__changed = true
	return true

## The words a speaker said, heard by `heard_by` (CourtSpeech.hear). Replies
## whether anyone heard them.
func __hear(speaker: String, text: String, heard_by: Array) -> bool:
	var heard := CourtSpeech.hear(data, state, speaker, text, heard_by)
	__changed = __changed or heard
	return heard

## A typed order's answer from the model (scripts/llm/ made the call and
## ResponseValidator read it): the kernel applies its actions, world deltas and court
## reaction through OrderPipeline. Replies OrderPipeline.apply_order's result.
func __apply_order(answer: CourtAnswer) -> OrderPipeline.Done:
	var known := state.event_state.last_action_tick.duplicate()
	var out := OrderPipeline.apply_order(data, state, engine, answer, "order")
	engine.events.withdraw_settled(state)
	__changed = true
	__explain(known, out.executed)
	return out


# --- The war room's drafts and plans ---------------------------------------------

## Pencilled, not sent.
func __plant_draft(code: String, draft: WarDraft) -> void:
	WarDrafts.plant(state, code, draft)
	__changed = true

## A blue front drawn for `codes` (WarFront.plant).
func __plant_front(stroke_id: String, codes: Array) -> WarDrafts.Outcome:
	if state == null:
		return WarDrafts.Outcome.new()
	var out := WarFront.plant(data, state, engine.actions, stroke_id, codes)
	if not out.done.is_empty():
		__changed = true
	return out

func __restore_drafts(drafts: Dictionary[String, WarDraft]) -> void:
	WarDrafts.restore(state, drafts)
	__changed = true

func __strike_draft(code: String) -> bool:
	var done := WarDraft.strike(state, code)
	__changed = __changed or done
	return done

func __discard_drafts() -> void:
	if WarDrafts.any(state):
		state.war_drafts.clear()
		__changed = true

## The resolutions as they would be sealed now (WarDrafts.review): a what-if,
## the live state untouched.
func __review_drafts() -> WarDrafts.Review:
	return WarDrafts.review(data, state, engine.actions)

## Seal and send (WarDrafts.deploy).
func __deploy_drafts() -> WarDrafts.Outcome:
	var out := WarDrafts.deploy(data, state, engine.actions)
	__changed = true
	return out

## A plans write that landed raises `plans_changed`; plans do not move
## `revision`.
func __plans(done: Variant) -> Variant:
	if landed(done):
		__unsaved = true
		__event(&"plans_changed")
	return done

## Whether a plans write landed: true, a new id, or a count above 0.
static func landed(done: Variant) -> bool:
	return (done is bool and done) or (done is String and done != "") or (done is int and done > 0)

func __place_plan_piece(arm: String, heads: int, side: String, at: Vector2, facing_deg: int) -> String:
	return __plans(WarPlans.edit_of(state).place(data, arm, heads, side, at, WarGround.on_land(data, at), facing_deg))

func __move_plan_piece(id: String, to: Vector2, facing_deg: int) -> bool:
	return __plans(WarPlans.edit_of(state).move_piece(data, id, to, WarGround.on_land(data, to), facing_deg))

func __edit_plan_piece(id: String, arm: String, heads: int, side: String) -> bool:
	return __plans(WarPlans.edit_of(state).edit_piece(data, id, arm, heads, side))

func __remove_plan(id: String) -> bool:
	return __plans(WarPlans.edit_of(state).remove(id))

func __clear_plans(kind: String, rect: Rect2) -> int:
	return __plans(WarPlans.edit_of(state).clear(data, kind, rect))

func __draw_plan(kind: String, colour: String, pts: PackedVector2Array, r_px: float, plan_name: String,
		dashed: bool, flip := -1, of := "") -> String:
	return __plans(WarPlans.edit_of(state).draw(data, kind, colour, pts, r_px, plan_name, dashed, flip, of))

func __reshape_plan(id: String, pts: PackedVector2Array, r_px := -1.0) -> bool:
	return __plans(WarPlans.edit_of(state).reshape(data, id, pts, r_px))

func __shift_plan(id: String, offset: Vector2) -> bool:
	return __plans(WarPlans.edit_of(state).shift(data, id, offset))

func __restyle_plan(id: String, changes: Dictionary) -> bool:
	return __plans(WarPlans.edit_of(state).restyle(data, id, changes))

## The room's undo: a snapshot of war_plans put back.
func __restore_plans(snapshot: WarPlans) -> void:
	WarPlans.edit_of(state).restore(snapshot)
	__event(&"plans_changed")


# --- The chapter's cards ---------------------------------------------------------

## The player went on from a full-screen card (ChapterCards): it does not come again.
func __mark_card_seen(card: String) -> bool:
	if state == null or not ChapterCards.mark_seen(data, state, card):
		return false
	__changed = true
	return true


## The ministers `ids` have been heard on the month's matters; with `all`, the whole council.
func __mark_matters_heard(ids: Array, all := false) -> void:
	if state == null:
		return
	var fresh := ids.filter(func(id: Variant) -> bool: return not state.heard_ids.has(String(id)))
	if fresh.is_empty() and (state.heard_all or not all):
		return
	for id: Variant in fresh:
		state.heard_ids.append(String(id))
	state.heard_all = state.heard_all or all
	__changed = true


## The phase of the council's help the king keeps, "" to let it follow the months (CouncilPhase.keep).
## The crown's bookkeeping, not an order. Replies whether anything changed.
func __keep_council_phase(phase: String) -> bool:
	var kept := state != null and CouncilPhase.keep(data, state, phase)
	__changed = __changed or kept
	return kept


# --- Letters --------------------------------------------------------------------

func __mark_missive_read(id: int) -> void:
	if state == null:
		return
	MissiveLog.mark_read(state, id)
	__changed = true

## Letters SEEN: all of them (`id` -1), or one. Raises
## `missives_seen` when any was unseen.
func __mark_missives_seen(id := -1) -> bool:
	if state == null:
		return false
	if not MissiveLog.mark_seen(state, id):
		return false
	__changed = true
	__event(&"missives_seen")
	return true
