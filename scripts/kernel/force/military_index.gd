class_name MilitaryIndex
extends RefCounted
## What the roll of the men says of one person, whoever's roster they stand on (ForceData.cohorts_of).


## Whether `person` is dead: of age or illness (Character.is_dead), or on the
## field, where only the place on the roster records it.
static func is_dead(state: GameState, person: String) -> bool:
	var c: Character = state.people.characters.get(person)
	return c != null and (c.is_dead() or state.force.cohorts_of(person).any(
		func(id: String) -> bool: return state.force.military_cohorts[id].dead > 0))


## Whether an enemy holds `person` prisoner.
static func is_captive(state: GameState, person: String) -> bool:
	return state.force.cohorts_of(person).any(func(id: String) -> bool:
		return state.force.military_cohorts[id].captured_current > 0)
