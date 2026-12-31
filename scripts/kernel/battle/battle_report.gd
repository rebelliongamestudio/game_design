class_name BattleReport
extends RefCounted

## First entry owns the baseline even if a reinforcement leaves and rejoins.
static func _enroll(state: GameState, battle: Battle, code: String, side: String) -> void:
	for id: String in UnitRoster.cohort_ids_of(state, code):
		if battle.book.personnel_entries.has(id):
			var previous := battle.book.personnel_entries[id]
			if not previous.exit_counts.is_empty():
				var outside := previous.outside_delta
				for status: String in ["dead", "captured_current", "released"]:
					outside[status] = int(previous.exit_counts[status]) - state.force.military_cohorts[id].count_of(status)
				# Off-field losses stay survivors of their earlier visit; healing can change live status.
				previous.away_survivors = maxi(0, int(previous.exit_counts.fit) + int(previous.exit_counts.wounded)
					- state.force.military_cohorts[id].fit - state.force.military_cohorts[id].wounded)
				previous.unset("exit_counts")
			continue
		var cohort: MilitaryCohort = state.force.military_cohorts[id]
		if cohort.stage != "active":
			continue
		var entry := BattleRecord.PersonnelEntry.new()
		entry.unit_code = code
		entry.side = side
		for status: String in MilitaryRoster.PERSONNEL_STATES:
			entry.counts[status] = cohort.count_of(status)
		entry.identity = cohort.identity
		entry.person_id = cohort.person_id
		battle.book.personnel_entries[id] = entry
	if not battle.book.unit_entries.has(code):
		var who := _identity(state, code)
		var unit := BattleRecord.UnitEntry.new()
		unit.code = code
		unit.side = side
		unit.label = who.label
		unit.realm = who.realm
		unit.commander_id = UnitRoster.commander_of(state, code)
		unit.supplies = __supplies(state, code)
		unit.day = state.absolute_day()
		battle.book.unit_entries[code] = unit
	else:
		battle.book.unit_entries[code].unset("exit_supplies")

## The wounded of `moves` are fit again (ArmySystem.recover_month): so says the book of the battle each stands in.
static func recovered(state: GameState, moves: Array[MenMove.OfCohort]) -> void:
	for move in moves:
		var battle := Battle.of(state, state.force.military_cohorts[move.cohort_id].unit_code)
		if battle != null and battle.book.personnel_entries.has(move.cohort_id):
			Battle.edit_of(state, battle.id).book.personnel_entries[move.cohort_id].healed(move.count)


## What `code` carries; 0 for a unit with no record.
static func __supplies(state: GameState, code: String) -> int:
	var r := Regiment.of(state, code)
	return r.supplies if r != null else 0

## Freeze a departing cohort so later fighting elsewhere cannot rewrite this battle.
static func _leave(state: GameState, battle: Battle, code: String) -> void:
	if battle.book.unit_entries.has(code) and battle.book.unit_entries[code].exit_supplies == null:
		battle.book.unit_entries[code].exit_supplies = __supplies(state, code)
	for id: String in battle.book.personnel_entries:
		var entry := battle.book.personnel_entries[id]
		if entry.unit_code == code and entry.exit_counts.is_empty():
			entry.exit_counts = __counts(state, id, entry)

static func __counts(state: GameState, id: String, entry: BattleRecord.PersonnelEntry) -> Dictionary:
	if not entry.exit_counts.is_empty():
		return entry.exit_counts
	var counts := {}
	for status: String in MilitaryRoster.PERSONNEL_STATES:
		counts[status] = state.force.military_cohorts[id].count_of(status) + int(entry.outside_delta.get(status, 0))
	counts["fit"] += entry.away_survivors
	return counts

## Both sides' men, counted by cohort, of `identity` alone when one is given.
static func _tally(state: GameState, battle: Battle, identity := "") -> BattleRecord.Tally:
	var out := BattleRecord.Tally.new()
	var ids: Array = battle.book.personnel_entries.keys()
	ids.sort()
	for id: String in ids:
		var entry := battle.book.personnel_entries[id]
		if identity != "" and entry.identity != identity:
			continue
		var baseline: Dictionary = entry.counts
		var cohort := __counts(state, id, entry)
		var counts := out.side(entry.side)
		counts.participants += int(baseline.fit) + int(baseline.wounded)
		counts.fit += int(cohort.fit)
		counts.dead += int(cohort.dead) - int(baseline.dead)
		var captured_here := 0
		var released_captives := 0
		var wounded_taken := 0
		for batch in state.force.prisoner_batches:
			if batch.source_cohort == id and Battle.canonical(state, batch.battle_id) == battle.id:
				captured_here += batch.initial_count
				released_captives += batch.released_count
				wounded_taken += batch.wounded_subset
		# those who came wounded are no loss of this battle; when wounded men were taken, they were the first
		counts.wounded += maxi(0, int(cohort.wounded) - maxi(0, int(baseline.wounded) - wounded_taken))
		counts.captured += captured_here
		counts.released += maxi(0, int(cohort.released) - int(baseline.released) - released_captives)
	return out

## Who a unit on the roster is, {label, realm}, for what outlives it there.
static func _identity(state: GameState, code: String) -> Dictionary:
	var row: Unit = state.force.army_roster.get(code)
	if row == null:
		return {"label": code, "realm": ""}
	return {"label": row.label, "realm": row.kingdom_code}

## Who a unit of a battle is, {label, realm}: its roster row, else as it stood when
## it entered the battle. A militia is off the roster the day its siege ends, before
## that day's letters are written.
static func fighter(repo: DataRepository, state: GameState, battle_id: int, code: String) -> Dictionary:
	var row := Units.row(repo, code, state) if repo != null else null
	if row != null:
		return {"label": row.label, "realm": row.kingdom_code}
	var id := Battle.canonical(state, battle_id)
	var fighting := Battle.by_id(state, id)
	var entry: BattleRecord.UnitEntry = fighting.book.unit_entries.get(code) if fighting != null else null
	var over := BattleRecord.find(state, id)
	if entry == null and over != null:
		for unit in over.participants:
			if unit.code == code:
				entry = unit
	if entry == null:
		return {"label": code, "realm": ""}
	return {"label": entry.label if entry.holds("label") else code, "realm": entry.realm}

## Private kernel truth. Delivery/presentation never reads this storage directly. Null for no such
## battle.
static func _close_book(repo: DataRepository, state: GameState, battle_id: int) -> BattleRecord:
	var written := BattleRecord.find(state, battle_id)
	if written != null:
		return written.clone() as BattleRecord
	var battle := Battle.by_id(state, battle_id)
	if battle == null:
		return null
	var record := BattleRecord.new()
	record.battle_id = battle_id
	record.start_day = battle.start_day
	record.end_day = state.absolute_day()
	record.rounds = battle.rounds
	record.place_x_m = battle.at().x
	record.place_y_m = battle.at().y
	record.town = battle.town
	record.personnel = _tally(state, battle)
	record.identities = {"commoner": _tally(state, battle, "commoner"), "noble": _tally(state, battle, "noble")}
	for id: String in battle.book.personnel_entries:
		record.entries[id] = battle.book.personnel_entries[id].clone() as BattleRecord.PersonnelEntry
	for arrival in battle.happenings.reinforcement_evidence:
		record.reinforcements.append(arrival.clone() as Battle.Arrival)
	record.custody = custody_batches(repo, state, battle_id)
	record.keep("custody")
	for batch in state.force.prisoner_batches:
		if Battle.canonical(state, batch.battle_id) == battle_id:
			var captured := BattleRecord.Captive.new()
			captured.read(batch.to_dict())
			captured.holder_label = Units.label_of(repo, batch.holder_code, state, batch.holder_code) if repo != null else batch.holder_code
			for person in batch.named_ids:
				var named := BattleRecord.Named.new()
				named.id = person
				named.name = Msg.person(person)
				captured.named.append(named)
			record.prisoners.append(captured)
	record.place = BattleStruggle.name_of(repo, state, battle) if repo != null else Msg.make("battle.report.the_field")
	record.duration_days = maxi(1, record.end_day - record.start_day + 1)
	for unit: BattleRecord.UnitEntry in battle.book.unit_entries.values():
		var participant := BattleRecord.Participant.new()
		participant.read(unit.to_dict())
		var who := fighter(repo, state, battle_id, unit.code)
		participant.label = who.label
		participant.realm = who.realm
		participant.fled = __fled(state, battle, unit.code)
		participant.commander = Msg.person(unit.commander_id) if state.people.characters.has(unit.commander_id) else Msg.make("battle.report.field_officers")
		if BattleTacticUse.of(battle, unit.code) != "":
			participant.tactic = BattleTacticUse.of(battle, unit.code)
		record.participants.append(participant)
	record.participants.sort_custom(func(a: BattleRecord.Participant, b: BattleRecord.Participant) -> bool:
		return a.code < b.code if a.side == b.side else a.side < b.side)
	for side: String in Battle.SIDES:
		if battle.side(side).formation != null:
			record.formations[side] = battle.side(side).formation.clone() as Battle.Formation
	record.hint = battle.conduct.hint.clone() as Battle.Hint if battle.conduct.hint != null else null
	record.quiet = battle.conduct.quiet or battle.conduct.left_to_commander
	for unit in record.participants:
		var stores := BattleRecord.Stores.new()
		stores.unit_code = unit.code
		stores.before = unit.supplies
		stores.after = int(unit.exit_supplies) if unit.exit_supplies != null else __supplies(state, unit.code)
		record.supplies.append(stores)
	for order in state.battle.battle_orders:
		if not order.is_of(state, battle_id):
			continue
		record.orders.append(order.clone() as BattleOrder)
		var handoff := order.result.capture_handoff
		if handoff != null:
			for unit in handoff.units:
				var gear := BattleRecord.Gear.new()
				gear.unit_code = unit.unit_code
				gear.equipment = unit.equipment.duplicate(true)
				gear.reason = handoff.reason
				record.equipment.append(gear)
	for news in battle.book.report_events:
		record.news.append(news.clone() as BattleNews)
	for event in state.battle.battle_events:
		if event.battle_id == battle_id:
			record.choices.append(event.clone() as BattleEvent)
	for change in battle.book.family_changes:
		record.family_changes.append(change.clone() as BattleRecord.Grief)
	for parley: ParleyTerms in Battle.agreements(battle):
		if not parley.agreed.is_empty():
			record.agreements.append(parley.clone() as ParleyTerms)
	if battle.book.report_outcome != null:
		record.outcome = battle.book.report_outcome.clone() as BattleRecord.Outcome
	state.battle.add_record(record)
	return record.clone() as BattleRecord

## The fit men unit `code` brought to `battle`.
static func brought(battle: Battle, code: String) -> int:
	var out := 0
	for id: String in battle.book.personnel_entries:
		if battle.book.personnel_entries[id].unit_code == code:
			out += int(battle.book.personnel_entries[id].counts.fit)
	return out


## The fit men of unit `code` who fled, 0 when it did not break. They live to fight again, so they are
## among the side's `fit` too.
static func __fled(state: GameState, battle: Battle, code: String) -> int:
	var out := 0
	if battle.flight.broken.has(code):
		for id: String in battle.book.personnel_entries:
			if battle.book.personnel_entries[id].unit_code == code:
				out += int(__counts(state, id, battle.book.personnel_entries[id]).fit)
	return out

## The captives taken in the battle, and those who changed hands in it: a later defeat changes who
## holds them, not the battle they were taken in.
static func custody_batches(repo: DataRepository, state: GameState, battle_id: int) -> Array[BattleRecord.Custody]:
	var changed: Dictionary[String, Array] = {}   # batch -> the realms that lost it
	for event_id: String in state.force.prisoner_events:
		if not event_id.begins_with("battle_holder:%d:" % battle_id): continue
		var event := state.force.prisoner_events[event_id]
		var realm := ArmySystem.realm_of(repo, event.handover.holder, state) if repo != null else ""
		for id in event.batch_ids:
			if not changed.has(id): changed[id] = []
			if not realm in changed[id]: changed[id].append(realm)
	var out: Array[BattleRecord.Custody] = []
	for batch in state.force.prisoner_batches:
		if Battle.canonical(state, batch.battle_id) != battle_id and not changed.has(batch.id):
			continue
		var custody := BattleRecord.Custody.new()
		custody.read(batch.to_dict())
		custody.previous_holder_realms.assign(changed.get(batch.id, []))
		out.append(custody)
	return out

## The daily journal is saved with the active battle; terminal truth freezes once.
static func _note(battle: Battle, events: Array[BattleNews]) -> void:
	for event in events:
		if event.battle_id == battle.id and not battle.book.report_events.any(event._says_the_same):
			battle.book.report_events.append(event.clone() as BattleNews)

## Only this filtered copy may leave kernel truth in a report; null for a realm that did not fight.
static func for_realm(repo: DataRepository, record: BattleRecord, realm: String) -> KingReport.Told:
	var out := KingReport.Told.new()
	var side := ""
	var own_codes: Array[String] = []
	for unit in record.participants:
		if unit.realm == realm:
			side = unit.side
			own_codes.append(unit.code)
			out.participants.append(unit.clone() as BattleRecord.Participant)
	if side == "":
		return null
	var other := "def" if side == "att" else "att"
	out.battle_id = record.battle_id
	out.start_day = record.start_day
	out.end_day = record.end_day
	out.duration_days = record.duration_days
	out.rounds = record.rounds
	out.quiet = record.quiet
	out.place = record.place.duplicate(true) if record.place is Dictionary else record.place
	__tell_outcome(repo, record, side, other, out.outcome)
	out.personnel.own.read(record.personnel.side(side).to_dict())
	out.personnel.enemy.read(KnownStrength.of_record(repo, record, other))
	if out.participants[0].fled != null:
		out.personnel.own.fled = out.participants.reduce(func(men: int, unit: BattleRecord.Participant) -> int: return men + int(unit.fled), 0)
	for identity: String in record.identities:
		out.identities[identity] = record.identities[identity].side(side).clone() as BattleRecord.Count
	if record.formations.has(side):
		out.formations[side] = record.formations[side].clone() as Battle.Formation
	for arrival in record.reinforcements:
		if arrival.side == side:
			out.reinforcements.append(arrival.clone() as Battle.Arrival)
	for order in record.orders:
		if order.request.side == side:
			out.orders.append(order.clone() as BattleOrder)
	for choice in record.choices:
		if choice.side == side:
			out.events.append(__choice(repo, choice.to_dict()))
	__tactics_seen(record, side, other, out)
	for captive in record.prisoners:
		if captive.holder_code in own_codes or captive.origin_realm == realm:
			out.prisoners.append(captive.clone() as BattleRecord.Captive)
	for gear in record.equipment:
		# Accepted surrendered equipment is seen by its recipients, including captured enemy kit.
		if gear.unit_code in own_codes or not out.prisoners.is_empty():
			out.equipment.append(gear.clone() as BattleRecord.Gear)
	for stores in record.supplies:
		if stores.unit_code in own_codes:
			out.supplies.append(stores.clone() as BattleRecord.Stores)
	for change in record.family_changes:
		out.family_changes.append(change.clone() as BattleRecord.Grief)
	return out


## How it ended, in the words of the realm on `side`. An end that names no winner is told by who kept
## the field (BattleRecord.kept_by); at a town the attackers have won nothing while it stands.
static func __tell_outcome(repo: DataRepository, record: BattleRecord, side: String, other: String,
		out: KingReport.Outcome) -> void:
	if record.outcome != null:
		out.read(record.outcome.to_dict())
		if out.winner == "" and (out.town == "" or record.kept_by() == "def"):
			out.winner = record.kept_by()
		var words: Variant = __end_words(record, side)
		if words != null:
			out.reason = words
	out.winner_label = Msg.make("battle.report.our_side") if out.winner == side else Msg.make("battle.report.their_side") \
		if out.winner == other else Msg.make("battle.report.neither_side")
	out.town_label = repo.burg_label(out.town)


static func __choice(repo: DataRepository, row: Dictionary) -> KingReport.Choice:
	var out := KingReport.Choice.new()
	out.event_id = String(row.event_id)
	out.title = StorySource.title_of(repo, out.event_id, Msg.make("battle.report.event"))
	out.day = int(row.get("day", 0))
	out.selected = String(row.get("selected", ""))
	out.choice = BattleEvents.choice_label(repo, out.event_id, out.selected)
	var receipt: Dictionary = row.get("receipt", {})
	if not receipt.is_empty():
		out.receipt = BattleEvent.Receipt.new()
		out.receipt.read(receipt)
	return out


## What `side` saw of the foe's tactics, nothing when no round was fought: each once, and the
## commander's word beside the truth.
static func __tactics_seen(record: BattleRecord, side: String, other: String, out: KingReport.Told) -> void:
	if record.rounds == 0:
		return
	var used := {}
	var names := {}
	for unit in record.participants:
		if unit.side == other:
			if unit.tactic != "":
				used[unit.code] = unit.tactic
		else:
			names[unit.commander_id] = unit.commander
	if used.is_empty():
		return
	var seen := {}
	for code: String in used:
		seen[used[code]] = true
	out.foe_tactics.assign(seen.keys())
	var hint := record.hint
	if hint != null and used.has(hint.unit):
		out.hint = KingReport.Hint.new()
		out.hint.name = names.get(hint.by, Msg.make("battle.report.field_officers"))
		out.hint.tactic = hint.tactic
		out.hint.did = String(used[hint.unit])


## How a battle ended, in words for the realm on `side`: which side left the field, where one did, else
## BattleSystem._ENDS; null for a code with none.
static func __end_words(record: BattleRecord, side: String) -> Variant:
	var why := record.outcome.why
	if why in ["emptied", "withdrawn"]:
		var stood: Array = [record.outcome.winner] if record.outcome.winner != "" else Battle.SIDES.filter(func(one: String) -> bool:
			return record.participants.any(func(unit: BattleRecord.Participant) -> bool: return unit.side == one and unit.stayed()))
		if stood.size() == 1:
			return Msg.make("battle.report.end." + ("foe_" if stood[0] == side else "own_")
				+ ("unfought" if record.rounds == 0 else why))
	return Msg.make(String(BattleSystem._ENDS[why])) if BattleSystem._ENDS.has(why) else null
