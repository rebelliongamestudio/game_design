class_name HostMemory
extends RefCounted
## What a host at war with the crown remembers (HostMind), for whoever else must know: the story, the revolt, a page
## that shows it. The hosts' own rules read the minds themselves.

## The modes in which a host has reached what it came for.
const __AT_WORK := [EnemyHost.MODE_SIEGE, EnemyHost.MODE_RAID, EnemyHost.MODE_HOLD]


# --- What is asked ----------------------------------------------------------------

## Whether `host` has ever left its camp for the war: it is out, or it is home again.
static func has_set_out(state: GameState, host: String) -> bool:
	return state.force.hosts[host].mode != EnemyHost.MODE_ASSEMBLE or state.enemy.mind_of(host).returns > 0


## Whether `host` has fought, besieged or raided.
static func came_on(state: GameState, host: String) -> bool:
	return state.enemy.mind_of(host).came_on_day >= 0


## The day `host` was last beaten since it set out (`note_battles`), -1 for never.
static func beaten_on(state: GameState, host: String) -> int:
	return state.enemy.mind_of(host).field_lost_day


## Whether `person` led the crown on a field that `host` left to it.
static func left_a_field_to(state: GameState, host: String, person: String) -> bool:
	return person in state.enemy.mind_of(host).field_held_by


## The crown's regiment that cuts the road `host` eats by, "" while it is open.
static func road_cut_by(state: GameState, host: String) -> String:
	var cut := state.enemy.mind_of(host).cut
	return cut.by if cut != null else ""


## For how many days on end `host` has had no food.
static func days_without_food(state: GameState, host: String) -> int:
	return state.enemy.mind_of(host).empty_days


# --- What is remembered -----------------------------------------------------------

## The hosts remember today's battles, those that are over (`over`) and the units that left one (`left`), and what
## they are at: the first day each fought, besieged or raided, who kept a field it left, and the day it was beaten.
## Returns the hosts beaten in the open or before a town of their own, one for each such battle: a storm thrown back is the walls' doing.
static func note_battles(repo: DataRepository, state: GameState, over: Array[BattleNews.Over], left: Array[UnitLeft]) -> Array[String]:
	__note_what_they_did(state, over)
	return __note_lost_fields(repo, state, over, left)


## Marks the first day a host fought a battle ended today, besieged or raided.
static func __note_what_they_did(state: GameState, over: Array[BattleNews.Over]) -> void:
	var busy := {}
	for h: String in state.force.hosts:
		if state.force.hosts[h].mode in __AT_WORK:
			busy[h] = true
	for e in over:
		if e.rounds == 0:
			continue
		for side: String in Battle.SIDES:
			for code in e.units_of(side):
				busy[__host_of(state, code)] = true
	for h: String in busy:
		if state.force.hosts.has(h) and not came_on(state, h):
			state.enemy.mind_to_write(h)._came(state.absolute_day())


## Marks every host that lost a battle ended today: a column of it left the
## battle, routed or withdrawing, and the other side kept the field (__field_kept_by). Who kept it is
## noted for any such field, `field_lost_day` only for one the host was beaten on (EnemyAnswer._beaten_by).
static func __note_lost_fields(repo: DataRepository, state: GameState, over: Array[BattleNews.Over], left: Array[UnitLeft]) -> Array[String]:
	var out: Array[String] = []
	var ends: Dictionary[int, BattleNews.Over] = {}
	for e in over:
		ends[e.battle_id] = e
	var lost := {}   # battle id -> host -> its columns that left it
	for gone in left:
		var id := gone.battle_id
		var winner := __field_kept_by(ends[id]) if ends.has(id) else ""
		var h := __host_of(state, gone.code)
		if winner != "" and gone.side != winner and state.force.hosts.has(h):
			(lost.get_or_add(id, {}).get_or_add(h, []) as Array).append(gone.code)
	for id: int in lost:
		var leaders := __leaders(state, ends[id], __field_kept_by(ends[id]))
		var town_held: bool = ends[id].field.town != "" and __field_kept_by(ends[id]) == "def"
		for h: String in lost[id]:
			var mind := state.enemy.mind_to_write(h)
			mind._field_was_held_by(leaders)
			if EnemyAnswer._beaten_by(repo, state, h, id, lost[id][h]):
				mind._lost_field(state.absolute_day())
				if not town_held:
					out.append(h)
	return out


## Who led the units of `side` that kept the field of the battle `end` closes:
## their commanders, in code order.
static func __leaders(state: GameState, end: BattleNews.Over, side: String) -> Array[String]:
	var out: Array[String] = []
	var left: Array = end.left.map(func(one: BattleNews.Leaver) -> String: return one.code)
	var codes := end.units_of(side).duplicate()
	codes.sort()
	for code in codes:
		var person := UnitRoster.commander_of(state, code)
		if not code in left and state.force.regiments.has(code) and person != "" and not person in out:
			out.append(person)
	return out


## The host the foe's unit `code` marches with, "" for any other unit.
static func __host_of(state: GameState, code: String) -> String:
	var foe: Regiment = state.force.foes.get(code)
	return foe.host if foe != null else ""


## The side that kept the field of the battle `end` closes (BattleRecord.side_that_kept), "" for neither.
static func __field_kept_by(end: BattleNews.Over) -> String:
	return BattleRecord.side_that_kept(end.rounds, end.winner, end.why == "withdrawn",
		BattleRecord.sides_that_stood(end))
