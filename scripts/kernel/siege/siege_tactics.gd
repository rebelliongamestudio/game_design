class_name SiegeTactics
extends RefCounted
## The besiegers' men and their plan. Each day the POOL is the fit men of the
## record's stationed besiegers (SiegeSystem. stationed): no wounded, no
## captives, no guards of prisoners, none fighting a battle elsewhere. The
## record's `alloc` (tactic -> whole men; {} = no plan received) never sums
## above it. An AI commander plans afresh each day from its doctrine
## (ai_doctrines.csv siege_<tactic>_permille); a standing plan (the crown's) is
## cut when the pool shrinks, in __CUT_ORDER, each cut a reasoned line in the
## record's `history`. Whole men, fixed orders, no random number.

## The men who dig (SiegeMine).
const MINE := "mine"
const __CUT_ORDER := ["engines", "ladders", MINE, "bombard", "blockade"]
## What a realm has unlocked once its guns break a town's works (DevelopmentSystem.unlocked).
const __BREAKING_GUN := "bombard"


## The men unit `code` gives a siege of `town` today: its fit men less its
## prisoners' guards (PrisonerBurden.guard_count); none while it fights a
## battle that is not at the town.
static func _men_of(repo: DataRepository, state: GameState, code: String, town: String) -> int:
	var b := Battle.of(state, code)
	if b != null and b.town != town:
		return 0
	return maxi(0, ArmySystem.fit_count(repo, state, code) - PrisonerBurden.guard_count(repo, state, code))


## Record `id`'s pool today: men_of over its stationed besiegers.
static func pool(repo: DataRepository, state: GameState, id: String) -> int:
	var town: String = Siege.by_id(state, id).town
	var total := 0
	for c: String in SiegeGround.stationed(repo, state, id):
		total += _men_of(repo, state, c, town)
	return total


## A tactic's name, a message.
static func word(tactic: String) -> Dictionary:
	return Msg.make("siege.tactic." + tactic)


## Why `alloc` is no plan for `men` ("" when it is): a tactic it names is not
## one of AiDoctrine.SIEGE_TACTICS, a figure is not whole and non-negative, or the sum is above
## the pool.
static func refusal(alloc: Dictionary, men: int) -> Variant:
	var sum := 0
	for t: Variant in alloc:
		if not String(t) in AiDoctrine.SIEGE_TACTICS:
			return Msg.make("siege.refused.no_tactic", {"tactic": String(t)})
		var v: Variant = alloc[t]
		if not (v is int or (v is float and v == floorf(v))) or int(v) < 0:
			return Msg.make("siege.refused.not_whole", {"tactic": word(String(t))})
		sum += int(v)
	if sum > men:
		return Msg.make("siege.refused.too_many", {"planned": sum, "men": men})
	return ""


## Every tactic's men in `alloc`, in AiDoctrine.SIEGE_TACTICS order (0 for one it leaves out).
static func whole(alloc: Dictionary) -> Dictionary:
	var out := {}
	for t: String in AiDoctrine.SIEGE_TACTICS:
		out[t] = int(alloc.get(t, 0))
	return out


## The commander receives plan `alloc` for record `id`: {alloc} stored, or
## {error} (refusal) with the plan kept.
static func _allocate(repo: DataRepository, state: GameState, id: String, alloc: Dictionary) -> Dictionary:
	if Siege.by_id(state, id) == null:
		return {"error": Msg.diag("siege_tactics.no_siege", {"id": id})}
	var why: Variant = refusal(alloc, pool(repo, state, id))
	if not Msg.is_blank(why):
		return {"error": why}
	var rec := state.siege.siege_to_write(id)
	rec._set_plan(whole(alloc))
	return {"alloc": rec.alloc.duplicate()}


## Men taken off one tactic of a plan.
class _Cut:
	var tactic := ""
	var from := 0
	var to := 0

	func _init(p_tactic: String, p_from: int, p_to: int) -> void:
		tactic = p_tactic
		from = p_from
		to = p_to


## Cuts `alloc` (in place) to `men`, the excess taken in __CUT_ORDER. One
## {tactic, from, to} a tactic cut; [] when it fits.
static func _cut(alloc: Dictionary, men: int) -> Array[_Cut]:
	var over := -maxi(0, men)
	for t: String in AiDoctrine.SIEGE_TACTICS:
		over += int(alloc.get(t, 0))
	var out: Array[_Cut] = []
	for t: String in __CUT_ORDER:
		var has := int(alloc.get(t, 0))
		if over <= 0:
			break
		if has <= 0:
			continue
		var take := mini(has, over)
		alloc[t] = has - take
		over -= take
		out.append(_Cut.new(t, has, has - take))
	return out


## The plan a doctrine row makes of `men`: its siege_<tactic>_permille shares
## (TownStores.apportion, largest remainder), whole men summing to `men`.
static func _plan(doctrine: AiDoctrine, men: int) -> Dictionary:
	var weights := {}
	for t: String in AiDoctrine.SIEGE_TACTICS:
		weights[t] = int(doctrine.siege_shares.get(t, 0))
	return whole(TownStores.apportion(maxi(0, men), weights))


## Record `id`'s plan for today (SiegeSystem._siege_day, before the blockade):
## an AI record plans its pool by its leading host's doctrine, those with nothing to dig at the
## blockade (SiegeMine._spare); a standing plan
## (the crown's) is cut to the pool, each cut a line in `history`
## (a Siege.Line, alloc_cut).
static func _day(repo: DataRepository, state: GameState, id: String) -> void:
	var rec := Siege.by_id(state, id)
	var men := pool(repo, state, id)
	if rec.attacker != repo.resolve_realm("player_realm"):
		var lead := SiegeGround.lead_of(repo, state, rec.town)
		state.siege.siege_to_write(id)._set_plan(SiegeMine._spare(repo, state, rec, _plan(EnemyHost.doctrine_of(repo, state, lead), men)))
		return
	if rec.alloc.is_empty():
		return
	var lines: Array[Siege.Line] = []
	for c in _cut(rec.alloc, men):
		lines.append(Siege.Line.cut(state.absolute_day(), c.tactic, c.from, c.to,
			Msg.make("siege.history.alloc_cut", {"town": rec.town, "men": men, "tactic": word(c.tactic),
				"from": c.from, "to": c.to})))
	rec = state.siege.siege_to_write(id)
	rec._add_lines(lines)


## The men record `id` puts to `tactic` today: its plan's; with no plan
## received, the whole pool blockades.
static func men_for(repo: DataRepository, state: GameState, id: String, tactic: String) -> int:
	var alloc: Dictionary = Siege.by_id(state, id).alloc
	if alloc.is_empty():
		return pool(repo, state, id) if tactic == "blockade" else 0
	return int(alloc.get(tactic, 0))


## --- the ladders ----------------------------------------

## Whether the ladders for the works of `rec`'s town are made; an open town needs none.
static func ladders_ready(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	return rec.ladders >= TownMilitia.works_rule(repo, state, rec.town).ladder_man_days


## The days until `men` have made the ladders `rec`'s town still wants; -1 when nobody makes them.
static func ladders_days(repo: DataRepository, state: GameState, rec: Siege, men: int) -> int:
	var left := maxi(TownMilitia.works_rule(repo, state, rec.town).ladder_man_days - rec.ladders, 0)
	return ceili(float(left) / men) if men > 0 else -1


## How far the ladders are, whole per cent; 100 for an open town.
static func ladders_percent(repo: DataRepository, state: GameState, rec: Siege) -> int:
	var work := TownMilitia.works_rule(repo, state, rec.town).ladder_man_days
	@warning_ignore("integer_division")
	return 100 if work <= 0 else mini(rec.ladders * 100 / work, 100)


## The town's walls as they look from outside, a message: none, whole, worn down less or more than half
## of the way to a breach, or breached.
static func walls_word(repo: DataRepository, state: GameState, rec: Siege) -> Dictionary:
	var falls_at := int(repo.bal("siege_breach_integrity"))
	if not TownWalls.is_fortified(repo, state, rec.town):
		return Msg.make("siege.walls.none")
	if rec.breach:
		return Msg.make("siege.walls.breached")
	if rec.integrity >= 1000:
		return Msg.make("siege.walls.whole")
	return Msg.make("siege.walls.worn" if 2 * rec.integrity >= 1000 + falls_at else "siege.walls.crumbling")


## Record `id`'s ladders today (SiegeSystem._siege_day, after the bombardment): each man the plan puts
## to them does a day's work, until there is ladder_man_days (siege_tactics.csv) of it for the town's
## works. The day they are ready is a reasoned `history` line.
static func _make_ladders(repo: DataRepository, state: GameState, id: String) -> void:
	var rec := Siege.by_id(state, id)
	var men := men_for(repo, state, id, "ladders")
	if men <= 0 or ladders_ready(repo, state, rec):
		return
	rec = state.siege.siege_to_write(id)
	rec._set_ladders(mini(rec.ladders + men, TownMilitia.works_rule(repo, state, rec.town).ladder_man_days))
	if ladders_ready(repo, state, rec):
		rec._add_lines([Siege.Line.of_ladders(state.absolute_day(), "ladders_ready",
			Msg.make("siege.history.ladders_ready", {"town": rec.town}))])


## A storm of record `id`'s town is thrown back: its ladders are lost, with a `history` line. The
## walls, the breach and the engines stay as they are.
static func _lose_ladders(state: GameState, id: String) -> void:
	var rec := state.siege.siege_to_write(id)
	if rec.ladders <= 0:
		return
	rec._set_ladders(0)
	rec._add_lines([Siege.Line.of_ladders(state.absolute_day(), "ladders_lost",
		Msg.make("siege.history.ladders_lost", {"town": rec.town}))])


## --- bombardment ----------------------------------------

## The guns unit `code` can fire: its `artillery` × fit / personnel capacity,
## whole (guns whose crews still stand).
static func _fit_guns(repo: DataRepository, state: GameState, code: String) -> int:
	var reg := Units.row(repo, code, state)
	if reg == null:
		return 0
	var guns := reg.artillery
	var cap := ArmySystem.personnel_capacity(repo, reg)
	if guns <= 0 or cap <= 0:
		return 0
	@warning_ignore("integer_division")
	return guns * mini(cap, ArmySystem.fit_count(repo, state, code)) / cap


## What stands ready to fire at a town's works (battery).
class Battery:
	extends RefCounted
	var present := 0   ## the besiegers' guns whose crews still stand
	var guns := 0      ## those of them that find room to fire
	var engines := 0   ## the engines built
	var gun_damage := 0
	var engine_damage := 0
	var crew := 1      ## the men one of them needs

	## How many of them `men` can serve, the guns first.
	func manned(men: int) -> int:
		@warning_ignore("integer_division")
		return mini(guns + engines, men / crew)

	func engines_manned(men: int) -> int:
		return maxi(manned(men) - guns, 0)

	## What they knock off the works in a day.
	func harm(men: int) -> int:
		return mini(manned(men), guns) * gun_damage + engines_manned(men) * engine_damage


## The guns and engines that can fire at the town of `rec` with `built` engines standing before it: of the
## guns at most siege_guns_at_once, and of either none that does its works no harm.
static func battery(repo: DataRepository, state: GameState, rec: Siege, built: int) -> Battery:
	var out := Battery.new()
	out.crew = maxi(1, int(repo.bal("siege_engine_crew")))
	out.gun_damage = _gun_damage(repo, state, rec.attacker, rec.town)
	out.engine_damage = TownMilitia.works_rule(repo, state, rec.town).engine_damage
	for code: String in SiegeGround.stationed(repo, state, Siege.of_town(state, rec.town)):
		out.present += _fit_guns(repo, state, code)
	out.guns = mini(out.present, int(repo.bal("siege_guns_at_once"))) if out.gun_damage > 0 else 0
	out.engines = built if out.engine_damage > 0 else 0
	return out


## What one gun of `realm` knocks off the works of `town` in a day: nothing until the realm has the
## bombard (DevelopmentSystem.unlocked). Whether a realm's guns can break a town's works is asked here
## and nowhere else.
static func _gun_damage(repo: DataRepository, state: GameState, realm: String, town: String) -> int:
	if not __BREAKING_GUN in DevelopmentSystem.unlocked(repo, state, realm):
		return 0
	return TownMilitia.works_rule(repo, state, town).gun_damage


## The works after a day: `harm` is knocked off `integrity` (never below 0), then
## the defenders mend `repair` while it stands above 0 (never above 1000).
static func _batter(integrity: int, harm: int, repair: int) -> int:
	var left := maxi(0, integrity - maxi(0, harm))
	return mini(1000, left + maxi(0, repair)) if left > 0 else 0


## One day of fire at a town's works against the defenders who mend them.
class WallDay:
	extends RefCounted
	var harm := 0      ## what the fire knocks off, of 1000
	var repair := 0    ## what the defenders mend
	var left := 0      ## the works that evening
	var days := -1     ## the days of such fire till they are breached, -1 where nothing fires


## The day of `men` at the guns and engines of `ready` before the town of `rec`: the one place that sets the
## fire against the mending. Under fire nobody mends everything: siege_harm_stays_permille of the day's harm
## stays, however many the defenders are. On a day without fire they mend what they can.
static func wall_day(repo: DataRepository, state: GameState, rec: Siege, ready: Battery, men: int) -> WallDay:
	var out := WallDay.new()
	out.harm = ready.harm(men)
	@warning_ignore("integer_division")
	out.repair = SiegeSystem.garrison_fit(repo, state, rec.town) * int(repo.bal("siege_repair_per_100_men")) / 100
	if out.harm > 0:
		out.repair = mini(out.repair, out.harm - ceili(out.harm * repo.bal("siege_harm_stays_permille") / 1000.0))
	out.left = _batter(rec.integrity, out.harm, out.repair)
	if out.harm > out.repair:
		out.days = __days_to_breach(repo, rec.integrity, out.harm, out.repair)
	return out


## The days, one at least, until `integrity` is down to siege_breach_integrity, each day `harm` against `repair`.
static func __days_to_breach(repo: DataRepository, integrity: int, harm: int, repair: int) -> int:
	var breached := int(repo.bal("siege_breach_integrity"))
	var left := _batter(integrity, harm, repair)
	var days := 1
	while left > breached:
		left = _batter(left, harm, repair)
		days += 1
	return days


## Record `id`'s engines and bombardment today (SiegeSystem._siege_day, after
## the plan, before the blockade). A town whose works neither guns nor engines harm
## (an open one; a citadel before a realm whose guns break nothing, gun_damage) spends nothing. Else: the
## engines men's work builds engines, where engines do harm (siege_engine_man_days each, siege_engine_gold paid on
## finishing — the crown's treasury, an AI record's leading host's plunder;
## short of it the work waits at one engine); the bombard men crew the
## guns that find room first, then the built engines (battery, siege_engine_crew each);
## the walls take what those do (Battery.harm) and the defenders mend
## garrison_fit × siege_repair_per_100_men / 100, never the whole of the day's harm (wall_day); a mine that is under the walls
## (SiegeMine._ready) brings them down whatever the defenders have mended; every
## siege_engine_wear_days a built engine fired, one is lost; integrity at
## siege_breach_integrity or below sets breach 1 for good. Each built, worn
## engine and the breach is a reasoned `history` line.
static func _bombard(repo: DataRepository, state: GameState, id: String) -> void:
	var rec := Siege.by_id(state, id)
	var town := rec.town
	var by_engines := TownMilitia.works_rule(repo, state, town).engine_damage > 0
	if not by_engines and _gun_damage(repo, state, rec.attacker, town) <= 0 and SiegeMine.work_of(repo, state, town) <= 0:
		return
	var lines: Array[Siege.Line] = []
	var today := state.absolute_day()
	var need := maxi(1, int(repo.bal("siege_engine_man_days")))
	var built := rec.engines_built
	var work := rec.engine_work + (men_for(repo, state, id, "engines") if by_engines else 0)
	while by_engines and work >= need:
		if not _pay_engine(repo, state, rec):
			work = need
			break
		built += 1
		work -= need
		lines.append(Siege.Line.of_engines(today, "engine_built", built,
			Msg.make("siege.history.engine_built", {"count": built, "town": town})))
	var ready := battery(repo, state, rec, built)
	var gunners := men_for(repo, state, id, "bombard")
	var integrity := wall_day(repo, state, rec, ready, gunners).left
	lines.append_array(__guns_lines(repo, state, rec, ready, gunners))
	var wear := rec.engine_wear
	if ready.engines_manned(gunners) > 0:
		wear += 1
		if wear >= maxi(1, int(repo.bal("siege_engine_wear_days"))):
			built -= 1
			wear = 0
			lines.append(Siege.Line.of_engines(today, "engine_worn", built,
				Msg.make("siege.history.engine_worn", {"town": town, "left": built})))
	var mined := SiegeMine._ready(repo, state, rec)
	var breached := not rec.breach and (mined or integrity <= int(repo.bal("siege_breach_integrity")))
	if breached:
		lines.append(Siege.Line.breached(today, integrity, Msg.make("siege.history.mined", {"town": town}) if mined \
			else Msg.make("siege.history.breached", {"town": town, "integrity": integrity})))
	rec = state.siege.siege_to_write(id)
	rec._bombarded(built, work, wear, integrity, breached)
	rec._add_lines(lines)


## The history's line on a day the crown's guns come to a siege whose men serve them, or are gone from it;
## none on any other. Guns that fight in the storm are not gone.
static func __guns_lines(repo: DataRepository, state: GameState, rec: Siege, ready: Battery, gunners: int) -> Array[Siege.Line]:
	var last := _guns_line(rec)
	var here := last != null and last.kind == Siege.GUNS_HERE
	var today := state.absolute_day()
	if rec.attacker != repo.resolve_realm("player_realm") or gunners <= 0 or here == (ready.present > 0):
		return []
	if ready.present > 0:
		var most := ""
		for code in rec.units:
			if most == "" or _fit_guns(repo, state, code) > _fit_guns(repo, state, most):
				most = code
		return [Siege.Line.of_guns(today, Siege.GUNS_HERE, Msg.make("siege.history.guns_here", {"regiment": most, "town": rec.town}))]
	var code: String = (last.reason as Dictionary)["params"]["regiment"]
	if Battle.of(state, code) != null:
		return []
	return [Siege.Line.of_guns(today, Siege.GUNS_LEFT, __why_guns_left(repo, state, code, rec.town))]


## The last line of `rec`'s history that says whether the guns are there, null for none.
static func _guns_line(rec: Siege) -> Siege.Line:
	for i in range(rec.history.size() - 1, -1, -1):
		if rec.history[i].kind in [Siege.GUNS_HERE, Siege.GUNS_LEFT]:
			return rec.history[i]
	return null


static func __why_guns_left(repo: DataRepository, state: GameState, code: String, town: String) -> Dictionary:
	var entry: Regiment = state.force.regiments.get(code)
	var key := "letter.siege.guns_left"
	if entry == null:
		key = "letter.siege.guns_lost"
	elif entry.supplies <= 0:
		key = "letter.siege.guns_hungry"
	elif entry.tie.battle_retreat or entry.tie.disengaging != 0:
		key = "letter.siege.guns_fell_back"
	elif _fit_guns(repo, state, code) == 0:
		key = "letter.siege.guns_unserved"
	return Msg.make(key, {"regiment": code, "town": town})


## Pays one engine's siege_engine_gold for record `rec`: the crown's from its
## treasury (WorldLedger), an AI record's from its leading host's plunder.
## False, nothing paid, when the chest holds less.
static func _pay_engine(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	var gold := int(repo.bal("siege_engine_gold"))
	if rec.attacker == repo.resolve_realm("player_realm"):
		if float(WorldFigures.value_of(repo, state, "metrics.treasury")) < float(gold):
			return false
		return WorldLedger.apply(repo, state, "metrics.treasury", -float(gold),
			Msg.make("world.reason.siege_engine", {"town": rec.town}), "siege_engine").moved()
	return EnemyHost.pay(state, SiegeGround.lead_of(repo, state, rec.town), gold)
