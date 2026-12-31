extends GutTest
## tools/state_rules.gd, what random reigns are held to: the opening state breaks no rule, and a state
## with one thing wrong is told of it.
const SuiteData := preload("res://tests/suite_data.gd")
const StateRules := preload("res://tools/state_rules.gd")

var repo: DataRepository
var s: GameState
var unit: String    ## a regiment of the crown's with a commander
var foe: String


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	var codes: Array = s.force.regiments.keys()
	codes.sort()
	unit = codes.filter(func(c: String) -> bool: return UnitRoster.commander_of(s, c) != "")[0]
	foe = s.force.army_roster.keys().filter(func(c: String) -> bool:
		return ArmySystem.realm_of(repo, c, s) == repo.resolve_realm("raider_realm") and MilitaryRoster.fit(s, c) > 100)[0]


func test_the_opening_state_breaks_no_rule() -> void:
	assert_eq(StateRules.broken(repo, s), [] as Array[String])


func test_a_state_with_one_thing_wrong_is_told_of_it() -> void:
	var cohort := func() -> MilitaryCohort: return s.force.cohort_to_write(UnitRoster.cohort_ids_of(s, unit)[0])
	var wrongs := {
		"does_not_conserve": func() -> void: cohort.call().fit += 1,
		"in the rosters of": func() -> void: s.force.roster_to_write(foe).add_cohort(cohort.call().id),
		"serves in two cohorts": func() -> void: __twin(),
		"commands": func() -> void: s.force.roster_to_write(foe).appoint(1, UnitRoster.commander_of(s, unit), "", "wrong"),
		"are captive": func() -> void: __move(cohort.call(), "captured_current"),
		"was moved by": func() -> void: s.land.set_people(cohort.call().source_province, "rural_population", 9000000),
		"has supplies": func() -> void: Regiment.edit_of(s, unit).supplies = -1,
		"is the crown's and a foe": func() -> void: s.force.put_foe(unit, s.force.regiments[unit].clone()),
		"and has no record": func() -> void: Battle.take_off(s, Battle.ids(s)); s.battle.add_battle(__battle([unit], ["nobody"])),
		"fights in battles": func() -> void: Battle.take_off(s, Battle.ids(s)); s.battle.add_battle(__battle([unit], [foe])); s.battle.add_battle(__battle([unit], [foe], 2)),
		"has nobody on the side": func() -> void: Battle.take_off(s, Battle.ids(s)); s.battle.add_battle(__battle([unit], [])),
		"for a battle that is over": func() -> void: s.battle.add_order(BattleOrder.new(BattleOrder.Request.new("w", 9))),
		"has the seats of": func() -> void: s.land.seat_unit(s.land.seated.keys()[1], s.land.seated.values()[0]),
		"units of the": func() -> void: s.land.stock_to_fill(s.land.stocked_towns()[0]).crown = -5,
		"no regiment of the crown's": func() -> void: s.march.set_line("nobody", SupplyLines._new_record(repo.burgs.keys()[0], 0, 0)),
		"rides to": func() -> void: __rider("nobody"),
		"gold and": func() -> void: HouseBook.edit_of(s, s.realm.houses.keys()[0]).purse = -1,
		"has [\"no such building\"]": func() -> void: SuiteData.stand(s, repo.manors.keys()[0], ["no such building"]),
		"nobody known": func() -> void: s.people.fill_seat("marshal", "nobody"),
		"outside": func() -> void: s.realm.unrest = 101.0,
		"goods in its market": func() -> void: s.market.market_to_write(s.market.provinces.keys()[0]).civil.stock = -1,
		"has a market": func() -> void: s.market.open("nowhere", ProvinceMarket.new()),
		"working hands": func() -> void: s.market.market_to_write(s.market.provinces.keys()[0]).hands = 5000,
	}
	for words: String in wrongs:
		before_each()
		s.day = 1
		(wrongs[words] as Callable).call()
		var said := StateRules.broken(repo, s)
		assert_true(said.any(func(line: String) -> bool: return words in line), "%s: %s" % [words, said])


func test_people_who_go_without_a_word_are_told_of() -> void:
	var before := StateRules.people(s)
	assert_eq(StateRules.moved(before, s), [] as Array[String])
	s.force.drop_cohort(UnitRoster.cohort_ids_of(s, unit)[0])
	assert_eq(StateRules.moved(before, s).size(), 1)


func __move(c: MilitaryCohort, to: String) -> void:
	c.fit -= 1
	c.set_count(to, c.count_of(to) + 1)


func __twin() -> void:
	var c := s.force.military_cohorts[s.force.military_rosters[unit].commander_cohort_id].clone()
	c.id = "twin"
	s.force.put_cohort("twin", c)
	s.force.roster_to_write(unit).add_cohort("twin")


func __battle(att: Array, def: Array, id := 1) -> Battle:
	s.battle.foe_next_id = maxi(s.battle.foe_next_id, id)
	return Battle.from_dict({"id": id, "att": {"units": att}, "def": {"units": def}, "town": ""})


func __rider(target: String) -> void:
	s.post.next_courier_id += 1
	s.post.couriers.append(Courier.new(s.post.next_courier_id, "ordinary", target))
