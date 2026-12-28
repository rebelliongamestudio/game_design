class_name RealmFigures
extends RefCounted
## A figure of the realm by the name of its metric, as triggers, the council and the screens ask for it:
## one kept in GameState.metrics, or the army's quality, which is read from the regiments (ArmyTraining).


## What it stands at today; 0 for a name nothing stands behind.
static func now(repo: DataRepository, state: GameState, name: String) -> float:
	return ArmyTraining.quality(repo, state) if name == ArmyTraining.FIGURE else float(state.metrics.get(name, 0.0))


## Whether there is a figure of that name.
static func has(state: GameState, name: String) -> bool:
	return name == ArmyTraining.FIGURE or state.metrics.has(name)
