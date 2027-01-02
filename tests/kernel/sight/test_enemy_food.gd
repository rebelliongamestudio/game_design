extends GutTest
## What the crown knows of the enemy's food (EnemyFood; GAME_RULES.md, "What the king knows of the enemy's food"): the
## news and how long they last, the road and the camp it knows of, the letters and the cards.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const People := preload("res://tests/fixtures/military_people.gd")

var repo: DataRepository
var s: GameState
var main := ""
var town := ""
## The regiment of the crown's that watches the host, and another far off.
var watcher := ""
var ours := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	var land := Play.land_regiments(repo).filter(func(c: String) -> bool: return Units.can_fight(repo, s, c))
	watcher = land[0]
	ours = land[1]
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	var camp := EnemyHost.home_m(repo, s, main)
	for t: String in TownStores.realm_towns(repo, s):
		if town == "" or MapCoords.dist2(Play.town_m(repo, t), camp) < MapCoords.dist2(Play.town_m(repo, town), camp):
			town = t
	s.tick = 20
	s.day = 5
	EnemyMuster._ensure_depots(repo, s)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	__stand_at(Play.town_m(repo, town))


func __stand_at(at: Vector2i) -> void:
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, at, ArmySystem.ORDER_STANDBY)


## The watcher stands where it sees the host, or far from it.
func __watch(on := true) -> void:
	var at := s.force.foes[HostRoad.lead_of(repo, s, main)].at() + Vector2i(0, 7000) if on \
		else Play.town_m(repo, TownStores.depot(repo, s))
	Play.place(repo, s, watcher, at, ArmySystem.ORDER_STANDBY)


func __cut_the_road() -> void:
	var leg := HostRoad._of(repo, s, main).camp_leg
	@warning_ignore("integer_division")
	Play.place(repo, s, ours, MapCoords.pack_to_metres(repo, leg[leg.size() / 3]), ArmySystem.ORDER_STANDBY)


func __news(events: Array) -> Array:
	return events.filter(func(e: HostNews) -> bool: return e.host == main).map(func(e: HostNews.Food) -> String: return e.news)


func test_nobody_knows_of_a_host_that_nobody_saw() -> void:
	var view := Sight.seen_foes(repo, s)
	if not view.is_empty():   # the realm's own watch sees some ground of its own
		__stand_at(EnemyHost.home_m(repo, s, main))
	if Sight.seen_foes(repo, s).is_empty():
		assert_eq(Play.hosts_tell(s, EnemyFood.note_day.bind(repo, s)), [])
		assert_eq(EnemyFood.roads(repo, s).size(), 0)
		assert_false(s.to_dict().has("enemy_food_news"))
		assert_null(EnemyFood.camp_card(repo, s, main))
	else:
		pass_test("the camp itself is in sight")


func test_a_host_in_sight_shows_its_road_from_the_camp_and_it_is_told_once() -> void:
	__watch()
	assert_eq(__news(Play.hosts_tell(s, EnemyFood.note_day.bind(repo, s))), [EnemyFood._FOUND])
	assert_eq(__news(Play.hosts_tell(s, EnemyFood.note_day.bind(repo, s))), [])
	var road := EnemyFood.roads(repo, s)[0]
	assert_eq([road.host, road.age, road.cut_by], [main, 0, ""])
	assert_eq(road.open[0][0], EnemyFood.camp_px(repo, s, main))
	assert_eq(road.beyond.size(), 0)
	assert_true(main in EnemyFood.known_camps(repo, s))
	s.day += 1
	assert_eq(EnemyFood.roads(repo, s)[0].age, 0, "still in sight in the morning")


func test_the_road_ends_where_the_host_was_last_seen_and_is_forgotten_in_the_end() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	var seen_at := EnemyFood.roads(repo, s)[0].open[-1][-1]
	s.sight.enemy_food_news[0].touch()
	__stand_at(EnemyHost.home_m(repo, s, main))
	__watch(false)
	s.day += 3
	if Sight.seen_foes(repo, s).is_empty():
		EnemyFood.note_day(repo, s)
		var road := EnemyFood.roads(repo, s)[0]
		assert_eq(road.open[-1][-1], seen_at)
		assert_eq(road.age, 3)
	s.tick += 1
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ASSEMBLE, "test")
	EnemyFood.note_day(repo, s)
	assert_null(EnemyFood.news_of(s, main), "it is at its camp again")


func test_what_nobody_saw_changes_no_word() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	s.force.host_to_write(main).go_hungry("none")
	s.enemy.mind_to_write(main)._count_empty(true)
	assert_eq(EnemyFood.news_of(s, main).word, EnemyFood._AMPLE)
	assert_eq(__news(Play.hosts_tell(s, EnemyFood.note_day.bind(repo, s))), [EnemyFood.STARVING])
	s.force.host_to_write(main).go_hungry("forage")
	assert_eq(__news(Play.hosts_tell(s, EnemyFood.note_day.bind(repo, s))), [EnemyFood._TIGHT])


func test_our_regiment_on_the_road_cuts_it_in_two_and_the_letter_says_which() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	__cut_the_road()
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	var events := Play.hosts_tell(s, EnemyHostMarch.eat_day.bind(repo, s))
	assert_eq(__news(events), [EnemyFood.CUT])
	var road := EnemyFood.roads(repo, s)[0]
	assert_eq([road.cut_by, road.open.size(), road.beyond.size()], [ours, 1, 1])
	assert_true(road.open[0][-1].is_equal_approx(road.beyond[0][0]), "the two parts meet at the cut")
	var letter := MissiveWriter._host_news(repo, s, events)
	assert_eq(letter.facts.size(), 1)
	assert_string_contains(JSON.stringify(letter.facts[0].to_dict()), "host_food_road_cut")
	Play.place(repo, s, ours, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	s.day += 1
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	assert_eq(__news(Play.hosts_tell(s, EnemyHostMarch.eat_day.bind(repo, s))), [EnemyFood.OPEN])


func test_no_letter_says_of_a_road_what_the_map_does_not_show() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	var event: HostNews.Food = HostNews.of(HostNews.FOOD, main, s.absolute_day())
	event.news = EnemyFood.CUT
	event.by = ours
	assert_null(MissiveWriter._host_news(repo, s, [event]), "the road it knows of is open")
	__cut_the_road()
	assert_not_null(MissiveWriter._host_news(repo, s, [event]))
	event.news = EnemyFood.OPEN
	assert_null(MissiveWriter._host_news(repo, s, [event]), "and now it is cut")


func test_a_host_on_its_way_home_or_beaten_to_the_last_man_opens_no_road() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	__cut_the_road()
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	EnemyHostMarch.eat_day(repo, s)
	Play.place(repo, s, ours, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	s.day += 1
	HostIntent.turn(repo, s, main, EnemyHost.MODE_RETREAT, "test")
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	assert_eq(__news(Play.hosts_tell(s, EnemyHostMarch.eat_day.bind(repo, s))), [])
	assert_null(s.enemy.minds[main].cut, "though it is open")
	for code: String in EnemyHost.regiments_of(s, main):
		assert_true(People.move(repo, s, code, "fit", "dead", MilitaryRoster.fit(s, code), "beaten:" + code).is_ok())
	EnemyFood.note_day(repo, s)
	assert_null(EnemyFood.news_of(s, main), "nobody is left to feed")
	assert_false(main in EnemyFood.known_camps(repo, s))


func test_a_spy_who_finds_a_host_is_news_for_the_days_letter() -> void:
	__stand_at(EnemyHost.home_m(repo, s, main))
	var at := s.force.foes[HostRoad.lead_of(repo, s, main)].at()
	var told := Play.hosts_tell(s, func() -> void: SpySystem.observe(repo, s, Courier.new(0, CourierKind.SPY, "", at)))
	assert_eq(__news(told), [EnemyFood._FOUND])


func test_a_cut_road_of_a_host_the_crown_has_no_word_of_makes_no_letter() -> void:
	assert_null(MissiveWriter._host_news(repo, s, HostNews.of_rows([{"type": HostNews.FOOD, "host": main, "day": s.absolute_day(), "news": EnemyFood.CUT, "by": ours}])))


func test_a_host_known_to_starve_is_told_to_go_home_for_hunger() -> void:
	__watch()
	s.force.host_to_write(main).go_hungry("none")
	s.enemy.mind_to_write(main)._count_empty(true)
	EnemyFood.note_day(repo, s)
	var left := HostNews.of_rows([{"type": "host_mode", "host": main, "mode": EnemyHost.MODE_RETREAT, "why": EnemyAi.STARVED, "day": s.absolute_day()}])
	assert_string_contains(JSON.stringify(MissiveWriter._host_news(repo, s, left).facts[0].to_dict()), "host_news_starved")
	s.sight.enemy_food_news.clear()
	assert_string_contains(JSON.stringify(MissiveWriter._host_news(repo, s, left).facts[0].to_dict()), "host_news_retreat")


func test_the_card_of_a_host_says_what_is_known_of_its_food() -> void:
	__watch()
	var column := HostRoad.lead_of(repo, s, main)
	assert_null(MapRegiments._army_card(repo, column, s).fact("foe_food"), "nothing is known yet")
	EnemyFood.note_day(repo, s)
	var card := MapRegiments._army_card(repo, column, s)
	for code: String in ["foe_food", "foe_road", "foe_food_news", "foe_judgement"]:
		assert_not_null(card.fact(code), code)
	assert_eq(card.fact("foe_road").text, Msg.make("card.foe_food.road_open"))
	__cut_the_road()
	s.force.host_to_write(main).go_hungry("half")
	EnemyFood.note_day(repo, s)
	card = MapRegiments._army_card(repo, column, s)
	assert_eq(card.fact("foe_road").text, Msg.make("card.foe_food.road_cut", {"regiment": ours}))
	assert_eq(card.fact("foe_judgement").text, Msg.make("card.foe_food.judge_starving_cut"))
	assert_not_null(card.fact("foe_doing"))
	var garrison := EnemyGarrison._key_of(main, town)
	EnemyRoll.raise(s, garrison, EnemyHost.make(EnemyHost.MODE_HOLD, EnemyHost.KIND_TOWN, town, s.absolute_day(), main))
	Regiment.edit_of(s, column).host = garrison
	assert_null(MapRegiments._army_card(repo, column, s).fact("foe_food"), "of a garrison it left nothing is told")


func test_only_a_spy_at_the_camp_counts_the_depot() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	assert_eq(EnemyFood.camp_card(repo, s, main).fact("camp_days").text, Intel._unclear())
	var letter := SpySystem._report(repo, s, EnemyFood.camp_px(repo, s, main), 900, 0)
	var count := letter.fact("%s@%s" % [EnemyFood._DAYS_FACT, main]) as Missive.Span
	assert_not_null(count)
	assert_between(HostDepots.days_left(repo, s, main), count.lo, count.hi)
	MissiveLog.add(repo, s, letter)
	assert_eq(EnemyFood.camp_card(repo, s, main).fact("camp_days").text, count.told())
	var told: Variant = EnemyFood.camp_card(repo, s, main).fact("camp_days").text
	s.force.host_to_write(main).put_depot(0)
	assert_eq(EnemyFood.camp_card(repo, s, main).fact("camp_days").text, told, "the card says what was told, not what is")
	assert_null(SpySystem._report(repo, s, MapCoords.metres_to_pack(repo, Play.town_m(repo, TownStores.depot(repo, s))), 900, 0).fact(
		"%s@%s" % [EnemyFood._DAYS_FACT, main]), "from afar he counts nothing")


func test_the_save_keeps_the_news() -> void:
	__watch()
	EnemyFood.note_day(repo, s)
	var back := SuiteData.reloaded(s)
	assert_eq(back.sight.enemy_food_news[0].to_dict(), s.sight.enemy_food_news[0].to_dict())
	assert_eq(back.to_dict(), s.to_dict())
