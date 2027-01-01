class_name BattleReports
extends RefCounted
## The battles' reports the king has had (LettersData.battle_reports), and what he knows of his units by them: whoever
## stands outside the letters asks here.


## The king hears of a battle's day (BattleLetters): one report a day of a battle, the first that comes. It stays as it
## was written.
static func _receive(state: GameState, payload: KingReport) -> void:
	var key := "%d:%d" % [payload.battle_id, payload.day]
	if state.letters.battle_reports.any(func(prior: KingReport) -> bool: return prior.key == key):
		return
	var received := payload.clone() as KingReport
	received.key = key
	received.received_day = state.absolute_day()
	received.keep("received_day")
	state.letters.receive_report(received)
	BattleEvents.note_received(state, payload.event_tokens)


## Those he has had, the newest last.
static func received(state: GameState) -> Array[KingReport]:
	return state.letters.battle_reports


## Whether one that tells how battle `id` went has come.
static func __has_come(state: GameState, id: int) -> bool:
	return state.letters.battle_reports.any(func(report: KingReport) -> bool:
		return report.details != null and report.details.battle_id == id)


## Shared by the map's regiment card and the military panel: remote live losses are private, but in DEV MODE.
static func awaits_report(repo: DataRepository, state: GameState, code: String) -> bool:
	return not DevMode.on and word_is_on_its_way(repo, state, code)


## Whether the king has yet to hear how `code`'s last battle went.
static func word_is_on_its_way(repo: DataRepository, state: GameState, code: String) -> bool:
	if state == null or local_unit(state, code): return false
	for battle: Battle in Battle.all(state):
		for side: String in Battle.SIDES:
			if code in battle.side(side).units: return true
	for record in BattleRecord.all(state):
		var involved := false
		for row in record.participants:
			if row.code == code: involved = true
		if not involved: continue
		if not __has_come(state, record.battle_id): return true
	return false


## What the king knows of `code`: how it stands, or, while its report has not come, the last
## reading he has of it; null for none.
static func known_unit(repo: DataRepository, state: GameState, code: String) -> KingReport.UnitReading:
	var entry := Units.record_or_start(repo, state, code)
	if not awaits_report(repo, state, code):
		var now := KingReport.UnitReading.new()
		now.fit = MilitaryRoster.fit(state, code)
		now.wounded = MilitaryRoster.living(state, code) - now.fit
		now.morale = entry.morale if entry != null else 0
		now.supplies = entry.supplies if entry != null else 0
		now.day = state.absolute_day()
		return now
	var known: KingReport.UnitReading = null
	for report in state.letters.battle_reports:
		var reading: KingReport.UnitReading = report.unit_readings.get(code)
		if reading != null and (known == null or reading.day > known.day):
			known = reading.clone() as KingReport.UnitReading
	return known


## Whether `code` is seen as it stands, with no report to wait for: it is the crown's and in a battle.
static func local_unit(state: GameState, code: String) -> bool:
	return CourierSystem.needs_none(state, code)


## The men the map draws `code` with in no battle: a foe's as in one, in the seers' whole steps; an
## own unit's fit men, or, while word of its last battle is still on the road, what the king last
## heard. 0 for one with no fit man, who is not drawn.
static func men_drawn(repo: DataRepository, state: GameState, code: String) -> int:
	var fit := ArmySystem.fit_count(repo, state, code)
	if fit == 0 or DevMode.on:
		return fit
	if Units.is_foe(state, code):
		return KnownStrength.of_a_foe(repo, state, code)
	if not awaits_report(repo, state, code):
		return fit
	var known := known_unit(repo, state, code)
	if known != null:
		return known.fit
	var last: BattleRecord = null
	for record in BattleRecord.all(state):
		if record.participants.any(func(unit: Variant) -> bool: return unit.code == code) \
				and (last == null or record.battle_id > last.battle_id):
			last = record
	var came := KnownStrength.fit_as_it_came(last, code) if last != null else 0
	return came if came > 0 else fit


## Copied observations travel with a report. Reading an own holder is not delivery.
static func custody_observations(repo: DataRepository, state: GameState, realm: String,
		battle_id := -1) -> Array[KingReport.CustodyReading]:
	var out: Array[KingReport.CustodyReading] = []
	var batches: Array[PrisonerBatch] = []
	var observed_day := state.absolute_day()
	if battle_id < 0:
		batches.assign(state.force.prisoner_batches)
	else:
		var told: Array[BattleRecord.Custody] = []
		var record := BattleRecord.find(state, battle_id)
		if record != null and record.holds("custody"):
			told = record.custody
			observed_day = record.end_day
		else:
			told = BattleReport.custody_batches(repo, state, battle_id)
		batches.assign(told)
	batches.sort_custom(func(a: PrisonerBatch, b: PrisonerBatch) -> bool: return a.id < b.id)
	for batch in batches:
		var holder := batch.holder_code
		var holder_realm := Units.realm_of(repo, holder, state) if holder != "" else ""
		var told_of := batch as BattleRecord.Custody
		if holder_realm != realm and batch.origin_realm != realm and not (told_of != null and realm in told_of.previous_holder_realms):
			continue
		var reading := KingReport.CustodyReading.new()
		reading.id = batch.id
		reading.holder_code = holder
		reading.holder_label = Units.label_of(repo, holder, state, holder) if holder != "" else Msg.make("battle.prisoner.released")
		reading.holder_realm = holder_realm
		reading.holder_realm_label = repo.realm_named(holder_realm) if holder_realm != "" else ""
		reading.captor_code = batch.captor_code
		reading.origin_realm = batch.origin_realm
		reading.origin_label = repo.realm_named(batch.origin_realm)
		reading.count = batch.held()
		reading.commoners = batch.commoners
		reading.nobles = batch.nobles
		reading.wounded_count = batch.wounded_subset
		for person in batch.named_ids:
			var character: Character = state.people.characters.get(person) as Character
			if person == "you" or (character != null and character.category == "player"): continue
			var named := BattleRecord.Named.new()
			named.id = person
			named.name = Msg.person(person)
			reading.named.append(named)
		reading.battle_id = batch.battle_id
		reading.historical_count = batch.initial_count
		reading.released_count = batch.released_count
		reading.observed_day = observed_day
		reading.reason = batch.reason
		out.append(reading)
	return out
