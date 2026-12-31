extends GutTest
## `kernel.sight` (SightAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what the king knows, asked by code.
## It answers what the rules of sight say, no more: checked against them as a reign opens, with a foe in
## contact and in battle, and with a foe that was lost from sight, in DEV MODE and out of it.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var k: Kernel
var __dev := false


func before_each() -> void:
	__dev = DevMode.on
	DevMode.on = false
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.data.balance["player_sight_km"] = 12.0
	k.post(&"start_campaign", [11])
	k.step()


func after_each() -> void:
	DevMode.on = __dev


func __edit(edit: Callable) -> void:
	k.post(&"fixture", [edit])
	k.step()


## Every foe far off but the first, which stands `off_m` from an own unit; both of them.
func __one_foe_near(off_m: int) -> Array[String]:
	var foes: Array = k.state.force.foes.keys()
	foes.sort()
	var foe: String = foes[0]
	var own := String(Play.land_regiments(k.data)[0])
	var at := EnemyHost.home_m(k.data, k.state, k.state.force.foes[foe].host)
	__edit(func(s: GameState) -> void:
		Play.park_army(k.data, s, at)
		Play.place(k.data, s, own, at, ArmySystem.ORDER_STANDBY)
		for code: String in foes:
			Play.place(k.data, s, code, at + Vector2i(0, 500000), ArmySystem.ORDER_STANDBY)
		Play.place(k.data, s, foe, at + Vector2i(off_m, 0), ArmySystem.ORDER_STANDBY)
		Sight.update(k.data, s))
	return [own, foe]


## Each answer beside what the rules say of the same state.
func __agrees(when: String) -> void:
	for dev: bool in [false, true]:
		DevMode.on = dev
		var said := "%s, DEV MODE %s" % [when, dev]
		__armies_agree(said)
		__land_agrees(said)
	DevMode.on = false


func __armies_agree(said: String) -> void:
	var repo := k.data
	var s := k.state
	var seen := Sight.seen_foes(repo, s)
	var own: Array = Units.regiments_of(repo, repo.resolve_realm("player_realm"), s).map(
		func(unit: Unit) -> String: return unit.regiment_code)
	assert_eq(Array(k.sight.units()), own + seen, said + ": its own, then the seen")
	var wrong: Array[String] = []
	for code: String in s.force.army_roster.keys() + s.force.foes.keys():
		var foe := Units.is_foe(s, code)
		var men := Sight.men_of(repo, s, code)
		if foe and not DevMode.on:
			men = Sight.about(repo, men, int(repo.bal("player_sight_estimate_quality")), 0)
		var shape := Sight.scout_shape(repo, s, code)
		var told: Sight.ScoutShape = k.sight.scouting().get(code)
		if k.sight.sees(code) != (code in seen) or k.sight.reckoned_men(code) != men \
				or k.sight.men_drawn(code) != BattleReports.men_drawn(repo, s, code) \
				or k.sight.awaits_report(code) != BattleReports.awaits_report(repo, s, code) \
				or __values(told) != __values(shape):
			wrong.append(code)
	assert_eq(wrong, [] as Array[String], said)
	assert_eq(k.sight.ghosts().map(__values), Sight._ghosts(repo, s).map(__values), said + ": the ghosts")
	assert_eq(k.sight.abandoned_camps(), Sight.abandoned_camps(repo, s), said + ": the abandoned camps")
	assert_eq(k.sight.enemy_roads().map(__values), EnemyFood.roads(repo, s).map(__values), said + ": the enemy's roads")
	assert_eq(k.sight.enemy_camps().keys(), Array(EnemyFood.known_camps(repo, s)), said + ": his camps")
	var fighting := 0
	for battle: Battle in s.battle.battles:
		for code: String in battle.att.units + battle.def.units:
			fighting += 1
			assert_eq(__values(k.sight.strengths()[code]), __values(KnownStrength.of(repo, s, battle, code)), said)
	assert_eq(k.sight.strengths().size(), fighting, said)


func __land_agrees(said: String) -> void:
	var repo := k.data
	var s := k.state
	var cells: Array = MapEconomy.manors(repo).keys()
	var full := cells.filter(func(cell: int) -> bool: return Intel.level(repo, s, MapTarget.manor(cell)) == "full")
	assert_eq(Array(k.sight.manors_in_full()), full, said + ": the manors known in full")
	assert_eq(k.sight.manor_bars().map(__bar), ManorBars.rows(repo, s).map(__bar), said + ": the bars")
	assert_eq(__bar(k.sight.manor_bar(cells[0])), __bar(ManorBars.row_of(repo, s, cells[0])), said)


func __bar(bar: ManorBar) -> Array:
	return [] if bar == null else [bar.cell, bar.estimate, __values(bar.people), __values(bar.worth)]


## The fields of an answer, to compare two of them by value.
func __values(of: Object) -> Array:
	if of == null:
		return []
	return of.get_property_list().filter(func(p: Dictionary) -> bool: return p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE != 0) \
		.map(func(p: Dictionary) -> Variant:
			var held: Variant = of.get(p["name"])
			return __values(held) if held is UnitSign else held)


func test_as_the_reign_opens() -> void:
	__agrees("the opening")


func test_with_a_foe_in_contact_and_in_battle() -> void:
	var pair := __one_foe_near(100)
	assert_true(k.sight.sees(pair[1]), "he stands beside us")
	__agrees("a foe in contact")
	__edit(func(s: GameState) -> void: Play.in_battle(s, pair))
	assert_has(k.sight.strengths(), pair[0])
	assert_true(k.sight.strengths()[pair[1]].estimate, "a foe's is an estimate")
	__agrees("a battle")


func test_with_a_foe_lost_from_sight() -> void:
	var pair := __one_foe_near(1000)
	assert_eq(k.sight.ghosts().size(), 0, "he is seen: no ghost")
	var was := k.state.force.foes[pair[1]].at()
	__edit(func(s: GameState) -> void: Play.place(k.data, s, pair[1], was + Vector2i(60000, 0), ArmySystem.ORDER_STANDBY))
	assert_false(k.sight.sees(pair[1]), "a step that takes him out of sight changes the answer")
	assert_false(pair[1] in k.sight.units())
	assert_eq([k.sight.ghosts()[0].sign.code, k.sight.ghosts()[0].at], [pair[1], was], "his ghost stands where he was")
	__agrees("a foe lost from sight")


## The foes in sight are kept over steps that change nothing they rest on; each of these is something.
func test_every_change_that_sight_rests_on_is_noticed() -> void:
	var pair := __one_foe_near(1000)
	assert_true(k.sight.sees(pair[1]))
	__edit(func(s: GameState) -> void: s.court.close_event())
	assert_true(k.sight.sees(pair[1]), "a step that moved nobody")
	__edit(func(s: GameState) -> void: Play.place(k.data, s, pair[0], s.force.regiments[pair[0]].at() + Vector2i(60000, 0), ArmySystem.ORDER_STANDBY))
	__agrees("our own unit went away")
	assert_false(k.sight.sees(pair[1]))
	pair = __one_foe_near(1000)
	assert_true(k.sight.sees(pair[1]))
	__edit(func(s: GameState) -> void:
		for id: String in UnitRoster.cohort_ids_of(s, pair[1]):
			var fallen := s.force.military_cohorts[id].clone()   # replaced, never edited in place
			fallen.fit = 0
			fallen.wounded = 0
			s.force.put_cohort(id, fallen))
	assert_false(MilitaryRoster.has_living(k.state, pair[1]))
	assert_true(MilitaryRoster.has_living(k.state, pair[0]))
	__agrees("the last of his men fell")
	assert_false(k.sight.sees(pair[1]))


## A town bought across the border comes over with its manor's province, and the crown sees from it at once.
func test_a_town_that_joins_the_realm_is_looked_out_from_at_once() -> void:
	var repo := k.data
	var crown := repo.resolve_realm("player_realm")
	var pair := __one_foe_near(1000)
	var town := ""
	for code: String in repo.burgs:
		var at := MapManors.town_point_m(repo, code)
		if k.state.land.realm_of_town(code) != crown and Sight._viewers_m(repo, k.state).all(func(from: Vector2i) -> bool:
				return not MapCoords.within_m(at, from, 2 * Sight.sight_m(repo))):
			town = code
			break
	assert_ne(town, "", "a town abroad, far from all of ours")
	__edit(func(s: GameState) -> void: Play.place(repo, s, pair[1], MapManors.town_point_m(repo, town), ArmySystem.ORDER_STANDBY))
	assert_false(k.sight.sees(pair[1]))
	var cell := MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)
	__edit(func(s: GameState) -> void: Annexation.join(repo, s, [cell], s.land.provinces_of(crown)[0], "a test", MilitaryCohort.held_by_field(s, s.land.province_of(cell))))
	assert_eq(k.state.land.realm_of_town(town), crown)
	__agrees("the town is ours")
	assert_true(k.sight.sees(pair[1]))


func test_a_marching_unit_scouts() -> void:
	var own := String(Play.land_regiments(k.data)[0])
	__edit(func(s: GameState) -> void:
		var record := Regiment.edit_of(s, own)
		ArmyRoute.set_march_m(k.data, s, own, record.at() + Vector2i(40000, 0)))
	assert_true(k.sight.scouting().has(own))
	__agrees("a march")


## Everybody is handed the same answer, so nobody may change it.
func test_what_is_kept_is_shared_and_read_only() -> void:
	__one_foe_near(100)
	for ask: Callable in [k.sight.units, k.sight.foes, k.sight.ghosts, k.sight.scouting, k.sight.strengths, k.sight.manors_in_full]:
		assert_true(ask.call().is_read_only(), ask.get_method())
		assert_same(ask.call(), ask.call(), ask.get_method())


## DEV MODE is switched between steps.
func test_dev_mode_is_answered_at_once() -> void:
	var known := k.sight.manors_in_full().size()
	DevMode.on = true
	assert_gt(k.sight.manors_in_full().size(), known)
	DevMode.on = false
	assert_eq(k.sight.manors_in_full().size(), known)


## With no revision nothing is kept: a state that no kernel steps is asked each time.
func test_a_state_no_kernel_steps_is_read_each_time() -> void:
	var state := SuiteData.campaign(k.data, 11)
	var sight := SightAnswers.new(k.data, func() -> GameState: return state)
	var own := String(Play.land_regiments(k.data)[0])
	assert_false(sight.scouting().has(own))
	ArmyRoute.set_march_m(k.data, state, own, state.force.regiments[own].at() + Vector2i(40000, 0))
	assert_true(sight.scouting().has(own))


func test_without_a_reign_nobody_is_seen() -> void:
	var sight := SightAnswers.new(k.data, func() -> GameState: return null)
	assert_eq(sight.ghosts().size() + sight.scouting().size() + sight.strengths().size(), 0)
	assert_false(sight.units().any(func(code: String) -> bool: return k.units.is_foe(code)), "the pack's own units alone")
	assert_false(sight.sees("nobody"))
