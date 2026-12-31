class_name LawsHeld
extends StateRecord
## The laws one place or unit follows: a row of CountryData.law_in_force by its scope key
## ("province:<code>", "town:<code>", "unit:<code>"). A law it does not name is followed at its
## default (LawSystem.value). A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4); its row in
## the save is the laws themselves, by code.

## What a scope key begins with; the code of the place or unit follows.
const PROVINCE_PREFIX := "province:"
const TOWN_PREFIX := "town:"
const UNIT_PREFIX := "unit:"


var laws: Dictionary[String, LawVersion] = {}


func _init(p_laws: Dictionary[String, LawVersion] = {}) -> void:
	laws = p_laws


func to_dict() -> Dictionary:
	return StateRecord.save_table(laws)


func read(d: Dictionary) -> void:
	StateRecord.load_table(d, laws)


## Moves when any holder has another law, or one takes another's place: a change key of the laws in force.
static func key_of(state: GameState) -> int:
	return hash([state.country.law_in_force.hash(), StateRecord.revision_of(state.country.law_in_force)])


## The version of `law` followed at `key`; null for none.
static func at(state: GameState, key: String, law: String) -> LawVersion:
	return state.country.law_in_force[key].laws.get(law) if state.country.law_in_force.has(key) else null


## From now on `key` follows `version` of `law`.
static func follow(state: GameState, key: String, law: String, version: LawVersion) -> void:
	if not state.country.law_in_force.has(key):
		state.country.hold(key, LawsHeld.new())
	state.country.held_to_write(key).laws[law] = version
