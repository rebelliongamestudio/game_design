class_name BattleTacticChoice
extends RefCounted
## Choosing the tactics of a field battle. Once in the stand-off, after the parley and on its day, each
## commander picks for his unit (BattleTactics._choose). The day stops, and the player may pick others for
## the crown's, with one hint of what the foe means to do. Then they are final: written
## to `battle.conduct.tactics` once a unit, and again only for a unit that joins later, by its own commander.
## A small force of the crown's (SmallForce) makes one choice of its own four for all its units instead,
## and SmallForceFate carries it out.

const KIND := "tactics"
## The answer that takes every unit's own commander's pick. Any other answer names the tactic of each
## unit of the crown that has a choice, and the one foe it is to face where the player set one:
## "<unit>=<tactic>" or "<unit>=<tactic>@<foe>", joined by commas, <tactic> empty for a unit that can take
## none of its arm's; of a small force it is one of SmallForce._CHOICES.
const AS_PICKED := "commanders"
## Before either answer: the tactics stand so, and the rest of the battle is the commander's
## (Battle.Conduct.left_to_commander).
const LEAVE := "leave:"


## The answer as taken, with the `events` it leaves the day: what a small force's choice did at once.
class Reply:
	extends DecisionReply

	var events: Array[BattleNews] = []


## The choice may be made now: a field battle's lines stand drawn up and have not closed.
static func _due(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	if not BattleDeployment.standoff_on(repo, battle) or battle.rounds != 0 or battle.ground.joined_day >= 0 \
			or battle.flight.routed_side != "" or (battle.talk.rites != null and battle.talk.rites.pending != null):
		return false
	return BattleDeployment._drawn_up(repo, state, battle)


## Today's choice for `battle_id`: BLOCKED while the player has it, else
## NONE, with a tactic written for every unit that had none.
static func offer(repo: DataRepository, state: GameState, battle_id: int) -> Progress:
	var battle := Battle.edit_of(state, battle_id)
	if battle == null or battle.town != "" or not (battle.conduct.tactics != null or _due(repo, state, battle)):
		return Progress.new(Progress.NONE)
	if battle.conduct.tactics == null:
		battle.conduct.tactics = {}
	var mine := crown_units(repo, state, battle)
	for code: String in battle.att.units + battle.def.units:
		if not code in mine:
			__settle(repo, state, battle, code)
	# guns too, which a small force's one choice may be all there is of
	var first := not mine.is_empty() and not (battle.att.units + battle.def.units).any(func(code: String) -> bool:
		return state.force.regiments.has(code) and battle.conduct.tactics.has(code))
	if first and battle.ground.joined_day < 0:
		if battle.conduct.hint == null:
			__draw_hint(repo, state, battle)
		return Progress.new(Progress.BLOCKED, KingQuestion.of_battle(KIND,
			"tactics:%d:%d" % [battle_id, state.absolute_day()], [AS_PICKED], battle_id))
	for code: String in mine:
		__settle(repo, state, battle, code)
	return Progress.new(Progress.NONE)


## The player's answer to the choice that waits on `token`: `accepted`, with every tactic written, or
## `invalid` with a reason, with nothing written.
static func choose(repo: DataRepository, state: GameState, token: String, choice: String) -> Reply:
	var battle := Battle.edit_of(state, int(token.get_slice(":", 1)))
	if battle == null:
		return Reply.new(DecisionReply.STALE)
	if SmallForce.asked(repo, state, battle):
		return __choose_for_force(repo, state, battle, choice)
	var mine := crown_units(repo, state, battle)
	var named := {}
	for code: String in mine:
		named[code] = pick(repo, state, battle, code)
	var faced := {}
	var tactics := choice.trim_prefix(LEAVE)
	if tactics != AS_PICKED:
		for part: String in tactics.split(",", false):
			var code := part.get_slice("=", 0)
			var tactic := part.get_slice("=", 1).get_slice("@", 0)
			var foe := part.get_slice("@", 1) if "@" in part else ""
			if not code in mine:
				return Reply.new(DecisionReply.INVALID, Msg.make("battle.tactic.refused.not_yours"))
			if tactic != "" or named[code] != "":   # "" stands for a unit whose commander had none to pick either
				var offered := options(repo, state, battle, code).filter(func(row: DecisionView.TacticOption) -> bool: return row.tactic == tactic)
				if offered.is_empty():
					return Reply.new(DecisionReply.INVALID, Msg.make("battle.tactic.refused.other_arm"))
				if not Msg.is_ok(offered[0].reason):
					return Reply.new(DecisionReply.INVALID, offered[0].reason)
			if foe != "" and not foe in foes_to_face(battle, code):
				return Reply.new(DecisionReply.INVALID, Msg.make("battle.tactic.refused.no_such_foe"))
			named[code] = tactic
			if foe != "":
				faced[code] = foe
	for code: String in mine:
		battle.conduct.tactics[code] = named[code]
	battle.conduct.targets.merge(faced, true)
	battle.conduct.left_to_commander = choice.begins_with(LEAVE)
	return Reply.new()


## The one answer of a small force: AS_PICKED or one of its four, LEAVE before either; taken for all its units.
static func __choose_for_force(repo: DataRepository, state: GameState, battle: Battle, choice: String) -> Reply:
	var chosen := choice.trim_prefix(LEAVE)
	if chosen == AS_PICKED:
		chosen = SmallForce.pick(repo, state, battle)
	var offered := SmallForce.options(repo, state, battle).filter(func(row: DecisionView.TacticOption) -> bool: return row.tactic == chosen)
	if offered.is_empty():
		return Reply.new(DecisionReply.INVALID, Msg.make("battle.tactic.refused.force_small", {"men": int(repo.bal("small_force_men"))}))
	if not Msg.is_ok(offered[0].reason):
		return Reply.new(DecisionReply.INVALID, offered[0].reason)
	battle.conduct.left_to_commander = choice.begins_with(LEAVE)   # before a break-out writes the battle's record
	var out := Reply.new()
	out.events = SmallForceFate._take(repo, state, battle, chosen)
	return out


## The crown's own units in `battle` that have tactics to choose from, in code order: of a small force that
## has its choice still to make, all of them, guns too.
static func crown_units(repo: DataRepository, state: GameState, battle: Battle) -> Array[String]:
	var out: Array[String] = []
	var force := SmallForce.asked(repo, state, battle)
	for code: String in battle.att.units + battle.def.units:
		if state.force.regiments.has(code) and (force or BattleTacticUse.arm_of(repo, state, code) != ""):
			out.append(code)
	out.sort()
	return out


## The foes `code` may be set to face, one of them: his front, from one end to the other. Several may be set
## to face the same one.
static func foes_to_face(battle: Battle, code: String) -> Array[String]:
	var out: Array[String] = []
	var side := "def" if code in battle.att.units else "att"
	for file in BattleCells._FILES.size():
		var foe := BattleLines.holder(battle, side, BattleCells.FRONT, file - 1)
		if foe != "":
			out.append(foe)
	return out


## The tactics of `code`'s arm, each with its code and why it cannot be taken today: a small force that has
## its choice still to make can form none of them.
static func options(repo: DataRepository, state: GameState, battle: Battle, code: String) -> Array[DecisionView.TacticOption]:
	var out := __of_its_arm(repo, state, battle, code, DevMode.on and state.force.regiments.has(code))
	if SmallForce.asked(repo, state, battle):
		for option in out:
			option.reason = SmallForce._formation_refusal(repo, SmallForce._men(repo, state, battle, BattleParley.crown_side(state, battle)))
	return out


## `all`: whatever tier its realm stands at.
static func __of_its_arm(repo: DataRepository, state: GameState, battle: Battle, code: String, all := false) -> Array[DecisionView.TacticOption]:
	var out: Array[DecisionView.TacticOption] = []
	var realm := Units.realm_of(repo, code, state)
	var legal := BattleRules.legal_actions(repo, state, battle.id, Battle.side_of(battle, code), code)
	for tactic: String in BattleTactics._of_arm(repo, BattleTacticUse.arm_of(repo, state, code)):
		var reason := Msg.ok()
		var rule := repo.battle_tactics[tactic]
		if rule.needs_axis != "" and not all and DevelopmentSystem.tier(state, realm, rule.needs_axis) < rule.needs_tier:
			reason = Msg.make("battle.tactic.refused.not_learnt")
		elif ArmySystem.fit_count(repo, state, code) < rule.min_men:
			reason = Msg.make("battle.tactic.refused.too_few", {"men": rule.min_men})
		elif tactic in BattleCharge.CHARGES and not "charge" in legal:
			reason = Msg.make("battle.tactic.refused.charge_barred")
		var option := DecisionView.TacticOption.new()
		option.tactic = tactic
		option.reason = reason
		out.append(option)
	return out


## The tactic `code`'s commander picks of himself, "" for a unit with none.
static func pick(repo: DataRepository, state: GameState, battle: Battle, code: String) -> String:
	var offered: Array[String] = []
	for row in __of_its_arm(repo, state, battle, code):
		if Msg.is_ok(row.reason):
			offered.append(row.tactic)
	var stance := BattleOrders.kind(battle, Battle.side_of(battle, code))
	return BattleTactics._choose(repo, offered, __faced_arms(repo, state, battle, code),
		__stat(state, UnitRoster.commander_of(state, code), "boldness"), stance)


static func __settle(repo: DataRepository, state: GameState, battle: Battle, code: String) -> void:
	if battle.conduct.tactics.has(code):
		return
	var tactic := pick(repo, state, battle, code)
	if tactic != "":
		battle.conduct.tactics[code] = tactic


## The arms of the foe's front, or of all its units while it has none.
static func __faced_arms(repo: DataRepository, state: GameState, battle: Battle, code: String) -> Array[String]:
	var out: Array[String] = []
	for foe: String in __front(battle, "def" if code in battle.att.units else "att"):
		out.append(BattleTacticUse.arm_of(repo, state, foe))
	return out


static func __front(battle: Battle, side: String) -> Array:
	var front := (battle.side(side).units as Array).filter(func(code: String) -> bool:
		return BattleLines._in_front(battle, code))
	return battle.side(side).units if front.is_empty() else front


## What the crown's commander says of the foe, `battle.conduct.hint` (Battle.Hint), of the largest
## unit of the foe's front that has a tactic. Two draws of the campaign's dice, both always taken.
## Nothing without a commander or such a unit.
static func __draw_hint(repo: DataRepository, state: GameState, battle: Battle) -> void:
	var crown := BattleParley.crown_side(state, battle)
	var by := battle.side(crown).commander
	var unit := ""
	for foe: String in __front(battle, "def" if crown == "att" else "att"):
		if battle.conduct.tactics.has(foe) and (unit == "" or ArmySystem.fit_count(repo, state, foe) > ArmySystem.fit_count(repo, state, unit)):
			unit = foe
	if unit == "" or not state.people.characters.get(by) is Character:
		return
	var martial := int((state.people.characters[by] as Character).skills.get("sk_martial", 50))
	var spied := SpySystem.reported_near(repo, state, battle.at())
	var right := state.rng.randi_range(0, 999) < BattleTactics._hint_permille(repo, martial, spied)
	var hint := Battle.Hint.new()
	hint.by = by
	hint.unit = unit
	hint.sure = BattleTactics._hint_sureness(repo, martial)
	hint.tactic = BattleTactics._hinted(repo, battle.conduct.tactics[unit], right, state.rng.randi_range(0, 999))
	battle.conduct.hint = hint


static func __stat(state: GameState, person: String, key: String) -> int:
	var character: Character = state.people.characters.get(person) as Character
	return int(character.attributes.get(key, 50)) if character != null else 50
