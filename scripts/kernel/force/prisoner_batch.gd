class_name PrisonerBatch
extends StateRecord
## Captives of one cohort in one holder's hands since one capture: a row of `state.force.prisoner_batches`.
## The men themselves stay in their cohort, among its `captured_current`; the named and the wounded
## are some of the batch's people, not more of them. PrisonerSystem writes it, through edit_of.


var id := ""
## The cohort they are of, and the realm that cohort fought for.
var source_cohort := ""
var origin_realm := ""
## The unit that holds them, "" once nobody does; and the one that took them.
var holder_code := ""
var captor_code := ""
var commoners := 0
var nobles := 0
var named_ids: Array[String] = []
var wounded_subset := 0
## How many were taken; it stays as they go home.
var initial_count := 0
var capture_id := ""
## The battle they were taken in; -1 for a row that never said.
var battle_id := -1
## "held", "released", or "dead" for a named captive who died in the holder's hands.
var disposition := ""
## Whether an agreement of their battle binds the holder to give them back for a ransom.
var ransom_protected := false
## The last change's, a message.
var reason: Variant = ""
@export_group(_UNLESS_AT_REST)
var released_count := 0


## Some of a batch's people, whom an agreement sends home.
class Selection:
	extends StateRecord


	var batch_id := ""
	var count := 0
	## How many of them are wounded.
	var wounded_count := 0
	## In code order.
	var named_ids: Array[String] = []


## The people a unit holds.
class Held:
	extends RefCounted

	var commoners := 0
	var nobles := 0
	## How many of them all are wounded.
	var wounded := 0


	func total() -> int:
		return commoners + nobles


## `count` people of `cohort`, `wounds` of whom are wounded, in the hands of `holder` since the
## capture `capture_id`.
static func taken(capture_id: String, cohort: MilitaryCohort, realm: String, holder: String, count: int, wounds: int,
		battle_id: int, why: Variant) -> PrisonerBatch:
	var batch := PrisonerBatch.new()
	batch.id = "prisoner:" + JSON.stringify([capture_id, cohort.id, holder])
	batch.source_cohort = cohort.id
	batch.origin_realm = realm
	batch.holder_code = holder
	batch.captor_code = holder
	if cohort.identity == "noble":
		batch.nobles = count
	else:
		batch.commoners = count
	if cohort.has_person():
		batch.named_ids = [cohort.person_id]
	batch.wounded_subset = wounds
	batch.initial_count = count
	batch.capture_id = capture_id
	batch.battle_id = battle_id
	batch.disposition = "held"
	batch.reason = why
	return batch


## The batch `id`, null for none.
static func find(state: GameState, id: String) -> PrisonerBatch:
	for batch in state.force.prisoner_batches:
		if batch.id == id:
			return batch
	return null


func is_held() -> bool:
	return disposition == "held"


func held_by(holder: String) -> bool:
	return is_held() and holder_code == holder


## Whether `some` can be taken out of it: they are here, and their wounded are among its wounded.
func has_people(some: Selection) -> bool:
	return is_held() and some.count > 0 and some.count <= commoners + nobles \
		and some.wounded_count >= 0 and some.wounded_count <= mini(some.count, wounded_subset) \
		and some.count - some.wounded_count <= commoners + nobles - wounded_subset


## How many are held.
func held() -> int:
	return commoners + nobles if is_held() else 0


## `some` of them go home; the last to go end the batch.
func send_home(some: Selection, why: Variant) -> void:
	touch()
	var all := some.count == commoners + nobles
	if nobles > 0:
		nobles -= some.count
	else:
		commoners -= some.count
	wounded_subset -= some.wounded_count
	if all:
		named_ids = []
	__released(some.count, all, why)


## All of them go home, their holder beaten or gone. The batch still says who they were.
func set_free(why: Variant) -> void:
	touch()
	__released(commoners + nobles, true, why)


func __released(count: int, all: bool, why: Variant) -> void:
	released_count += count
	if all:
		disposition = "released"
		holder_code = ""
	reason = why


func pass_to(holder: String, why: Variant) -> void:
	touch()
	holder_code = holder
	reason = why


## The named captive died; `why` null keeps the batch's own reason.
func died(why: Variant) -> void:
	touch()
	commoners = 0
	nobles = 0
	wounded_subset = 0
	named_ids = []
	disposition = "dead"
	holder_code = ""
	if why != null:
		reason = why


## Whom `holder` holds, over all its batches.
static func held_counts(state: GameState, holder: String) -> Held:
	var counts := Held.new()
	if state == null:
		return counts
	for batch in state.force.prisoner_batches:
		if batch.held_by(holder):
			counts.commoners += batch.commoners
			counts.nobles += batch.nobles
			counts.wounded += batch.wounded_subset
	return counts
