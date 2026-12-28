class_name BattleStruggle
extends RefCounted
## Which battles are one struggle, which of them stop the clock as they begin, and what each is called.
## A struggle is a chain of the crown's battles with the same foe, each no farther than
## `battle_struggle_km` from one before it and begun no more than `battle_struggle_days` after that one
## ended. It is worked out from the battles under way and the records of those that are over; nothing is saved.


## One battle of a struggle, under way or over.
class __Fight:
	var id := 0
	var at := Vector2i.ZERO
	var town := ""
	var start_day := 0
	var end_day := 0   ## today's for one under way
	var units: Array = []   ## BattleRecord.UnitEntry: who came to it


## Whether `battle`, just begun, stops the clock and opens its window: the first contact of its struggle,
## a battle the king is at, or one whose `odds` are bad for the crown (SiegeStorm.crown_odds). The king
## hears of any other by its letter alone. False for a battle with none of the crown's in it.
static func stops_the_clock(repo: DataRepository, state: GameState, battle: Battle, odds: int) -> bool:
	if not (battle.att.units + battle.def.units).any(func(code: String) -> bool: return state.regiments.has(code)):
		return false
	return __before(repo, state, battle).is_empty() or KingSystem.attends(repo, state, battle) \
		or odds <= int(repo.bal("battle_stop_odds_permille"))


## The crown's share of the two sides' power in `battle`, per mille, as its commander sees it: each foe
## counts for the men he is seen to have (KnownStrength), not for those he has.
static func crown_odds(repo: DataRepository, state: GameState, battle: Battle) -> int:
	var side := BattleParley.crown_side(state, battle)
	var mine: Array = battle.side(side).units
	var foes: Array = battle.side("def" if side == "att" else "att").units
	var stance := func(code: String) -> String: return BattleSystem.stance_of(state, code)
	var theirs := 0
	for code: String in foes:
		var men := Sight.men_of(repo, state, code)
		if men > 0:
			@warning_ignore("integer_division")  # whole power
			theirs += BattleRounds.side_power(repo, state, [code], stance, side == "def", mine) \
				* KnownStrength.of(repo, state, battle, code).men / men
	return BattleRounds.odds_permille(BattleRounds.side_power(repo, state, mine, stance, side == "att", foes), theirs)


## What `battle` is called, a message: its place, and which fight there it is when its struggle had one at a
## place of that name before it. A battle merged into another counts, so the number stands while it is fought.
static func name_of(repo: DataRepository, state: GameState, battle: Battle) -> Variant:
	var place: Variant = MapManors.field_label(repo, state, battle.town, battle.at())
	var before := __before(repo, state, battle).filter(func(fight: __Fight) -> bool:
		return MapManors.field_label(repo, state, fight.town, fight.at) == place).size()
	return place if before == 0 else Msg.make("battle.name.again", {"place": place, "nth": before + 1})


## The name of the battle `id`, under way or over; `missing` when neither is left or its record has none.
static func name_of_id(repo: DataRepository, state: GameState, id: int, missing: Variant = "") -> Variant:
	var battle := Battle.by_id(state, id)
	if battle != null:
		return name_of(repo, state, battle)
	var record: BattleRecord = state.battle_records.get(str(Battle.canonical(state, id)))
	return record.place if record != null and not Msg.is_blank(record.place) else missing


## The battles of `battle`'s struggle that began before it.
static func __before(repo: DataRepository, state: GameState, battle: Battle) -> Array[__Fight]:
	var chain: Array[__Fight] = [__under_way(state, battle.id, battle.at(), battle.town, battle.start_day, battle)]
	var earlier := __fights(state).filter(func(fight: __Fight) -> bool: return fight.id < battle.id)
	earlier.sort_custom(func(a: __Fight, b: __Fight) -> bool: return a.id > b.id)
	var reach := int(repo.bal("battle_struggle_km")) * 1000
	var days := int(repo.bal("battle_struggle_days"))
	var crown := repo.resolve_realm("player_realm")
	for fight: __Fight in earlier:
		if chain.any(func(later: __Fight) -> bool:
				return later.start_day - fight.end_day <= days and MapCoords.within_m(later.at, fight.at, reach) \
					and __same_foe(later, fight, crown)):
			chain.append(fight)
	return chain.slice(1)


## Every battle that has a place, those merged into another among them.
static func __fights(state: GameState) -> Array[__Fight]:
	var out: Array[__Fight] = []
	for battle: Battle in state.battles:
		if battle.spot == null:
			continue
		out.append(__under_way(state, battle.id, battle.at(), battle.town, battle.start_day, battle))
		for key: String in battle.sources:
			var source := battle.sources[key]
			if source.spot != null:
				out.append(__under_way(state, int(key), source.spot.at(), "", source.start_day, battle))
	for record: BattleRecord in state.battle_records.values():
		if record.place_x_m == null:
			continue
		var fight := __Fight.new()
		fight.id = record.battle_id
		fight.at = Vector2i(int(record.place_x_m), int(record.place_y_m))
		fight.town = record.town
		fight.start_day = record.start_day
		fight.end_day = record.end_day
		fight.units = record.participants
		out.append(fight)
	return out


static func __under_way(state: GameState, id: int, at: Vector2i, town: String, start_day: int, battle: Battle) -> __Fight:
	var fight := __Fight.new()
	fight.id = id
	fight.at = at
	fight.town = town
	fight.start_day = start_day
	fight.end_day = state.absolute_day()
	fight.units = battle.book.unit_entries.values()
	return fight


## Whether the crown met one realm's men in both.
static func __same_foe(a: __Fight, b: __Fight, crown: String) -> bool:
	var realms := a.units.map(func(unit: BattleRecord.UnitEntry) -> String: return unit.realm)
	return b.units.any(func(unit: BattleRecord.UnitEntry) -> bool: return unit.realm != crown and unit.realm in realms)
