class_name BattleStrength
extends RefCounted

const __CATEGORIES: Array[String] = ["training", "morale", "discipline", "supply", "formation_terrain", "contact", "action"]

## One thing that makes a unit stronger or weaker in a battle, per mille of its strength, and why. A `source` counts once.
class Factor:
	var category := ""
	var source := ""
	var permille := 1000
	var reason: Variant = ""

	func _init(p_category: String, p_source: String, p_permille: int, p_reason: Variant) -> void:
		category = p_category
		source = p_source
		permille = p_permille
		reason = p_reason


## A unit's strength: `base` before its factors, `power` after them, and the factors in the order they count.
class Strength:
	extends Answer
	var base := 0
	var power := 0
	var factors: Array[Factor] = []


## Add deviations within a category, each category held between `lower` and `upper` per mille, before one clamp and
## one whole-power truncation.
static func _combine(base: int, factors: Array[Factor], lower: int, upper: int) -> Strength:
	if base < 0:
		return __refused(Msg.diag("battle_strength.battle_strength_base_cannot_negative"))
	if lower < 0 or upper < lower:
		return __refused(Msg.diag("battle_strength.battle_strength_bounds_invalid"))
	var out := Strength.new()
	out.base = base
	out.power = base
	out.factors.assign(factors)
	var seen: Dictionary[String, bool] = {}
	var of_category: Dictionary[String, int] = {}
	for factor in factors:
		if factor.source.strip_edges().is_empty() or seen.has(factor.source):
			return __refused(Msg.diag("battle_strength.battle_strength_source_empty_repeated", {"detail": factor.source}))
		if not __CATEGORIES.has(factor.category) or Msg.is_blank(factor.reason):
			return __refused(Msg.diag("battle_strength.battle_strength_needs_known_category", {"detail": factor.source}))
		of_category[factor.category] = of_category.get(factor.category, 1000) + factor.permille - 1000
		seen[factor.source] = true
	out.factors.sort_custom(func(a: Factor, b: Factor) -> bool:
		var left := __CATEGORIES.find(a.category)
		var right := __CATEGORIES.find(b.category)
		return a.source < b.source if left == right else left < right)
	for category in __CATEGORIES:
		if of_category.has(category):
			@warning_ignore("integer_division")
			out.power = out.power * clampi(of_category[category], lower, upper) / 1000
	return out


static func __refused(why: Variant) -> Strength:
	var out := Strength.new()
	out.error = why
	return out


## Battle-only equipment pipeline: ArmyPower.power applies several of these factors itself.
## With `melee` 0 or more, power counts the source's union of eligible melee (`melee`, M) and
## direct-fire (`firing`, J) personnel: every arm uses E = M (ranged/machinery E = M + J) in
## m0 = trunc(N * E * H * 1000 / (C * F)), one per-arm rounding chain, H = F - guards. `melee` < 0
## (what the daily round uses) counts every fit head: E = F, no guards. `town` names a besieged town
## to count the unit as if it stormed or held it now; "" goes by the battle it is in.
static func unit(repo: DataRepository, state: GameState, code: String,
		attacking: bool, extra_factors: Array[Factor] = [], melee := -1, firing := 0, town := "") -> Strength:
	var reg := Units.row(repo, code, state)
	var entry := Units.record_or_start(repo, state, code)
	if reg == null or entry == null:
		return __refused(Msg.diag("battle_strength.unknown_battle_unit", {"detail": code}))
	var capacity := ArmySystem.personnel_capacity(repo, reg)
	var all_fit := ArmySystem.fit_count(repo, state, code)
	var guards := PrisonerBurden.guard_count(repo, state, code)
	var candidate := melee >= 0
	if candidate and (guards < 0 or guards > all_fit): return __refused(Msg.diag("battle_strength.guards_exceed_fit_personnel", {"detail": code}))
	if candidate and (firing < 0 or melee + firing > all_fit):
		return __refused(Msg.diag("battle_strength.eligible_melee_fire_exceed_fit", {"detail": code}))
	var fit := all_fit - guards
	if candidate and capacity < 0: return __refused(Msg.diag("battle_strength.invalid_equipment_crew_row", {"detail": code}))
	var quality := MilitaryQuality.profile(repo, state, code)
	var development := DevelopmentSystem.arm_permille(repo, state, Units.realm_of(repo, code, state))
	var equipment := 0
	var terrain_weight := 0
	var terrain := ArmyTerrain.terrain_of(repo, reg, state)
	var works := ArmyTerrain.works_of(repo, reg, state)
	var stance := "attack" if attacking else "defend"
	var storm_town := ""
	var held_town := ""
	if attacking:
		storm_town = town if town != "" else __storming_town(state, code)
	else:
		held_town = town if town != "" else __held_town(state, code)
	var storm_works := TownWalls.works_of(repo, state, storm_town) if storm_town != "" else ""
	var storm_weight := 0
	var storm_arms: Array[String] = []
	var siege := __besieged_works(repo, state, code, held_town)
	var walls_weight := 0
	if capacity > 0:
		for arm: String in repo.arms:
			var count := reg.men(arm)
			if count <= 0:
				continue
			var dev := maxi(0, int(development.get(arm, 1000)))
			var power := 0
			if candidate:
				var ranged := repo.arms[arm].is_ranged()
				var eligible := melee + firing if ranged else melee
				if eligible <= 0 or all_fit <= 0: continue
				power = __arm_power(count, eligible, fit, all_fit, capacity, ArmyPower.arm_base(repo, code, arm, state.tick), dev)[2]
			else:
				@warning_ignore("integer_division")
				var milli := count * fit * 1000 / capacity
				@warning_ignore("integer_division")
				milli = milli * ArmyPower.arm_base(repo, code, arm, state.tick) / 1000
				@warning_ignore("integer_division")
				power = (milli * dev + 999999) / 1000000
			equipment += power
			terrain_weight += power * ArmyTerrain.terrain_factor(repo, terrain, arm, stance, works)
			if storm_town != "":
				var attack := FightFactor.at(repo.army_town_defence, storm_works, arm).attack
				storm_weight += power * attack
				storm_arms.append("%s %d" % [arm, attack])
			if siege != null:
				var defend := FightFactor.at(repo.army_town_defence, siege.works, arm).defend
				walls_weight += power * _works_permille(defend, siege.integrity, works != "")
	@warning_ignore("integer_division")
	var base := equipment * quality.power_permille / 1000
	@warning_ignore("integer_division")
	var terrain_permille := terrain_weight / equipment if equipment > 0 else 1000
	var morale := clampi(entry.morale, 0, 100)
	var factors: Array[Factor] = [
		Factor.new("training", "unit:training", int(repo.bal("army_training_base_permille"))
			+ entry.training * int(repo.bal("army_training_step_permille")), Msg.make("battle.reason.training")),
		Factor.new("morale", "unit:morale", int(repo.bal("army_morale_base_permille"))
			+ morale * int(repo.bal("army_morale_step_permille")), Msg.make("battle.reason.morale")),
		Factor.new("discipline", "unit:discipline", quality.discipline_permille, Msg.make("battle.reason.discipline")),
		Factor.new("supply", "unit:supply", ArmyStores.supply_score(repo, entry.supplies, ArmyStores.supply_use(repo, reg, state)),
			Msg.make("battle.reason.food")),
		Factor.new("formation_terrain", "unit:terrain", terrain_permille, Msg.make("battle.reason.terrain"))]
	if storm_town != "":
		@warning_ignore("integer_division")
		factors.append(Factor.new("formation_terrain", "town:storming", storm_weight / equipment if equipment > 0 else 1000,
			Msg.make("battle.reason.storming", {"works": storm_works, "town": storm_town, "items": Array(storm_arms)})))
	if siege != null:
		@warning_ignore("integer_division")
		factors.append(Factor.new("formation_terrain", "town:works", walls_weight / equipment if equipment > 0 else 1000,
			Msg.make("battle.reason.works", {"works": siege.works, "place": siege.label, "integrity": siege.integrity})))
	factors.append_array(extra_factors)
	return _combine(base, factors, int(repo.bal("battle_strength_factor_min_permille")),
		int(repo.bal("battle_strength_factor_max_permille")))


## The town `code` storms: the battle's town when it stands on the attacking side, "" else
## (a defender attacking out of its town storms nothing).
static func __storming_town(state: GameState, code: String) -> String:
	var battle := Battle.of(state, code)
	return battle.town if battle != null and code in battle.att.units else ""


## The town `code` holds: the battle's town when it stands on the defending side, "" else.
static func __held_town(state: GameState, code: String) -> String:
	var battle := Battle.of(state, code)
	return battle.town if battle != null and code in battle.def.units else ""


## The works of a besieged town: their code, how whole they stand (0 with a breach), the town's name.
class __Works:
	var works := ""
	var integrity := 0
	var label := ""

	func _init(p_works: String, p_integrity: int, p_label: String) -> void:
		works = p_works
		integrity = p_integrity
		label = p_label


## The besieged works defender `code` fights from at `town` ("siege works"), when it is a walled town with a
## siege record and lists it among its defenders (ArmyGround.defenders_of); null else (an open town
## keeps its `town` row).
static func __besieged_works(repo: DataRepository, state: GameState, code: String, town: String) -> __Works:
	if town == "":
		return null
	var rec := Siege.at_town(state, town)
	var works := TownWalls.works_of(repo, state, town)
	if rec == null or works == "town" or not code in ArmyGround.defenders_of(repo, state, town):
		return null
	return __Works.new(works, rec.standing_integrity(), repo.burgs[town].label)


## One arm's rounding chain for counted personnel (`unit` with `melee`), [m0, m1, p]: m0 = trunc(N*E*H*1000/(C*F)),
## m1 = trunc(m0*base/1000), p = ceil(m1*max(0,dev)/1000000). Exactly one rounding each.
static func __arm_power(n: int, e: int, h: int, fit: int, capacity: int, base: int, dev: int) -> Array:
	if fit <= 0 or capacity <= 0: return [0, 0, 0]
	@warning_ignore("integer_division")
	var m0 := n * e * h * 1000 / (capacity * fit)
	@warning_ignore("integer_division")
	var m1 := m0 * base / 1000
	@warning_ignore("integer_division")
	return [m0, m1, (m1 * maxi(0, dev) + 999999) / 1000000]


## The "siege works" figure for one arm: the walls' bonus
## `defend` (army_town_defence.csv) scaled by `integrity`,
## 1000 + (defend − 1000) × integrity / 1000; for a unit that already `holds`
## the works (ArmyTerrain.works_of), that over the full figure, never above 1000.
static func _works_permille(defend: int, integrity: int, holds: bool) -> int:
	@warning_ignore("integer_division")
	var scaled := 1000 + (defend - 1000) * clampi(integrity, 0, 1000) / 1000
	@warning_ignore("integer_division")
	return mini(1000, scaled * 1000 / defend) if holds and defend > 0 else scaled
