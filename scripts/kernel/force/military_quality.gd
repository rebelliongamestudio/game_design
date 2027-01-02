class_name MilitaryQuality
extends RefCounted

const _COMMONER := "commoner"
const _NOBLE := "noble"

## What a unit's men are worth by who they are: the fit fight, the living eat and are paid.
class Reading:
	var commoners_fit := 0
	var nobles_fit := 0
	var commoners_wounded := 0
	var nobles_wounded := 0
	var power_permille := 0
	var discipline_permille := 0
	var supply_milli := 0      ## thousandths of a head to feed
	var wage_milli := 0        ## a month's field wage, thousandths of a gold
	var monthly_wages := 0     ## the same in whole gold


## Identity advantages come only from active, fit people. The wounded still
## draw food and wages; captives, dead and released personnel draw neither.
static func profile(repo: DataRepository, state: GameState, code: String) -> Reading:
	var fit: Dictionary[String, int] = {_COMMONER: 0, _NOBLE: 0}
	var wounded: Dictionary[String, int] = {_COMMONER: 0, _NOBLE: 0}
	if state != null:
		for id: String in UnitRoster.cohort_ids_of(state, code):
			var cohort: MilitaryCohort = state.force.military_cohorts.get(id)
			if cohort == null or cohort.stage != "active" or cohort.unit_code != code or not fit.has(cohort.identity):
				continue
			fit[cohort.identity] += cohort.fit
			wounded[cohort.identity] += cohort.wounded
	return from_counts(repo, fit[_COMMONER], fit[_NOBLE], wounded[_COMMONER], wounded[_NOBLE])

## The supply weight of a unit's living, thousandths of a head: `profile`'s `_supply_milli` alone, asked for every
## regiment many times a day.
static func _supply_milli(repo: DataRepository, state: GameState, code: String) -> int:
	var out := 0
	for id: String in UnitRoster.cohort_ids_of(state, code):
		var cohort: MilitaryCohort = state.force.military_cohorts.get(id)
		if cohort != null and cohort.stage == "active" and cohort.unit_code == code and cohort.identity in [_COMMONER, _NOBLE]:
			out += (cohort.fit + cohort.wounded) * repo.noble_quality[cohort.identity].supply_permille
	return out

## The morale at or under which a unit breaks in a battle: battle_break_morale, and what the development of
## its realm makes of it.
static func break_morale(repo: DataRepository, state: GameState, code: String) -> int:
	return break_morale_at(repo, DevelopmentSystem.total(repo, state, Units.realm_of(repo, code, state), "break_morale"))


## The same for a realm whose development moves it by so many points.
static func break_morale_at(repo: DataRepository, more: int) -> int:
	return maxi(int(repo.bal("battle_break_morale")) + more, 0)


## Pure recruitment preview and the same arithmetic used by live rosters.
static func from_counts(repo: DataRepository, commoner_fit: int, noble_fit: int,
		commoner_wounded: int = 0, noble_wounded: int = 0) -> Reading:
	var out := Reading.new()
	out.commoners_fit = commoner_fit
	out.nobles_fit = noble_fit
	out.commoners_wounded = commoner_wounded
	out.nobles_wounded = noble_wounded
	var power_milli := 0
	var discipline_milli := 0
	for identity: String in [_COMMONER, _NOBLE]:
		var row := repo.noble_quality[identity]
		var fit := commoner_fit if identity == _COMMONER else noble_fit
		var living := fit + (commoner_wounded if identity == _COMMONER else noble_wounded)
		power_milli += fit * row.power_permille
		discipline_milli += fit * row.discipline_permille
		out.supply_milli += living * row.supply_permille
		out.wage_milli += living * row.wage_per_1000_per_month
	var total_fit := commoner_fit + noble_fit
	if total_fit > 0:
		@warning_ignore("integer_division")
		out.power_permille = power_milli / total_fit
		@warning_ignore("integer_division")
		out.discipline_permille = discipline_milli / total_fit
	@warning_ignore("integer_division")
	out.monthly_wages = out.wage_milli / 1000
	return out


## Whether `code`'s morale is too low to stand in a battle: it breaks on the day it is in one.
static func worn(repo: DataRepository, state: GameState, code: String) -> bool:
	var r := Units.record(state, code)
	return (r.morale if r != null else 0) <= break_morale(repo, state, code)
