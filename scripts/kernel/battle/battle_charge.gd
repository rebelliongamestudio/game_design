class_name BattleCharge
extends RefCounted
## Horse on the attack charge the block before them. The unit keeps its cell: the ride out and back
## is the view's. A charge needs the stand-off's open ground before the first impact and a day to
## regroup after each; horse that relieve a front come into it without one.

## The tactics that ride straight at a front, and "" for horse with none.
const CHARGES: Array[String] = ["", "charge", "wave_charge"]


static func _mounted_share(repo: DataRepository, state: GameState, code: String) -> int:
	var row := Units.row(repo, code, state)
	if row == null:
		return 0
	var total := 0
	var mounted := 0
	for arm: String in repo.arms:
		var people := row.men(arm) * repo.arms[arm].crew
		total += people
		if repo.arms[arm].type == "mounted":
			mounted += people
	@warning_ignore("integer_division")
	return mounted * 1000 / total if total > 0 else 0


## Whether `code` charges `foe` today, the block it faces in the line. Where units have tactics, only
## those whose tactic is a charge do. Horse that meet horse are not among them (BattleTacticUse.clash).
static func _charging(repo: DataRepository, state: GameState, battle: Battle, code: String, foe: String) -> bool:
	if not battle.ground.joined_day >= 0 or battle.town != "" or BattleTacticUse.clash(repo, state, battle, code, foe) \
			or _mounted_share(repo, state, code) < int(repo.bal("battle_context_arm_threshold_permille")) \
			or BattleLines.cell_of(battle, code).get("line", BattleCells.SECOND) != BattleCells.FRONT \
			or state.absolute_day() < _ready_day(state, battle, code) or not BattleTacticUse.of(battle, code) in CHARGES:
		return false
	var action := BattleRounds.unit_action(repo, state, battle, code)
	return action.kind == "attack" and action.pursuit == null \
		and "charge" in BattleRules.legal_actions(repo, state, battle.id, Battle.side_of(battle, code), code, foe)


## Whether `foe` meets the charge of `code` with spears set against it: the men of the arms that do so
## against the riders' own (FightFactor.braced) are `battle_context_arm_threshold_permille` of its people.
static func into_spears(repo: DataRepository, state: GameState, code: String, foe: String) -> bool:
	var row := Units.row(repo, foe, state)
	var riders := Units.row(repo, code, state)
	if row == null or riders == null:
		return false
	var total := 0
	var braced := 0
	for arm: String in repo.arms:
		var people := row.men(arm) * repo.arms[arm].crew
		total += people
		if repo.arms.keys().any(func(own: String) -> bool:
				var met := FightFactor.of_arm(repo, own)
				return repo.arms[own].type == "mounted" and riders.men(own) > 0 and met.has(arm) and met[arm].braced):
			braced += people
	@warning_ignore("integer_division")
	return total > 0 and braced * 1000 / total >= int(repo.bal("battle_context_arm_threshold_permille"))


## What the development of the riders' realm makes of the harm their charge does, per mille: `riders` are the
## units on one side of the fight.
static func _shock_permille(repo: DataRepository, state: GameState, riders: Array[String]) -> int:
	var realm := ArmySystem.realm_of(repo, riders[0], state)
	return maxi(1000 + DevelopmentSystem.total(repo, state, realm, "charge_permille"), 0)


## The first day `code` may charge: the day the lines closed for horse that stood in them, the day
## after it formed for horse that came up later, and never sooner than its last charge lets it.
static func _ready_day(state: GameState, battle: Battle, code: String) -> int:
	var joined := int(battle.ground.joined_day)
	var formed := int(battle.ground.formed_day.get(code, joined))
	var r := Units.record(state, code)
	return maxi(joined if formed <= joined else formed + 1, (r.tie.charge.ready_day if r.tie.charge != null else 0) if r != null else 0)


## `code` charged on `day`: it regroups the next, and may charge the day after.
static func _spent(repo: DataRepository, state: GameState, code: String, day: int) -> void:
	var r := Regiment.edit_of(state, code)
	if r != null:
		r.tie.charge = Regiment.Charge.new(BattleTactics._ready_after(repo, "charge", day))
