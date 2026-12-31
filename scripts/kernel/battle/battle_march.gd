class_name BattleMarch
extends RefCounted
## What becomes of the march of a regiment of the crown's that a battle stops. The battle holds it
## still and its record keeps the march (`departure`, as while its camp packs): it goes on the
## morning after (ArmyMarch.resume_departure). A regiment that falls back gives the march up: where it
## was bound stays on its record (`halt_aim_m`, with nobody it halted before), and the battle's letter
## says so and offers the march again (BattleLetters.offers).


## A battle halts `code` where it stands (ArmyRoute.halt), and its march waits.
static func _halt(state: GameState, code: String, toward := Vector2i(-1, -1)) -> void:
	var hold: Regiment.HoldAfter = null
	if state.force.regiments.has(code):
		var entry := Regiment.edit_of(state, code)
		__keep(state, entry)
		hold = entry.hold_after if entry.march.departure != null else null
	ArmyRoute.halt(state, code, toward)
	if hold != null:
		Regiment.edit_of(state, code).hold_after = hold   # the front it takes where the march ends


## The march waits on its record. A column that ran into an enemy today was still on its way. One after
## a foe, on an area task's road or already falling back is led by its own rule.
static func __keep(state: GameState, entry: Regiment) -> void:
	var march := entry.march
	var met_foe := state.force.foes.has(march.halted_by) and march.halt_day == state.absolute_day() and not march.halt_aim_m.is_empty()
	if march.departure == null and entry.follow_foe == "" and march.travel_task_id == "" \
			and not entry.tie.battle_retreat and entry.tie.disengaging == 0:
		if entry.order == ArmySystem.ORDER_MARCH:
			march.departure = Regiment.Departure.new(Vector2i(entry.dest_x_m, entry.dest_y_m),
				march.waypoints_m.duplicate(true), state.absolute_day())
		elif met_foe:
			march.departure = Regiment.Departure.new(Vector2i(int(march.halt_aim_m[0]), int(march.halt_aim_m[1])), [],
				state.absolute_day())
	if march.halted_by == "":
		march.unset("halt_aim_m")   # one it gave up in an earlier battle


## `code` falls back: its march is over. Where it was bound, [x_m, y_m], or [] for one that was on none and for one sent
## to burn a camp, whose own letter tells it (CampBurning);
## the way back it is then given wipes it from the record (`_gave_up`).
static func _give_up(state: GameState, code: String) -> Array:
	if not state.force.regiments.has(code):
		return []
	var entry := Regiment.edit_of(state, code)
	var march := entry.march
	var bound: Array = march.halt_aim_m if march.halted_by == "" else []
	if march.departure != null and not entry.tie.battle_retreat:
		bound = [march.departure.dest_x_m, march.departure.dest_y_m]
		if not CampSystem.is_packing(entry):
			march.departure = null
	if entry.burn_camp != "":
		march.unset("halt_aim_m")
		return []
	_gave_up(state, code, bound)
	return bound


## Puts down where `code` was bound (_give_up).
static func _gave_up(state: GameState, code: String, bound: Array) -> void:
	if not bound.is_empty():
		var march := Regiment.edit_of(state, code).march
		march.halt_aim_m = bound
		march.unset("halted_by")


## A newer order than the march has come: it waits no longer.
static func forget(state: GameState, code: String) -> void:
	var entry := Regiment.edit_of(state, code)
	if entry != null and entry.march.departure != null and not CampSystem.is_packing(entry):
		entry.march.departure = null


## The morning after: `code` marches on, by the waypoints it has left, to the front it was to take or the camp it was
## to burn.
static func take_up(repo: DataRepository, state: GameState, code: String) -> void:
	var entry := Regiment.edit_of(state, code)
	var march := entry.march.departure
	var hold := entry.hold_after
	var burn := entry.burn_camp
	ArmyRoute.set_march_m(repo, state, code, march.dest(), StateRecord.from_pairs(march.waypoints_m))
	entry = Regiment.edit_of(state, code)
	entry.hold_after = hold
	CampBurning.send(entry, burn)


## Where `code` marches on to when its battle is over, whole metres; CampSlots.NONE for one that does not.
static func goes_on_to(repo: DataRepository, state: GameState, code: String) -> Vector2i:
	var entry: Regiment = state.force.regiments.get(code)
	if entry == null or entry.march.departure == null or entry.order == ArmySystem.ORDER_MARCH or entry.tie.captured \
			or ArmySystem.fit_count(repo, state, code) <= 0:
		return CampSlots.NONE
	return entry.march.departure.dest()


## Where `code` was bound on the march it gave up, whole metres; CampSlots.NONE for one that gave up none.
static func given_up(repo: DataRepository, state: GameState, code: String) -> Vector2i:
	var entry: Regiment = state.force.regiments.get(code)
	if entry == null or entry.march.halted_by != "" or entry.march.halt_aim_m.is_empty() or entry.tie.captured \
			or ArmySystem.fit_count(repo, state, code) <= 0:
		return CampSlots.NONE
	return Vector2i(int(entry.march.halt_aim_m[0]), int(entry.march.halt_aim_m[1]))
