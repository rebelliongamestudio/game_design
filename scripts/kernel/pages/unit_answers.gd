class_name UnitAnswers
extends KernelAnswers
## What the kernel answers about the units (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.units`. A view
## asks by a unit's code and gets a value; it hands in neither the tables nor the state. Rules inside the
## kernel go on asking Units, ArmyRoute and the others, which these answers come from.
##
## Nothing is kept between two questions: a kept answer costs a question of the state and the revision, as much
## as working out where a unit stands.

# --- Who it is ------------------------------------------------------------------

## Its row on the roster, the kernel's own (read it, never write it); null when there is none.
func row(code: String) -> Unit:
	return Units.row(_repo, code, _state())

## Every unit of every realm.
func all() -> Array[Unit]:
	return ArmySystem.roster(_repo, _state()).values()

## A realm's units, in code order.
func of_realm(realm: String) -> Array[Unit]:
	return Units.regiments_of(_repo, realm, _state())

## The units `codes` in the order a list shows them (ArmySystem.ordered).
func ordered(codes: Array) -> Array:
	return ArmySystem.ordered(_repo, _state(), codes)

## Its name; `missing` when it has no row.
func label_of(code: String, missing := "") -> String:
	return Units.label_of(_repo, code, _state(), missing)

## Its realm; "" when it has no row.
func realm_of(code: String) -> String:
	return Units.realm_of(_repo, code, _state())

func is_naval(code: String) -> bool:
	return Units.is_naval(_repo, code, _state())

func is_foe(code: String) -> bool:
	return Units.is_foe(_state(), code)

## Who commands it, a character's id; "" for nobody.
func commander_of(code: String) -> String:
	var state := _state()
	return UnitRoster.commander_of(state, code) if state != null else ""

## The army it marches in (ArmyGroup.id); "" for none.
func group_of(code: String) -> String:
	var state := _state()
	return ArmyGroups.group_of(state, code) if state != null else ""

## The units of the army `group`, in its order; none for no such army.
func members_of(group: String) -> Array[String]:
	var out: Array[String] = []
	var found := ArmyGroup.find(_state(), group) if _state() != null else null
	if found != null:
		out.assign(found.members)
	return out

## Whether it may march in an army (ArmyGroups.eligible).
func may_join_a_group(code: String) -> bool:
	var state := _state()
	return state != null and ArmyGroups.eligible(_repo, state, code)


# --- Where it is and what it does -------------------------------------------------

## Where it stands, pack px: without a state where the pack puts it; the pack's origin for a code with no row.
func position_of(code: String) -> Vector2:
	return Units.place_of(_repo, _state(), code)

## The same in whole metres, as its record holds it.
func at_m(code: String) -> Vector2i:
	return Units.at_m(_repo, _state(), code)

## ArmySystem.ORDER_MARCH, ORDER_GARRISON, or ORDER_STANDBY for one with no order.
func order_of(code: String) -> String:
	var state := _state()
	return ArmyRoute.order_of(_repo, state, code) if state != null else ArmySystem.ORDER_STANDBY

## The units on the march, by code; the foes' among them with `foes`. A unit without a record has not acted.
func marching(foes := false) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	var state := _state()
	if state == null:
		return out
	for code: String in state.regiments:
		if (state.regiments[code] as Regiment).order == ArmySystem.ORDER_MARCH:
			out[code] = true
	if foes:
		for code: String in state.foes:
			if (state.foes[code] as Regiment).order == ArmySystem.ORDER_MARCH:
				out[code] = true
	return out

## The front it holds, a unit vector in pack px; ZERO while it marches or holds none.
func facing_of(code: String) -> Vector2:
	var state := _state()
	return ArmyRoute.facing_of(state, code) if state != null else Vector2.ZERO

## The way it is ordered to go; ZERO when it does not march.
func heading_of(code: String) -> Vector2:
	var state := _state()
	return ArmyRoute.heading_of(_repo, state, code) if state != null else Vector2.ZERO

## Where its march ends, pack px; where it stands when it does not march.
func destination_of(code: String) -> Vector2:
	return ArmyRoute.destination_of(_repo, _state(), code)

## The points its march bends through, pack px, as ordered.
func waypoints_of(code: String) -> PackedVector2Array:
	return ArmyRoute.waypoints_of(_repo, _state(), code)

## The road ahead of it, pack px, as it will walk it; empty when it does not march.
func road_of(code: String) -> PackedVector2Array:
	return ArmyRoute.route_px(_repo, _state(), code)

## The metres it makes today; 0 for one that cannot march.
func day_march_m(code: String) -> int:
	var state := _state()
	return ArmyRoute.day_march_m(_repo, state, code) if state != null else 0

## What it walks today (ArmyMarch.day_walk_of); null with no reign.
func day_walk_of(code: String) -> MarchWalk:
	var state := _state()
	if state == null:
		return null
	var ground: MarchGround = null
	if state.regiments.has(code) and state.regiments[code].order == ArmySystem.ORDER_MARCH:   # only a march reads it
		ground = _once(&"march_ground", func() -> MarchGround: return MarchGround.of(_repo, state))
	return ArmyMarch.day_walk_of(_repo, state, code, ground)

## Whether it lies in a town and not in the open field.
func is_quartered(code: String) -> bool:
	return CampSystem.is_quartered(_repo, _state(), code)


# --- Its people -------------------------------------------------------------------

## Its people fit to fight.
func fit(code: String) -> int:
	return ArmySystem.fit_count(_repo, _state(), code)

## Whether the fighting left nobody of it: its record is gone, or no one in it is fit and it was not taken.
func has_fallen(code: String) -> bool:
	var held := Units.record(_state(), code)
	return held == null or not held.tie.captured and fit(code) == 0

## The days of food it carries (ArmyStores.carry_of).
func carry_days(code: String) -> int:
	return ArmyStores.carry_of(_repo, Units.record_or_start(_repo, _state(), code))

## A realm's living people by arm.
func people_by_arm(realm: String) -> Dictionary:
	return ArmySystem.personnel_by_arm(_repo, _state(), realm)

## The gold its drill takes.
func drill_price(code: String) -> int:
	return CampOrders.drill_price(_repo, _state(), code)

## The mean training of the units under the king's orders.
func training() -> float:
	return ArmyTraining.quality(_repo, _state())


# --- An enemy camp to burn --------------------------------------------------------

## What it asks of the unit to burn the camp of `host`, and what it brings, as the crown knows it; "" for no unit
## chosen yet.
func burn_terms(code: String, host: String) -> FactCard:
	return CampBurning.terms(_repo, _state(), code, host)

## Whole km from the unit to the camp of `host`, as the crow flies.
func km_to_camp(code: String, host: String) -> int:
	return roundi(sqrt(float(MapCoords.dist2(at_m(code), HostMind.home_m(_repo, _state(), host)))) / 1000.0)
