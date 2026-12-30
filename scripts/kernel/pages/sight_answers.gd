class_name SightAnswers
extends KernelAnswers
## What the king knows (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.sight`. A view asks by a code, a cell
## or a target and gets what may be shown; it hands in neither the state nor a true figure to be hidden. Rules
## inside the kernel go on asking Sight, Intel, KnownStrength and the others, which these answers come from.
##
## The units in sight, the ghosts, the scouting sectors, the strengths in battle and the manors known in full are
## asked for every frame: each is worked out once a step, as a whole. The foes in sight are dear and outlast a step
## that moved nobody (`__sight_key`). The rest is worked out when asked.

var __seen_foes: Array[String] = []
var __seen_for: Array = []


# --- The armies -------------------------------------------------------------------

## The units the crown sees, by code: its own, then the foes in sight (Sight.seen_foes).
func units() -> Array[String]:
	return _once(&"units", func() -> Array[String]:
		var out: Array[String] = []
		for own in Units.regiments_of(_repo, _repo.resolve_realm("player_realm"), _state()):
			out.append(own.regiment_code)
		out.append_array(foes())
		return out)

## The foes in sight, by code.
func foes() -> Array[String]:
	return _once(&"foes", func() -> Array[String]:
		var state := _state()
		if state == null or state.foes.is_empty():
			return [] as Array[String]
		var key := __sight_key(state)
		if key != __seen_for:
			var seen: Array[String] = []
			seen.assign(Sight.seen_foes(_repo, state))
			__seen_foes = seen
			__seen_for = key
		return __seen_foes)

## Everything Sight.seen_foes reads: where the units stand and go, their arms, which have nobody left under
## arms, and whose the towns are: a town goes with its manor's province (TownLand). A day is worked out in many
## steps, and most of them move none of it.
static func __sight_key(state: GameState) -> Array:
	var empty: Array[String] = []
	var rows := 0
	for table: Dictionary in [state.regiments, state.foes]:
		for code: String in table:
			var row: Unit = state.army_roster.get(code)
			rows = hash([rows, row.revision if row != null else -1])
			if not MilitaryRoster.has_living(state, code):
				empty.append(code)
	return [state.get_instance_id(), state.absolute_day(), empty, rows,
		StateRecord.revision_of(state.regiments), StateRecord.revision_of(state.foes),
		StateRecord.revision_of(state.occupations), state.province_owner.hash(), state.manor_province.hash()]

## Whether the crown sees the foe `code` now; false for any other unit.
func sees(code: String) -> bool:
	return code in foes()

## Where the crown last knew the foes it does not see, in key order.
func ghosts() -> Array[Sight.Ghost]:
	return _once(&"ghosts", func() -> Array[Sight.Ghost]: return Sight.ghosts_beside(_repo, _state(), foes()))

## Moves when a town is taken by arms or goes back: the crown looks out from the towns it holds. A change key
## (KERNEL_INTERFACE.md §6.3); what lies in a taken town's stores does not move it.
func taken_key() -> int:
	return _once(&"taken_key", func() -> int: return Occupation.key_of(_state()) if _state() != null else 0)

## The sector each marching unit of the crown scouts, by its code.
func scouting() -> Dictionary[String, Sight.ScoutShape]:
	return _once(&"scouting", func() -> Dictionary[String, Sight.ScoutShape]:
		var out: Dictionary[String, Sight.ScoutShape] = {}
		var state := _state()
		if state != null:
			for code: String in state.regiments:
				if state.regiments[code].order == ArmySystem.ORDER_MARCH:   # no other scouts
					var shape := Sight.scout_shape(_repo, state, code)
					if shape != null:
						out[code] = shape
		return out)

## The strength of every unit in a battle as the crown knows it, by its code.
func strengths() -> Dictionary[String, KnownStrength.Reading]:
	return _once(&"strengths", func() -> Dictionary[String, KnownStrength.Reading]:
		var out: Dictionary[String, KnownStrength.Reading] = {}
		var state := _state()
		if state != null:
			for battle: Battle in state.battles:
				for code: String in battle.att.units + battle.def.units:
					out[code] = KnownStrength.of(_repo, state, battle, code)
		return out)

## The people of a unit under arms: an own one's as they are, a foe's as the seers reckon them.
func reckoned_men(code: String) -> int:
	var state := _state()
	var men := Sight.men_of(_repo, state, code)
	if DevMode.on or not Units.is_foe(state, code):
		return men
	return Sight.about(_repo, men, int(_repo.bal("player_sight_estimate_quality")), 0)

## The people the map draws a unit with (KnownStrength.men_drawn).
func men_drawn(code: String) -> int:
	return KnownStrength.men_drawn(_repo, _state(), code)

## What the king knows of an own unit: how it stands, or the last he heard; null for nothing.
func reading_of(code: String) -> KingReport.UnitReading:
	return KnownStrength.known_unit(_repo, _state(), code)

## Whether word of its last battle is still on the road.
func awaits_report(code: String) -> bool:
	return KnownStrength.awaits_report(_repo, _state(), code)

## Where the abandoned camps stand that the crown knows of, whole metres; in DEV MODE all of them.
func abandoned_camps() -> Array[Vector2i]:
	if not DevMode.on:
		return Sight.abandoned_camps(_repo, _state())
	var out: Array[Vector2i] = []
	for camp in _state().march.abandoned_camps:
		out.append(camp.at())
	return out


# --- The enemy's food --------------------------------------------------------------

## The enemy's supply roads the crown knows of.
func enemy_roads() -> Array[EnemyFood.KnownRoad]:
	return EnemyFood.roads(_repo, _state())

## Moves with anything `enemy_roads` and `enemy_camps` read: the day, the news of each host's food, what was seen and
## written of it, the hosts and their camps, the towns taken, and the units that stand in the way. A change key
## (KERNEL_INTERFACE.md §6.3).
func enemy_roads_key() -> int:
	return _once(&"enemy_roads_key", func() -> int:
		var state := _state()
		if state == null:
			return 0
		return hash([state.get_instance_id(), state.absolute_day(), StateRecord.revision_of_list(state.sight.enemy_food_news),
			_table_key(state.ai_hosts), _table_key(state.sight.sightings), state.next_missive_id,
			_table_key(state.regiments), _table_key(state.foes), _table_key(state.occupations)]))

## Where the enemy's camps lie that the crown knows of, pack px, by the host each feeds.
func enemy_camps() -> Dictionary[String, Vector2]:
	var out: Dictionary[String, Vector2] = {}
	for host in EnemyFood.known_camps(_repo, _state()):
		out[host] = EnemyFood.camp_px(_repo, _state(), host)
	return out


# --- The land ----------------------------------------------------------------------

## The manors whose exact figures the crown sees, by cell.
func manors_in_full() -> Array[int]:
	return _once(&"manors_in_full", func() -> Array[int]:
		var out: Array[int] = []
		for cell: int in MapEconomy.manors(_repo):
			if Intel.level(_repo, _state(), MapTarget.manor(cell)) == "full":
				out.append(cell)
		return out)

## Moves with anything the bars show and whose land is known in full (`manor_bars`, `manors_in_full`): the realm's month,
## who holds what, the letters, DEV MODE. A change key (KERNEL_INTERFACE.md §6.3).
func manors_key() -> Array:
	return _once(&"manors_key", func() -> Array:
		var state := _state()
		return [state.get_instance_id(), RealmEconomy.realm_signature(state), MapManors.crown(state), state.next_missive_id,
			DevMode.on] if state != null else [])

## The bars of every manor that may show them, in cell order.
func manor_bars() -> Array[ManorBar]:
	return ManorBars.rows(_repo, _state())

## The bars of one manor; null when it shows none.
func manor_bar(cell: int) -> ManorBar:
	return ManorBars.row_of(_repo, _state(), cell)


# --- What is pointed at --------------------------------------------------------------

## `target` where the map has it now (MapTargets.on_map).
func placed(target: MapTarget) -> MapTarget:
	return MapTargets.on_map(_repo, target, _state())

## Its name, a data label or a message; "" for a kind the map gives none.
func name_of(target: MapTarget) -> Variant:
	return MapTargets.label(_repo, target, _state())

## The realm that holds it now, or whose unit it is; "" for none.
func realm_of(target: MapTarget) -> String:
	return MapTargets.realm_in(_repo, target, _state())
