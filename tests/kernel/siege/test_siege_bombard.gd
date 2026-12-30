extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## What the works give in the assault (SiegeTactics._bombard, BattleStrength town:works): the engines men build
## engines for gold, the bombard men crew them and the guns, each crewed one
## knocks its damage off the walls a day, the defenders mend them, a built
## engine wears out, and at siege_breach_integrity a section is down. In a town
## battle the defenders' works count as much as the walls still stand.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


## --- helpers ----------------------------------------------------------------

## A raider town of `works` besieged by one crown unit of 300 fit men with no guns, or by the one with
## the most guns, whole, its defenders trimmed to `defenders` fit men in all: {s, town, id, code, def}. The
## crown's realm has mastered the bombard, if `mastered`.
func _walled(defenders: int, works := "walls", guns := false, mastered := true) -> Dictionary:
	var s := SuiteData.campaign(repo, 7)
	if mastered:
		SuiteData.master(repo, s, "bombard")
	repo = SuiteData.no_clearance(repo)
	var raider := repo.resolve_realm("raider_realm")
	var towns: Array = repo.burgs.keys()
	towns.sort()
	var town := ""
	for t: String in towns:
		if MapOwnership.town_holder(repo, s, t) == raider and TownWalls.works_of(repo, s, t) == works:
			town = t
			break
	assert_ne(town, "", "a raider town of these works")
	var code := ""
	for c: String in Play.land_regiments(repo, 300):
		if guns and Units.row(repo, c).artillery > (Units.row(repo, code).artillery if code != "" else 0):
			code = c
		elif not guns and Units.row(repo, c).artillery == 0:
			code = c
			break
	assert_ne(code, "", "a crown unit with guns, or with none")
	Play.place(repo, s, code, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var id := SiegeOpening.open_units(repo, s, town, repo.resolve_realm("player_realm"), [code], "task_test")
	if not guns:
		_trim(s, code, 300)
	var def: Array = ArmyGround.defenders_of(repo, s, town)
	assert_false(def.is_empty(), "the town has defenders (its militia)")
	_trim(s, def[0], defenders)
	for i in range(1, def.size()):
		_trim(s, def[i], 0)
	assert_eq(SiegeSystem.garrison_fit(repo, s, town), defenders)
	assert_eq(s.siege.sieges[id].integrity, 1000, "walls open whole")
	return {"s": s, "town": town, "id": id, "code": code, "def": def[0]}


## Leaves exactly `men` fit in unit `code`: the rest are wounded.
func _trim(s: GameState, code: String, men: int) -> void:
	var extra := ArmySystem.fit_count(repo, s, code) - men
	assert_true(extra >= 0, "%s has %d men" % [code, men])
	var changes: Array[MenMove.OfCohort] = []
	for cid: String in s.force.military_rosters[code]["cohort_ids"]:
		var take := mini(extra, int(s.force.military_cohorts[cid]["fit"]))
		if take > 0:
			changes.append(MenMove.OfCohort.new(cid, "fit", "wounded", take))
			extra -= take
	if not changes.is_empty():
		assert_true(MilitaryRoster.transition(repo, s, "trim:%s:%d" % [code, men], changes, "test trim").is_ok())
	assert_eq(ArmySystem.fit_count(repo, s, code), men)


func _treasury(s: GameState) -> int:
	return int(float(WorldFigures.value_of(repo, s, "metrics.treasury")))


## --- the data ----------------------------------------------------------------

func test_the_rates_are_data() -> void:
	var rates := func(works: String) -> Array: return [repo.siege_tactics[works].gun_damage, repo.siege_tactics[works].engine_damage]
	assert_eq(rates.call("town"), [0, 0], "an open town has no works to batter")
	assert_eq(rates.call("walls"), [40, 40])
	assert_eq(rates.call("citadel"), [25, 0], "a citadel stands guns better, and engines do it no harm")
	assert_eq(int(repo.bal("siege_guns_at_once")), 10)
	for key: String in ["siege_engine_man_days", "siege_engine_gold", "siege_engine_crew",
			"siege_repair_per_100_men", "siege_harm_stays_permille", "siege_engine_wear_days", "siege_breach_integrity"]:
		assert_true(int(repo.bal(key)) > 0, key)


## --- the hand fixture: engines × damage against repair ------------------------

func test_batter_against_repair() -> void:
	# walls 40 a crewed engine, 200 defenders would mend 20 a day
	assert_eq(SiegeTactics._batter(1000, 0, 20), 1000, "never above 1000")
	assert_eq(SiegeTactics._batter(1000, 40, 20), 980, "1000 − 40 + 20")
	assert_eq(SiegeTactics._batter(940, 80, 20), 880, "940 − 80 + 20")
	assert_eq(SiegeTactics._batter(760, 120, 20), 660, "760 − 120 + 20")
	assert_eq(SiegeTactics._batter(100, 120, 20), 0, "never below 0, and no repair at 0")
	assert_eq(SiegeTactics._batter(0, 0, 20), 0, "rubble is not mended")


func test_engines_against_repair_day_by_day_to_a_breach() -> void:
	# 300 men: engines 100 (an engine every 300 man-days = 3 days, 50 gold
	# each), bombard 60 (3 crews of 20), blockade 140. 100 defenders mend 10 a
	# day. No guns. Walls take 40 a crewed engine. Hand-computed:
	#  day  built  crewed  integrity
	#   1     0      0     1000          (work 100)
	#   2     0      0     1000          (work 200)
	#   3     1      1      970          1000 − 40 + 10
	#   4,5   1      1      940, 910
	#   6     2      2      840          910 − 80 + 10
	#   7,8   2      2      770, 700
	#   9     3      3      590          700 − 120 + 10
	#  10,11  3      3      480, 370
	#  12     4      3      260          four engines, three crews
	#  13     4      3      150          ≤ 200: the breach
	var f := _walled(100)
	var s: GameState = f["s"]
	var id: String = f["id"]
	WorldLedger.apply(repo, s, "metrics.treasury", 1000.0, "test purse", "test")
	var gold := _treasury(s)
	assert_false(SiegeTactics._allocate(repo, s, id, {"engines": 100, "bombard": 60, "blockade": 140}).has("error"))
	var want := [1000, 1000, 970, 940, 910, 840, 770, 700, 590, 480, 370, 260, 150]
	var built := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4]
	var rec: Siege = s.siege.sieges[id]
	for d in want.size():
		SiegeTactics._bombard(repo, s, id)
		rec = s.siege.sieges[id]
		assert_eq(rec.integrity, int(want[d]), "integrity on day %d" % (d + 1))
		assert_eq(rec.engines_built, int(built[d]), "engines on day %d" % (d + 1))
		assert_eq(rec.breach, d == 12, "breach on day %d" % (d + 1))
	assert_eq(gold - _treasury(s), 4 * 50, "four engines at 50 gold")
	assert_eq(rec.engine_wear, 11, "built engines fired days 3..13, none worn yet")
	var kinds: Array = rec.history.map(func(h: Siege.Line) -> String: return h.kind)
	assert_eq(kinds.count("engine_built"), 4)
	assert_eq(kinds.count("breach"), 1)
	var line: Siege.Line = rec.history.filter(func(h: Siege.Line) -> bool: return h.kind == "breach")[0]
	assert_string_contains(Words.text(NameAnswers.of(repo, s), line.reason), "150/1000")
	SiegeTactics._bombard(repo, s, id)
	rec = s.siege.sieges[id]
	assert_eq(rec.integrity, 40, "the engines keep firing: 150 − 120 + 10")
	assert_true(rec.breach, "the breach stays")
	kinds = rec.history.map(func(h: Siege.Line) -> String: return h.kind)
	assert_eq(kinds.count("breach"), 1, "the breach is told once")


func test_an_engine_waits_for_its_gold() -> void:
	var f := _walled(100)
	var s: GameState = f["s"]
	var id: String = f["id"]
	WorldLedger.apply(repo, s, "metrics.treasury", -float(_treasury(s)) + 49.0, "test purse", "test")
	assert_eq(_treasury(s), 49)
	SiegeTactics._allocate(repo, s, id, {"engines": 300})
	SiegeTactics._bombard(repo, s, id)
	var rec: Siege = s.siege.sieges[id]
	assert_eq(rec.engines_built, 0, "49 gold buys no engine")
	assert_eq(rec.engine_work, 300, "the finished work waits, never banked past one engine")
	assert_eq(_treasury(s), 49)
	WorldLedger.apply(repo, s, "metrics.treasury", 1.0, "test purse", "test")
	SiegeTactics._bombard(repo, s, id)
	rec = s.siege.sieges[id]
	assert_eq(rec.engines_built, 1, "paid: 300 + 300 work, one engine, the rest waits")
	assert_eq(rec.engine_work, 300)
	assert_eq(_treasury(s), 0)


func test_a_built_engine_wears_out() -> void:
	repo.balance["siege_engine_wear_days"] = 2.0
	var f := _walled(100)
	var s: GameState = f["s"]
	var id: String = f["id"]
	var rec: Siege = s.siege.sieges[id]
	s.siege.siege_to_write(id)._bombarded(2, rec.engine_work, rec.engine_wear, rec.integrity, false)
	SiegeTactics._allocate(repo, s, id, {"bombard": 20})
	SiegeTactics._bombard(repo, s, id)
	rec = s.siege.sieges[id]
	assert_eq(rec.engines_built, 2, "one day of firing")
	SiegeTactics._bombard(repo, s, id)
	rec = s.siege.sieges[id]
	assert_eq(rec.engines_built, 1, "two days: one engine lost")
	assert_eq(rec.engine_wear, 0, "the count restarts")
	var last: Siege.Line = rec.history.back()
	assert_eq(last.kind, "engine_worn")


## However many guns and men are there, siege_guns_at_once of them fire; engines need none of that room.
func test_at_most_ten_guns_fire_at_once() -> void:
	var f := _walled(0, "walls", true)
	var s: GameState = f["s"]
	var id: String = f["id"]
	var men := SiegeTactics.pool(repo, s, id)
	var ready := SiegeTactics.battery(repo, s, s.siege.sieges[id], 0)
	assert_gt(ready.present, 10, "more guns than find room")
	assert_eq([ready.guns, ready.manned(men), ready.harm(men)], [10, 10, 400], "ten guns at 40 each")
	assert_eq(ready.harm(199), 360, "nine crews of 20 men")
	ready = SiegeTactics.battery(repo, s, s.siege.sieges[id], 2)
	assert_eq([ready.manned(240), ready.engines_manned(240), ready.harm(240)], [12, 2, 480], "two engines beside them")
	SiegeTactics._allocate(repo, s, id, {"bombard": men})
	SiegeTactics._bombard(repo, s, id)
	assert_eq(s.siege.sieges[id].integrity, 600, "1000 − 10 × 40, and nobody mends")
	assert_eq(s.siege.sieges[id].engine_wear, 0, "guns never wear")


## Before a citadel no engine is built or paid for, and one that stands there from before does nothing.
func test_engines_do_a_citadel_no_harm() -> void:
	var f := _walled(0, "citadel")
	var s: GameState = f["s"]
	var id: String = f["id"]
	WorldLedger.apply(repo, s, "metrics.treasury", 1000.0, "test purse", "test")
	var gold := _treasury(s)
	s.siege.siege_to_write(id)._bombarded(3, 0, 0, 1000, false)
	SiegeTactics._allocate(repo, s, id, {"engines": 200, "bombard": 100})
	for i in 3:
		SiegeTactics._bombard(repo, s, id)
	var rec: Siege = s.siege.sieges[id]
	assert_eq([rec.integrity, rec.engines_built, rec.engine_work, rec.engine_wear], [1000, 3, 0, 0])
	assert_eq(_treasury(s), gold, "no gold spent")


func test_guns_break_a_citadel() -> void:
	var f := _walled(0, "citadel", true)
	var s: GameState = f["s"]
	var id: String = f["id"]
	SiegeTactics._allocate(repo, s, id, {"bombard": 200})
	var days := 0
	while not s.siege.sieges[id].breach and days < 10:
		SiegeTactics._bombard(repo, s, id)
		days += 1
	assert_eq([days, s.siege.sieges[id].integrity], [4, 0], "ten guns at 25 each: 750, 500, 250, 0")


## A fifth of the day's harm stays, however many mend the works; on a day without fire they mend what they can.
func test_no_garrison_mends_all_that_the_fire_knocks_down() -> void:
	for case: Array in [["walls", 320, 9], ["citadel", 200, 16]]:
		var f := _walled(100, case[0], true)
		var s: GameState = f["s"]
		var id: String = f["id"]
		repo.balance["siege_repair_per_100_men"] = 1000.0
		SiegeTactics._allocate(repo, s, id, {"bombard": 200})
		var day := SiegeTactics.wall_day(repo, s, s.siege.sieges[id], SiegeTactics.battery(repo, s, s.siege.sieges[id], 0), 200)
		assert_eq([day.repair, day.days], [case[1], case[2]], case[0])
		SiegeTactics._bombard(repo, s, id)
		assert_eq(s.siege.sieges[id].integrity, 1000 - day.harm + day.repair)
		SiegeTactics._allocate(repo, s, id, {"bombard": 0})
		SiegeTactics._bombard(repo, s, id)
		assert_eq(s.siege.sieges[id].integrity, 1000, "the guns were silent")


## Until his realm has mastered the bombard the king's guns take nothing off walls or a citadel, and are
## served by nobody: the men who would crew them serve the engines.
func test_without_the_bombard_the_crowns_guns_break_nothing() -> void:
	for works: String in ["walls", "citadel"]:
		var f := _walled(0, works, true, false)
		var s: GameState = f["s"]
		var id: String = f["id"]
		var ready := SiegeTactics.battery(repo, s, s.siege.sieges[id], 0)
		assert_eq([ready.present > 10, ready.guns, ready.harm(400)], [true, 0, 0], works)
		SiegeTactics._allocate(repo, s, id, {"bombard": 200})
		SiegeTactics._bombard(repo, s, id)
		assert_eq(s.siege.sieges[id].integrity, 1000, works)
		assert_eq(SiegeTactics.battery(repo, s, s.siege.sieges[id], 2).harm(40), 80 if works == "walls" else 0, "two engines on " + works)
		SuiteData.master(repo, s, "bombard")
		SiegeTactics._bombard(repo, s, id)
		assert_lt(s.siege.sieges[id].integrity, 1000, "mastered: " + works)


## The choice of another thing shuts no wall to the king: his engines breach it.
func test_a_king_who_chose_otherwise_breaches_walls_by_engines() -> void:
	var f := _walled(100, "walls", true, false)
	var s: GameState = f["s"]
	var id: String = f["id"]
	SuiteData.master(repo, s, "masons_school")
	WorldLedger.apply(repo, s, "metrics.treasury", 1000.0, "test purse", "test")
	SiegeTactics._allocate(repo, s, id, {"engines": 100, "bombard": 60})
	var days := 0
	while not s.siege.sieges[id].breach and days < 30:
		SiegeTactics._bombard(repo, s, id)
		days += 1
	assert_eq(days, 13, "as fast as a king without guns: the day-by-day fixture above")


## Another realm chooses nothing: its guns break walls from the first Renaissance tier on.
func test_another_realms_guns_break_walls_by_its_tier() -> void:
	var s := SuiteData.campaign(repo, 7)
	var raider := repo.resolve_realm("raider_realm")
	var crown := repo.resolve_realm("player_realm")
	var town: String = repo.burgs.keys().filter(func(t: String) -> bool: return TownWalls.works_of(repo, s, t) == "walls")[0]
	assert_eq(SiegeTactics._gun_damage(repo, s, raider, town), 40 if DevelopmentSystem.tier(s, raider, "renaissance") > 0 else 0)
	for realm: String in [raider, crown]:
		DevelopmentSystem.move(repo, s, realm, "renaissance", 300, Msg.make("test"))
	assert_eq([SiegeTactics._gun_damage(repo, s, raider, town), SiegeTactics._gun_damage(repo, s, crown, town)], [40, 0])


func test_an_open_town_is_not_bombarded() -> void:
	var s := SuiteData.campaign(repo, 7)
	repo = SuiteData.no_clearance(repo)
	var raider := repo.resolve_realm("raider_realm")
	var towns: Array = repo.burgs.keys()
	towns.sort()
	var town := ""
	for t: String in towns:
		if MapOwnership.town_holder(repo, s, t) == raider and TownWalls.works_of(repo, s, t) == "town":
			town = t
			break
	assert_ne(town, "", "an open raider town")
	var code: String = Play.land_regiments(repo, 300)[0]
	Play.place(repo, s, code, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var id := SiegeOpening.open_units(repo, s, town, repo.resolve_realm("player_realm"), [code], "task_test")
	WorldLedger.apply(repo, s, "metrics.treasury", 1000.0, "test purse", "test")
	var gold := _treasury(s)
	SiegeTactics._allocate(repo, s, id, {"engines": 200})
	for i in 3:
		SiegeTactics._bombard(repo, s, id)
	assert_eq(s.siege.sieges[id].engines_built, 0, "no engines for an open town")
	assert_eq(_treasury(s), gold, "no gold spent")
	assert_eq(s.siege.sieges[id].integrity, 0)


func test_fit_guns() -> void:
	var code := ""
	for c: String in Play.land_regiments(repo, 1):
		if Units.row(repo, c).artillery > 0:
			code = c
			break
	if code == "":
		pass_test("no artillery unit on this pack")
		return
	var s := SuiteData.campaign(repo, 7)
	var reg := Units.row(repo, code, s)
	var guns := reg.artillery
	assert_eq(SiegeTactics._fit_guns(repo, s, code), guns, "every gun crewed at full strength")
	var cap := ArmySystem.personnel_capacity(repo, reg)
	_trim(s, code, cap / 2)
	@warning_ignore("integer_division")
	assert_eq(SiegeTactics._fit_guns(repo, s, code), guns * (cap / 2) / cap, "half the men, half the guns")


## --- the works factor ---------------------------------------------------------------

func test_works_permille_hand_fixture() -> void:
	# walls infantry defend 1300: scaled = 1000 + 300 × I / 1000
	assert_eq(ArmyTerrain.works_permille(1300, 1000, false), 1300, "whole walls: the full works")
	assert_eq(ArmyTerrain.works_permille(1300, 500, false), 1150, "half the walls: half the bonus")
	assert_eq(ArmyTerrain.works_permille(1300, 0, false), 1000, "a breach: none")
	# a seat holder already has the full works: scaled / full
	assert_eq(ArmyTerrain.works_permille(1300, 1000, true), 1000, "nothing taken from whole walls")
	assert_eq(ArmyTerrain.works_permille(1300, 500, true), 884, "1150000 / 1300 = 884")
	assert_eq(ArmyTerrain.works_permille(1300, 0, true), 769, "1000000 / 1300 = 769")
	assert_eq(ArmyTerrain.works_permille(1000, 0, true), 1000, "an arm the walls do not help")


func _works_factor(s: GameState, code: String) -> Dictionary:
	var out := BattleStrength.unit(repo, s, code, false)
	assert_false(out.has("error"), str(out.get("error", "")))
	for fac: Dictionary in out["factors"]:
		if String(fac["source"]) == "town:works":
			return fac
	return {}


func test_the_works_factor_follows_the_walls() -> void:
	var f := _walled(100)
	var s: GameState = f["s"]
	var def: String = f["def"]
	var rec: Siege = s.siege.sieges[f["id"]]
	assert_true(_works_factor(s, def).is_empty(), "no battle at the town: no factor")
	s.battle.add_battle(Battle.from_dict({"id": 9999, "att": {"units": [f["code"]]}, "def": {"units": [def]}, "town": f["town"]}))
	assert_ne(ArmyTerrain.works_of(repo, Units.row(repo, def, s), s), "", "the militia holds the seat")
	var whole := _works_factor(s, def)
	assert_eq(int(whole.get("permille", -1)), 1000, "whole walls: the seat's works as they are")
	assert_eq(int(whole["reason"]["params"]["integrity"]), 1000, "the reason names the walls' integrity")
	# the militia is foot and archers: its factor lies between those of the two arms' rows
	var foot := repo.army_town_defence["walls|infantry"].defend
	var bows := repo.army_town_defence["walls|archers"].defend
	s.siege.siege_to_write(f["id"])._bombarded(rec.engines_built, rec.engine_work, rec.engine_wear, 500, false)
	var half := int(_works_factor(s, def)["permille"])
	assert_between(half, ArmyTerrain.works_permille(foot, 500, true), ArmyTerrain.works_permille(bows, 500, true), "half the bonus")
	s.siege.siege_to_write(f["id"])._bombarded(rec.engines_built, rec.engine_work, rec.engine_wear, 500, true)
	var broken := int(_works_factor(s, def)["permille"])
	assert_between(broken, ArmyTerrain.works_permille(foot, 0, true), ArmyTerrain.works_permille(bows, 0, true), "a breach: none of it")
	assert_lt(broken, half)
	assert_true(_works_factor(s, f["code"]).is_empty(), "the attacker gets no works")
