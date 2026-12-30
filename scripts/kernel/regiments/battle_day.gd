class_name BattleDay
extends RefCounted
## The day of the battles as the day's loop steps it: what the morning settles for all of them, the storm of a
## besieged town among it, and then each battle a step.


## The day's battles: contacts, then one round for every battle in id
## order, then who leaves and which battles end; then today's delivered
## stances take hold. Returns the day's events, for the battle report (BattleNews).
static func prepare_day(repo: DataRepository, state: GameState) -> Array[BattleNews]:
	var events: Array[BattleNews] = []
	for battle: Battle in Battle.edit_all(state):
		BattleRules.freeze(repo, state, battle)
		BattleFormation.ensure(battle)
		BattleDeployment.deploy_day(repo, state, battle)
	events.append_array(BattleMerge.day(repo, state))
	BattleRetreat.withdraw_homeward(repo, state, events)
	SiegeStorm.day(repo, state, events)
	BattleContacts.detect(repo, state, events, ArmyTasks.besiegers(state))
	for battle: Battle in Battle.edit_all(state):
		SiegeStorm.close_in(repo, state, battle)
	return events


## Non-interactive battle arithmetic helper. The game uses TickEngine's
## transaction and confirms all contacts before invoking step.
static func _settle_day(repo: DataRepository, state: GameState) -> Array[BattleNews]:
	if state.day_resolution != null:
		return []  # an active daily transaction exclusively owns battle stepping
	var events := prepare_day(repo, state)
	var order: Array = state.battles.map(func(b: Battle) -> int: return b.id)
	order.sort()
	for id: int in order:
		var result := BattleSystem.step_battle(repo, state, id)
		if not result.is_ok():
			var failed := BattleNews.new(BattleNews.ERROR, id)
			failed.reason = result.error
			events.append(failed)
			return events
		events.append_array(result.events)
	BattleSystem.finish_day(repo, state)
	return events
