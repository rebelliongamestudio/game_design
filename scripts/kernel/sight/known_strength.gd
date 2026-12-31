class_name KnownStrength
extends RefCounted
## What the crown knows of a unit's strength in a battle: the one number its block and its bar on
## the map are both drawn from, so counting the men drawn never tells more than the bar. And, once the
## battle is over, what its report may tell of the foe's numbers.


class Reading:
	var men := 0  ## the men it has: an own unit's fit men, a foe's as the crown reckons them
	var brought := 0  ## the men it brought to the battle, reckoned the same way
	var estimate := false  ## a foe's: a step count, never a head count
	var shaken := false  ## an own unit close to breaking


## `code`'s strength in `battle`. A foe's is the seers' estimate (Sight.about) in whole steps; an own
## unit's is what it has.
static func of(repo: DataRepository, state: GameState, battle: Battle, code: String) -> Reading:
	var out := Reading.new()
	if Units.is_foe(state, code) and not DevMode.on:
		var came := __brought(battle.book.personnel_entries, code, ["fit", "wounded"])
		out.estimate = true
		out.men = __stepped(repo, Sight.men_of(repo, state, code))
		out.brought = maxi(out.men, __stepped(repo, came))
		return out
	out.brought = __brought(battle.book.personnel_entries, code, ["fit"])
	out.men = ArmySystem.fit_count(repo, state, code)
	out.brought = maxi(out.men, out.brought)
	var record := Units.record_or_start(repo, state, code)
	var morale := record.morale if record != null else 0
	out.shaken = morale <= MilitaryQuality.break_morale(repo, state, code) + int(repo.bal("battle_shaken_margin"))
	return out


## The men of a foe in no battle, as the seers reckon them.
static func of_a_foe(repo: DataRepository, state: GameState, code: String) -> int:
	return __stepped(repo, Sight.men_of(repo, state, code))


## The fit men `code` came to the battle of `record` with; 0 for one that was not in it.
static func fit_as_it_came(record: BattleRecord, code: String) -> int:
	return __brought(record.entries, code, ["fit"])


## What the crown knows of the foe on `side` once a battle is over, out of its record
## (BattleReport._close_book): what he brought and how many fled, unit by unit in the same whole steps as
## his bar; the dead and the wounded as our men count them on the field, a span; the captured as they
## are, for the crown holds them. A record that does not say who fled leaves `fled` null.
static func of_record(repo: DataRepository, record: BattleRecord, side: String) -> KingReport.Foe:
	var foe := record.personnel.side(side)
	var out := KingReport.Foe.new()
	out.dead = fallen(repo, foe.dead)
	out.wounded = fallen(repo, foe.wounded)
	out.captured = foe.captured
	for unit in record.participants:
		if unit.side == side:
			out.brought += __stepped(repo, __brought(record.entries, unit.code, ["fit", "wounded"]))
			if unit.fled != null:
				out.fled = int(out.fled if out.fled != null else 0) + __stepped(repo, int(unit.fled))
	return out


## `men` of the foe who fell, dead or wounded, as our own men count them on the field.
static func fallen(repo: DataRepository, men: int) -> KingReport.Bounds:
	var span := SpySystem._estimate(repo, men, int(repo.bal("battle_foe_estimate_quality")), 0,
		SpySystem._fact_of(repo, "foe_losses").round_to)
	return KingReport.Bounds.new(int(span[0]), int(span[1]))


## The men of `code` in these `states` when it came to the battle with these `entries` (BattleReport._enroll).
static func __brought(entries: Dictionary[String, BattleRecord.PersonnelEntry], code: String,
		states: Array[String]) -> int:
	var out := 0
	for entry: BattleRecord.PersonnelEntry in entries.values():
		if entry.unit_code == code:
			for state: String in states:
				out += int(entry.counts[state])
	return out


## `men` as the crown reckons a foe it sees, to the nearest of the steps a full unit is counted in;
## never under one step for a unit with men.
@warning_ignore("integer_division")  # whole men
static func __stepped(repo: DataRepository, men: int) -> int:
	if men <= 0:
		return 0
	var full := int(repo.bal("battle_unit_full_men"))
	var steps := int(repo.bal("battle_foe_strength_steps"))
	var about := Sight.about(repo, men, int(repo.bal("player_sight_estimate_quality")), 0)
	return clampi((about * steps + full / 2) / full, 1, steps) * full / steps
