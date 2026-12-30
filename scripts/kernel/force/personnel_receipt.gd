class_name PersonnelReceipt
extends StateRecord
## That a change of the men was made: `state.force.military_events` holds one under the id of its event.
## The same request coming again changes nothing, another one under the id is refused.
## MilitaryRoster files one for each change of a roster, BattleRounds for a round, FamilyLosses for
## what a house was charged, ArmyPay for a month's wages; MilitaryRoster.forget_spent drops them.
##
## A request is a dictionary of plain values. The receipt keeps its digest: a mobilization names
## every cohort of the realm.


## What was asked for (digest_of).
var request_digest := ""
@export_group(UNLESS_AT_REST)
## Why, a message; "" for a request that gives none.
var reason: Variant = ""
## The men who went from one condition to another; empty for an event that moved none.
var moves: Array[MenMove.OfCohort] = []
## What a battle's round cost, unit code -> {dead, wounded, morale, reason} (BattleRounds._apply_round):
## a round whose day stopped after it is told of when the day goes on. Empty for any other event.
var losses: Dictionary = {}


static func file(state: GameState, id: String, request: Dictionary, moved: Array[MenMove.OfCohort] = [],
		lost: Dictionary = {}) -> void:
	var receipt := PersonnelReceipt.new()
	receipt.request_digest = digest_of(request)
	receipt.reason = request.get("reason", "")
	for move in moved:   # the request's own moves stay with whoever asked
		receipt.moves.append(move.clone())
	receipt.losses = lost.duplicate(true)
	state.force.file_receipt(id, receipt)


## The answer to `request` where event `id` has happened: done, or refused when the id stood for
## something else. Null where it has not.
static func repeated(state: GameState, id: String, request: Dictionary) -> Answer:
	var receipt: PersonnelReceipt = state.force.military_events.get(id)
	if receipt == null:
		return null
	if receipt.request_digest != digest_of(request):
		return Answer.refused(Msg.diag("personnel_receipt.id_stands_for_another", {"id": id}))
	return Answer.new()


## sha256 of the request's canonical JSON (sorted keys), stable across builds.
static func digest_of(request: Dictionary) -> String:
	return JSON.stringify(request, "", true, true).sha256_text()
