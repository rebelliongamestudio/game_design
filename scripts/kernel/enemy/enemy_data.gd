class_name EnemyData
extends SubjectData
## What the hosts at war with the crown think and remember (HostMind). What they are, do and have: ForceData.

## A host's code, a garrison's too -> its mind.
var minds: Dictionary[String, HostMind] = {}


## The mind of `code`, null for none. Read only.
func mind_of(code: String) -> HostMind:
	return minds.get(code)


## `mind`, for the host that is new under `code` (EnemyRoll.raise).
func add_mind(code: String, mind: HostMind) -> void:
	_put(minds, code, mind)


## The host `code` is no more, and its mind with it (EnemyRoll.dismiss).
func drop_mind(code: String) -> void:
	_drop(minds, code)


## The mind of `code`, to be written; null for none.
func mind_to_write(code: String) -> HostMind:
	return _edit(minds, code) as HostMind
