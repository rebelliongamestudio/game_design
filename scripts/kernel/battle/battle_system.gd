class_name BattleSystem
extends RefCounted
## One saved RNG draw per fight of a round, whole-number losses through the atomic
## personnel writer, and actual route separation for a withdrawing unit. The
## arithmetic is BattleRounds and BattlePairs, who fights whom BattleEngagement, what
## decides a battle BattleBreak, how battles begin BattleContacts, how a side leaves
## BattleRetreat.


## --- A battle's life --------------------------------------
##
## A battle is a Dictionary in BattleData.battles: {id (from foe_next_id), att,
## def (regiment codes, in the order they came), start_day (absolute),
## rounds (fought so far), place_x_m, place_y_m (whole metres), town ("" in
## the open)}. Hostility is the player's regiments against ForceData.foes.
## A day (TickEngine; settle_day for a test) goes: contacts as the columns
## walk, then a round for every battle in id order, then who leaves
## and which battles are over; last, the stances couriers delivered today take
## hold, so a stance landing on day N fights from day N+1. Every number is a
## whole number from data; the die is one saved GameState.rng draw a fight.


## The stance a regiment fights in today (ArmySystem.STANCE_DEFAULT when its
## state names none: a foe's the AI never set).
static func stance_of(state: GameState, code: String) -> String:
	var r := Units.record(state, code)
	return r.stance if r != null and r.stance != "" else ArmySystem.STANCE_DEFAULT


## The order `order_id` gives `entry`, a regiment taken with Regiment.edit_of, the stance `stance`: it takes hold when the
## day's battles are over (_settle_stances).
static func order_stance(entry: Regiment, stance: String, order_id: int) -> void:
	entry.stance_next = stance
	void_stance_orders(entry, order_id)


## An order for the stance of `entry` with a lower number than `order_id` is void from now on.
static func void_stance_orders(entry: Regiment, order_id: int) -> void:
	entry.stance_order_id = order_id


## No order for its stance has reached `entry`: any that comes is taken.
static func forget_stance_orders(entry: Regiment) -> void:
	entry.unset("stance_order_id")


## The battle stance of one of the CROWN's regiments in words, for its card
## and the folio: the battle_stances.csv label of today's stance, and a
## stance a courier has landed for tomorrow (`stance_next`) beside it
## ("Hold, Evade from tomorrow"); "" for a foe or a regiment with no state —
## a foe's stance is not the crown's to read.
static func stance_words(repo: DataRepository, state: GameState, code: String) -> Variant:
	if state == null or not state.force.regiments.has(code):
		return ""
	var now: Variant = _stance_rule(repo, stance_of(state, code)).named()
	var e: Regiment = state.force.regiments[code]
	if e.stance_next == "" or e.stance_next == stance_of(state, code):
		return now
	var next := e.stance_next
	return Msg.make("battle.stance_next", {"stance_now": now, "stance_next": _stance_rule(repo, next).named()})


## A stance's name as its mirrored cell (a message); the code of one the table lacks.
static func stance_label(repo: DataRepository, stance: String) -> Variant:
	return repo.battle_stances[stance].named() if repo.battle_stances.has(stance) else stance


## What a stance does; the default stance for an unknown name.
static func _stance_rule(repo: DataRepository, stance: String) -> StanceRule:
	var rule: StanceRule = repo.battle_stances.get(stance, repo.battle_stances.get(ArmySystem.STANCE_DEFAULT))
	return rule if rule != null else StanceRule.new()


## Where a battle is fought, or was by its record once it is over; null when neither is left. For a day whose
## events carry no place (a join, a merge).
static func place_of(state: GameState, id: int) -> BattleNews.Field:
	var battle := Battle.by_id(state, id)
	if battle != null:
		return null if battle.spot == null else BattleNews.Field.at_place(battle.town,
			Vector2i(battle.spot.place_x_m, battle.spot.place_y_m))
	var record := BattleRecord.find(state, Battle.canonical(state, id))
	if record == null or record.place_x_m == null:
		return null
	return BattleNews.Field.at_place(record.town, Vector2i(int(record.place_x_m), int(record.place_y_m)))


## One step of a battle, with what happened in it.
class Step:
	extends Progress

	var events: Array[BattleNews] = []


	static func stopped(why: Variant) -> Step:
		var step := Step.new(Progress.FAILED)
		step.error = why
		return step


## Battle `battle_id` goes on by one step: who commands, its round, who leaves and whether it is over.
static func step_battle(repo: DataRepository, state: GameState, battle_id: int) -> Step:
	var events: Array[BattleNews] = []
	var battle := Battle.edit_of(state, battle_id)
	if battle != null:
		var previous: Array[String] = [battle.att.commander, battle.def.commander]
		var leadership := BattleCommand._update_battle(repo, state, battle)
		if leadership.has("error"):
			return Step.stopped(leadership["error"])
		var result := _fight(repo, state, battle, events)
		if result.has("error"):
			battle.att.commander = previous[0]
			battle.def.commander = previous[1]
			return Step.stopped(result["error"])
		if not bool(result["ended"]):
			BattleReport._note(battle, events)
		var out_of_it: Array = events.reduce(func(codes: Array, event: BattleNews) -> Array:
			return codes + event.leavers().map(func(gone: BattleNews.Leaver) -> String: return gone.code), [])
		if bool(result["ended"]):
			state.battle.take_off([battle.id])
			out_of_it.append_array(battle.att.units + battle.def.units)
		ArmyGround.open_out(repo, state, out_of_it)
	var step := Step.new()
	step.events = events
	return step


## What is left to do when all of the day's battles are through.
static func finish_day(_repo: DataRepository, state: GameState) -> void:
	_settle_stances(state)


## A stance a courier delivered (`stance_next`) becomes the regiment's stance
## — at the end of the day's battles, so it fights from the next day.
static func _settle_stances(state: GameState) -> void:
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table:
			if (table[code] as Regiment).stance_next != "":
				var e := Regiment.edit_of(state, code)
				e.stance = e.stance_next
				e.unset("stance_next")


## Where a battle's news puts it, in words.
static func place_label(repo: DataRepository, state: GameState, field: BattleNews.Field) -> Variant:
	return MapManors.field_label(repo, state, field.town, field.at())


## One battle's day: who leaves, who breaks, then a round of every fight in it
## (BattleEngagement.pairs), each on a draw of its own, and what the round decides.
## Errors preserve the round and the daily cursor.
static func _fight(repo: DataRepository, state: GameState, b: Battle, events: Array[BattleNews]) -> Dictionary:
	for side: String in Battle.SIDES:
		for code: String in b.side(side).units:
			BattleReport._enroll(state, b, code, side)
	var today := state.absolute_day()
	if int(b.last_resolved_day) == today:
		return {"ended": false}
	if b.pending_round == null:
		for side: String in Battle.SIDES:
			for code: String in b.side(side).units:
				BattleTaskSystem._note_interception(repo, state, b, code)
	for side: String in Battle.SIDES:
		b.side(side).units.assign((b.side(side).units as Array).filter(func(c: String) -> bool: return Units.record(state, c) != null))
	var custody := _settle_defeated_holders(repo, state, b)
	if custody.has("error"):
		return custody
	var on_their_way := BattlePursuit._on_their_way(state, b)
	var left := BattleRetreat._exits(repo, state, b)
	if __emptied(repo, state, b, events, left):
		return {"ended": true}
	if b.pending_round == null:
		__settle_breaks(repo, state, b, events)
		__settle_orders(repo, state, b)
		var pairs := BattleEngagement.pairs(repo, state, b, __set_out(state, b, on_their_way))
		if pairs.is_empty():
			__strike_leavers(repo, state, b, on_their_way, events)
			return {"ended": __day_without_a_fight(repo, state, b, left, events)}
		b.pending_round = __plan_round(repo, state, b, pairs)
	return __finish_round(repo, state, b, left, on_their_way, events)


## The units of `b` that set out from it since the day began with `before` on their way.
static func __set_out(state: GameState, b: Battle, before: Array[String]) -> Array[String]:
	return BattlePursuit._on_their_way(state, b).filter(func(code: String) -> bool: return not code in before)


## The foe strikes whoever set out today (BattlePursuit), once the day's round is over.
static func __strike_leavers(repo: DataRepository, state: GameState, b: Battle, before: Array[String], events: Array[BattleNews]) -> void:
	var blow := BattlePursuit._strike(repo, state, b, __set_out(state, b, before))
	if blow != null:
		events.append(blow)


## Closes a battle one of whose sides has nobody left in it. Whether it was closed.
static func __emptied(repo: DataRepository, state: GameState, b: Battle, events: Array[BattleNews], left: Array[BattleNews.Leaver]) -> bool:
	if not (b.att.units as Array).is_empty() and not (b.def.units as Array).is_empty():
		return false
	var why := "emptied"
	if b.flight.routed_side != "":
		why = "rout_attacker" if b.flight.routed_side == "att" else "rout_defender"
	close(repo, state, b, why, events, left)
	return true


## The units that break now (`routed`: by a fight of the day), and the side they lose the battle for.
## Those with men left to flee are the day's `break` event.
static func __settle_breaks(repo: DataRepository, state: GameState, b: Battle, events: Array[BattleNews], routed: Array[String] = []) -> void:
	var fled := BattleBreak._settle(repo, state, b, routed).filter(func(code: String) -> bool:
		return ArmySystem.fit_count(repo, state, code) > 0)
	if not fled.is_empty():
		var broke := BattleNews.Broke.new(BattleNews.BREAK, b.id, BattleNews.Field.of(b))
		broke.codes.assign(fled)
		events.append(broke)
	if b.flight.routed_side != "":
		return
	var side := BattleBreak._loser(repo, state, b)
	if side != "":
		BattleRetreat._mark_rout(repo, state, b, side)


## The sides' orders as the day finds them: an attack the terms bar is a hold, and every unit of a
## side ordered off starts to leave.
static func __settle_orders(repo: DataRepository, state: GameState, b: Battle) -> void:
	for side: String in Battle.SIDES:
		var kind := BattleOrders.kind(b, side)
		if kind == "attack" and not "attack" in BattleRules.legal_actions(repo, state, b.id, side):
			b.side(side).order = Battle.Order.new("hold", Msg.make("battle.reason.attack_barred"))
		elif kind == "retreat":
			for code: String in b.side(side).units:
				BattleRetreat._start_retreat(repo, state, code, b)


## A day in which nobody fights anybody. Whether the battle ended on it (__quiet_day_ends).
static func __day_without_a_fight(repo: DataRepository, state: GameState, b: Battle, left: Array[BattleNews.Leaver], events: Array[BattleNews]) -> bool:
	var today := state.absolute_day()
	var attacks := Battle.SIDES.any(func(side: String) -> bool: return (b.side(side).units as Array).any(func(code: String) -> bool:
		return BattleRounds.unit_action(repo, state, b, code).kind == "attack"))
	if __quiet_day_ends(repo, state, b, attacks and int(b.ground.deployed_day) == today, left, events):
		return true
	if not left.is_empty():
		var withdrawal := BattleNews.Withdrawal.new(BattleNews.WITHDRAWAL, b.id, BattleNews.Field.of(b))
		withdrawal.day = today
		withdrawal.left = BattleNews.copies(left)
		events.append(withdrawal)
	BattleKingsRite._still_to_fight(state, b)
	b.last_resolved_day = today
	return false


## The round of `pairs`, drawn and priced before anybody loses a man: kept on the battle
## (`pending_round`) until its losses are written, so that a retry applies the same round.
static func __plan_round(repo: DataRepository, state: GameState, b: Battle, pairs: Array[LinePair]) -> PendingRound:
	SmallForceFate._hold_raid(repo, state, b)
	var n := b.rounds + 1
	var out := PendingRound.new()
	var tier := PendingRound.Toll.new()
	var actions := out.unit_actions
	var fit := {}
	var flanked := BattleTacticUse._flanked(repo, b)
	for side: String in Battle.SIDES:
		for code: String in b.side(side).units:
			actions[code] = BattleRounds.unit_action(repo, state, b, code)
			fit[code] = ArmySystem.fit_count(repo, state, code)
	for pair in pairs:
		var row := BattlePairs._resolve(repo, pair, BattleEngagement._powers(repo, state, b, pair), state.rng.randi_range(0, 999), flanked)
		out.pairs.append(row)
		var came := row.outcome
		tier.wounded_share_permille = came.wounded_share_permille
		for code in pair.members():
			var side := Battle.side_of(b, code)
			(out.att if side == "att" else out.def).append(code)
			if actions[code].kind == "attack":
				var cost := PendingRound.Cost.new()
				cost.code = code
				cost.supplies = BattleRounds._attack_supply(repo, BattleRounds._bite_of(repo, state, code))
				cost.reason = Msg.make("battle.reason.attack_supplies") if actions[code].task_id == "" else actions[code].reason
				out.costs.append(cost)
			if not came.loss_permille.has(code):
				tier.unit_loss_permille[code] = 0
				tier.unit_morale[code] = 0
				continue
			var context := BattleEngagement._context(repo, state, b, pair, code)
			if not out.contexts.has(side):
				out.contexts[side] = context
			@warning_ignore("integer_division")
			tier.unit_loss_permille[code] = SmallForce._standing_loss_permille(repo, b, pair, code, came.eff,
				int(came.loss_permille[code]) * context.loss_permille / 1000)
			tier.unit_morale[code] = int(came.morale[code])
			if int(came.morale[code]) < 0 and BattleTacticUse._clash(repo, state, b, code, pair._faced(side)):
				@warning_ignore("integer_division")
				tier.unit_morale[code] = int(came.morale[code]) * int(repo.bal("battle_clash_morale_permille")) / 1000
			if BattleCharge._charging(repo, state, b, code, pair._faced(side)):
				out.charged.append(code)
	var verdict := BattlePairs._verdict(repo, out.pairs, fit)
	tier.tier = verdict.tier
	out.day = state.absolute_day()
	out.number = n
	out.tier = tier
	for row in out.pairs:
		out.att_power += row.outcome.att_power
		out.def_power += row.outcome.def_power
	out.odds = verdict.odds
	out.roll = out.pairs[0].outcome.roll
	out.eff = verdict.eff
	out.reason = Msg.make("army.personnel.battle_round", {"outcome": outcome_word(repo, tier.tier),
		"place": MapManors.field_label(repo, state, b.town, b.at()), "day": n, "attacker_lower": __order_word(repo, out.contexts["att"].kind),
		"defender_lower": __order_word(repo, out.contexts["def"].kind)})
	return out


## Writes the pending round's losses and what follows from them: who breaks, which side is beaten,
## who leaves, and the end of a battle that has had its `battle_max_rounds`.
static func __finish_round(repo: DataRepository, state: GameState, b: Battle, left: Array[BattleNews.Leaver], on_their_way: Array[String],
		events: Array[BattleNews]) -> Dictionary:
	var pending := b.pending_round
	var n := b.rounds + 1
	var stance := func(c: String) -> String: return stance_of(state, c)
	var results := BattleRounds._apply_round(repo, state, pending.att, pending.def, pending.tier, pending.reason, stance,
		"battle:%d:round:%d" % [b.id, n])
	if not results.is_ok():
		return {"error": results.error}
	_settle_family_losses(repo, state, b, pending, n)
	var custody := _settle_defeated_holders(repo, state, b)
	if custody.has("error"):
		return custody
	for cost in pending.costs:
		ArmyStores.take_supplies(Regiment.edit_of(state, cost.code), cost.supplies)
	for code: String in pending.unit_actions:
		var action := pending.unit_actions[code]
		if action.kind == "attack" and action.task_id != "":
			b.ground.reserves.erase(code)
	for code in pending.charged:
		BattleCharge._spent(repo, state, code, pending.day)
	for pair in pending.pairs:
		BattleTaskSystem._note_flank(state, pair)
	b.rounds = n
	b.last_resolved_day = state.absolute_day()
	b.pending_round = null
	b.quiet_since = -1
	BattleTacticUse._settle(repo, state, b)
	var broke: Array[BattleNews] = []
	__settle_breaks(repo, state, b, broke, __routed(repo, pending))
	left.append_array(BattleRetreat._exits(repo, state, b, __own_odds(pending)))
	var fought := BattleNews.Round.of(b, pending, n, results.tolls, left)
	events.append(fought)
	events.append_array(broke)
	__strike_leavers(repo, state, b, on_their_way, events)
	if fought.field.town != "":
		NewsBus.post(repo, state, FoughtAtTown._of(fought))
	if __emptied(repo, state, b, events, left):
		return {"ended": true}
	if BattleBreak._draw_due(repo, state, b):
		BattleBreak._draw(repo, state, b)
		close(repo, state, b, "rounds", events, left)
		return {"ended": true}
	return {"ended": false}


## The units a fight of the round routed: the blocks of the side its tier routs, hand to hand there.
static func __routed(repo: DataRepository, pending: PendingRound) -> Array[String]:
	var out: Array[String] = []
	for pair in pending.pairs:
		var rout := BattleRounds._tier_of(repo, pair.outcome.eff).rout
		if rout != "none":
			out.append_array(pair.fighters("att" if rout == "attacker" else "def"))
	return out


## The odds each unit fought its round at, code -> per mille for its own side.
static func __own_odds(pending: PendingRound) -> Dictionary:
	var out := {}
	for pair in pending.pairs:
		for code in pair.members():
			out[code] = pair.outcome.odds if code in pending.att else 1000 - pair.outcome.odds
	return out


## What each unit's noble dead and captured cost their families: one consume per unit in code
## order, which charges each id once. The first refusal is returned (the round ignores it).
static func _settle_family_losses(repo: DataRepository, state: GameState, b: Battle, pending: PendingRound, n: int) -> Answer:
	var refused := Answer.new()
	var receipt: PersonnelReceipt = state.force.military_events.get("battle:%d:round:%d:personnel" % [b.id, n])
	if receipt == null:
		return refused
	var by_unit: Dictionary = {}   # code -> Array[MenMove.OfCohort]
	for move in receipt.moves:
		var cohort: MilitaryCohort = state.force.military_cohorts.get(move.cohort_id)
		var code := cohort.unit_code if cohort != null else ""
		if not by_unit.has(code):
			var its: Array[MenMove.OfCohort] = []
			by_unit[code] = its
		by_unit[code].append(move)
	var codes: Array = by_unit.keys()
	codes.sort()
	var place: Variant = MapManors.field_label(repo, state, b.town, b.at())
	for code: String in codes:
		var side := "att" if code in pending.att else "def"
		var order: String = pending.unit_actions[code].kind if pending.unit_actions.has(code) else pending.contexts[side].kind
		var loss_id := "battle:%d:round:%d:%s" % [b.id, n, code]
		var charged := FamilyLosses.consume(repo, state, loss_id, by_unit[code], {"place": place, "order": order})
		# The id is fixed per round and unit, so an {error} cannot arise; if it did, nothing is appended.
		if not charged.is_ok():
			if refused.is_ok():
				refused = charged
			continue
		if b.book.family_loss_ids.has(loss_id):
			continue
		b.book.family_loss_ids.append(loss_id)
		b.book.family_changes.append_array(charged.rows)
	return refused


## Resolve custody while the defeated unit still has its battlefield context.
static func _settle_defeated_holders(repo: DataRepository, state: GameState, battle: Battle) -> Dictionary:
	for side: String in Battle.SIDES:
		var codes: Array = battle.side(side).codes()
		codes.sort()
		for code: String in codes:
			if MilitaryRoster.fit(state, code) > 0 or PrisonerBatch.held_counts(state, code).total() == 0:
				continue
			var other := "def" if side == "att" else "att"
			var receivers: Array = battle.side(other).units.filter(func(member: String) -> bool: return MilitaryRoster.fit(state, member) > 0)
			if receivers.is_empty():
				receivers = battle.side(side).units.filter(func(member: String) -> bool: return member != code and MilitaryRoster.fit(state, member) > 0)
			var result := PrisonerSystem.holder_defeated(repo, state, code, PrisonerSystem.nearest(repo, state, code, receivers),
				"battle_holder:%d:%d:%s" % [battle.id, battle.rounds, code])
			if not result.is_ok():
				return {"error": result.error}
	return {"status": "applied"}


## The end of a storm whose men have no food left to attack (SiegeStorm).
const NO_FOOD := "no_food"
## The end of a battle that is not fought out: its town fell to a side, or there is no more to fight for.
const _TOWN_FALLEN := "town_fallen"
const _CALLED_OFF := "called_off"
## A battle's end, by its code: the key of its words.
const _ENDS := {_TOWN_FALLEN: "army.warrant.end.town_fallen", _CALLED_OFF: "army.warrant.end.called_off",
	"rout_attacker": "army.warrant.end.rout_attacker", "rout_defender": "army.warrant.end.rout_defender",
	"emptied": "army.warrant.end.emptied", "withdrawn": "army.warrant.end.withdrawn",
	NO_FOOD: "army.warrant.end.no_food", SmallForceFate.BROKE_OUT: "army.warrant.end.broke_out",
	SmallForceFate.WIPED_OUT: "army.warrant.end.wiped_out", "rounds": "army.warrant.end.draw", "truce": "army.warrant.end.truce",
	"terms_foe": "army.warrant.end.terms_foe", "terms_crown": "army.warrant.end.terms_crown"}


## A day with no round and no attack that is `closing` (out of reach, but somebody stepped
## up today: BattleDeployment._deploy_day), both sides clear of the
## stand-off and a unit withdrawing: the first such day is kept on the battle
## (`quiet_since`); once battle_quiet_end_days have passed so, the battle ends
## ("withdrawn") and every withdrawing unit is let go, keeping its march order
## and `disengaging`, marked `let_go` (the other side's units): BattleContacts._detect
## draws it into no new battle until it is apart from them
## (BattleRetreat._separated) or its march ends. Any other day forgets it. The exception to "withdrawing
## units stay contactable until actually apart" (GAME_RULES.md): two sides
## that will not or cannot fight cannot hold a withdrawal for ever.
static func __quiet_day_ends(repo: DataRepository, state: GameState, b: Battle, closing: bool,
		left: Array[BattleNews.Leaver], events: Array[BattleNews]) -> bool:
	var today := state.absolute_day()
	var withdrawing := false
	for side: String in Battle.SIDES:
		for code: String in b.side(side).units:
			withdrawing = withdrawing or BattleEngagement.leaving(state, b, code)
	var met := Battle.SIDES.all(func(side: String) -> bool: return not BattleRounds._participants(repo, state, b, side).is_empty())
	if not met or not withdrawing or closing:
		b.quiet_since = -1
		return false
	if not b.quiet_since >= 0:
		b.quiet_since = today
	if today - int(b.quiet_since) < int(repo.bal("battle_quiet_end_days")):
		return false
	for side: String in Battle.SIDES:
		for code: String in b.side(side).units:
			if not BattleEngagement.leaving(state, b, code):
				continue
			var entry := Regiment.edit_of(state, code)
			if entry != null:
				entry.tie.unset("battle_retreat")
				entry.tie.unset("withdrawal_cause")
				entry.tie.let_go = b.side("def" if side == "att" else "att").codes()
			BattleReport._leave(state, b, code)
			left.append(BattleNews.Leaver.new(code, side, "withdrawn"))
			NewsBus.post(repo, state, UnitLeft._of(b, left.back()))
	close(repo, state, b, "withdrawn", events, left)
	return true


## Ends battle `b`: preserves terminal warrant receipts while releasing every
## unspent reservation. `members` names the sides when `b`'s own are already emptied.
static func close(repo: DataRepository, state: GameState, b: Battle, why: String, events: Array[BattleNews], left: Array[BattleNews.Leaver] = [], victorious_side := "", members := {}) -> void:
	BattleOrders._end_battle(repo, state, b.id, Msg.make("army.warrant.battle_ended", {"end": Msg.make(String(_ENDS.get(why, "army.warrant.end.emptied")))}))
	var att: Array = members.get("att", b.att.codes())
	var def: Array = members.get("def", b.def.codes())
	var winner := victorious_side
	match why:
		"rout_attacker":
			winner = "def"
		"rout_defender":
			winner = "att"
		"emptied", "withdrawn":
			if att.is_empty() and not def.is_empty():
				winner = "def"
			elif def.is_empty() and not att.is_empty():
				winner = "att"
	var end := BattleNews.Over.new(BattleNews.END, b.id, BattleNews.Field.at_place(b.town, b.at()))
	end.field.att.assign(att)
	end.field.def.assign(def)
	end.why = why
	end.winner = winner
	end.rounds = b.rounds
	end.left = BattleNews.copies(left)
	events.append(end)
	events.append_array(BattleKingsRite._settle_banner(repo, state, b, winner))
	events.append_array(SmallForceFate._settle_end(repo, state, b, end))
	BattleBreak._let_leavers_go(repo, state, b)
	var outcome := BattleRecord.Outcome.new()
	outcome.why = why
	outcome.winner = winner
	outcome.town = b.town
	b.book.report_outcome = outcome
	BattleReport._note(b, events)
	BattleReport._close_book(repo, state, b.id)
	NewsBus.post(repo, state, BattleOver._of(end))
	if b.town != "" and not why in [_TOWN_FALLEN, _CALLED_OFF]:
		NewsBus.post(repo, state, FoughtAtTown._of(end))


## A round's outcome in words (battle_outcomes.csv's tier), the code for one the table does not hold.
static func outcome_word(repo: DataRepository, tier: String) -> Variant:
	return Msg.make("battle.outcome." + tier) if repo.battle_outcomes.any(
		func(t: RoundTier) -> bool: return t.tier == tier) else tier


## What a side was in this round (its combat context's kind) in words.
static func __order_word(repo: DataRepository, kind: String) -> Variant:
	return BattleOrderRule.word(repo, kind)
