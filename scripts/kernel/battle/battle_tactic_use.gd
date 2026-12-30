class_name BattleTacticUse
extends RefCounted
## A unit's tactic while its battle is fought: whether it attacks or holds, whether it acts on it
## today, whom its horse ride at, and what its strength is worth against the foe it meets. The
## tactics stand in `battle.conduct.tactics` (code -> tactic) from the stand-off on (BattleTacticChoice); a
## unit with no entry fights as its side is ordered. The arithmetic is BattleTactics.

const _TASKS_LEFT: Array[String] = ["retreat", "pursue"]  ## the unit tasks a tactic does not take the place of


## A ride of the day (riding_out).
class RideOut:
	var foe := ""  ## the unit they ride at
	var into_spears := false  ## they charge, and it sets its spears against them (BattleCharge.into_spears)

	func _init(p_foe: String, p_into_spears := false) -> void:
		foe = p_foe
		into_spears = p_into_spears


## The tactic `code` keeps to in `battle`, "" for none.
static func of(battle: Battle, code: String) -> String:
	return String(battle.conduct.chosen().get(code, ""))


## The arm a unit's tactics are listed under: horse and archers by the share of its people, else
## foot; "" for a unit of guns, which has none.
static func arm_of(repo: DataRepository, state: GameState, code: String) -> String:
	if BattleLines.is_shooter(repo, state, code):
		return "" if BattleRanged._flat(repo, state, code) else BattleTactics._ARCHERS
	var mounted := BattleCharge._mounted_share(repo, state, code) >= int(repo.bal("battle_context_arm_threshold_permille"))
	return BattleTactics._HORSE if mounted else BattleTactics._FOOT


## What `code`, a unit with a tactic, does today: `{kind, task_id, reason}`. Its tactic says whether it
## attacks or holds. When none of either side's units that can strike attacks, the side that came to
## attack goes forward in the tactics it has, or the lines would stand for ever.
static func _action(repo: DataRepository, state: GameState, battle: Battle, code: String) -> UnitAction:
	var tactic := of(battle, code)
	var kind := repo.battle_tactics[tactic].stance
	var reason := Msg.make("battle.reason.tactic", {"tactic": tactic})
	if kind == "hold" and code in battle.att.units and __nobody_attacks(repo, state, battle):
		kind = "attack"
		reason = Msg.make("battle.reason.must_attack")
	if kind == "attack" and not "attack" in BattleRules.legal_actions(repo, state, battle.id, Battle.side_of(battle, code), code):
		kind = "hold"
		reason = Msg.make("battle.reason.attack_barred")
	return UnitAction._make(kind, reason)


## Whether `code`, whose `action` today is to hold, brings on the fight in its file all the same: the
## lines have closed, and of two units that face each other there the one of the side that came to
## attack closes with the other. Both keep to their tactics and lose heart as holders do.
static func _closes_in(repo: DataRepository, battle: Battle, code: String, action: UnitAction) -> bool:
	var tactic := of(battle, code)
	return tactic != "" and repo.battle_tactics[tactic].stance == "hold" and action.kind == "hold" \
		and code in battle.att.units and not battle.ground.reserves.has(code) \
		and BattleLines.cell_of(battle, code).get("line", BattleCells.SECOND) == BattleCells.FRONT \
		and BattleLines.opposite(battle, code) != ""


static func __nobody_attacks(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	for code: String in battle.att.units + battle.def.units:
		var tactic := of(battle, code)
		var stance := BattleOrders.kind(battle, Battle.side_of(battle, code)) if tactic == "" \
			else repo.battle_tactics[tactic].stance
		if stance == "attack" and __can_strike(repo, state, battle, code):
			return false
	return true


static func __can_strike(repo: DataRepository, state: GameState, battle: Battle, code: String) -> bool:
	var cell := BattleLines.cell_of(battle, code)
	return not cell.is_empty() and not battle.ground.reserves.has(code) and BattleEngagement.stands(repo, state, battle, code) \
		and (int(cell["line"]) == BattleCells.FRONT or BattleLines.is_shooter(repo, state, code))


## Whether `code` acts on its tactic today against `foe`, the block it fights.
static func __acts(repo: DataRepository, state: GameState, battle: Battle, code: String, foe: String) -> bool:
	var tactic := of(battle, code)
	if tactic == "charge":
		return BattleCharge._charging(repo, state, battle, code, foe)
	return BattleTactics._acts(repo, tactic, BattleLines._open_side(battle, foe),
		BattleCharge._ready_day(state, battle, code) if battle.ground.joined_day >= 0 else 0, state.absolute_day())


## The strength factor of `code`'s tactic against `foe`, for BattleStrength. A foe who leaves is
## chased out of any order: no tactic counts there.
static func _factor(repo: DataRepository, state: GameState, battle: Battle, code: String, foe: String) -> Dictionary:
	var own := of(battle, code)
	var chase := BattleEngagement.leaving(state, battle, foe)
	return {"source": "tactic:" + own, "category": "action",
		"permille": 1000 if chase else BattleTactics._strength_permille(repo, own, of(battle, foe), __acts(repo, state, battle, code, foe)),
		"reason": Msg.make("battle.reason.tactic", {"tactic": own})}


## The horse of the second line who ride out today at the flank or the rear, code -> the foe they
## strike: the nearest by file of the foe's front that is in a fight and has a side open.
static func _rides(repo: DataRepository, state: GameState, battle: Battle) -> Dictionary:
	var out := {}
	for code: String in battle.conduct.chosen():
		var cell := BattleLines.cell_of(battle, code)
		if not code in battle.att.units + battle.def.units or cell.is_empty() or int(cell["line"]) != BattleCells.SECOND \
				or not repo.battle_tactics[of(battle, code)].needs_open_side:
			continue
		var target := __open_foe(repo, state, battle, code, int(cell["file"]))
		if target != "" and __acts(repo, state, battle, code, target):
			out[code] = target
	return out


## The horse that ride out in the round this day ends with, code -> their RideOut: by their tactic,
## or on a charge where they have none. Read while the day runs, the morning of the day the lines close
## included; nothing is written. A chase or a storm has no such ride. `fights`: the day's
## (BattleEngagement.pairs) where the caller has them; before the lines close they are not yet his to have.
static func riding_out(repo: DataRepository, state: GameState, battle: Battle, fights: Array[LinePair] = []) -> Dictionary[String, RideOut]:
	var out: Dictionary[String, RideOut] = {}
	if battle.town != "":
		return out
	var met := battle
	if not battle.ground.joined_day >= 0:
		if not BattleDeployment._closes_today(repo, state, battle):
			return out
		met = battle.clone() as Battle
		met.ground.joined_day = state.absolute_day()
	for pair: LinePair in fights if battle.ground.joined_day >= 0 and not fights.is_empty() else BattleEngagement.pairs(repo, state, met):
		if pair.kind != "line":
			continue
		for side: String in Battle.SIDES:
			var foe := pair._faced(side)
			for code in pair.fighters(side):
				var tactic := of(met, code)
				var charges := tactic in ["", "charge"]
				var rides_at := BattleCharge._charging(repo, state, met, code, foe) if charges \
					else repo.battle_tactics[tactic].needs_open_side and __acts(repo, state, met, code, foe)
				if rides_at:
					out[code] = RideOut.new(foe, charges and BattleCharge.into_spears(repo, state, code, foe))
	return out


static func __open_foe(repo: DataRepository, state: GameState, battle: Battle, code: String, file: int) -> String:
	var best := ""
	var best_key: Array = []
	for foe: String in battle.side("def" if code in battle.att.units else "att").units:
		if not BattleLines._open_side(battle, foe) or BattleLines.opposite(battle, foe) == "" \
				or not BattleEngagement.stands(repo, state, battle, foe):
			continue
		var at := int(BattleLines.cell_of(battle, foe)["file"])
		var key := [absi(at - file), at]
		if best == "" or key < best_key:
			best = foe
			best_key = key
	return best


## Per mille of its strength each unit of `battle` keeps while a foe strikes its flank, by its tactic.
static func _flanked(repo: DataRepository, battle: Battle) -> Dictionary:
	var out := {}
	for code: String in battle.conduct.chosen():
		out[code] = BattleTactics._flanked_permille(repo, of(battle, code))
	return out
