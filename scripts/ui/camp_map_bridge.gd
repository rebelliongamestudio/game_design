class_name CampMapBridge
extends RefCounted
## The camps the crown sees, copied for the map (Map3DSnapshot): made again only when the state moved.

var revision := 0
var _key: Array = []
var _snapshot := Map3DSnapshot.new()
var _checked: Array = []  ## the [reign, DEV MODE] the snapshot was last checked at; [] once the state has changed

## The one made last.
func snapshot() -> Map3DSnapshot:
	return _snapshot


## The state has changed (the kernel's `state_changed`).
func state_moved() -> void:
	_checked = []


## Whether `make` would look at the state again. That takes time, so who can wait asks first.
func is_stale(kernel: Kernel) -> bool:
	return _checked != [kernel.time.reign(), DevMode.on]


## The camps' snapshot of the reign `kernel` holds, checked only when it moved (KERNEL_INTERFACE §6.3).
func make(kernel: Kernel) -> Map3DSnapshot:
	if not is_stale(kernel):
		return _snapshot
	_checked = [kernel.time.reign(), DevMode.on]
	var committed := kernel.units.have_marched_today()
	var key := [kernel.units.drawn_key(), committed]
	if key == _key:
		return _snapshot
	_key = key
	revision += 1
	_snapshot = Map3DSnapshot.new(kernel.time.today())
	_snapshot.day_committed = committed
	for seen in kernel.units.signs():
		var camp := kernel.units.camp_of(seen.code)
		if camp != null:
			_snapshot.camps[seen.code] = Map3DSnapshot.Camp.new(camp, kernel.battles.battle_of(seen.code) >= 0)
	_snapshot.abandoned_camps = kernel.sight.abandoned_camps()
	return _snapshot
