class_name BattleData
extends SubjectData
## The battles of a reign: those being fought, which was merged into which, the warrants given for them and the records of
## those that are over; and what they keep beside themselves: what the regiments were told to do in them, the events put
## to a commander, and the last number given. Who is in which battle: Battle.of; the rules: BattleSystem.

## The battles being fought.
var battles: Array[Battle] = []
## A merged-away battle's id (as a string) -> the id it merged into (BattleMerge);
## Battle.by_id and canonical follow it, chains included.
var battle_aliases: Dictionary[String, int] = {}
## The warrants of battle in the order they were given, kept with what came of them after their battle is over (BattleOrders).
var battle_orders: Array[BattleOrder] = []
## What each battle that is over came to, in the order they ended (BattleReport).
var battle_records: Array[BattleRecord] = []
## What each regiment and foe was told to do in its battles, by its code (BattleTaskSystem).
var unit_tasks: Dictionary[String, UnitTasks] = {}
## Saved daily offers (including no-event), decisions and durable report receipts.
var battle_events: Array[BattleEvent] = []
## The last id handed to a foe or a battle (a higher id is a newer one).
var foe_next_id := 0


# --- The battles -------------------------------------------------------------------

## The number for a new foe or battle: none was given before.
func next_id() -> int:
	touch()
	foe_next_id += 1
	return foe_next_id


## `battle` begins.
func add_battle(battle: Battle) -> void:
	_add(battles, battle)


## The battle at `at` of the list, to be written. Found by its id: Battle.edit_of.
func battle_at_to_write(at: int) -> Battle:
	return _edit_at(battles, at) as Battle


## The battles `ids` are over, called off, or merged into another.
func take_off(ids: Array[int]) -> void:
	touch()
	battles = battles.filter(func(battle: Battle) -> bool: return not battle.id in ids)


## `gone` has become part of `into`, and so has all that had become part of it.
func merge_into(gone: int, into: int) -> void:
	touch()
	for key in battle_aliases:
		if battle_aliases[key] == gone:
			battle_aliases[key] = into
	battle_aliases[str(gone)] = into


## The warrant `order` is given.
func add_order(order: BattleOrder) -> void:
	_add(battle_orders, order)


## The warrant `id`, to be written; null for none.
func order_to_write(id: String) -> BattleOrder:
	return _edit_where(battle_orders, func(order: BattleOrder) -> bool: return order.request.id == id) as BattleOrder


## What a battle that is over came to.
func add_record(record: BattleRecord) -> void:
	_add(battle_records, record)


# --- What they keep beside themselves ----------------------------------------------

## The tasks of `unit`, to be written; made with the first.
func tasks_or_new(unit: String) -> UnitTasks:
	if not unit_tasks.has(unit):
		_put(unit_tasks, unit, UnitTasks.new())
	return _edit(unit_tasks, unit) as UnitTasks


## The same; null for a unit that was told nothing.
func tasks_to_write(unit: String) -> UnitTasks:
	return _edit(unit_tasks, unit) as UnitTasks


## `event` was put to a commander.
func add_event(event: BattleEvent) -> void:
	_add(battle_events, event)


## The event of `token`, to be written; null for none.
func event_to_write(token: String) -> BattleEvent:
	return _edit_where(battle_events, func(event: BattleEvent) -> bool: return event.token == token) as BattleEvent
