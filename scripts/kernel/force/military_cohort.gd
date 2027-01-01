class_name MilitaryCohort
extends StateRecord
## People enlisted together: one origin (province and population field), one
## identity, in one unit. `state.force.military_cohorts` holds id -> MilitaryCohort;
## the save holds `to_dict()`. Fields are read directly; writes go
## through MilitaryRoster, MilitaryBootstrap,
## PrisonerDisposition and TownMilitia (test_military_cohort.gd guards it).
##
## A cohort in the table is replaced, never edited in place: an owner edits a
## clone() and stores it. So the table's hash (object ids) moves with every
## change, which the map views key their caches on.
##
## The five counts partition `initial`: fit + wounded + captured_current + dead
## + released == initial (MilitaryRoster._cohort_error).

const COUNTS: Array[String] = ["fit", "wounded", "captured_current", "dead", "released"]

var id: String = ""
var unit_code: String = ""
var source_province: String = ""
var source_population_field: String = ""
var identity: String = ""  # "commoner" | "noble"
var family_name: String = ""
var stage: String = ""     # "assembling" | "active"
var initial: int = 0
var fit: int = 0
var wounded: int = 0
var captured_current: int = 0
var dead: int = 0
var released: int = 0
@export_group(_UNLESS_AT_REST)
## The named person (an officer), "" for an anonymous cohort.
var person_id: String = ""
## Released civilians' promises.
var civilian_promises: Array[Promise] = []


## Some of its people went home on their word not to fight.
class Promise:
	extends StateRecord
	var count := 0
	var until_day := 0          ## the last day of it; 0 for good
	var reason: Variant = ""    ## a message
	@export_group(_UNLESS_AT_REST)
	var proposal_id := ""       ## the terms they went on (PrisonerProposal)

	func is_live(state: GameState) -> bool:
		return count > 0 and (until_day == 0 or until_day >= state.absolute_day())


## `count` fit people of one origin for unit `code`. A named officer has a cohort of his own.
static func of(p_id: String, code: String, province: String, field: String, p_identity: String, count: int,
		p_stage := "active", family := "", person := "") -> MilitaryCohort:
	var c := MilitaryCohort.new()
	c.id = p_id
	c.unit_code = code
	c.source_province = province
	c.source_population_field = field
	c.identity = p_identity
	c.initial = count
	c.fit = count
	c.stage = p_stage
	c.family_name = family
	c.person_id = person
	return c


## Whether this cohort holds a named person (or was saved as one, with no name).
func has_person() -> bool:
	return person_id != "" or holds("person_id")


## The cohort as the request that enlists it says it (MilitaryRoster.mobilize).
func enlistment_request() -> Dictionary:
	return {"id": id, "unit_code": unit_code, "source_province": source_province,
		"source_population_field": source_population_field, "identity": identity, "family_name": family_name,
		"stage": stage, "person_id": person_id, "count": initial}


func add_promise(promise: Promise) -> void:
	civilian_promises.append(promise)


## Fit plus wounded plus captive: the people the cohort still holds in service.
func held() -> int:
	return fit + wounded + captured_current


func count_of(status: String) -> int:
	match status:
		"fit": return fit
		"wounded": return wounded
		"captured_current": return captured_current
		"dead": return dead
		"released": return released
	push_error("MilitaryCohort: no count " + status)
	return 0


func set_count(status: String, value: int) -> void:
	match status:
		"fit": fit = value
		"wounded": wounded = value
		"captured_current": captured_current = value
		"dead": dead = value
		"released": released = value
		_: push_error("MilitaryCohort: no count " + status)


## How many of a province's people its cohorts hold, of one `field` of them or of all.
static func held_from(state: GameState, province: String, field := "") -> int:
	var total := 0
	for cohort: MilitaryCohort in state.force.military_cohorts.values():
		if cohort.source_province != province:
			continue
		if field != "" and cohort.source_population_field != field:
			continue
		total += cohort.held()
	return total


## The same of the people a world path is of (WorldLedger.apply); 0 for any other path.
static func held_at(repo: DataRepository, state: GameState, path: String) -> int:
	var parts := WorldField.resolve(repo, path).split(WorldField.SEP)
	return held_from(state, parts[2], parts[3]) if parts.size() == 4 and parts[1] == "provinces" and parts[3] in WorldField.PEOPLE else 0


## The same of all of `province`, by field (Annexation.join).
static func held_by_field(state: GameState, province: String) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for field in WorldField.PEOPLE:
		out[field] = held_from(state, province, field)
	return out


static func from_dict(d: Dictionary) -> MilitaryCohort:
	var c := MilitaryCohort.new()
	c.read(d)
	return c


func clone() -> MilitaryCohort:
	return super() as MilitaryCohort
