class_name DayResolution
extends StateRecord
## The day under way: how far it has come, what it waits on, who marches and what has happened.
## GameState.day_resolution, null between days. TickEngine runs it; whoever writes it takes it with
## `edit_of` after every call into another part of the kernel, for a copy of the state shares it. A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).
##
## A day this build cannot read (`refusal`) keeps its saved row as it is, in `extra`, and no phase.

## Stable phase names are part of the saved day-transaction protocol.
const PHASES: Array[String] = [
	"WORKS", "MARCH_ORDERS_AND_ROUTE_SETUP", "COURIERS", "AI_AND_SCOUT",
	"SIGHTING_AND_INTEL_REFRESH", "FIXED_TACTICAL_SUBSTEPS", "SIEGES", "RAIDS",
	"CAMPS_AND_SIGHTING", "SUPPLY_AND_CONDUCT", "DAILY_ECONOMY", "REPORTS",
	"MONTH_END_IF_NEEDED", "CALENDAR", "COMPLETE",
]
const DEFAULT_SUBSTEP_COUNT := 10
const SUBSTEP_ORDER: Array[String] = ["MARCH", "RECONCILE", "HOST_ARRIVAL", "CONTACT", "ENCOUNTER_DECISION", "BATTLE_STEP"]
const DAY_BATTLE_ORDER: Array[String] = ["CONTACT", "ENCOUNTER_DECISION", "BATTLE_STEP"]
const PROTOCOL := 5
## The kind of a question a day waits on outside its battles: a town of the king's, he in it, is offered terms (SiegeTerms).
const SIEGE_QUESTION := "siege_terms"
## The kind of another: his own mine before a town he besieges begins to give way (SiegeMine).
const SIEGE_EVENT := "siege_event"

var day := 1  ## of its month
var absolute_day := 0
var month_end := false  ## it closes its month
## One of PHASES, `phase_cursor` its place there.
var phase := ""
var substep_index := 0
var phase_cursor := 0
var battle_ids: Array[int] = []  ## the battles that fight in this substep, `battle_index` the next
var battle_index := 0
var battle_step := ""  ## in a substep: "contacted", then "fighting"; "" before its march
var substep_battle_ids: Array[int] = []  ## the battles begun in this substep that stop the clock (BattleStruggle)
var processed_battle_ids: Array[int] = []  ## the battles that have fought today
var decision_sequence := 0
var consumed_tokens: Array[String] = []  ## the questions that were answered
var journal := DayJournal.new()
var substep_count := DEFAULT_SUBSTEP_COUNT
## The order things are done in, saved so that a build with another order does not go on with the day.
var substep_order: Array[String] = []
var day_battle_order: Array[String] = []
var substep_protocol_version := 0
var protocol_version := 0
@export_group(_UNLESS_AT_REST)
var acknowledged_encounters: Array[int] = []  ## the battles whose beginning the king has seen
var march_entries: Dictionary[String, DayColumn] = {}  ## the regiments on the march, by code
## What the day waits on the king for; null for nothing.
var pending_decision: KingQuestion = null


func _new_part(field: String) -> StateRecord:
	return KingQuestion.new() if field == "pending_decision" else super._new_part(field)


func to_dict() -> Dictionary:
	return extra.duplicate(true) if phase == "" else super()


static func begin(p_day: int, p_month_end: bool, p_absolute_day := -1,
		p_substep_count := DEFAULT_SUBSTEP_COUNT) -> DayResolution:
	var begun := DayResolution.new()
	begun.day = p_day
	begun.absolute_day = p_day if p_absolute_day < 0 else p_absolute_day
	begun.month_end = p_month_end
	begun.phase = PHASES[0]
	begun.substep_count = maxi(p_substep_count, 1)
	begun.substep_order.assign(SUBSTEP_ORDER)
	begun.day_battle_order.assign(DAY_BATTLE_ORDER)
	begun.substep_protocol_version = PROTOCOL
	begun.protocol_version = PROTOCOL
	return begun


## The day a save left under way; null for none.
static func of_saved(d: Dictionary) -> DayResolution:
	if d.is_empty():
		return null
	var saved := DayResolution.new()
	if not __error_of(d).is_empty():
		saved.extra = d.duplicate(true)
		return saved
	saved.read(d)
	return saved


## The day under way, to write.
static func edit_of(state: GameState) -> DayResolution:
	state.day_resolution = state.day_resolution.to_write() as DayResolution
	state.day_resolution.touch()
	return state.day_resolution


## Every battle of the substep has fought.
func end_substep() -> void:
	touch()
	battle_ids = []
	battle_index = 0
	battle_step = ""
	substep_battle_ids = []
	substep_index += 1


## The columns have walked the first substep of the day.
func has_marched() -> bool:
	var march := PHASES.find("FIXED_TACTICAL_SUBSTEPS")
	return phase_cursor > march or (phase_cursor == march and (substep_index > 0 or battle_step != ""))


## Why this build cannot go on with a day a save left under way: "" when it can. Never silently run
## it with today's phase ordering.
func refusal() -> Variant:
	return __error_of(extra) if phase == "" else ""


# --- Reading a saved row -----------------------------------------------------------

static func __error_of(tx: Dictionary) -> Variant:
	for field: String in ["protocol_version", "substep_protocol_version", "substep_count", "phase_cursor", "substep_index", "battle_index"]:
		if not __whole_cursor(tx.get(field, -1)):
			return Msg.diag("day_resolution.saved_day_cursor_not_whole", {"detail": field})
	if int(tx.get("protocol_version", -1)) != PROTOCOL or int(tx.get("substep_protocol_version", -1)) != PROTOCOL:
		return Msg.diag("day_resolution.unsupported_day_transaction_protocol_version")
	if tx.get("substep_order", []) != SUBSTEP_ORDER:
		return Msg.diag("day_resolution.saved_tactical_substep_order_mismatch")
	if tx.get("day_battle_order", []) != DAY_BATTLE_ORDER:
		return Msg.diag("day_resolution.saved_daily_battle_order_mismatch")
	if int(tx.get("substep_count", 0)) < 1:
		return Msg.diag("day_resolution.saved_tactical_substep_count_invalid")
	var cursor := int(tx.get("phase_cursor", -1))
	if cursor < 0 or cursor >= PHASES.size() or String(tx.get("phase", "")) != PHASES[cursor]:
		return Msg.diag("day_resolution.saved_day_phase_cursor_invalid")
	if int(tx.get("substep_index", -1)) < 0 or int(tx["substep_index"]) > int(tx["substep_count"]):
		return Msg.diag("day_resolution.saved_tactical_substep_cursor_invalid")
	return __battle_cursor_error(tx)

static func __whole_cursor(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0 and float(value) == floor(float(value))

static func __battle_cursor_error(tx: Dictionary) -> Variant:
	for field: String in ["battle_ids", "substep_battle_ids", "processed_battle_ids", "acknowledged_encounters"]:
		var listed: Variant = tx.get(field) if field in ["battle_ids", "substep_battle_ids", "processed_battle_ids"] else tx.get(field, [])
		if not listed is Array:
			return Msg.diag("day_resolution.saved_battle_ids_not_array", {"detail": field})
		var seen: Dictionary = {}
		for id: Variant in listed:
			if not __whole_cursor(id) or seen.has(id):
				return Msg.diag("day_resolution.saved_battle_ids_not_unique_whole", {"detail": field})
			seen[id] = true
	var asked: Variant = tx.get("pending_decision")
	if not (asked == null or asked is Dictionary) or not tx.get("battle_step", null) is String:
		return Msg.diag("day_resolution.saved_battle_decision_step_invalid")
	var step: String = tx["battle_step"]
	var ids: Array = tx["battle_ids"]
	var index := int(tx["battle_index"])
	if not step in ["", "contacted", "fighting"] or index > ids.size():
		return Msg.diag("day_resolution.saved_battle_step_cursor_invalid")
	if step != "fighting" and (index != 0 or not ids.is_empty()):
		return Msg.diag("day_resolution.saved_battle_cursor_no_fighting")
	if step != "" and (tx["phase"] != "FIXED_TACTICAL_SUBSTEPS" or int(tx["substep_index"]) >= int(tx["substep_count"])):
		return Msg.diag("day_resolution.saved_battle_step_outside_substeps")
	if step == "fighting":
		var processed: Array = tx.get("processed_battle_ids", [])
		for i: int in ids.size():
			if (ids[i] in processed) != (i < index):
				return Msg.diag("day_resolution.saved_battle_cursor_disagrees_processed")
	if asked != null and not (asked as Dictionary).is_empty():
		var pending: Dictionary = asked
		if String(pending.get("kind", "")) in [SIEGE_QUESTION, SIEGE_EVENT]:
			return "" if tx["phase"] == "SIEGES" else Msg.diag("day_resolution.saved_siege_question_outside_sieges")
		if step == "" or not __whole_cursor(pending.get("battle_id", -1)):
			return Msg.diag("day_resolution.saved_decision_no_active_battle")
		if step == "fighting" and (index >= ids.size() or pending["battle_id"] != ids[index]):
			return Msg.diag("day_resolution.saved_decision_disagrees_current_battle")
		if step == "contacted" and not pending["battle_id"] in tx.get("substep_battle_ids", []):
			return Msg.diag("day_resolution.saved_contact_decision_no_encounter")
	return ""


# --- What the day waits on ---------------------------------------------------------

## Accept a current legal decision once. Stale and duplicate acknowledgements
## are observable outcomes and never change the day.
func acknowledge(token: String, choice: String) -> DecisionReply:
	if token in consumed_tokens:
		return DecisionReply.new(DecisionReply.DUPLICATE)
	if pending_decision == null or pending_decision.token != token:
		return DecisionReply.new(DecisionReply.STALE)
	if not choice in pending_decision.choices:
		return DecisionReply.new(DecisionReply.INVALID)
	touch()
	consumed_tokens.append(token)
	var reply := DecisionReply.new()
	reply.kind = pending_decision.kind
	if reply.kind == "encounter":
		var battle_id := pending_decision.battle_id
		if not battle_id in acknowledged_encounters:
			acknowledged_encounters.append(battle_id)
	pending_decision = null
	return reply


## An answer the battle took although the question did not name it.
func allow(choice: String) -> void:
	touch()
	if not choice in pending_decision.choices:
		pending_decision.choices.append(choice)


func block_on_encounter(battle_id: int) -> KingQuestion:
	touch()
	decision_sequence += 1
	pending_decision = KingQuestion.of_battle("encounter",
		"%d:%d:%d:%d" % [absolute_day, substep_index, battle_id, decision_sequence], ["continue"], battle_id)
	return pending_decision
