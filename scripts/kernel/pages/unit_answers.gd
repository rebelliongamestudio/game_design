class_name UnitAnswers
extends KernelAnswers
## What the kernel answers about the units (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.units`. A view
## asks by a unit's code and gets a value; it hands in neither the tables nor the state. Rules inside the
## kernel go on asking Units, ArmyRoute and the others, which these answers come from.
##
## Of a unit that is not the crown's they tell what is seen of it (`sign_of`, where it stands and what it does)
## while the crown sees it, and answer as for a code with no row while it does not. How many it has, what it
## carries and where it is bound for they never tell: `kernel.sight` says what may be known. In DEV MODE all of
## it is told. A name is told of any unit (`label_of`, `realm_of`, `is_foe`): the king's letters name them.
##
## Nothing is kept between two questions but the signs, each while its unit's row stays as it is: a kept answer
## costs a question of the state and the revision, as much as working out where a unit stands.

## A sign and the row it was made from.
class __Kept:
	var row: Unit
	var revision := 0
	var sign: UnitSign

var __sight: SightAnswers
var __signs: Dictionary[String, __Kept] = {}


## `sight`: the same holder's, so that who is seen is worked out once; its own when none is given.
func _init(repo: DataRepository, state_fn: Callable, revision_fn := Callable(), sight: SightAnswers = null) -> void:
	super(repo, state_fn, revision_fn)
	__sight = sight if sight != null else SightAnswers.new(repo, state_fn, revision_fn)


## Whether everything of `code` may be told: it is the crown's, or DEV MODE is on.
func __is_open(state: GameState, code: String) -> bool:
	return DevMode.on or (state != null and state.force.regiments.has(code)) \
		or Units.realm_of(_repo, code, state) == _repo.resolve_realm("player_realm")

## Whether the crown sees it, or knows it as its own.
func __is_shown(state: GameState, code: String) -> bool:
	if state != null and state.force.regiments.has(code):   # most questions are about these
		return true
	return __is_open(state, code) or __sight.sees(code)

# --- When to ask again --------------------------------------------------------------

## Moves with anything the map draws the units by: which there are, whose and of what arm, where they stand and what
## they do, their men and what the king has heard of them, their battles and their camps, the camps left behind, and
## what decides whom the crown sees or remembers. A change key (KERNEL_INTERFACE.md §6.3).
func drawn_key() -> int:
	return _once(&"drawn_key", func() -> int:
		var state := _state()
		if state == null:
			return 0
		# the rows of the units on the field one by one; the tables' own hashes see any other that takes one's place, and
		# every cohort, for none is written in place
		var rows := 0
		for table: Dictionary in [state.force.regiments, state.force.foes]:
			for code: String in table:
				var row: Unit = state.force.army_roster.get(code)
				var ranks: UnitRoster = state.force.military_rosters.get(code)
				rows = hash([rows, row.revision if row != null else -1, ranks.revision if ranks != null else -1])
		return hash([state.get_instance_id(), state.absolute_day(), DevMode.on, rows, state.force.army_roster.hash(),
			_table_key(state.force.regiments), _table_key(state.force.foes), state.force.revision,
			state.force.military_rosters.hash(), state.force.military_cohorts.hash(),
			Sight.sightings_key(state), StateRecord.revision_of_list(Battle.all(state)),
			StateRecord.revision_of_list(BattleRecord.all(state)), StateRecord.revision_of_list(BattleReports.received(state)),
			AbandonedCamps.key(state), state.land.tree_revision,
			__sight.taken_key()]))


## Moves when the day's walk of `code` is to be worked out anew (`day_walk_of`): another day, its own row, a courier who
## set out or came in. What its neighbours do within the day is not in it: the walk is the day's.
func march_key(code: String) -> Array:
	var state := _state()
	if state == null:
		return []
	var held := Regiment.of(state, code)
	return [state.get_instance_id(), state.absolute_day(), held.get_instance_id() if held != null else 0,
		held.revision if held != null else 0, CourierSystem.last_number(state), CourierSystem.riders(state).size()]


# --- Who it is ------------------------------------------------------------------

## Whether there is such a unit and the crown sees it, or it is its own.
func has(code: String) -> bool:
	var state := _state()
	return Units.row(_repo, code, state) != null and __is_shown(state, code)

## What is seen of it; null when there is none, or the crown does not see it.
func sign_of(code: String) -> UnitSign:
	var state := _state()
	var unit := Units.row(_repo, code, state)
	return __sign(code, unit) if unit != null and __is_shown(state, code) else null

func __sign(code: String, unit: Unit) -> UnitSign:
	var kept: __Kept = __signs.get(code)
	if kept == null or not is_same(kept.row, unit) or kept.revision != unit.revision:
		kept = __Kept.new()
		kept.row = unit
		kept.revision = unit.revision
		kept.sign = UnitSign.of(_repo, unit)
		__signs[code] = kept
	return kept.sign

## Every unit there is to see: the crown's in code order, then the foes in sight; in DEV MODE every realm's.
func signs() -> Array[UnitSign]:
	return _once(&"signs", func() -> Array[UnitSign]:
		var out: Array[UnitSign] = []
		var rows := ArmySystem.roster(_repo, _state())
		for code: String in rows if DevMode.on else __sight.units():
			if rows.has(code):   # one the sight still names may have left the roster within the day
				out.append(__sign(code, rows[code]))
		return out)

## The units `codes`, the largest first, equals by code. The order tells who has more, a foe's among them, though
## never how many: it is the order the flat counters make way for each other in. One that has left the roster
## within the day is left out.
func largest_first(codes: Array[String]) -> Array[String]:
	var men: Dictionary[String, int] = {}
	for code in codes:
		var unit := Units.row(_repo, code, _state())
		if unit != null:
			men[code] = ArmySystem.headcount(_repo, unit)
	var out: Array[String] = men.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return men[a] > men[b] or (men[a] == men[b] and a < b))
	return out

## The row of one of the crown's units on the roster, the kernel's own (read it, never write it); null when there
## is none, and for another realm's.
func row(code: String) -> Unit:
	var state := _state()
	return Units.row(_repo, code, state) if __is_open(state, code) else null

## The units of the crown's realm, in code order; none for another realm.
func of_realm(realm: String) -> Array[Unit]:
	var none: Array[Unit] = []
	return Units.regiments_of(_repo, realm, _state()) if DevMode.on or realm == _repo.resolve_realm("player_realm") else none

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

## Whether it is a regiment of the crown's own.
func is_ours(code: String) -> bool:
	return _state() != null and _state().force.regiments.has(code)


## The crown's own regiments, by code.
func ours() -> Array[String]:
	var out: Array[String] = []
	if _state() != null:
		out.assign(_state().force.regiments.keys())
	return out


func is_foe(code: String) -> bool:
	return Units.is_foe(_state(), code)

## Who commands it, a character's id; "" for nobody.
func commander_of(code: String) -> String:
	var state := _state()
	return UnitRoster.commander_of(state, code) if state != null and __is_shown(state, code) else ""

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
	var state := _state()
	return Units.place_of(_repo, state, code) if __is_shown(state, code) else Vector2.ZERO

## The same in whole metres, as its record holds it.
func at_m(code: String) -> Vector2i:
	var state := _state()
	return Units.at_m(_repo, state, code) if __is_shown(state, code) else Vector2i.ZERO

## ArmySystem.ORDER_MARCH, ORDER_GARRISON, or ORDER_STANDBY for one with no order.
func order_of(code: String) -> String:
	var state := _state()
	return ArmyRoute.order_of(_repo, state, code) if state != null and __is_shown(state, code) else ArmySystem.ORDER_STANDBY

## The units on the march, by code; the foes' among them with `foes`. A unit without a record has not acted.
func marching(foes := false) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	var state := _state()
	if state == null:
		return out
	for code: String in state.force.regiments:
		if (state.force.regiments[code] as Regiment).order == ArmySystem.ORDER_MARCH:
			out[code] = true
	if foes:
		for code: String in state.force.foes:
			if (state.force.foes[code] as Regiment).order == ArmySystem.ORDER_MARCH:
				out[code] = true
	return out

## The front it holds, a unit vector in pack px; ZERO while it marches or holds none.
func facing_of(code: String) -> Vector2:
	var state := _state()
	return ArmyRoute.facing_of(state, code) if state != null and __is_shown(state, code) else Vector2.ZERO

## The way it is ordered to go; ZERO when it does not march.
func heading_of(code: String) -> Vector2:
	var state := _state()
	return ArmyRoute.heading_of(_repo, state, code) if state != null and __is_shown(state, code) else Vector2.ZERO

## Where its march ends, pack px; where it stands when it does not march.
func destination_of(code: String) -> Vector2:
	var state := _state()
	return ArmyRoute.destination_of(_repo, state, code) if __is_open(state, code) else position_of(code)

## The points its march bends through, pack px, as ordered.
func waypoints_of(code: String) -> PackedVector2Array:
	var state := _state()
	return ArmyRoute.waypoints_of(_repo, state, code) if __is_open(state, code) else PackedVector2Array()

## The road ahead of it, pack px, as it will walk it; empty when it does not march.
func road_of(code: String) -> PackedVector2Array:
	var state := _state()
	return ArmyRoute.route_px(_repo, state, code) if __is_open(state, code) else PackedVector2Array()

## The metres it makes today; 0 for one that cannot march.
func day_march_m(code: String) -> int:
	var state := _state()
	return ArmyRoute.day_march_m(_repo, state, code) if state != null and __is_shown(state, code) else 0

## What it walks today (ArmyMarch.day_walk_of), a foe in sight too: the map shows him walk it. Null with no reign.
func day_walk_of(code: String) -> MarchWalk:
	var state := _state()
	if state == null or not __is_shown(state, code):
		return null
	var ground: MarchGround = null
	if state.force.regiments.has(code) and state.force.regiments[code].order == ArmySystem.ORDER_MARCH:   # only a march reads it
		ground = _once(&"march_ground", func() -> MarchGround: return MarchGround.of(_repo, state))
	return ArmyMarch.day_walk_of(_repo, state, code, ground)

## Whether the day under way has already moved the units: where they stand is where it leaves them.
func have_marched_today() -> bool:
	return _state() != null and _state().day_resolution != null and _state().day_resolution.has_marched()

## Whether it lies in a town and not in the open field.
func is_quartered(code: String) -> bool:
	return CampSystem.is_quartered(_repo, _state(), code)

## Whether the crown's regiment `code` lives in a camp that stands, or is making one.
func lives_in_camp(code: String) -> bool:
	return is_ours(code) and CampSystem.lives_in(_state().force.regiments[code])


func is_pitching(code: String) -> bool:
	return is_ours(code) and CampSystem.is_building(_state().force.regiments[code])


## Its camp in the field, a copy; null for one that has none, or that the crown does not see.
func camp_of(code: String) -> Regiment.Camp:
	var state := _state()
	var held := Regiment.of(state, code) if state != null and __is_shown(state, code) else null
	return held.camp_state.clone() as Regiment.Camp if held != null and held.camp_state != null else null


# --- A march to be ordered ---------------------------------------------------------

## The days it would march from `from` to `to`, pack px, through `waypoints`, setting out on `start_day`
## (MarchForecast.march_days_between); 0 for one that cannot march, and for another realm's; MarchForecast.NEVER.
func march_days(code: String, from: Vector2, to: Vector2, start_day: int, waypoints: Array) -> int:
	var state := _state()
	return MarchForecast.march_days_between(_repo, state, code, from, to, start_day, waypoints) if __is_open(state, code) else 0

## The days until it stands at `to` when it is sent there now, its courier's ride among them.
func arrival_days(code: String, to: Vector2, waypoints: Array) -> int:
	var state := _state()
	return MarchForecast.arrival_days(_repo, state, code, to, Vector2(-1, -1), -1, waypoints) if __is_open(state, code) else 0

## Why one of `codes` is MarchForecast.NEVER there: in a word or two, and in a sentence with what helps.
func never_word(codes: Array) -> Dictionary:
	return MarchForecast.never_word(_state(), codes.filter(is_ours))


func never_why(codes: Array) -> Dictionary:
	return MarchForecast.never_why(_state(), codes.filter(is_ours))


## Those of `codes` whose battle holds them.
func held_in_battle(codes: Array) -> Array:
	return MarchForecast.held(_state(), codes.filter(is_ours))

## What each load it may carry means for that march; `beside`, the units that march with it (MarchLoad.of).
func loads(code: String, to: Vector2, waypoints: Array, beside: Array = []) -> Array[MarchLoad]:
	var none: Array[MarchLoad] = []
	var state := _state()
	return MarchLoad.of(_repo, state, code, to, waypoints, beside) if __is_open(state, code) else none


# --- Its people -------------------------------------------------------------------

## Its people fit to fight; 0 for another realm's.
func fit(code: String) -> int:
	var state := _state()
	return ArmySystem.fit_count(_repo, state, code) if __is_open(state, code) else 0

## Whether anyone in it is fit to fight.
func has_fit(code: String) -> bool:
	var state := _state()
	return __is_shown(state, code) and ArmySystem.fit_count(_repo, state, code) > 0

## Whether the fighting left nobody of it: its record is gone, or no one in it is fit and it was not taken.
func has_fallen(code: String) -> bool:
	var held := Units.record(_state(), code)
	return held == null or not held.tie.captured and ArmySystem.fit_count(_repo, _state(), code) == 0

## The days of food it carries (ArmyStores.carry_of).
func carry_days(code: String) -> int:
	var state := _state()
	return ArmyStores.carry_of(_repo, Units.record_or_start(_repo, state, code)) if __is_open(state, code) else 0

## The living people of the crown's units by arm.
func people_by_arm() -> Dictionary:
	return ArmySystem.personnel_by_arm(_repo, _state(), _repo.resolve_realm("player_realm"))

## The gold its drill takes.
func drill_price(code: String) -> int:
	return CampDrillOrder.price_of(_repo, _state(), code)

## The mean training of the units under the king's orders.
func training() -> float:
	return ArmyTraining.quality(_repo, _state())


# --- An enemy camp to burn --------------------------------------------------------

## What it asks of the unit to burn the camp of `host`, and what it brings, as the crown knows it; "" for no unit
## chosen yet.
func burn_terms(code: String, host: String) -> FactCard:
	return CampCards._terms(_repo, _state(), code, host)

## Whole km from the unit to the camp of `host`, as the crow flies.
func km_to_camp(code: String, host: String) -> int:
	return roundi(sqrt(float(MapCoords.dist2(at_m(code), EnemyHost.home_m(_repo, _state(), host)))) / 1000.0)
