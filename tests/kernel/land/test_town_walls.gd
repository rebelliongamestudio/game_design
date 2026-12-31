extends GutTest
## The walls the crown pays for (TOWN_WALL, TownWalls, GAME_RULES.md "Sieges and raids"), and the one
## way to ask for a town's works.

const SuiteData := preload("res://tests/suite_data.gd")
const SourceCode := preload("res://tests/source_code.gd")

## Who may read what the pack says of a town's works: the row itself and TownWalls.
const READERS: Array[String] = ["res://scripts/kernel/land/burg.gd", "res://scripts/kernel/land/town_walls.gd"]

var repo: DataRepository
var s: GameState
var sys: ActionSystem
var town: String   ## an open town of the realm
var gold: int
var days: int


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 12345)
	sys = ActionSystem.new(repo)
	gold = int(repo.bal("town_wall_gold"))
	days = int(repo.bal("town_wall_days"))
	s.realm.treasury = gold * 10.0
	town = __town("town")


## The first town of the realm, in code order, with these works.
func __town(works: String) -> String:
	return TownStores.realm_towns(repo, s).filter(func(t: String) -> bool: return TownWalls.works_of(repo, s, t) == works)[0]


func __refusal(of: String) -> String:
	return Msg.key_of(sys.validate(ActionRequest.make("TOWN_WALL", {"town": of}), s))


func __order() -> void:
	assert_true(sys.execute(ActionRequest.make("TOWN_WALL", {"town": town}), s).ok)


## `count` days of work; the towns whose wall stood with the last of them.
func __work(count: int) -> Array[String]:
	var stood: Array[String] = []
	for i in count:
		s.day += 1
		stood = TownWalls.standing(s)
		TownWalls.work_day(repo, s, Siege.towns(s))
	return TownWalls.standing(s).filter(func(of: String) -> bool: return not of in stood)


func __besiege() -> void:
	s.siege.put("s1", Siege._opened(town, "raiders", repo.resolve_realm("player_realm"), s.absolute_day(), false))


func test_a_wall_costs_its_gold_and_counts_once_it_stands() -> void:
	var before := TownMilitia.defend_power(repo, s, town)
	__order()
	assert_eq(int(s.realm.treasury), gold * 9, "its price and no fee")
	assert_eq(s.land.walls().map(func(wall: TownWall) -> String: return wall.town), [town])
	assert_eq(__work(days - 1), [] as Array[String])
	assert_eq(TownWalls.works_of(repo, s, town), "town", "a wall in building is none")
	assert_eq(TownMilitia.defend_power(repo, s, town), before)
	assert_eq(__work(1), [town] as Array[String])
	assert_eq(TownWalls.works_of(repo, s, town), "walls")
	assert_true(TownWalls.has_walls(repo, s, town))
	assert_gt(TownMilitia.defend_power(repo, s, town), before, "its militia is stronger behind it")
	assert_eq(s.land.town(town).wall.built, s.absolute_day())
	assert_eq(__work(1), [] as Array[String], "no work is left")


## The besieger of a town walled so needs ladders, as at any walled town.
func test_a_siege_meets_the_new_wall() -> void:
	var open_id := SiegeOpening._open(repo, s, town, "raiders", false)
	assert_true(SiegeStorm.possible(repo, s, s.siege.sieges[open_id]))
	s.siege.sieges.clear()
	__order()
	__work(days)
	var id := SiegeOpening._open(repo, s, town, "raiders", false)
	assert_eq(s.siege.sieges[id].integrity, 1000)
	assert_false(SiegeStorm.possible(repo, s, s.siege.sieges[id]))


func test_the_work_rests_under_siege_and_in_other_hands() -> void:
	__order()
	__work(10)
	__besiege()
	__work(5)
	assert_eq(s.land.town(town).wall.done, 10, "under siege")
	s.siege.sieges.clear()
	MapOwnership.set_owner(repo, s, repo.burgs[town].province_code, repo.resolve_realm("raider_realm"), Msg.make("manor.reason.begun"))
	__work(5)
	assert_eq(s.land.town(town).wall.done, 10, "in other hands")


func test_what_is_refused() -> void:
	assert_eq(__refusal("nowhere"), "order.refused.not_realm_town")
	var abroad: String = repo.burgs.keys().filter(func(t: String) -> bool: return not TownStores.is_realm_town(repo, s, t))[0]
	assert_eq(__refusal(abroad), "order.refused.not_realm_town")
	assert_eq(__refusal(__town("walls")), "order.refused.town_walled")
	assert_eq(__refusal(__town("citadel")), "order.refused.town_walled")
	__besiege()
	assert_eq(__refusal(town), "order.refused.wall_besieged")
	s.siege.sieges.clear()
	s.realm.treasury = gold - 1.0
	s.realm.lord_gold = 0.0
	assert_eq(__refusal(town), "order.refused.no_gold")
	s.realm.treasury = gold * 2.0
	__order()
	assert_eq(__refusal(town), "order.refused.wall_in_building")
	__work(days)
	assert_eq(__refusal(town), "order.refused.town_walled")


## The town's card says the price and the days before the order is given, then how far the work is.
func test_the_card_says_its_terms_and_how_far_it_is() -> void:
	var offers := func() -> Array:
		return MapCards.burg_card(repo, s, town).actions.filter(func(o: OrderOffer) -> bool: return o.request.action_code == "TOWN_WALL")
	var said := func() -> String: return Words.text(NameAnswers.of(repo, s), MapCards.burg_card(repo, s, town).fact("wall").text)
	var text := Words.text(NameAnswers.of(repo, s), (offers.call()[0] as OrderOffer).short)
	for part: String in [Msg.grouped(gold), str(days)]:
		assert_string_contains(text, part)
	assert_true((offers.call()[0] as OrderOffer).allowed())
	assert_eq(String(MapCards.burg_card(repo, s, town).fact("wall").text["key"]), "card.wall.none", "and that a wall wants men")
	assert_eq(MapCards.burg_card(repo, s, town).actions[0].request.action_code, "TOWN_WALL", "in sight, before the spy")
	s.realm.treasury = gold - 1.0
	s.realm.lord_gold = 0.0
	assert_eq(String((offers.call()[0] as OrderOffer).error["key"]), "order.refused.no_gold", "before the click")
	s.realm.treasury = gold
	__order()
	assert_eq(offers.call(), [])
	assert_string_contains(said.call(), str(days))
	__work(days)
	assert_string_contains(said.call(), Words.text(NameAnswers.of(repo, s), Calendar.date_of_day(s.absolute_day())))
	assert_true("walls" in MapCards.burg_card(repo, s, town).features)


## The Marshal speaks of the open towns while a wall can still be finished in time, until one is ordered.
func test_the_marshal_reminds_the_king_in_time() -> void:
	var told := func() -> Array:
		return ConcernScanner._scan(s, repo).filter(func(c: Dictionary) -> bool: return c["metric"] == ConcernScanner.OPEN_TOWNS)
	for month: int in [13, 17]:
		s.tick = month
		assert_eq(told.call(), [], "not in month %d" % month)
	s.tick = 14
	assert_eq(told.call().map(func(c: Dictionary) -> String: return c["seat"]), ["marshal"])
	__order()
	assert_eq(told.call(), [])


## A council that proposes orders answers it with the most exposed town, while the treasury stays over the
## Steward's line.
func test_the_marshal_proposes_the_most_exposed_town() -> void:
	var proposed := func() -> Array:
		return SuggestionGenerator.new(repo, sys)._candidates_for({"metric": ConcernScanner.OPEN_TOWNS}, s)
	s.realm.treasury = ConcernScanner.line_of(s, repo, "treasury") + gold
	assert_eq((proposed.call()[0]["request"] as ActionRequest).params["town"], TownWalls.most_exposed(repo, s, Siege.towns(s)))
	assert_eq(TownWalls.works_of(repo, s, TownWalls.most_exposed(repo, s, Siege.towns(s))), "town")
	s.realm.treasury -= 1.0
	assert_eq(proposed.call(), [])


## A day of the engine works on it, and the king has a letter when it stands.
func test_the_day_works_on_it_and_the_letter_tells() -> void:
	__order()
	s.land.wall_to_write(town).done = days - 1
	var engine := TickEngine.new(repo)
	assert_true(engine.advance_day(s))
	assert_true(s.land.town(town).wall.stands())
	assert_eq(s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "wall").size(), 1)


func test_a_save_keeps_it() -> void:
	__order()
	__work(3)
	var saved := s.to_dict()
	var back := SuiteData.load_save(repo, JSON.parse_string(JSON.stringify(saved)))
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(saved))
	assert_eq([back.land.town(town).wall.days, back.land.town(town).wall.done, back.land.town(town).wall.stands()], [days, 3, false])


## Every rule and every picture asks TownWalls: whoever read the pack would not see a wall the crown built.
func test_only_town_walls_reads_what_the_pack_says() -> void:
	var asked := RegEx.create_from_string("\\.works\\(\\)|\\.has_walls\\(\\)|(?<!card|field)\\.features\\b")
	for path: String in SourceCode.scripts():
		if not path in READERS:
			var found := asked.search(SourceCode.of(path))
			assert_null(found, "%s asks the pack for a town's works: %s" % [path, found.get_string() if found != null else ""])
