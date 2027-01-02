class_name BattleRounds
extends RefCounted
## A battle's arithmetic: tiers and odds, each unit's action and strength, a
## side's power, and a round's losses split and apportioned in whole men.
## Static and pure; BattleSystem runs the rounds, BattlePairs says who bears what.

## The roll's pull on the odds, per mille: odds + (roll - 500) x variance / 1000,
## held to 0..1000.
static func _eff_permille(odds_permille_value: int, roll_value: int, variance_permille: int) -> int:
	@warning_ignore("integer_division")  # whole per-mille
	return clampi(odds_permille_value + (roll_value - 500) * variance_permille / 1000, 0, 1000)


## How a round of `eff` ends: the tier with eff_min <= eff < eff_max; 1000 belongs to the last. A
## blank one with no table.
static func _tier_of(repo: DataRepository, eff: int) -> RoundTier:
	for tier in repo.battle_outcomes:
		if eff >= tier.eff_min and eff < tier.eff_max:
			return tier
	return RoundTier.new() if repo.battle_outcomes.is_empty() else repo.battle_outcomes[-1]


## The attacker's share of the two sides' power, per mille; 500 when neither
## side has any.
static func odds_permille(attack_power: int, defend_power: int) -> int:
	if attack_power + defend_power <= 0:
		return 500
	@warning_ignore("integer_division")  # whole per-mille
	return 1000 * attack_power / (attack_power + defend_power)


## What `code` does in its battle today: its task's action, else its side's. A unit held in reserve
## holds until it is committed or has a task of its own.
## Pending personnel retries use the actual actions frozen with their casualty plan.
static func unit_action(repo: DataRepository, state: GameState, battle: Battle, code: String) -> UnitAction:
	var pending := battle.pending_round
	if pending != null and pending.unit_actions.has(code):
		return pending.unit_actions[code].clone() as UnitAction
	var action := BattleTaskSystem._combat_action(repo, state, battle, code)
	if action.kind == "attack" and (ArmySystem.fit_count(repo, state, code) <= 0 or not can_attack(repo, state, code)):
		action.stand(Msg.make("battle.reason.task_holds"))
	if action.kind == "attack" and action.task_id == "" and battle.ground.reserves.has(code):
		action.stand(battle.ground.reserves[code].reason)
	if action.kind == "attack" and action.pursuit == null and BattleRanged._defends(repo, state, battle, code):
		action.stand(Msg.make("battle.reason.ranged_defends"))
		action.close_defence = true
	return action


## `battle.side(side).units` in order without the units still forming or standing off:
## they neither deal nor take a round.
static func _participants(repo: DataRepository, state: GameState, battle: Battle, side: String) -> Array:
	return (battle.side(side).units as Array).filter(func(code: String) -> bool:
		return Msg.is_blank(BattleDeployment.standing_off(repo, state, battle, code)))


## The supplies `code` eats today.
static func _bite_of(repo: DataRepository, state: GameState, code: String) -> int:
	return ArmyStores.day_bite(ArmyStores.supply_use(repo, Units.row(repo, code, state), state), state.day)


## Whether `code` carries the day's food and what an attack takes besides.
static func can_attack(repo: DataRepository, state: GameState, code: String) -> bool:
	var bite := _bite_of(repo, state, code)
	var r := Units.record(state, code)
	return (r.supplies if r != null else 0) >= bite + _attack_supply(repo, bite)


static func _attack_supply(repo: DataRepository, bite: int) -> int:
	@warning_ignore("integer_division")
	return (bite * repo.battle_orders["attack"].extra_supply_permille + 999) / 1000


## One side's power: each regiment's ArmyPower.power in the attack or defend
## stance on the ground it stands on, scaled by the height factor against the
## MEAN height of `enemy_codes` (none given: no height factor); a DEFENDING
## regiment's power is further scaled by its stance's defence_permille
## (`stance_fn` is a Callable code -> stance name; an unknown stance is 1000).
static func side_power(repo: DataRepository, state: GameState, codes: Array, stance_fn: Callable,
		attacking: bool, enemy_codes: Array = []) -> int:
	var total := 0
	for raw: Variant in codes:
		var battle := Battle.of(state, String(raw))
		var active_attack := attacking
		if battle != null:
			var action := unit_action(repo, state, battle, String(raw))
			if action.task_id != "" or action.kind == "retreat" or action.close_defence:
				active_attack = action.kind == "attack"
		var result := _unit_strength(repo, state, String(raw), stance_fn, active_attack, enemy_codes)
		if not result.is_ok():
			return 0
		total += result.power
	return total


static func _unit_strength(repo: DataRepository, state: GameState, code: String, stance_fn: Callable,
		attacking: bool, enemy_codes: Array = []) -> BattleStrength.Strength:
	var battle := Battle.of(state, code)
	var action: UnitAction = null if battle == null else unit_action(repo, state, battle, code)
	if action != null and (action.task_id != "" or action.kind == "retreat" or action.close_defence):
		attacking = action.kind == "attack"
	var factors: Array[BattleStrength.Factor] = []
	var enemy_m := 0
	for enemy: String in enemy_codes:
		enemy_m += ArmyTerrain.elevation_of(repo, Units.row(repo, enemy, state), state)
	if not enemy_codes.is_empty():
		@warning_ignore("integer_division")
		enemy_m /= enemy_codes.size()
		var delta := ArmyTerrain.elevation_of(repo, Units.row(repo, code, state), state) - enemy_m
		factors.append(BattleStrength.Factor.new("formation_terrain", "ground:height", ArmyTerrain.height_factor(repo, delta), Msg.make("battle.reason.height")))
		factors.append(BattleStrength.Factor.new("formation_terrain", "matchup:arms", BattleMatchup._of_unit(repo, state, code, enemy_codes, attacking),
			Msg.make("battle.reason.matchup")))
	if not attacking:
		var stance := String(stance_fn.call(code)) if stance_fn.is_valid() else BattleSystem.stance_of(state, code)
		factors.append(BattleStrength.Factor.new("formation_terrain", "stance:defence", BattleSystem._stance_rule(repo, stance).defence_permille, Msg.make("battle.reason.stance_defence")))
		factors.append(BattleStrength.Factor.new("formation_terrain", "camp:defence", CampSystem.defence_factor(repo, state, code), Msg.make("battle.reason.camp")))
	if battle != null:
		factors.append_array(BattleEvents._factors(state, battle, code))
		var kind := action.kind
		if BattleTacticUse.of(battle, code) != "" and kind != "retreat" and not enemy_codes.is_empty():
			factors.append(BattleTacticUse._factor(repo, state, battle, code, String(enemy_codes[0])))
		else:
			var rule := BattleOrders._rule_of(repo, kind)
			factors.append(BattleStrength.Factor.new("action", "order:" + kind, rule.attack_permille if attacking else rule.defence_permille, action.reason))
	return BattleStrength.unit(repo, state, code, attacking, factors)


## Heads lost, and how many of them are wounded; the rest are dead.
class __Losses:
	var lost := 0
	var wounded := 0
	var dead := 0

	func _init(p_lost: int, p_wounded: int) -> void:
		lost = p_lost
		wounded = p_wounded
		dead = p_lost - p_wounded


## The regiments who share one loss: `rate` per mille of their fit heads together.
class __Share:
	var rate := 0
	var codes: Array[String] = []


## What a round took from each unit, or why it was not fought.
class _Fought:
	extends Answer
	var tolls: Dictionary[String, UnitToll] = {}


## A side's `fit` heads lost at `loss_permille`: lost = fit x permille / 1000, wounded = lost x share / 1000.
static func _split_losses(fit: int, loss_permille: int, wounded_share_permille: int) -> __Losses:
	@warning_ignore("integer_division")  # whole heads
	var lost := maxi(0, fit) * loss_permille / 1000
	@warning_ignore("integer_division")  # whole heads
	return __Losses.new(lost, lost * wounded_share_permille / 1000)


## The state entry a round writes: a foe's own, else the player's regiment's
## (seeded if it has none yet); null for a code that is neither.
static func __entry_of(repo: DataRepository, state: GameState, code: String) -> Regiment:
	if not Units.is_foe(state, code):
		ArmySystem.ensure(repo, state)
	return Regiment.edit_of(state, code)


## Plan both sides before committing any casualties or morale. A failed originating population
## write leaves the entire round untouched. `tier` names what `side` loses, and may name it for a
## unit (PendingRound.Toll).
static func __plan_side(repo: DataRepository, state: GameState, codes: Array, side: String, tier: PendingRound.Toll,
		reason: Variant, out: Dictionary[String, UnitToll], orders: Array[MenMove.OfUnit], stance_fn: Callable) -> Answer:
	var side_rate := tier.attacker_loss_permille if side == "att" else tier.defender_loss_permille
	var groups: Dictionary[Variant, __Share] = {}   # who shares one loss: a unit with its own morale stands alone, others by their rate
	for code: String in codes:
		var rate := int(tier.unit_loss_permille.get(code, side_rate))
		var key: Variant = code if tier.unit_morale.has(code) else rate
		if not groups.has(key):
			groups[key] = __Share.new()
			groups[key].rate = rate
		groups[key].codes.append(code)
	for key: Variant in groups:
		var result := __plan_group(repo, state, groups[key].codes, groups[key].rate, side, tier, reason, out, orders, stance_fn)
		if not result.is_ok():
			return result
	return Answer.new()


static func __plan_group(repo: DataRepository, state: GameState, codes: Array[String], loss_permille: int, side: String,
		tier: PendingRound.Toll, reason: Variant, out: Dictionary[String, UnitToll],
		orders: Array[MenMove.OfUnit], stance_fn: Callable) -> Answer:
	var side_morale := tier.attacker_morale if side == "att" else tier.defender_morale
	var unit_morale := tier.unit_morale_permille
	var fits: Array = []
	var total_fit := 0
	for code: String in codes:
		var entry := Units.record(state, code)
		if entry == null or not state.force.military_rosters.has(code):
			return Answer.refused(Msg.diag("battle_system.battle_participant_no_active_personnel", {"detail": code}))
		var ids: Array = state.force.military_rosters[code].cohort_ids
		if ids.is_empty():
			return Answer.refused(Msg.diag("battle_system.battle_participant_no_personnel_cohorts", {"detail": code}))
		for id: String in ids:
			if not state.force.military_cohorts.has(id):
				return Answer.refused(Msg.diag("battle_system.battle_participant_missing_personnel_cohort", {"detail": id}))
		var fit := MilitaryRoster.fit(state, code)
		fits.append(fit)
		total_fit += fit
	var split := _split_losses(total_fit, loss_permille, tier.wounded_share_permille)
	if split.lost == 0 and total_fit > 0 and loss_permille > 0 \
			and codes.all(func(code: String) -> bool: return SmallForce._sworn(Battle.of(state, code), code)):
		split = __Losses.new(1, 0)   # the last men of a last stand fall one by one
	var lost_each := MilitaryRoster.apportion(fits, split.lost)
	var wounded_each := MilitaryRoster.apportion(lost_each, split.wounded)
	for i: int in codes.size():
		var code := String(codes[i])
		var entry := Units.record(state, code)
		var wounded := int(wounded_each[i])
		var dead := int(lost_each[i]) - wounded
		if wounded > 0:
			orders.append(MenMove.OfUnit.new(code, "fit", "wounded", wounded))
		if dead > 0:
			orders.append(MenMove.OfUnit.new(code, "fit", "dead", dead))
		var before := entry.morale
		var fall := int(tier.unit_morale.get(code, side_morale))
		if fall < 0 and unit_morale.has(code):
			@warning_ignore("integer_division")
			fall = fall * int(unit_morale[code]) / 1000
		if fall < 0 and stance_fn.is_valid():
			@warning_ignore("integer_division")
			fall = fall * BattleSystem._stance_rule(repo, String(stance_fn.call(code))).morale_decay_permille / 1000
		var battle := Battle.of(state, code)
		if fall < 0 and battle != null:
			var rule := BattleOrders._rule_of(repo, unit_action(repo, state, battle, code).kind)
			@warning_ignore("integer_division")
			fall = fall * rule.morale_decay_permille / 1000
			if state.absolute_day() < battle.side(Battle.side_of(battle, code)).inspire_until:
				@warning_ignore("integer_division")
				fall = fall * BattleOrders._rule_of(repo, "inspire").inspire_morale_decay_permille / 1000
			@warning_ignore("integer_division")
			fall = fall * BattleKingsRite._morale_decay_permille(repo, state, battle, code) / 1000
		if battle != null:
			fall -= SmallForce._wear(repo, battle, code)   # its own price, whatever scales the rest
		out[code] = UnitToll.new()
		out[code].dead = dead
		out[code].wounded = wounded
		out[code].morale = clampi(before + fall, 0, 100) - before
		out[code].reason = reason
	return Answer.new()


## The men of `orders` fall outside a round, for `reason`, and their houses mourn them as in one; `order`
## is what they were about, in words. Whether they were taken.
static func _take_men(repo: DataRepository, state: GameState, battle: Battle, id: String, orders: Array[MenMove.OfUnit],
		reason: Dictionary, order: Variant) -> bool:
	if orders.is_empty():
		return true
	if not MilitaryRoster.transfer_units(repo, state, id, orders, reason).is_ok():
		return false
	var charged := FamilyLosses.consume(repo, state, id, state.force.military_events[id].moves,
		{"place": MapManors.field_label(repo, state, battle.town, battle.at()), "order": order})
	if charged.is_ok() and not battle.book.family_loss_ids.has(id):
		battle.book.family_loss_ids.append(id)
		battle.book.family_changes.append_array(charged.rows)
	return true


## The round token is stable across saves, independent of surviving headcount.
## What each unit lost and how its morale moved, by code. An exact retry returns the same and
## changes nothing (PersonnelReceipt); conflicting reuse of its id is refused.
static func _apply_round(repo: DataRepository, state: GameState, codes_att: Array, codes_def: Array,
		tier: PendingRound.Toll, reason: Variant, stance_fn: Callable = Callable(), event_id: String = "") -> _Fought:
	var out := _Fought.new()
	if event_id.strip_edges().is_empty() or Msg.is_blank(reason):
		out.error = Msg.diag("battle_system.battle_round_needs_stable_event")
		return out
	var att := codes_att.duplicate()
	var def := codes_def.duplicate()
	att.sort()
	def.sort()
	var seen: Dictionary = {}
	for code: String in att + def:
		if seen.has(code):
			out.error = Msg.diag("battle_system.unit_cannot_participate_twice_same")
			return out
		seen[code] = true
	var request := {"kind": "battle_round", "att": att, "def": def,
		"tier": tier.to_dict(), "reason": reason}
	var repeated := PersonnelReceipt.repeated(state, event_id, request)
	if repeated != null:
		out.error = repeated.error
		if repeated.is_ok():
			out.tolls = state.force.military_events[event_id].losses
		return out
	var tolls: Dictionary[String, UnitToll] = {}
	var orders: Array[MenMove.OfUnit] = []
	for side: String in Battle.SIDES:
		var planned := __plan_side(repo, state, att if side == "att" else def, side, tier, reason, tolls, orders, stance_fn)
		if not planned.is_ok():
			out.error = planned.error
			return out
	if not orders.is_empty():
		var applied := MilitaryRoster.transfer_units(repo, state, event_id + ":personnel", orders, reason)
		if not applied.is_ok():
			out.error = applied.error
			return out
	out.tolls = tolls
	for code in tolls:
		ArmyStores.move_morale(Regiment.edit_of(state, code), tolls[code].morale)
	# Zero-loss rounds still consume their morale effect exactly once.
	PersonnelReceipt.file(state, event_id, request, [], tolls)
	return out
