class_name BattleAnswers
extends KernelAnswers
## What the kernel answers about the battles (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.battles`. A
## view asks by a unit's code or a battle's id and gets a value or a view of its own to keep, never the Battle.
## Rules inside the kernel go on asking BattlePresentation, BattleEngagement and the others, which these answers
## come from.
##
## How a unit stands in its battle, the day's fights and whether the crown's men are at blows are asked for
## every frame: each is kept from its first question after a step until the next. The rest is worked out when
## asked.

## How a unit stands in its battle today.
class Stand:
	var battle := -1  ## the battle's id
	var facing_deg := 0  ## the way it looks
	## The way its line's front lies: a unit that turns to leave keeps its files and turns about in them.
	var lay_deg := 0
	var closed := true  ## the lines have met, or none was formed (a storm)
	## The one it fights in; a foe's is "" until the lines have met, for nobody can see it before.
	var tactic := ""
	var gone := false  ## it has given up its cell to leave, and nobody strikes it today
	var fires := false  ## it looses its shots today
	var engaged := false  ## a round has been fought with it in
	var shooter := false  ## its place is the second line
	var ahead := ""  ## the friend whose cell lies before its own in the file; "" for none
	var men := 0  ## its people fit to fight, as many as the crown knows of
	var foes: Array[String] = []  ## the units on the other side, read only

## Two forces that have just met, for the window that says so.
class Contact:
	var place: Variant = ""  ## what the battle is called, a message
	var agreements: Variant = ""  ## what was agreed before it, a message; "" where the crown has no unit in it
	var att: Array[String] = []
	var def: Array[String] = []
	var ours_attack := false


# --- Asked for every frame --------------------------------------------------------

## How `code` stands in its battle; null when it is in none.
func stand_of(code: String) -> Stand:
	return _once(StringName("stand|" + code), func() -> Stand:
		var state := _state()
		var battle := Battle.of(state, code) if state != null else null
		return __make(state, battle, code) if battle != null else null)


func __make(state: GameState, battle: Battle, code: String) -> Stand:
	var out := Stand.new()
	var side := Battle.side_of(battle, code)
	var joined := battle.ground.joined_day >= 0
	var cell := BattleLines.cell_of(battle, code)
	out.battle = battle.id
	out.facing_deg = BattleDeployment.facing(_repo, state, battle, code)
	out.lay_deg = out.facing_deg
	if battle.ground.deployment_axis_deg >= 0:
		var axis := BattleDeployment.axis_of(battle)
		out.lay_deg = MapCoords.facing_deg(-axis if side == "att" else axis)
	out.closed = (joined or not BattleDeployment.standoff_on(_repo, battle)) and not BattleDeployment.keeps_open_ground(_repo, state, battle, code)
	if joined or DevMode.on or not Units.is_foe(state, code):
		out.tactic = BattleTacticUse.of(battle, code)
	out.gone = cell.is_empty() and BattleEngagement.leaving(state, battle, code) \
		and not __fights_of(state, battle).any(func(fight: LinePair) -> bool:
			return Battle.SIDES.any(func(each: String) -> bool: return code in fight.fighters(each)))
	out.engaged = BattlePresentation.unit_phase(_repo, state, battle, code) == "fight"
	out.shooter = BattleLines.is_shooter(_repo, state, code)
	out.fires = out.shooter and BattleRanged.fires_in(_repo, state, battle, code, __fights_of(state, battle))
	if not cell.is_empty() and int(cell["line"]) != BattleCells.FRONT:
		out.ahead = BattleLines.holder(battle, side, int(cell["line"]) - 1, int(cell["file"]))
	out.men = KnownStrength.of(_repo, state, battle, code).men
	out.foes.assign(battle.opposite(side).units)
	out.foes.make_read_only()
	return out


## The day's fights in the battle `id` (BattleEngagement.pairs); none when it is over.
func fights(id: int) -> Array[LinePair]:
	var state := _state()
	var battle := Battle.by_id(state, id) if state != null else null
	return __fights_of(state, battle) if battle != null else [] as Array[LinePair]


func __fights_of(state: GameState, battle: Battle) -> Array[LinePair]:
	return _once(StringName("fights|%d" % battle.id), func() -> Array[LinePair]:
		return BattleEngagement.pairs(_repo, state, battle))


## The horse that ride out in the battle `id` today, code -> their ride (BattleTacticUse.riding_out); none when it is over.
func riding_out(id: int) -> Dictionary[String, BattleTacticUse.RideOut]:
	return _once(StringName("riding_out|%d" % id), func() -> Dictionary[String, BattleTacticUse.RideOut]:
		var state := _state()
		var battle := Battle.by_id(state, id) if state != null else null
		if battle == null:
			return {} as Dictionary[String, BattleTacticUse.RideOut]
		return BattleTacticUse.riding_out(_repo, state, battle, __fights_of(state, battle)))


## The units of foot that go at each other in the battle `id` today, code -> the foe
## (BattleTacticUse.clashing_foot); none when it is over.
func clashing_foot(id: int) -> Dictionary[String, String]:
	return _once(StringName("clashing_foot|%d" % id), func() -> Dictionary[String, String]:
		var state := _state()
		var battle := Battle.by_id(state, id) if state != null else null
		if battle == null:
			return {} as Dictionary[String, String]
		return BattleTacticUse.clashing_foot(_repo, state, battle, __fights_of(state, battle)))


## The battles being fought, the kernel's own: read them, never write them.
func fought() -> Array[Battle]:
	return Battle.all(_state()).duplicate() if _state() != null else ([] as Array[Battle])


## Whether any battle is fought at all, seen by the crown or not: a map with none has nothing to follow.
func has_any() -> bool:
	return _state() != null and not Battle.all(_state()).is_empty()


## Whether the battle `id` is still fought, itself or as part of the one it joined.
func is_on(id: int) -> bool:
	var state := _state()
	return state != null and Battle.by_id(state, id) != null


## Whether men of the crown's stand in a battle where a round has been fought.
func crown_is_fighting() -> bool:
	return _once(&"crown_is_fighting", func() -> bool:
		return _state() != null and BattlePresentation.is_fighting(_repo, _state(), __crown()))


## The stance a unit fights in today; the common one for a unit with no record.
func stance_of(code: String) -> String:
	var state := _state()
	return BattleSystem.stance_of(state, code) if state != null else ""


# --- Which battle, and what it is called --------------------------------------------

func __crown() -> String:
	return _repo.resolve_realm("player_realm")


## The id of the battle `code` is in; -1 when it is in none.
func battle_of(code: String) -> int:
	var state := _state()
	var battle := Battle.of(state, code) if state != null else null
	return battle.id if battle != null else -1


## What the battle `id` is called, a message; "" when it is over.
func name_of(id: int) -> Variant:
	var state := _state()
	var battle := Battle.by_id(state, id)
	return BattleStruggle.name_of(_repo, state, battle) if battle != null else ""


## The two forces of the battle `id`; null when it is over.
func contact(id: int) -> Contact:
	var state := _state()
	var battle := Battle.by_id(state, id)
	if battle == null:
		return null
	var out := Contact.new()
	out.place = BattleStruggle.name_of(_repo, state, battle)
	out.att.assign(battle.att.units)
	out.def.assign(battle.def.units)
	out.ours_attack = state.force.regiments.has(battle.att.units[0])
	if (out.att + out.def).any(func(code: String) -> bool:
			return state.force.regiments.has(code) and Units.realm_of(_repo, code, state) == __crown()):
		out.agreements = BattleRules.summary(_repo, battle)
	return out


# --- What the windows and the map show -----------------------------------------------

## What the 3D map draws of the battles and the sieges the crown knows.
func map_view() -> BattleMapView:
	return BattlePresentation.map_snapshot(_repo, _state(), __crown())


## The question `pending` (Kernel.query's pending_decision) as its window is told it.
func decision(pending: Dictionary) -> DecisionView:
	return BattlePresentation.decision(_repo, _state(), pending)


## How the envoys' talk ended (`talk` of resolve_battle_decision's reply).
func talk_result(talk: BattleNews.Talk) -> BattleView.Talk:
	return BattleEnvoysView.result(_repo, _state(), talk)


## What the king's rite did (`rite` of resolve_battle_decision's reply).
func rite_result(rite: BattleNews.Rite) -> BattleView.RiteDone:
	return BattleRiteView.result(_repo, _state(), rite)


# --- Orders --------------------------------------------------------------------------

## The tasks one of the crown's units may be given in its battle, and those it has; null when it is in none.
func task_view(code: String) -> TaskView:
	return BattlePresentation.task_view(_repo, _state(), code)


## The order of `task` for `code` as it would be sent, its price and why it is refused; "cancel" cancels.
func task_quote(code: String, task: String, target := "") -> TaskView.Quote:
	return BattlePresentation.task_quote(_repo, _state(), code, task, target)


## What it means to leave the battle of the first of `codes`, for those of them in it, a message: `free`, or
## `struck` with the men it may cost, {lo} to {hi}, where the foe would strike them as they go. The first is in one.
func retreat_text(codes: Array, free: String, struck: String) -> Dictionary:
	var state := _state()
	var battle := Battle.of(state, codes[0])
	return BattlePresentation.retreat_text(_repo, state, battle,
		codes.filter(func(code: String) -> bool: return Battle.of(state, code) == battle), free, struck)


## What to say before `codes` march together along `way` (whole metres, the start first), a message; Msg.ok()
## when they are no small force, or no enemy too strong for them is known near it.
func march_warning(codes: Array, way: Array[Vector2i]) -> Dictionary:
	return SmallForceMarch.warning(_repo, _state(), codes, way)
