extends RefCounted
## Fixture mutations go through the same source-preserving personnel writer.

static func count(state: GameState, code: String, status: String) -> int:
	var total := 0
	for id: String in UnitRoster.cohort_ids_of(state, code):
		total += state.force.military_cohorts[id].count_of(status)
	return total

static func move(repo: DataRepository, state: GameState, code: String, from: String, to: String, count_value: int, token: String) -> Answer:
	if count_value == 0:
		return Answer.new()
	return MilitaryRoster.transfer_units(repo, state, token, [MenMove.OfUnit.new(code, from, to, count_value)], "Personnel fixture: " + token)

static func enlist(repo: DataRepository, state: GameState, code: String, people: int, token: String) -> Answer:
	var unit: Unit = state.force.army_roster[code]
	return MilitaryRoster.mobilize(repo, state, token, [MilitaryCohort.of(token + ":cohort", code, unit.province_code, "rural_population",
			"commoner", people)], "Personnel fixture: " + token)
