class_name ForceData
extends SubjectData
## The armed men of every realm: the regiments in the field, the units, who serves in them, what has become of each, the prisoners, and the hosts at
## war with the crown. What a host thinks is the enemy's own (EnemyData).

## The crown's regiments in the field, by code: where each stands and marches, and what state it is in (Regiment). Who may
## write which field of one: tests/kernel/test_regiment_fields.gd.
var regiments: Dictionary[String, Regiment] = {}
## Everybody else's, by code: the hosts' columns, garrisons and militias. Apart, so that whoever goes through the crown's
## never meets a foe; Units.record_or_start reads both.
var foes: Dictionary[String, Regiment] = {}
## Every kingdom's army as units: unit code -> its Unit. Split from the pack once, as the
## campaign starts (ArmySplit); read through Units.row / ArmySystem.roster, never directly.
var army_roster: Dictionary[String, Unit] = {}
## Unit code -> who commands it and which cohorts serve in it.
var military_rosters: Dictionary[String, UnitRoster] = {}
## Id -> the cohort. The one ledger of the men: levies and prisoner batches name these.
var military_cohorts: Dictionary[String, MilitaryCohort] = {}
## Event id -> its receipt, so that no change of the men is made twice.
var military_events: Dictionary[String, PersonnelReceipt] = {}
## What the month has done to a regiment's men already, by its key -> the month (ArmySystem): the drift of their morale,
## the wounds that heal, the hazard they stood in.
var men_marks: Dictionary[String, int] = {}
var prisoner_batches: Array[PrisonerBatch] = []
## Event id -> what became of prisoners by it.
var prisoner_events: Dictionary[String, CustodyEvent] = {}
## A host's code, a garrison's too -> the host.
var hosts: Dictionary[String, EnemyHost] = {}
@export_group(_SAVED_BY_HAND)
## Person -> the ids of the cohorts that hold them, for `cohorts_of`: derived, in no save and no fingerprint, and empty in a
## copy. It is built when it is first asked for, from a table of `indexed` cohorts.
var by_person: Dictionary[String, PackedStringArray] = {}
var indexed := -1


# --- The regiments in the field ----------------------------------------------------

func put_regiment(code: String, regiment: Regiment) -> void:
	_put(regiments, code, regiment)


func put_foe(code: String, regiment: Regiment) -> void:
	_put(foes, code, regiment)


## The regiment `code`, a foe's first, to be written; null for neither.
func regiment_to_write(code: String) -> Regiment:
	return _edit(foes if foes.has(code) else regiments, code) as Regiment


## The foe `code` marches with `host` from now on ("" for a garrison or a militia).
func give_to_host(code: String, host: String) -> void:
	regiment_to_write(code).host = host


## The foe `code` holds no town's garrison any longer (Regiment.garrison_of).
func end_garrison(code: String) -> void:
	regiment_to_write(code).unset("garrison_of")


## No regiment `code` stands in the field any more, on either side.
func drop_regiment(code: String) -> void:
	_drop(foes, code)
	_drop(regiments, code)


# --- The units and their men -----------------------------------------------------

func put_unit(code: String, unit: Unit) -> void:
	_put(army_roster, code, unit)


func drop_unit(code: String) -> void:
	_drop(army_roster, code)


func unit_to_write(code: String) -> Unit:
	return _edit(army_roster, code) as Unit


func put_roster(code: String, roster: UnitRoster) -> void:
	_put(military_rosters, code, roster)


func drop_roster(code: String) -> void:
	_drop(military_rosters, code)


func roster_to_write(code: String) -> UnitRoster:
	return _edit(military_rosters, code) as UnitRoster


## `cohort`, a new one or a changed clone, under `id`.
func put_cohort(id: String, cohort: MilitaryCohort) -> void:
	var is_new := not military_cohorts.has(id)
	_put(military_cohorts, id, cohort)
	if indexed != military_cohorts.size() - int(is_new):
		indexed = -1   # not current: the next question builds it
		return
	indexed = military_cohorts.size()
	if cohort.person_id != "":
		__index(cohort.person_id, id)


func drop_cohort(id: String) -> void:
	if _drop(military_cohorts, id) and indexed == military_cohorts.size() + 1:
		indexed -= 1


## The cohort `id`, to be written. Not for who serves in it (`person_id`): that is a new clone's (`put_cohort`).
func cohort_to_write(id: String) -> MilitaryCohort:
	return _edit(military_cohorts, id) as MilitaryCohort


## The ids of the cohorts that hold `person`, in no particular order. Asking it takes the place of a scan of every cohort,
## ~0.5 ms, for each officer who might command and twice a substep for each commander on the march. An id that a write left
## behind in the index is passed over: each is looked up.
func cohorts_of(person: String) -> Array[String]:
	__make_index()
	var out: Array[String] = []
	for id in by_person.get(person, PackedStringArray()):
		if military_cohorts.has(id) and military_cohorts[id].person_id == person:
			out.append(id)
	return out


## Who fell on the field, by id.
func fallen() -> Array[String]:
	__make_index()
	var out: Array[String] = []
	for person in by_person:
		if cohorts_of(person).any(func(id: String) -> bool: return military_cohorts[id].dead > 0):
			out.append(person)
	return out


func __make_index() -> void:
	if indexed == military_cohorts.size():
		return
	by_person.clear()
	for id in military_cohorts:
		if military_cohorts[id].person_id != "":
			__index(military_cohorts[id].person_id, id)
	indexed = military_cohorts.size()


func __index(person: String, id: String) -> void:
	var ids: PackedStringArray = by_person.get(person, PackedStringArray())
	if not id in ids:
		ids.append(id)
		by_person[person] = ids


func file_receipt(event: String, receipt: PersonnelReceipt) -> void:
	_put(military_events, event, receipt)


func drop_receipt(event: String) -> void:
	_drop(military_events, event)


## What `key` stands for has been done in the month `tick`.
func mark_men(key: String, tick: int) -> void:
	touch()
	men_marks[key] = tick


## Drops the marks of every month but `tick`.
func keep_marks_of(tick: int) -> void:
	for key: String in men_marks.keys():
		if men_marks[key] != tick:
			touch()
			men_marks.erase(key)


# --- The prisoners ---------------------------------------------------------------

func add_batch(batch: PrisonerBatch) -> void:
	_add(prisoner_batches, batch)


func batch_to_write(id: String) -> PrisonerBatch:
	return _edit_where(prisoner_batches, func(batch: PrisonerBatch) -> bool: return batch.id == id) as PrisonerBatch


func file_custody(event: String, what: CustodyEvent) -> void:
	_put(prisoner_events, event, what)


# --- The hosts -------------------------------------------------------------------

## `host`, new under `code`. Its mind comes with it (EnemyRoll.raise).
func add_host(code: String, host: EnemyHost) -> void:
	_put(hosts, code, host)


func drop_host(code: String) -> void:
	_drop(hosts, code)


func host_to_write(code: String) -> EnemyHost:
	return _edit(hosts, code) as EnemyHost


## The one place that writes what a host is about. The rule and the news of it: HostIntent.turn. One that does not
## `keep_deployment` lets go of the columns that came up before a town.
func turn_host(code: String, mode: String, keep_deployment := true) -> void:
	var host := host_to_write(code)
	host.mode = mode
	if not keep_deployment:
		host.deployment = null
