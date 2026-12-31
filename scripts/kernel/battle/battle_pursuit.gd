class_name BattlePursuit
extends RefCounted
## The price of leaving a battle: on the day a unit sets out, on an order, by its stance, for home or
## broken, the foes who stand strike it once as it goes, and nobody has to order them to. It is a fight
## of the kind `pursuit` (BattlePairs) drawn as any other, from which only the one who leaves loses men.
## It is no round of the battle: a field left before the first is nobody's (BattleRecord.side_that_kept).
## That is the whole of the pursuit nobody ordered; a unit ordered to pursue follows farther and fights
## whom it comes up with in the day's round (BattleEngagement.pairs).
##
## Not struck: whom the terms or the laws protect (BattleRules.legal_actions: a truce, an agreed safe
## withdrawal, restrained tactics), men who harry (SmallForce), and whoever leaves a storm of a town.

const __KIND := "pursuit"


## The units of `battle` on their way out of it. A unit that joins them during the day set out today.
static func _on_their_way(state: GameState, battle: Battle) -> Array[String]:
	var out: Array[String] = []
	for code: String in battle.att.units + battle.def.units:
		var entry := Units.record(state, code)
		if entry != null and entry.tie.battle_retreat:
			out.append(code)
	out.sort()
	return out


## Whether some foe would strike `code` if it left `battle` today.
static func _would_be_struck(repo: DataRepository, state: GameState, battle: Battle, code: String) -> bool:
	return not __strikes(repo, state, battle, [code]).is_empty()


## The blow at those of `leavers` who set out today, one draw a unit struck: the day's news of it, null when
## nobody is struck.
static func _strike(repo: DataRepository, state: GameState, battle: Battle, leavers: Array[String]) -> BattleNews.Pursuit:
	var results: Dictionary[String, UnitToll] = {}
	var strikes := __strikes(repo, state, battle, leavers)
	var orders: Array[MenMove.OfUnit] = []
	for side: String in Battle.SIDES:
		for pair in __fights(repo, state, battle, side, strikes):
			var struck := pair.main(side)
			var came := BattlePairs._resolve(repo, pair, BattleEngagement._powers(repo, state, battle, pair), state.rng.randi_range(0, 999)).outcome
			var share := __share(repo, state, battle, pair, struck, int(came.loss_permille[struck]),
				BattleEngagement._context(repo, state, battle, pair, struck).loss_permille)
			var lost := BattleRounds._split_losses(MilitaryRoster.fit(state, struck), share, came.wounded_share_permille)
			if lost.wounded > 0:
				orders.append(MenMove.OfUnit.new(struck, "fit", "wounded", lost.wounded))
			if lost.dead > 0:
				orders.append(MenMove.OfUnit.new(struck, "fit", "dead", lost.dead))
			results[struck] = UnitToll.new()
			results[struck].dead = lost.dead
			results[struck].wounded = lost.wounded
	if results.is_empty() or not BattleRounds._take_men(repo, state, battle, "battle:%d:pursuit:%d" % [battle.id, state.absolute_day()],
			orders, Msg.make("battle.reason.struck_leaving"), BattleOrderRule.word(repo, "retreat")):
		return null
	var news := BattleNews.Pursuit.new(__KIND, battle.id, BattleNews.Field.of(battle))
	news.day = state.absolute_day()
	news.results = results
	news.strikes = strikes
	return news


## What a leaving may cost: men dead and wounded, at the best draw and at the worst.
class Price:
	var least := 0
	var most := 0


## The men `codes`, units of the crown's in `battle`, may expect to lose dead and wounded if they leave today:
## at the worst draw and the best, as the crown can reckon it. A foe counts for the men he was seen
## to bring (KnownStrength), as good as ours but for their arms; where he stands today, his heart and his
## losses are not told.
static func forecast(repo: DataRepository, state: GameState, battle: Battle, codes: Array) -> Price:
	var side := Battle.side_of(battle, codes[0])
	var out := Price.new()
	for pair in __fights(repo, state, battle, side, __expected(repo, state, battle, codes)):
		var struck := pair.main(side)
		var foes := pair.members().filter(func(code: String) -> bool: return code != struck)
		var base := BattleStrength.unit(repo, state, struck, false).power
		var powers := {}
		@warning_ignore_start("integer_division")
		powers[struck] = base * BattleOrders._rule_of(repo, "retreat").defence_permille / 1000 \
			* __matchup(repo, state, struck, foes, false) / 1000
		for foe: String in foes:
			powers[foe] = base * KnownStrength.of(repo, state, battle, foe).brought / maxi(1, KnownStrength.of(repo, state, battle, struck).brought) \
				* __worth(repo, state, foe) / __worth(repo, state, struck) * __matchup(repo, state, foe, [struck], true) / 1000
		@warning_ignore_restore("integer_division")
		var lost: Array[int] = []
		for roll: int in [0, 999]:
			var tier := int(BattlePairs._resolve(repo, pair, powers, roll).outcome.loss_permille[struck])
			@warning_ignore("integer_division")
			lost.append(MilitaryRoster.fit(state, struck) * __share(repo, state, battle, pair, struck, tier,
				int(repo.bal("battle_context_pursuit_permille"))) / 1000)
		out.least += lost.min()
		out.most += lost.max()
	return out


## How the arms of `code` do against those of `foes`, per mille (BattleMatchup): his are plain to see.
static func __matchup(repo: DataRepository, state: GameState, code: String, foes: Array, attacking: bool) -> int:
	return BattleMatchup.permille(repo, Units.row(repo, code, state).arms(),
		foes.map(func(foe: String) -> Dictionary: return Units.row(repo, foe, state).arms()), attacking)


## What a man of `code` counts for by his arm alone, per mille, the mean of its men.
static func __worth(repo: DataRepository, state: GameState, code: String) -> int:
	var row := Units.row(repo, code, state)
	var men := 0
	var sum := 0
	for arm in repo.arms:
		men += row.men(arm)
		sum += row.men(arm) * ArmyPower.arm_base(repo, "", arm, state.tick)
	@warning_ignore("integer_division")
	return maxi(1, sum / men) if men > 0 else 1000


## What `side` would lose if all of it left today, per mille of its fit men: the blow at an even draw,
## at the strength the units have now. Nothing is written and nothing drawn.
static func _price_permille(repo: DataRepository, state: GameState, battle: Battle, side: String) -> int:
	var codes := battle.side(side).codes()
	var men: int = codes.reduce(func(sum: int, code: String) -> int: return sum + MilitaryRoster.fit(state, code), 0)
	if men == 0:
		return 0
	var lost := 0
	for pair in __fights(repo, state, battle, side, __strikes(repo, state, battle, codes)):
		var struck := pair.main(side)
		var fought := BattlePairs._resolve(repo, pair, BattleEngagement._powers(repo, state, battle, pair), 500)
		lost += MilitaryRoster.fit(state, struck) * __share(repo, state, battle, pair, struck,
			int(fought.outcome.loss_permille[struck]), int(repo.bal("battle_context_pursuit_permille")))
	@warning_ignore("integer_division")
	return lost / men


## Whether the lines of `battle` stand apart still: whoever leaves then has open ground behind him.
static func _apart(repo: DataRepository, battle: Battle) -> bool:
	return BattleDeployment.standoff_on(repo, battle) and battle.ground.joined_day < 0


## How much of the blow reaches one who leaves, by the pace of the two units' slowest arms: horse ride
## down foot, and foot see little of horse but their backs.
static func __pace_permille(repo: DataRepository, state: GameState, by: String, on: String) -> int:
	var slow := maxi(1, ArmyRoute.base_pace_km(repo, Units.row(repo, on, state)))
	@warning_ignore("integer_division")
	return clampi(ArmyRoute.base_pace_km(repo, Units.row(repo, by, state)) * 1000 / slow,
		int(repo.bal("battle_pursuit_pace_min_permille")), int(repo.bal("battle_pursuit_pace_max_permille")))


## Per mille of its men that `struck` loses where the fight's tier takes `tier` and its circumstances
## `scale`: by the fastest of those who strike it, less while the lines stand apart, at most
## `battle_pursuit_loss_max_permille`.
static func __share(repo: DataRepository, state: GameState, battle: Battle, pair: LinePair, struck: String,
		tier: int, scale: int) -> int:
	var pace := 0
	for foe in pair.members():
		if foe != struck:
			pace = maxi(pace, __pace_permille(repo, state, foe, struck))
	var open := int(repo.bal("battle_pursuit_apart_permille")) if _apart(repo, battle) else 1000
	@warning_ignore("integer_division")
	return mini(tier * scale * int(repo.bal("battle_pursuit_blow_permille")) / 1000000 * pace / 1000 * open / 1000, int(repo.bal("battle_pursuit_loss_max_permille")))


## Who strikes whom, the nearest first. Each foe strikes once. Where a whole side leaves, all
## who stand on the other go after it, each at the nearest nobody goes at yet, and those left over at the
## nearest; where some of it stays, one goes at each who leaves.
## Nobody goes farther than the sight at which two sides draw up.
static func __strikes(repo: DataRepository, state: GameState, battle: Battle, leavers: Array) -> Array[BattleNews.Strike]:
	var out: Array[BattleNews.Strike] = []
	if battle.town != "":
		return out
	var reach := roundi(repo.bal("battle_sight_km") * 1000.0)
	for side: String in Battle.SIDES:
		var units := battle.side(side).units
		var gone := leavers.filter(func(code: String) -> bool:
			return code in units and Units.can_fight(repo, state, code) and not Units.record(state, code).tie.captured \
				and not SmallForce._harries(battle, code))
		if gone.is_empty():
			continue
		var whole := units.all(func(code: String) -> bool:
			return code in leavers or BattleEngagement.leaving(state, battle, code))
		var ranked: Array = []
		for foe: String in battle.side("def" if side == "att" else "att").units:
			if foe in leavers or not BattleEngagement.stands(repo, state, battle, foe) \
					or battle.ground.reserves.has(foe) or ArmySeats.seated_in(repo, state, foe) != "":
				continue
			for code: String in gone:
				if MapCoords.within_m(Units.at_m(repo, state, foe), Units.at_m(repo, state, code), reach) and "pursue" in BattleRules.legal_actions(repo, state, battle.id, Battle.side_of(battle, foe), foe, code):
					ranked.append([Units.at_m(repo, state, foe).distance_squared_to(Units.at_m(repo, state, code)), foe, code])
		out.append_array(__dealt(ranked, whole))
	return out


## Who the crown must expect to strike whom when `codes`, units of its own, leave: any foe of the battle not
## seen to flee, for it does not reckon where each stands.
static func __expected(repo: DataRepository, state: GameState, battle: Battle, codes: Array) -> Array[BattleNews.Strike]:
	var side := Battle.side_of(battle, codes[0])
	var other := "def" if side == "att" else "att"
	var ranked: Array = []
	if battle.town == "":
		for code: String in codes:
			if SmallForce._harries(battle, code) or not Units.can_fight(repo, state, code):
				continue
			for foe: String in battle.side(other).units:
				if not battle.flight.broken.has(foe) and "pursue" in BattleRules.legal_actions(repo, state, battle.id, other, foe, code):
					ranked.append([0, foe, code])
	ranked.sort()
	return __dealt(ranked, battle.side(side).units.all(func(code: String) -> bool: return code in codes))


## Of `ranked` ([distance, foe, leaver], the nearest first), who strikes whom: each foe once, one at each who
## leaves, and those left over too where a `whole` side goes.
static func __dealt(ranked: Array, whole: bool) -> Array[BattleNews.Strike]:
	var out: Array[BattleNews.Strike] = []
	var struck := {}
	var spent := {}
	for double: bool in ([false, true] if whole else [false]):
		for row: Array in ranked:
			if spent.has(row[1]) or (struck.has(row[2]) and not double):
				continue
			spent[row[1]] = true
			struck[row[2]] = true
			out.append(BattleNews.Strike.of(row[1], row[2]))
	return out


## The fights of those of `strikes` at units of `side`, one for each unit struck.
static func __fights(repo: DataRepository, state: GameState, battle: Battle, side: String, strikes: Array[BattleNews.Strike]) -> Array[LinePair]:
	var shooters: Array[String] = []
	for strike_ in strikes:
		if BattleLines.is_shooter(repo, state, strike_.by):
			shooters.append(strike_.by)
	return BattlePairs._struck(__KIND, side, strikes.filter(func(row: BattleNews.Strike) -> bool:
		return row.on in battle.side(side).units), shooters)
