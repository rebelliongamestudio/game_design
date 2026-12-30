class_name BattleData
extends SubjectData
## What the battles keep beside themselves: which was merged into which, what the regiments were told to do in them, the
## events put to a commander, and the last number given. The battles, their warrants and the records of those that
## are over are GameState's: subjects below read them.

## A merged-away battle's id (as a string) -> the id it merged into (BattleMerge); Battle.canonical follows it, chains
## included.
var battle_aliases: Dictionary[String, int] = {}
## What each regiment and foe was told to do in its battles, by its code (BattleTaskSystem).
var unit_tasks: Dictionary[String, UnitTasks] = {}
## Saved daily offers (including no-event), decisions and durable report receipts.
var battle_events: Array[BattleEvent] = []
## The last id handed to a foe or a battle (a higher id is a newer one).
var foe_next_id := 0


func next_id() -> int:
	touch()
	foe_next_id += 1
	return foe_next_id


## The battle `gone` is `into` from now on, and so is every one that was merged into it before.
func merge_into(gone: int, into: int) -> void:
	touch()
	for id: String in battle_aliases:
		if battle_aliases[id] == gone:
			battle_aliases[id] = into
	battle_aliases[str(gone)] = into


## The tasks of `unit`, to be written; made with the first.
func tasks_or_new(unit: String) -> UnitTasks:
	if not unit_tasks.has(unit):
		_put(unit_tasks, unit, UnitTasks.new())
	return _edit(unit_tasks, unit) as UnitTasks


func tasks_to_write(unit: String) -> UnitTasks:
	return _edit(unit_tasks, unit) as UnitTasks


func add_event(event: BattleEvent) -> void:
	_add(battle_events, event)


## The event of `token`, to be written; null for none.
func event_to_write(token: String) -> BattleEvent:
	return _edit_where(battle_events, func(event: BattleEvent) -> bool: return event.token == token) as BattleEvent
