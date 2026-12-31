class_name EnemyTargets
extends RefCounted
## What a raider host could take and how much it wants it: the score, what the
## host sees, the candidates within its supply reach, a target's point and its
## defenders, and the pick of the best. Read only.


## --- the score ---------------------------------------------------------

## A target's worth to a host, in whole gold:
## value x greed_permille / 1000 - distance_days x dist_cost
## - defence x caution_permille / 1000 - overlap.
static func _score(value: int, distance_days: int, defence: int, overlap: int, doctrine: AiDoctrine) -> int:
	@warning_ignore("integer_division")  # whole gold, per-mille doctrine
	return value * doctrine.greed_permille / 1000 \
		- distance_days * doctrine.dist_cost \
		- defence * doctrine.caution_permille / 1000 - overlap


## The overlap a target already another host's costs: `permille`
## (ai_target_overlap_permille) of its score before it; never negative, so a
## losing target is never made better by sharing.
static func _overlap_of(score_base: int, permille: int) -> int:
	@warning_ignore("integer_division")  # whole gold
	return maxi(0, score_base) * permille / 1000


## A target's value to a doctrine: a manor's value, a town's plus the
## doctrine's town_bonus.
static func _target_value(base_value: int, kind: String, doctrine: AiDoctrine) -> int:
	return base_value + (doctrine.town_bonus if kind == EnemyHost.KIND_TOWN else 0)


## What a host could go for.
class Target:
	extends RefCounted
	var kind := ""             ## EnemyHost.KIND_*
	var id := ""
	var cell := -1
	var value := 0             ## gold
	var defence := 0           ## the power of who defends it, as far as the host sees
	var distance_days := -1    ## of march, -1 before anybody reckoned
	var score := 0             ## when it was weighed

	func _init(p_kind: String, p_id: String, p_cell := -1, p_value := 0, p_defence := 0) -> void:
		kind = p_kind
		id = p_id
		cell = p_cell
		value = p_value
		defence = p_defence


## The best of `cands` (_candidates() rows, each with its distance_days) under
## `doctrine`: the highest score, ties to the earlier id (string order, then
## kind); a candidate whose "kind|id" is in `taken` pays the overlap. The row
## comes back with its "score"; null when there is none or the best is not above 0.
static func _rank(cands: Array[Target], doctrine: AiDoctrine, taken: Dictionary, overlap_permille: int) -> Target:
	var best: Target = null
	var best_score := 0
	for c in cands:
		var sc := __final(c, c.distance_days, doctrine, taken, overlap_permille)
		if best == null or __better(sc, c, best_score, best):
			best = c
			best_score = sc
	if best == null or best_score <= 0:
		return null
	best.score = best_score
	return best


## The targets the OTHER hosts hold ("kind|id" -> true): each one in a
## EnemyHost.TARGETING mode with a target, but a reserve (it follows, it does not take).
static func _taken_by_others(repo: DataRepository, state: GameState, host_code: String) -> Dictionary:
	var out: Dictionary = {}
	for h: String in EnemyHost.host_codes(state):
		if h == host_code or EnemyHost.role_of(repo, state, h) == RaidHost.ROLE_RESERVE:
			continue
		var m := EnemyHost.of(state, h)
		if m.mode in EnemyHost.TARGETING and m.target_id != "":
			out["%s|%s" % [m.target_kind, m.target_id]] = true
	return out


## --- what a host sees and could take ------------------------------------------------


## The targets a host could choose: every manor of a province the player's realm
## holds whose point lies within ai_target_reach_km of the host (its anchor, the
## slowest live column), in id order. A manor with a town is the TOWN (kind "town", id the burg code, its
## value plus the doctrine's town_bonus); any other is kind "manor", id its cell
## id. A town of the host's own realm that the crown besieges is kind "relief" (EnemyRelief). Only the kinds the doctrine's target_kinds lists are candidates. value =
## ManorPrice.value_of_line, whole; distance_days = MarchForecast.march_days_between
## for the anchor; defence = the summed ArmyPower.power in the defend stance (the
## town's works, data/army/army_town_defence.csv, in it) of the player's regiments
## the host SEES (seen_by) that stand at the target. A target more march days away
## than the host's _supply_reach_days is none, and so is a manor a raid has
## stripped bare (RaidSystem._stripped). [] for a host with no live column.
static func _candidates(repo: DataRepository, state: GameState, host_code: String) -> Array[Target]:
	var out: Array[Target] = []
	var anchor := _anchor_of(repo, state, host_code)
	var horizon := _supply_reach_days(repo, state, host_code)
	for c in _gather(repo, state, host_code):
		c.distance_days = __days(repo, state, anchor, c, horizon + 1)
		if c.distance_days <= horizon:
			out.append(c)
	return out


## The most march days a host can go for a target: its hungriest live column's
## days in hand (ArmyStores.days_in_hand where it stands) less
## ai_retreat_supply_days — further, it would turn home hungry on the road
## (should_retreat) before it arrived — less ai_supply_margin_days (the whole-
## unit meals can run a unit ahead of the even share). A host with a depot is fed on its way (HostRoad), so it reckons
## with what it set out with, whatever it holds today. No live column: -1.
static func _supply_reach_days(repo: DataRepository, state: GameState, host_code: String) -> int:
	var least := ArmyStores.least_days(repo, state, host_code)
	if least >= 0 and HostDepots.has_one(repo, state, EnemyHost.parent_of(state, host_code)):
		least = int(repo.bal("army_start_supply_days"))
	return -1 if least < 0 else least - int(repo.bal("ai_retreat_supply_days")) \
		- int(repo.bal("ai_supply_margin_days"))


## The live column a host's distances are measured for: the slowest that can
## move (least ArmyRoute.day_step_m above 0, ties to the earlier code); "" for
## none.
static func _anchor_of(repo: DataRepository, state: GameState, host_code: String) -> String:
	var best := ""
	var best_step := 0
	for c: String in ArmySystem.live_regiments(repo, state, host_code):
		var step := ArmyRoute.day_step_m(repo, state, c)
		if step > 0 and (best == "" or step < best_step):
			best = c
			best_step = step
	return best


## Of `codes` (player regiments), those standing at the target: within
## battle_contact_km of its point, or — a town — in its reach (ArmyTerrain.town_of).
static func _defenders_of(repo: DataRepository, state: GameState, kind: String, id: String, codes: Array) -> Array:
	var at := MapManors.target_point_m(repo, kind, id)
	var reach := int(round(repo.bal("battle_contact_km") * 1000.0))
	var out: Array = []
	for c: Variant in codes:
		var code := String(c)
		if MapCoords.within_m(Units.at_m(repo, state, code), at, reach) \
				or (kind == EnemyHost.KIND_TOWN and ArmyTerrain.town_of(repo, Units.row(repo, code, state), state) == id):
			out.append(code)
	return out


## The candidate `host` has for its target, with its distance_days and its score as things stand today; null for
## a target that is none any longer. A weighing to look at: it changes no choice.
static func weigh_target(repo: DataRepository, state: GameState, host: String) -> Target:
	var record := EnemyHost.of(state, host)
	for c in _gather(repo, state, host):
		if c.kind == record.target_kind and c.id == record.target_id:
			c.distance_days = __days(repo, state, _anchor_of(repo, state, host), c, int(repo.bal("army_march_days_cap")))
			c.score = __final(c, c.distance_days, EnemyHost.doctrine_of(repo, state, host),
				_taken_by_others(repo, state, host), int(repo.bal("ai_target_overlap_permille")))
			return c
	return null


## The candidates without their distances (distance_days -1), in id order.
static func _gather(repo: DataRepository, state: GameState, host_code: String) -> Array[Target]:
	var out: Array[Target] = []
	var anchor := _anchor_of(repo, state, host_code)
	if anchor == "":
		return out
	var from := Units.at_m(repo, state, anchor)
	var reach := int(round(repo.bal("ai_target_reach_km") * 1000.0))
	var doctrine := EnemyHost.doctrine_of(repo, state, host_code)
	var kinds := doctrine.target_kinds
	var seen := Sight.seen_by_host(repo, state, host_code)
	var player := repo.resolve_realm("player_realm")
	for prov: String in state.land.provinces_of(player):
		var lines: Dictionary[int, RealmEconomy.Line] = {}   # the province's months, read when a manor of it is a candidate
		for cell: int in state.land.manors_of(prov):
			var town := MapManors.burg_of(repo, cell)
			var kind := EnemyHost.KIND_TOWN if town != "" else EnemyHost.KIND_MANOR
			if not kind in kinds:
				continue
			var id := town if town != "" else str(cell)
			var at := MapManors.target_point_m(repo, kind, id)
			if not MapCoords.within_m(from, at, reach) or not SiegeSystem.target_held(repo, state, kind, id) \
					or RaidSystem._stripped(repo, state, cell):
				continue
			if lines.is_empty():
				lines = RealmEconomy.lines_of_province(repo, state, prov)
			var base := int(round(ManorPrice.value_of_line(repo, state, cell, lines[cell])))
			var defence := 0
			var seen_here := _defenders_of(repo, state, kind, id, seen)
			for p: String in seen_here:
				defence += ArmyPower.power(repo, state, p, "defend")
			if kind == EnemyHost.KIND_TOWN and seen_here.is_empty():
				# no garrison in sight: the militia it would raise
				defence = TownMilitia.defend_power(repo, state, id)
			out.append(Target.new(kind, id, cell, _target_value(base, kind, doctrine), defence))
	out.append_array(EnemyRelief._candidates(repo, state, host_code, from, reach, seen))
	out.sort_custom(func(a: Target, b: Target) -> bool: return __key(a) < __key(b))
	return out


## Whole days for the anchor to march to a candidate's point, walked at most
## `max_days` (the supply reach + 1: further is no candidate, however far).
static func __days(repo: DataRepository, state: GameState, anchor: String, c: Target, max_days: int) -> int:
	if anchor == "":
		return 0
	var to := MapManors.target_point_m(repo, c.kind, c.id)
	return MarchForecast.march_days_between(repo, state, anchor,
		Units.position_of(repo, state, Units.row(repo, anchor, state)), MapCoords.metres_to_pack(repo, to),
		-1, [], -1, max_days)


## A candidate's score with the overlap when another host holds it.
static func __final(c: Target, days: int, doctrine: AiDoctrine, taken: Dictionary, permille: int) -> int:
	var base := _score(c.value, days, c.defence, 0, doctrine)
	if not taken.has("%s|%s" % [c.kind, c.id]):
		return base
	return _score(c.value, days, c.defence, _overlap_of(base, permille), doctrine)


static func __key(c: Target) -> String:
	return "%s|%s" % [c.id, c.kind]


static func __better(sc: int, c: Target, best_score: int, best: Target) -> bool:
	return sc > best_score or (sc == best_score and __key(c) < __key(best))


## rank over the host's candidates, the march days walked only where they can
## matter: the candidates in order of their score at no distance (an upper
## bound, as distance only costs and the overlap only grows with the score),
## stopping at the first that cannot reach the best found. The same pick as
## _rank(_candidates(...)), for a fraction of the walks.
static func _choose_target(repo: DataRepository, state: GameState, host_code: String) -> Target:
	var cands := _gather(repo, state, host_code)
	var doctrine := EnemyHost.doctrine_of(repo, state, host_code)
	var taken := _taken_by_others(repo, state, host_code)
	var permille := int(repo.bal("ai_target_overlap_permille"))
	var anchor := _anchor_of(repo, state, host_code)
	var horizon := _supply_reach_days(repo, state, host_code)
	var bound: Dictionary = {}
	for c in cands:
		bound[__key(c)] = __final(c, 0, doctrine, taken, permille)
	cands.sort_custom(func(a: Target, b: Target) -> bool:
		return __better(int(bound[__key(a)]), a, int(bound[__key(b)]), b))
	var best: Target = null
	var best_score := 0
	for c in cands:
		if best != null and int(bound[__key(c)]) < best_score:
			break
		c.distance_days = __days(repo, state, anchor, c, horizon + 1)
		if c.distance_days > horizon:
			continue                     # beyond its supplies: no candidate
		var sc := __final(c, c.distance_days, doctrine, taken, permille)
		if best == null or __better(sc, c, best_score, best):
			best = c
			best_score = sc
	if best == null or best_score <= 0:
		return null
	return best
