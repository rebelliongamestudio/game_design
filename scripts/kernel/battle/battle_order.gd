class_name BattleOrder
extends StateRecord
## A warrant for one side of a battle, in GameState.battle_orders under its request's id: what was
## asked, the reward kept for it, and what came of it when a courier delivered it (BattleOrders).

const PENDING := "pending"
const DELIVERED := "delivered"
const REFUSED := "refused"   ## the enemy took no surrender
const INVALID := "invalid"


## What a warrant asks: `kind`, one of data/battle/battle_orders.csv, of `side` in battle `battle_id`.
class Request:
	extends StateRecord

	var id := ""
	var battle_id := -1
	var side := ""
	var kind := ""
	var issued_day := 0
	var params := {}   ## the player's order as given (ActionRequest.params)

	func _init(p_id := "", p_battle_id := -1, p_side := "", p_kind := "", p_issued_day := 0, p_params := {}) -> void:
		id = p_id
		battle_id = p_battle_id
		side = p_side
		kind = p_kind
		issued_day = p_issued_day
		params = p_params.duplicate(true)


	## The unit that carries it out for its side.
	func regiment() -> String:
		return String(params.get("regiment", ""))


## What came of it: `day` is -1 while it is on its way.
class Result:
	extends StateRecord

	@export_group(UNLESS_AT_REST)
	var day := -1
	var reason: Variant = ""   ## why it lapsed
	var effects: Array[Effect] = []
	var capture_handoff: Handoff = null   ## a surrender's

	func _init(p_day := -1, p_reason: Variant = "") -> void:
		day = p_day
		reason = p_reason

	func _new_part(_field: String) -> StateRecord:
		return Handoff.new()

	func read(row: Dictionary) -> void:
		var plain := row.duplicate()
		plain.erase("effects")
		super(plain)
		effects = OrderOutcome.effects_of(row.get("effects", []))


## A surrender offered: `accepted`, and then who took whom.
class Handoff:
	extends StateRecord

	var accepted := false
	@export_group(UNLESS_AT_REST)
	var battle_id := -1
	var captor_side := ""
	var captor_unit := ""
	var captor_commander := ""
	var units: Array[Yielded] = []
	var personnel: Array[MenMove.OfCohort] = []
	var batch_ids: Array = []
	var reason: Variant = ""

	func read(row: Dictionary) -> void:
		var known := row.duplicate()
		known.erase("king_departure")   # an older save's: the king had a place on the map and left the field
		super(known)


## A unit that laid down its arms.
class Yielded:
	extends StateRecord

	var unit_code := ""
	var equipment := {}   ## arm -> men who bore it
	var cohort_ids: Array = []
	var commander_id := ""
	var equipment_sources: Array = []

	func _init(p_unit_code := "", p_equipment := {}, p_cohort_ids: Array = [], p_commander_id := "",
			sources: Array = []) -> void:
		unit_code = p_unit_code
		equipment = p_equipment
		cohort_ids = p_cohort_ids
		commander_id = p_commander_id
		equipment_sources = sources


## Two battles became one while it rode: it now names the side its units stand on. `from_side` is
## the first, by which a repeated order is known.
class Remap:
	extends StateRecord

	var from_battle := -1
	var from_side := ""
	var to_side := ""
	var reason: Variant = ""

	func _init(p_from_battle := -1, p_from_side := "") -> void:
		from_battle = p_from_battle
		from_side = p_from_side


var request := Request.new()
var status := PENDING
var reserved_gold := 0
var reason: Variant = ""   ## how it stands, a message; an older save's may be a sentence
var result := Result.new()
var targets: Array = []    ## the units of its side when it was given
var target_counts := {}    ## unit -> its living men then
@export_group(UNLESS_AT_REST)
var merge_remap: Remap = null
## The order's receipt (OrderOutcome.to_dict), {} until the order is through.
var action_outcome := {}


func _init(p_request: Request = null) -> void:
	if p_request != null:
		request = p_request


func _new_part(_field: String) -> StateRecord:
	return Remap.new()


## The warrant `id`, null for none.
static func find(state: GameState, id: String) -> BattleOrder:
	for order in state.battle_orders:
		if order.request.id == id:
			return order
	return null


## The same, for the one who writes it.
static func edit_of(state: GameState, id: String) -> BattleOrder:
	var order := edit_in(state.battle_orders, find(state, id)) as BattleOrder
	order.touch()
	return order


## Whether it is for battle `battle_id`, or for one that has become part of it.
func is_of(state: GameState, battle_id: int) -> bool:
	return Battle.canonical(state, request.battle_id) == Battle.canonical(state, battle_id)


## It is over: the reward kept for it is free again.
func close(p_status: String, why: Variant, p_result: Result) -> void:
	touch()
	status = p_status
	reason = why
	result = p_result
	reserved_gold = 0
