class_name RealmFigures
extends RefCounted
## A figure of the realm by the name of its metric, as triggers, the council and the screens ask for it:
## one kept in GameState.metrics, a rate the laws set, or the army's quality, which is read from the regiments
## (ArmyTraining).


## What it stands at today; 0 for a name nothing stands behind.
static func now(repo: DataRepository, state: GameState, name: String) -> float:
	if name == ArmyTraining.FIGURE:
		return ArmyTraining.quality(repo, state)
	var stands: Variant = WorldFigures.of_realm(repo, state, name)
	return stands if stands != null else 0.0


## Whether there is a figure of that name.
static func has(state: GameState, name: String) -> bool:
	return name == ArmyTraining.FIGURE or name in LawSystem.FIGURES or state.metrics.has(name)
