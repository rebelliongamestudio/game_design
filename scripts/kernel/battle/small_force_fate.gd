class_name SmallForceFate
extends RefCounted
## What the choice of a small force (SmallForce) does: the night raid and the break-out on the day they
## are chosen, the death of those sworn to stand, and what a field held brings. A draw is one of the
## kernel's dice. Each is a line of the battle's day (`kind` KIND) with what it moved, for its report.

const KIND := "small_force"
## A battle's end by a break-out, by whether it came off (BattleSystem.ENDS).
const BROKE_OUT := "broke_out"
const WIPED_OUT := "wiped_out"


## The crown's side in `battle` takes `choice`, one it may take: every unit of it is told so, and what
## happens at once does. Returns the day's lines; a break-out ends the battle, by either way.
static func take(repo: DataRepository, state: GameState, battle: Battle, choice: String) -> Array:
	var crown := BattleParley.crown_side(state, battle)
	var chance := SmallForce.chance_permille(repo, state, battle, choice)
	if battle.conduct.tactics == null:
		battle.conduct.tactics = {}
	for code in battle.side(crown).units:
		if state.regiments.has(code):
			battle.conduct.tactics[code] = choice
	if choice == SmallForce.LAST_STAND:
		__turn_back(state, battle, crown)
	var won := chance < 0 or state.rng.randi_range(0, 999) < chance
	var line := __line(state, battle, choice, won)
	var events: Array = [line]
	if choice == SmallForce.NIGHT_RAID:
		__raid(repo, state, battle, won, line["effects"])
	if choice != SmallForce.BREAK_OUT:
		BattleReport.note(battle, events)
		return events
	for side: String in Battle.SIDES:
		for code in battle.side(side).units:
			BattleReport.enroll(state, battle, code, side)
	if won:
		__get_away(repo, state, battle, crown, line["effects"])
	else:
		__wipe_out(repo, state, battle, crown)
	var there := battle.att.units + battle.def.units
	BattleSystem.close(repo, state, battle, BROKE_OUT if won else WIPED_OUT, events, [], BattleParley.other_side(crown))
	state.battles = state.battles.filter(func(b: Battle) -> bool: return b.id != battle.id)
	ArmyGround.open_out(repo, state, there)
	return events


## `code`, sworn to stand, has no fit man left: its wounded die with the others, and nobody is taken.
static func fall(repo: DataRepository, state: GameState, battle: Battle, code: String) -> void:
	var reason := Msg.make("battle.reason.last_stand_fell")
	var id := "%s:%d:%d:%s" % [KIND, battle.id, state.absolute_day(), code]
	__send_story_people_away(repo, state, id, code)
	__kill(repo, state, battle, id, __all(state, [code]), reason, SmallForce.LAST_STAND)


## The end of `battle`, whose `end` is the day's line of it: what a small force that won it, or kept the field
## when the enemy drew off, has of it, as another line; [] when none did.
static func settle_end(repo: DataRepository, state: GameState, battle: Battle, end: Dictionary) -> Array:
	var winner := String(end["winner"])
	if winner == "":
		winner = BattleRecord.side_that_kept(battle.rounds, "", end["why"] == "withdrawn", BattleRecord.sides_that_stood(end))
	if winner == "":
		return []
	var won_by := ""
	var stood: Array[String] = []
	for code in battle.side(winner).units:
		var choice := BattleTacticUse.of(battle, code)
		if state.regiments.has(code) and choice in [SmallForce.NIGHT_RAID, SmallForce.LAST_STAND]:
			won_by = choice
			stood.append(code)
	if won_by == "":
		return []
	var reason := Msg.make("battle.reason.night_raid_held" if won_by == SmallForce.NIGHT_RAID else "battle.reason.last_stand_held")
	var line := __line(state, battle, won_by, true)
	line["crown_side"] = winner
	line["held"] = true
	var leader := battle.side(winner).commander
	if state.characters.get(leader) is Character:
		var prestige := int(repo.bal(won_by + "_prestige"))
		(state.characters[leader] as Character).change_attribute("prestige", prestige, reason, state.tick)
		line["effects"].append({"kind": "prestige", "who": leader, "delta": prestige, "reason": reason})
	if won_by == SmallForce.LAST_STAND:
		for code in stood:
			var entry := Regiment.edit_of(state, code)
			var before := entry.training
			entry.training = clampi(before + int(repo.bal("last_stand_training")), 0, 100)
			line["effects"].append({"kind": "training", "who": code, "delta": entry.training - before, "reason": reason})
	return [line]


## Who swears to stand stays: whoever had an order to leave or was on his way out turns back.
static func __turn_back(state: GameState, battle: Battle, crown: String) -> void:
	var reason := Msg.make("battle.tactic.refused.sworn")
	if BattleOrders.kind(battle, crown) == "retreat":
		battle.side(crown).order = Battle.Order.new("hold", reason)
	for code in __crown_units(state, battle, crown):
		BattleTaskSystem.clear(state, code, reason)
		BattleRetreat.stop_withdrawal(state, code)


static func __line(state: GameState, battle: Battle, choice: String, won: bool) -> Dictionary:
	return {"kind": KIND, "battle_id": battle.id, "crown_side": BattleParley.crown_side(state, battle),
		"choice": choice, "won": won, "held": false, "effects": [], "att": battle.att.codes(), "def": battle.def.codes(),
		"town": battle.town, "place_x_m": battle.at().x, "place_y_m": battle.at().y}


## A raid that comes off costs the enemy heart and his first rounds; one that does not costs us ours.
static func __raid(repo: DataRepository, state: GameState, battle: Battle, won: bool, effects: Array) -> void:
	var crown := BattleParley.crown_side(state, battle)
	var hurt := battle.side(BattleParley.other_side(crown) if won else crown).codes()
	var way := "won" if won else "failed"
	var reason := Msg.make("battle.reason.night_raid_won" if won else "battle.reason.night_raid_failed")
	BattleParley.move_morale(state, hurt, -int(repo.bal("night_raid_%s_morale" % way)), reason, effects)
	for code: String in hurt:
		var modifier := Battle.Modifier.new()
		modifier.token = "%s:%d:%d" % [KIND, battle.id, state.absolute_day()]
		modifier.unit = code
		# the first round is fought on the day the lines close; a later one moves the day (hold_raid)
		modifier.until_day = state.absolute_day() + int(repo.bal("battle_standoff_days")) + int(repo.bal("night_raid_%s_rounds" % way)) - 1
		modifier.permille = int(repo.bal("night_raid_%s_permille" % way))
		modifier.reason = reason
		battle.happenings.event_modifiers.append(modifier)


## Today's round of `battle` is about to be fought: what a night raid did lasts for its number of rounds,
## however long the lines waited for a unit that came late.
static func hold_raid(repo: DataRepository, state: GameState, battle: Battle) -> void:
	for modifier in battle.happenings.event_modifiers:
		if modifier.token.begins_with(KIND + ":"):
			var way := "failed" if state.regiments.has(modifier.unit) else "won"
			modifier.until_day = state.absolute_day() + int(repo.bal("night_raid_%s_rounds" % way)) - battle.rounds - 1


## The force is through: it leaves men and stores behind and makes for its nearest town.
static func __get_away(repo: DataRepository, state: GameState, battle: Battle, crown: String, effects: Array) -> void:
	var reason := Msg.make("battle.reason.broke_out")
	var codes := __crown_units(state, battle, crown)
	var fits := codes.map(func(code: String) -> int: return MilitaryRoster.fit(state, code))
	var total: int = fits.reduce(func(sum: int, fit: int) -> int: return sum + fit, 0)
	@warning_ignore("integer_division")
	var lost := MilitaryRoster.apportion(fits, total * int(repo.bal("break_out_men_lost_permille")) / 1000)
	var orders: Array[MenMove.OfUnit] = []
	for i: int in codes.size():
		if int(lost[i]) > 0:
			orders.append(MenMove.OfUnit.new(codes[i], "fit", "dead", int(lost[i])))
	__kill(repo, state, battle, "%s:%d:%d" % [KIND, battle.id, state.absolute_day()], orders, reason, SmallForce.BREAK_OUT)
	for code in codes:
		var entry := Regiment.edit_of(state, code)
		@warning_ignore("integer_division")
		var left_behind := entry.supplies * int(repo.bal("break_out_supplies_lost_permille")) / 1000
		entry.supplies -= left_behind
		effects.append({"kind": "supplies", "who": code, "delta": -left_behind, "reason": reason})
		BattleRetreat.fall_back(repo, state, code, battle)
		BattleBreak.let_go(repo, state, code, battle.side(BattleParley.other_side(crown)).codes())


## The force is caught as it goes, and nobody gets away: where the enemy gives quarter some fall and
## the rest are his prisoners, else all of them die.
static func __wipe_out(repo: DataRepository, state: GameState, battle: Battle, crown: String) -> void:
	var reason := Msg.make("battle.reason.break_out_failed")
	var id := "%s:%d:%d" % [KIND, battle.id, state.absolute_day()]
	var codes := __crown_units(state, battle, crown)
	var captor := PrisonerSystem.nearest(repo, state, codes[0], battle.side(BattleParley.other_side(crown)).codes().filter(
		func(code: String) -> bool: return MilitaryRoster.fit(state, code) > 0))
	for code in codes:
		__send_story_people_away(repo, state, id, code)
	var quarter: bool = not captor.is_empty() and CampLaws.received(repo, state, "quarter", captor[0]).value == "give"
	if quarter:
		var orders: Array[MenMove.OfUnit] = []
		for code in codes:
			@warning_ignore("integer_division")
			var fell := MilitaryRoster.fit(state, code) * int(repo.bal("break_out_failed_dead_permille")) / 1000
			if fell > 0:
				orders.append(MenMove.OfUnit.new(code, "fit", "dead", fell))
		__kill(repo, state, battle, id, orders, reason, SmallForce.BREAK_OUT)
		quarter = __take_prisoners(repo, state, battle, id, codes, captor[0], reason)
	if not quarter:
		__kill(repo, state, battle, id + ":no_quarter", __all(state, codes), reason, SmallForce.BREAK_OUT)
	for code in codes:
		PrisonerSystem.holder_defeated(repo, state, code, captor, "%s:%s:held" % [id, code])


## Everybody of `codes` still alive is the captive of `captor`. Whether they were taken.
static func __take_prisoners(repo: DataRepository, state: GameState, battle: Battle, id: String, codes: Array[String],
		captor: String, reason: Dictionary) -> bool:
	var moves: Array[MenMove.OfCohort] = []
	for code in codes:
		for cohort_id: String in UnitRoster.cohort_ids_of(state, code):
			var cohort: MilitaryCohort = state.military_cohorts[cohort_id]
			for from: String in ["fit", "wounded"]:
				if cohort.stage == "active" and cohort.count_of(from) > 0:
					moves.append(MenMove.OfCohort.new(cohort_id, from, "captured_current", cohort.count_of(from)))
	return moves.is_empty() or PrisonerSystem.capture(repo, state,
		PrisonerSystem.Capture.new(id + ":capture", battle.id, {captor: 1}, moves, reason)).is_ok()


## Somebody the story still needs neither falls with a force that is lost to the last man nor is taken:
## they get away, out of the war (StoryPeople), as from any capture.
static func __send_story_people_away(repo: DataRepository, state: GameState, id: String, code: String) -> void:
	for cohort_id: String in UnitRoster.cohort_ids_of(state, code):
		var cohort: MilitaryCohort = state.military_cohorts[cohort_id]
		if cohort.person_id == "" or not StoryPeople.needed(repo, state, cohort.person_id):
			continue
		for from: String in ["fit", "wounded"]:
			if state.military_cohorts[cohort_id].count_of(from) > 0:
				MilitaryRoster.transition(repo, state, "%s:%s:%s" % [id, cohort.person_id, from],
					[MenMove.OfCohort.new(cohort_id, from, "released", 1)], Msg.make("army.personnel.got_away", {"character": cohort.person_id}))


## Every living man of `codes`, to die.
static func __all(state: GameState, codes: Array[String]) -> Array[MenMove.OfUnit]:
	var out: Array[MenMove.OfUnit] = []
	for code in codes:
		var fit := MilitaryRoster.fit(state, code)
		var wounded := MilitaryRoster.living(state, code) - fit
		if fit > 0:
			out.append(MenMove.OfUnit.new(code, "fit", "dead", fit))
		if wounded > 0:
			out.append(MenMove.OfUnit.new(code, "wounded", "dead", wounded))
	return out


## The men of `orders` die, and their houses mourn them, as in a round.
static func __kill(repo: DataRepository, state: GameState, battle: Battle, id: String, orders: Array[MenMove.OfUnit], reason: Dictionary, choice: String) -> void:
	if orders.is_empty() or not MilitaryRoster.transfer_units(repo, state, id, orders, reason).is_ok():
		return
	var charged := FamilyLosses.consume(repo, state, id, state.military_events[id].moves,
		{"place": MapManors.field_label(repo, state, battle.town, battle.at()), "order": Msg.make("battle.tactic.name." + choice)})
	if charged.is_ok() and not battle.book.family_loss_ids.has(id):
		battle.book.family_loss_ids.append(id)
		battle.book.family_changes.append_array(charged.rows)


static func __crown_units(state: GameState, battle: Battle, crown: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(battle.side(crown).units.filter(func(code: String) -> bool: return state.regiments.has(code)))
	out.sort()
	return out
