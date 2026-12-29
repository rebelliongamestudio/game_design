class_name CampMapBridge
extends RefCounted
## The camps the crown sees, copied for the map (Map3DSnapshot): made again only when the state moved.

var revision := 0
var _key: Array = []
var _snapshot := Map3DSnapshot.new()
var sight := Map3DSight.new()  ## the map's own once it has loaded (ShellDay.refresh_map)
var _revised: Array = []  ## the [state, kernel revision, dev] the snapshot was last checked at

## The one made last.
func snapshot() -> Map3DSnapshot:
	return _snapshot


## Whether `make` would look at the state again. That takes time, so who can wait asks first.
func is_stale(state: GameState, dev: bool, kernel_revision: int) -> bool:
	return kernel_revision < 0 or _revised != [state, kernel_revision, dev]


## The camps' snapshot; with the kernel's revision, checked only when it moved (KERNEL_INTERFACE §6.3).
func make(repo: DataRepository, state: GameState, dev: bool = false, kernel_revision := -1) -> Map3DSnapshot:
	if not is_stale(state, dev, kernel_revision):
		return _snapshot
	_revised = [state, kernel_revision, dev]
	var committed := state.day_resolution != null and state.day_resolution.has_marched()
	var key := [state.get_instance_id(), state.absolute_day(), StateRecord.revision_of(state.regiments),
		StateRecord.revision_of(state.foes), StateRecord.revision_of_list(state.battles),
		StateRecord.revision_of_list(state.abandoned_camps),
		state.province_owner.hash(), state.manor_owner.hash(), committed, dev]
	if key == _key:
		return _snapshot
	_key = key
	revision += 1
	_snapshot = Map3DSnapshot.new(state.absolute_day())
	_snapshot.day_committed = committed
	for reg: Unit in sight.regiments(repo, state, dev):
		var code := reg.regiment_code
		var held := Regiment.of(state, code)
		if held != null and held.camp_state != null:
			_snapshot.camps[code] = Map3DSnapshot.Camp.new(held.camp_state.clone() as Regiment.Camp, Battle.of(state, code) != null)
	if dev:
		_snapshot.abandoned_camps.assign(state.abandoned_camps.map(func(camp: AbandonedCamp) -> Vector2i: return camp.at()))
	else:
		_snapshot.abandoned_camps = Sight.abandoned_camps(repo, state)
	return _snapshot
