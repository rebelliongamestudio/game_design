class_name SmallForce
extends RefCounted
## A small force of the crown's in a field battle: a side with fewer fit men than
## `small_force_men` cannot form the eight tactics and has four choices of its own, two against an
## enemy up to twice its number and two against a stronger one. The force makes one choice for all its
## units, guns too; it stands beside the tactics (`battle.conduct.tactics`, rows of the arm ARM in
## tactics.csv), so that who joins later keeps the tactic of his own commander. This class says what
## may be chosen, at what chance, and what a choice changes while the battle is fought; SmallForceFate
## carries out what it does at once and at the end. It writes nothing and draws no dice.

## The arm under which tactics.csv lists the four: no unit is of it.
const _ARM := "force"
const _HARRY := "harry"
const NIGHT_RAID := "night_raid"
const _BREAK_OUT := "break_out"
const _LAST_STAND := "last_stand"
## In the order they are shown.
const _CHOICES: Array[String] = [_HARRY, NIGHT_RAID, _BREAK_OUT, _LAST_STAND]
## Those of a force that faces more than twice its number.
const _DESPERATE: Array[String] = [_BREAK_OUT, _LAST_STAND]


## The fit men of a whole side.
static func _men(repo: DataRepository, state: GameState, battle: Battle, side: String) -> int:
	return battle.side(side).units.reduce(func(sum: int, code: String) -> int:
		return sum + ArmySystem.fit_count(repo, state, code), 0)


## The men of the side against the crown's as its scouts reckon them, never the true number: unit by unit the
## number the map writes over each. The steps of his strength bar (KnownStrength) are too coarse here: one
## step is more men than a small force has.
static func _reckoned_foe(repo: DataRepository, state: GameState, battle: Battle) -> int:
	var foe := BattleParley.other_side(BattleParley.crown_side(state, battle))
	return battle.side(foe).units.reduce(func(sum: int, code: String) -> int:
		return sum + _about(repo, state, code), 0)


## The men of the enemy's unit `code` as those who see it reckon them.
static func _about(repo: DataRepository, state: GameState, code: String) -> int:
	return Sight.about(repo, Sight.men_of(repo, state, code), int(repo.bal("player_sight_estimate_quality")), 0)


static func _is_small(repo: DataRepository, ours: int) -> bool:
	return ours < int(repo.bal("small_force_men"))


## Whether the crown's side in `battle` is a small force that has its choice still to make.
static func asked(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	return __awaits_choice(repo, state, battle) and _is_small(repo, _men(repo, state, battle, BattleParley.crown_side(state, battle)))


## Whether the enemy is more than twice our number; exactly twice is not.
static func _outnumbered(repo: DataRepository, ours: int, theirs: int) -> bool:
	return theirs * 1000 > ours * int(repo.bal("small_force_outnumbered_permille"))


## Why a force of `ours` cannot take one of its four choices against `theirs`; Msg.ok() when it can.
static func __refusal(repo: DataRepository, choice: String, ours: int, theirs: int) -> Dictionary:
	if not _is_small(repo, ours):
		return Msg.make("battle.tactic.refused.force_large", {"men": int(repo.bal("small_force_men"))})
	var pressed := _outnumbered(repo, ours, theirs)
	if pressed and not choice in _DESPERATE:
		return Msg.make("battle.tactic.refused.force_outnumbered")
	if not pressed and choice in _DESPERATE:
		return Msg.make("battle.tactic.refused.force_not_outnumbered")
	return Msg.ok()


## Why a force of `ours` cannot take any of the eight tactics; Msg.ok() when it can.
static func _formation_refusal(repo: DataRepository, ours: int) -> Dictionary:
	return Msg.make("battle.tactic.refused.force_small", {"men": int(repo.bal("small_force_men"))}) \
		if _is_small(repo, ours) else Msg.ok()


## The four choices as the crown's side in `battle` has them, each with why it cannot be taken.
static func options(repo: DataRepository, state: GameState, battle: Battle) -> Array[DecisionView.TacticOption]:
	var ours := _men(repo, state, battle, BattleParley.crown_side(state, battle))
	var theirs := _reckoned_foe(repo, state, battle)
	var out: Array[DecisionView.TacticOption] = []
	for choice in _CHOICES:
		var option := DecisionView.TacticOption.new()
		option.tactic = choice
		option.reason = __refusal(repo, choice, ours, theirs)
		out.append(option)
	return out


## The choice the force's commander makes of himself, "" for a force that is not small: he raids or
## breaks out where he likes the chance, else he harries or stands.
static func pick(repo: DataRepository, state: GameState, battle: Battle) -> String:
	var ours := _men(repo, state, battle, BattleParley.crown_side(state, battle))
	if not _is_small(repo, ours):
		return ""
	if _outnumbered(repo, ours, _reckoned_foe(repo, state, battle)):
		return _BREAK_OUT if chance_permille(repo, state, battle, _BREAK_OUT) >= int(repo.bal("small_force_pick_break_out_permille")) else _LAST_STAND
	return NIGHT_RAID if chance_permille(repo, state, battle, NIGHT_RAID) >= int(repo.bal("small_force_pick_raid_permille")) else _HARRY


## The chance per mille that `choice` succeeds for the crown's side in `battle`; -1 for one with no draw.
static func chance_permille(repo: DataRepository, state: GameState, battle: Battle, choice: String) -> int:
	var crown := BattleParley.crown_side(state, battle)
	var leader: Character = state.people.characters.get(battle.side(crown).commander) as Character
	var martial := int(leader.skills.get("sk_martial", 50)) if leader != null else 50
	match choice:
		NIGHT_RAID:
			return _raid_permille(repo, martial, int(leader.attributes.get("boldness", 50)) if leader != null else 50)
		_BREAK_OUT:
			return _break_out_permille(repo, _men(repo, state, battle, crown), _reckoned_foe(repo, state, battle),
				__mounted_permille(repo, state, battle, crown), martial)
	return -1


## Per mille at which a night raid led by such a man succeeds.
static func _raid_permille(repo: DataRepository, martial: int, boldness: int) -> int:
	return clampi(int(repo.bal("night_raid_permille")) + (martial - 50) * int(repo.bal("night_raid_per_martial_permille"))
		+ (boldness - 50) * int(repo.bal("night_raid_per_boldness_permille")),
		int(repo.bal("night_raid_least_permille")), int(repo.bal("night_raid_most_permille")))


## Per mille at which `ours` break out of `theirs`: less for what the enemy has over twice our number,
## by the share of a multiple as by a whole one, more by our share of horse and the leader's skill.
static func _break_out_permille(repo: DataRepository, ours: int, theirs: int, mounted_permille: int, martial: int) -> int:
	if ours <= 0:
		return int(repo.bal("break_out_least_permille"))
	@warning_ignore("integer_division")
	var over := maxi(0, theirs * 1000 / ours - int(repo.bal("small_force_outnumbered_permille")))
	@warning_ignore("integer_division")
	var chance := int(repo.bal("break_out_permille")) - over * int(repo.bal("break_out_per_multiple_permille")) / 1000 \
		+ mounted_permille * int(repo.bal("break_out_horse_permille")) / 1000 \
		+ (martial - 50) * int(repo.bal("break_out_per_martial_permille"))
	return clampi(chance, int(repo.bal("break_out_least_permille")), int(repo.bal("break_out_most_permille")))


## A chance in words, as a message: the player is never told the number.
static func chance_word(repo: DataRepository, permille: int) -> Dictionary:
	var margin := int(repo.bal("small_force_word_margin_permille"))
	if permille > 500 + margin:
		return Msg.make("battle.small_force.chance.good")
	return Msg.make("battle.small_force.chance.poor" if permille < 500 - margin else "battle.small_force.chance.even")


static func __mounted_permille(repo: DataRepository, state: GameState, battle: Battle, side: String) -> int:
	var fit := 0
	var mounted := 0
	for code in battle.side(side).units:
		var here := ArmySystem.fit_count(repo, state, code)
		fit += here
		mounted += here * BattleCharge._mounted_share(repo, state, code)
	@warning_ignore("integer_division")
	return mounted / fit if fit > 0 else 0


## --- While the battle is fought ---


static func _harries(battle: Battle, code: String) -> bool:
	return battle != null and BattleTacticUse.of(battle, code) == _HARRY


## Whether `code` has sworn to die where it stands: it never breaks, retreats or surrenders.
static func _sworn(battle: Battle, code: String) -> bool:
	return battle != null and BattleTacticUse.of(battle, code) == _LAST_STAND


## Whether somebody on `side` still fights to the last man: the side is not beaten and the battle not over.
static func _stands_sworn(repo: DataRepository, state: GameState, battle: Battle, side: String) -> bool:
	return battle.side(side).units.any(func(code: String) -> bool:
		return _sworn(battle, code) and ArmySystem.fit_count(repo, state, code) > 0)


## Why `code` may not leave its battle by an ordinary retreat; Msg.ok() when it may. A small force that faces
## more than twice its number has only its two choices, from the day they meet until it has made one.
static func _retreat_refusal(repo: DataRepository, state: GameState, battle: Battle, code: String) -> Dictionary:
	if battle == null or not state.force.regiments.has(code) or ArmySystem.fit_count(repo, state, code) <= 0:
		return Msg.ok()
	if _sworn(battle, code):
		return Msg.make("battle.tactic.refused.sworn")
	if not __awaits_choice(repo, state, battle) or BattleEngagement.leaving(state, battle, code):
		return Msg.ok()
	var ours := _men(repo, state, battle, Battle.side_of(battle, code))
	if _is_small(repo, ours) and _outnumbered(repo, ours, _reckoned_foe(repo, state, battle)):
		return Msg.make("battle.tactic.refused.no_retreat")
	return Msg.ok()


## Why `code` cannot lay down its arms; Msg.ok() when it can.
static func _surrender_refusal(battle: Battle, code: String) -> Dictionary:
	return Msg.make("battle.tactic.refused.sworn") if _sworn(battle, code) else Msg.ok()


## Whether the crown's side has its tactics still to choose: a field battle whose lines have not closed.
static func __awaits_choice(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	return BattleDeployment.standoff_on(repo, battle) and battle.rounds == 0 and battle.ground.joined_day < 0 \
		and battle.flight.routed_side == "" and not battle.conduct.chosen().keys().any(
			func(code: String) -> bool: return state.force.regiments.has(code))


## Per mille of its losses that `code` takes: men who harry never stand to be hit.
static func _loss_permille(repo: DataRepository, battle: Battle, code: String) -> int:
	return int(repo.bal("harry_loss_permille")) if _harries(battle, code) else 1000


## Per mille of its men that `code` loses in the fight `pair` that came to `eff`, where others would lose
## `usual`: men sworn to stand do not run from a rout, and are cut down where they stand.
static func _standing_loss_permille(repo: DataRepository, battle: Battle, pair: LinePair, code: String, eff: int, usual: int) -> int:
	if not _sworn(battle, code):
		return usual
	var routed := BattleRounds._tier_of(repo, eff).rout
	return maxi(usual, int(repo.bal("last_stand_overrun_loss_permille"))) \
		if routed == ("attacker" if code in pair.fighters("att") else "defender") else usual


## The morale the round under way (`battle.pending_round`) costs `code` besides, for the men it has before it.
static func _wear(repo: DataRepository, battle: Battle, code: String) -> int:
	if battle.pending_round == null:
		return 0
	var out := 0
	for pair in battle.pending_round.pairs:
		if not code in pair.members():
			continue
		var other := "def" if code in battle.att.units else "att"
		for foe in pair.fighters(other) + pair.shots(other):
			if _harries(battle, foe):
				out = maxi(out, int(repo.bal("harry_foe_morale")))
			elif _sworn(battle, foe):
				out = maxi(out, int(repo.bal("last_stand_foe_morale")))
	return out


## Whether every unit of the crown's in the battle `battle_id`, under way or over, only harried the
## enemy: such a victory brings no plunder.
static func harried(repo: DataRepository, state: GameState, battle_id: int) -> bool:
	var battle := Battle.by_id(state, battle_id)
	if battle != null:
		var ours := (battle.att.units + battle.def.units).filter(func(code: String) -> bool: return state.force.regiments.has(code))
		return not ours.is_empty() and ours.all(func(code: String) -> bool: return _harries(battle, code))
	var record := BattleRecord.find(state, Battle.canonical(state, battle_id))
	if record == null:
		return false
	var realm := repo.resolve_realm("player_realm")
	var units := record.participants.filter(func(unit: BattleRecord.Participant) -> bool: return unit.realm == realm)
	return not units.is_empty() and units.all(func(unit: BattleRecord.Participant) -> bool: return unit.tactic == _HARRY)
