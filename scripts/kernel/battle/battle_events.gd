class_name BattleEvents
extends RefCounted
## Kernel journal, never a view model. Empty event_id is a saved no-event day.

## A battle's event of the day; `event` once it is answered.
class Offer:
	extends Progress

	var event: BattleEvent = null


## The choice, the player's or a commander's; `receipt` says what it did.
class Reply:
	extends DecisionReply

	var receipt: BattleEvent.Receipt = null


## What an event would come from: a unit, its side and, for food, the supplies.
class Trigger:
	var rule: BattleEventRule = null
	var unit := ""
	var side := ""
	var food_source := ""


## The event of battle `battle_id` today: the king is asked, or its commander has decided. Progress.NONE for none.
static func offer(repo: DataRepository, state: GameState, battle_id: int) -> Offer:
	var event := __offer_record(repo, state, battle_id)
	if event == null:
		return Offer.new(Progress.NONE)
	if event.selected == "" and __is_left(state, battle_id):
		if not choose(repo, state, event.token, commander_choice(repo, state, event)).is_ok():
			return Offer.new(Progress.NONE)
		event = BattleEvent.find(state, event.token)
	if event.selected == "":
		return Offer.new(Progress.BLOCKED, event.to_dict())
	var told := Offer.new()
	told.event = event
	return told


## The event of `battle_id` today, or an unanswered one; null when there is none.
static func __offer_record(repo: DataRepository, state: GameState, battle_id: int) -> BattleEvent:
	var battle := Battle.edit_of(state, battle_id)
	if battle == null:
		return null
	# An unresolved offer survives a new day.
	for saved in state.battle.battle_events:
		if saved.battle_id == battle_id and saved.event_id != "" and saved.selected == "":
			return saved
	var token := "battle-event:%d:%d" % [battle_id, state.absolute_day()]
	# a merged-in battle's offer for today (BattleMerge re-pointed it here) is today's check
	for saved in state.battle.battle_events:
		if saved.battle_id == battle_id and saved.day == state.absolute_day() and saved.token != token:
			return saved if saved.event_id != "" else null
	var checked := BattleEvent.find(state, token)
	if checked != null:
		return checked if checked.event_id != "" else null
	var record := BattleEvent.new()
	record.token = token
	record.kind = BattleEvent.KIND
	record.battle_id = battle_id
	record.day = state.absolute_day()
	record.of_round = battle.rounds
	state.battle.add_event(record)
	var check := Battle.Check.new()
	check.token = token
	battle.happenings.event_checks[str(state.absolute_day())] = check
	if not __due(repo, state, battle):
		return null
	var candidates: Array[Trigger] = []
	var ids := repo.battle_events.keys()
	ids.sort()
	for id: String in ids:
		var rule := repo.battle_events[id]
		if rule.phase == BattleEventRule._SIEGE:
			continue
		var cooling := false
		for previous in state.battle.battle_events:
			if previous.battle_id == battle_id and previous.event_id == id \
					and state.absolute_day() - previous.day < rule.cooldown_days:
				cooling = true
		if cooling:
			continue
		var trigger := __trigger(repo, state, battle, rule)
		if trigger != null:
			candidates.append(trigger)
	if candidates.is_empty():
		return null
	# One shared-stream draw picks both occurrence and weighted event.
	var total := 0
	for candidate in candidates:
		total += candidate.rule.weight
	var draw := state.rng.randi_range(0, total * 1000 - 1)
	record.draw = draw
	check.draw = draw
	var cursor := 0
	for trigger in candidates:
		var rule := trigger.rule
		var band := rule.weight * 1000
		if draw < cursor + band:
			if draw - cursor >= rule.weight * rule.chance_permille:
				return null
			record.unit = trigger.unit
			record.side = trigger.side
			record.food_source = trigger.food_source
			record.event_id = rule.event_id
			record.phase = rule.phase
			check.event_id = rule.event_id
			break
		cursor += band
	record.known_context = BattleEvent.Known.new()
	record.known_context.morale = state.force.regiments[record.unit].morale
	StateRecord.load_table(StateRecord.save_table(Sight.sightings(state)), record.known_context.observations)
	record.commander_id = UnitRoster.commander_of(state, record.unit)
	for option in choices_for(repo, state, record):
		if option.legal:
			record.choices.append(option.id)
	if record.choices.is_empty():
		record.event_id = ""
		return null
	return record


## Whether `battle` may have an event today: fewer than `battle_event_max` so far, those of a battle
## merged into it included, and `battle_event_gap_rounds` rounds fought since the last. A day that
## may not have one draws nothing.
static func __due(repo: DataRepository, state: GameState, battle: Battle) -> bool:
	var had := 0
	for event in state.battle.battle_events:
		if event.battle_id != battle.id or event.event_id == "":
			continue
		had += 1
		if battle.rounds - event.of_round < int(repo.bal("battle_event_gap_rounds")):
			return false
	return had < int(repo.bal("battle_event_max"))


## What can be answered to `event`, each with what it costs and why it cannot be taken now.
static func choices_for(repo: DataRepository, state: GameState, event: BattleEvent) -> Array[DecisionView.Option]:
	var out: Array[DecisionView.Option] = []
	var battle := Battle.by_id(state, event.battle_id)
	var unit := event.unit
	var target_present: bool = battle != null and unit in battle.side(event.side).units \
		and state.force.regiments.has(unit) and not state.force.regiments[unit].tie.captured
	for row in repo.battle_event_choices:
		if row.event_id != event.event_id:
			continue
		if row.effect == "report" and target_present:
			continue
		if row.effect != "report" and not target_present:
			continue
		var command_refusal := Msg.ok()
		if row.effect == "charge":
			command_refusal = __charge_refusal(repo, state, battle, event.side, unit, event.token)
		var reason: Variant = ""
		if row.effect == "report":
			pass
		elif not target_present:
			reason = Msg.make("battle.choice.unit_gone")
		elif not Msg.is_ok(command_refusal):
			reason = command_refusal
		elif not row.action in BattleRules.legal_actions(repo, state, battle.id, event.side):
			reason = Msg.make("battle.choice.barred")
		elif event.event_id == "ev_33" and (not event.unit in battle.happenings.event_reinforcements or event.unit in battle.happenings.event_reinforcements_consumed):
			reason = Msg.make("battle.choice.reinforcement_spent")
		elif row.gold > Purses.available_gold(state):
			reason = Msg.make("battle.choice.no_gold")
		elif row.effect == "commit" and event.event_id != "ev_33" and __reserves(repo, state, battle, event.side).is_empty():
			reason = Msg.make("battle.choice.no_reserve")
		elif row.effect in ["collect", "destroy"] and not __can_take_food(repo, state, battle, event.side, unit, event.food_source):
			reason = Msg.make("battle.choice.food_gone")
		var option := DecisionView.Option.new()
		option.id = row.choice_id
		option.label = row.named()
		option.gold = row.gold
		option.reason = reason
		option.effects_text = row.explained()
		option.legal = Msg.is_ok(reason)
		out.append(option)
	return out


## Why the nobles of `unit` may not be let charge: a charge is an attack, and a unit with a tactic keeps to it.
static func __charge_refusal(repo: DataRepository, state: GameState, battle: Battle, side: String, unit: String,
		token: String) -> Dictionary:
	var out := BattleOrders._refusal(repo, state, BattleOrder.Request.new(token, battle.id, side, "attack", 0, {"regiment": unit}))
	if Msg.is_ok(out) and not "charge" in BattleRules.legal_actions(repo, state, battle.id, side):
		return Msg.make("battle.choice.barred")
	return out


## A choice's label; its code for one the event's rows lack.
static func choice_label(repo: DataRepository, event_id: String, choice: String) -> Variant:
	var row := __choice(repo, event_id, choice)
	return row.named() if row != null else choice


static func __choice(repo: DataRepository, event_id: String, choice: String) -> BattleChoice:
	for row in repo.battle_event_choices:
		if row.event_id == event_id and row.choice_id == choice:
			return row
	return null


## `choice` is the answer to the event of `token`: it takes effect, once. A repeat gives the same receipt.
static func choose(repo: DataRepository, state: GameState, token: String, choice: String) -> Reply:
	var offered := BattleEvent.find(state, token)
	if offered == null or offered.event_id == "":
		return Reply.new(DecisionReply.STALE)
	if offered.selected != "":
		var again := Reply.new(DecisionReply.DUPLICATE)
		var had := offered.receipt
		again.receipt = had.clone() as BattleEvent.Receipt if had != null else null
		return again
	var legal := false
	for option in choices_for(repo, state, offered):
		if option.id == choice:
			if not option.legal:
				return Reply.new(DecisionReply.INVALID, option.reason)
			legal = true
	if not legal:
		return Reply.new(DecisionReply.INVALID, Msg.make("battle.choice.not_this_event"))
	var event := state.battle.event_to_write(token)
	var row := __choice(repo, event.event_id, choice)
	var battle := Battle.edit_of(state, event.battle_id)
	var effects: Array[BattleEvent.Deed] = []
	var reason: Variant = row._because()
	if row.gold > 0:
		Purses.move(state, "treasury", -row.gold, reason, true)
		effects.append(__moved("", "treasury", -row.gold, reason))
	var unit := event.unit
	if row.morale != 0:
		var entry := Regiment.edit_of(state, unit)
		var before := entry.morale
		entry.morale = clampi(before + row.morale, 0, 100)
		effects.append(__moved(unit, "morale", entry.morale - before, reason))
	if row.power_permille != 1000 or row.effect == "charge":
		var modifier := Battle.Modifier.new()
		modifier.token = token
		modifier.unit = unit
		modifier.until_day = state.absolute_day() + row.duration_days - 1
		modifier.permille = row.power_permille
		modifier.exposure_permille = 1000 + row.amount if row.effect == "charge" else 1000
		modifier.reason = reason
		battle.happenings.event_modifiers.append(modifier)
	__apply_special(repo, state, battle, event, row, effects)
	event.selected = choice
	event.reason = __told_reason(event, row, reason) if __is_left(state, event.battle_id) else reason
	event.received_day = state.absolute_day()
	var receipt := BattleEvent.Receipt.new()
	receipt.choice = choice
	receipt.reason = event.reason
	receipt.effects = effects
	receipt.day = state.absolute_day()
	event.receipt = receipt
	var reply := Reply.new()
	reply.receipt = receipt.clone() as BattleEvent.Receipt
	return reply


## Whether the player left the battle to its commander; not once it is gone, when an event may still wait.
static func __is_left(state: GameState, battle_id: int) -> bool:
	var battle := Battle.by_id(state, battle_id)
	return battle != null and battle.conduct.left_to_commander


## Why a battle left to its commander went on so: who gave the order, and his reason.
static func __told_reason(event: BattleEvent, row: BattleChoice, reason: Variant) -> Dictionary:
	var chose := {"choice": row.named(), "reason": reason}
	if event.commander_id == "":
		return Msg.make("battle.reason.unit_chose", chose)
	chose["character"] = event.commander_id
	return Msg.make("battle.reason.commander_chose", chose)


static func __moved(unit: String, metric: String, delta: int, why: Variant) -> BattleEvent.Deed:
	var deed := BattleEvent.Deed.new(unit, why)
	deed.metric = metric
	deed.delta = delta
	return deed


## How much `row` weighs with a commander left to himself: with what he is, null for nobody, and his
## unit's `unit_morale`.
static func weight_of(row: BattleChoice, character: Character, unit_morale: int) -> int:
	var weight := row.score + row.morale * (100 - unit_morale)
	if character != null:
		weight += row.boldness * int(character.attributes.get("boldness", 0))
		weight += row.compassion * int(character.attributes.get("compassion", 0))
		weight += row.martial * int(character.skills.get("sk_martial", 0))
	return weight


## What the affected unit's commander does in a battle left to him, and what an unattended run answers for
## the player (DevOrders.unattended_choice): the scores use him and his own observable conditions only.
static func commander_choice(repo: DataRepository, state: GameState, event: BattleEvent) -> String:
	var character: Character = state.people.characters.get(UnitRoster.commander_of(state, event.unit)) as Character
	var best := ""
	var best_score := -2147483648
	var options := choices_for(repo, state, event)
	options.sort_custom(func(a: DecisionView.Option, b: DecisionView.Option) -> bool: return a.id < b.id)
	for option in options:
		if not option.legal:
			continue
		var row := __choice(repo, event.event_id, option.id)
		var morale := event.known_context.morale if event.known_context != null else 100
		var score := weight_of(row, character, morale)
		if score > best_score:
			best_score = score
			best = option.id
	return best


static func _factors(state: GameState, battle: Battle, unit: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for modifier in battle.happenings.event_modifiers:
		if modifier.unit == unit and modifier.until_day >= state.absolute_day():
			out.append({"source": modifier.token, "category": "action", "permille": modifier.permille, "reason": modifier.reason})
	return out


static func __trigger(repo: DataRepository, state: GameState, battle: Battle, rule: BattleEventRule) -> Trigger:
	for side: String in Battle.SIDES:
		var codes: Array = battle.side(side).codes()
		codes.sort()
		for code: String in codes:
			if not state.force.regiments.has(code) or ArmySystem.fit_count(repo, state, code) <= 0 \
					or battle.flight.broken.has(code):   # nobody leads a unit that broke
				continue
			var entry: Regiment = state.force.regiments[code]
			var matches := false
			match rule.trigger:
				"flank":
					matches = entry.morale <= rule.threshold or bool(BattleFormation._context(repo, state, battle, side).flanked)
				"nobles":
					matches = battle.rounds > 0 and __horse_in_line(repo, state, battle, code) \
						and int(MilitaryQuality.profile(repo, state, code).fit_by_identity.noble) >= rule.threshold \
						and Msg.is_ok(__charge_refusal(repo, state, battle, side, code, rule.event_id))  # they ask for what may be granted
				"reinforcements":
					matches = code in battle.happenings.event_reinforcements and not code in battle.happenings.event_reinforcements_consumed
				"wounded":
					matches = BattleOrders.kind(battle, side) == "retreat" and ArmySystem.wounded_count(repo, state, code) >= rule.threshold and entry.order == "march" and not ArmyRoute.path_of(entry).is_empty()
				"supplies":
					matches = not _food_source(repo, state, battle, side, code).is_empty()
			if matches:
				var out := Trigger.new()
				out.rule = rule
				out.unit = code
				out.side = side
				if rule.trigger == "supplies":
					out.food_source = _food_source(repo, state, battle, side, code)
				return out
	return null


## Whether `code` is horse that could charge: it stands formed in its cell and is not leaving. A
## storm of a town has no cells, so nobody charges there.
static func __horse_in_line(repo: DataRepository, state: GameState, battle: Battle, code: String) -> bool:
	return BattleCharge._mounted_share(repo, state, code) >= int(repo.bal("battle_context_arm_threshold_permille")) \
		and not BattleLines.cell_of(battle, code).is_empty() and BattleDeployment._formed(battle, code) \
		and not BattleEngagement.leaving(state, battle, code)


static func __reserves(repo: DataRepository, state: GameState, battle: Battle, side: String) -> Array[String]:
	var out: Array[String] = []
	for code: String in battle.side(side).units:
		if state.force.regiments.has(code) and battle.ground.reserves.has(code) and ArmySystem.fit_count(repo, state, code) > 0:
			out.append(code)
	out.sort()
	return out


## The stores left on the field by the other side that `unit` may take or burn today; "" for none.
static func _food_source(repo: DataRepository, state: GameState, battle: Battle, side: String, unit: String) -> String:
	var ids: Array = battle.flight.abandoned_supplies.keys()
	ids.sort()
	for id: String in ids:
		var cache: Dictionary = battle.flight.abandoned_supplies[id]
		if cache.side == side or int(cache.amount) <= 0:
			continue
		if __can_take_food(repo, state, battle, side, unit, id):
			return id
	return ""


static func __can_take_food(repo: DataRepository, state: GameState, battle: Battle, side: String, unit: String,
		source: String) -> bool:
	var cache: Dictionary = battle.flight.abandoned_supplies.get(source, {})
	if cache.is_empty() or int(cache.amount) <= 0 or SmallForce._harries(battle, unit):   # harriers take no plunder
		return false
	if not "pursue" in BattleRules.legal_actions(repo, state, battle.id, side):
		return false
	var at := Units.at_m(repo, state, unit)
	var place := Vector2i(int(cache.x_m), int(cache.y_m))
	return MapCoords.within_m(at, place, int(repo.bal("battle_event_capture_reach_m")))


static func __apply_special(repo: DataRepository, state: GameState, battle: Battle, event: BattleEvent, row: BattleChoice,
		effects: Array[BattleEvent.Deed]) -> void:
	var unit := event.unit
	var reason: Variant = row._because()
	match row.effect:
		"report":
			var noted := BattleEvent.Deed.new(unit, reason)
			noted.cancelled = true
			effects.append(noted)
		"hold", "organize", "charge":
			var current := BattleOrders.kind(battle, event.side)
			if row.effect != "organize" or not current in BattleRules.legal_actions(repo, state, battle.id, event.side):
				battle.side(event.side).order = Battle.Order.new("attack" if row.effect == "charge" else "hold", reason)
			if row.effect == "organize":
				var person: Character = state.people.characters.get(event.commander_id) as Character
				if person != null and int(person.attributes.get("vanity", 0)) > int(repo.bal("battle_event_vanity_threshold")):
					Character.edit_of(state, person.id).change_opinion(int(repo.bal("battle_event_refused_charge_opinion")), reason, state.tick)
		"reserve":
			battle.ground.reserves[unit] = {"since_day": state.absolute_day(), "reason": reason}
			__consume_reinforcement(battle, unit)
			var held := BattleEvent.Deed.new(unit, reason)
			held.reserve = true
			effects.append(held)
		"commit":
			var reserves := __reserves(repo, state, battle, event.side)
			var committed := unit if event.event_id == "ev_33" else (reserves[0] if not reserves.is_empty() else "")
			if committed != "":
				battle.ground.reserves.erase(committed)
				__consume_reinforcement(battle, committed)
				var sent := BattleEvent.Deed.new(committed, reason)
				sent.reserve = false
				effects.append(sent)
		"collect", "destroy":
			var cache: Dictionary = battle.flight.abandoned_supplies[event.food_source]
			var taken := mini(int(cache.amount), row.amount)
			if row.effect == "collect":
				var reg := Units.row(repo, unit, state)
				var capacity := ArmyStores.max_units(repo, ArmyStores.supply_use(repo, reg, state))
				taken = mini(taken, maxi(0, capacity - state.force.regiments[unit].supplies))
				var held := Regiment.edit_of(state, unit)
				held.supplies += taken
			cache.amount = int(cache.amount) - taken
			var food := __moved(unit, "supplies", taken if row.effect == "collect" else 0, reason)
			food.cache_delta = -taken
			food.destroyed = taken if row.effect == "destroy" else 0
			effects.append(food)
		"escort", "wait":
			var march_after := state.absolute_day() + row.duration_days + 1
			Regiment.edit_of(state, unit).event_march_after = march_after
			var waits := BattleEvent.Deed.new(unit, reason)
			waits.march_after = march_after
			effects.append(waits)


static func __consume_reinforcement(battle: Battle, unit: String) -> void:
	if not unit in battle.happenings.event_reinforcements_consumed:
		battle.happenings.event_reinforcements_consumed.append(unit)


## The king has heard of the events `tokens` today, with the report of their battle.
static func note_received(state: GameState, tokens: Array[String]) -> void:
	for token in tokens:
		if BattleEvent.find(state, token) != null:
			state.battle.event_to_write(token).received_day = state.absolute_day()
