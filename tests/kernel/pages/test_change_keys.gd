extends GutTest
## The change keys the kernel gives out (docs/architecture/KERNEL_INTERFACE.md §6.3): each turns with every thing
## its answers read, and with the reign, and stands while nothing moved.

const SuiteData := preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var state: GameState
var mine: String
var theirs: String
var code: String


func before_each() -> void:
	repo = SuiteData.repo()
	mine = repo.resolve_realm("player_realm")
	theirs = repo.resolve_realm("raider_realm")
	__begin()


func after_each() -> void:
	DevMode.on = false


func test_what_the_units_are_drawn_by() -> void:
	var foe := __foe()
	__turns(func() -> Variant: return UnitAnswers.new(repo, __now).drawn_key(), {
		"the day": __next_day,
		"DEV MODE": func() -> void: DevMode.on = not DevMode.on,
		"a unit's row": func() -> void: __row(code).label = "Renamed",
		"where one stands": func() -> void: Regiment.edit_of(state, code).x_m += 30,
		"where a foe stands": func() -> void: Regiment.edit_of(state, foe).x_m += 30,
		"a host": func() -> void: EnemyRoll.raise(state, "a_host", EnemyHost.new()),
		"its men": func() -> void: Personnel.move(repo, state, code, "fit", "wounded", 10),
		"what was seen": func() -> void: state.sight.sightings["unit:x"] = Sighting.new(),
		"seen again since": func() -> void: state.sight.sightings["unit:x"] = Sighting.new(),
		"a battle": func() -> void: state.battle.add_battle(Battle.new()),
		"a battle that is over": func() -> void: state.battle.add_record(BattleRecord.new()),
		"word of it": func() -> void: state.letters.battle_reports.append(KingReport.new()),
		"a camp": func() -> void: Regiment.edit_of(state, code).camp_state = Regiment.Camp.new(),
		"a camp left behind": func() -> void: AbandonedCamps._leave(state, Vector2i(5, 5)),
		"a province": __give_a_province,
		"a manor": __move_a_manor,
		"a town taken": __take_a_town,
	})


func test_the_days_walk() -> void:
	__turns(func() -> Variant: return UnitAnswers.new(repo, __now).march_key(code), {
		"the day": __next_day,
		"its own row": func() -> void: Regiment.edit_of(state, code).x_m += 30,
		"another in its place": func() -> void: state.force.put_regiment(code, state.force.regiments[code].clone()),
		"a courier who set out": func() -> void: state.post.next_courier_id += 1,
		"one who came in": func() -> void: state.post.couriers.append(Courier.new()),
	})


func test_who_holds_the_land() -> void:
	__turns(func() -> Variant: return LandAnswers.new(repo, __now).holdings_key(), {
		"a province": __give_a_province,
		"a manor's province": __move_a_manor,
		"a manor's house": func() -> void: state.land.give(repo.manors.keys()[0], "Another House"),
		"the crown's house": func() -> void: state.family_name = "Another",
	})


func test_a_decrees_ride_and_price() -> void:
	__turns(func() -> Variant: return CourierAnswers.new(repo, __now).decree_key(), {
		"the day": __next_day,
		"a decree": func() -> void: state.country.decree("tax_rate", LawDecree.new()),
		"who holds it": func() -> void: state.country.hold("province:x", LawsHeld.new()),
		"a law's rest": func() -> void: state.country.law_cooldown["tax_rate"] = 99,
		"a rider": func() -> void: state.post.couriers.append(Courier.new()),
		"a province": __give_a_province,
		"a manor": __move_a_manor,
		"a manor sold": func() -> void: state.land.give(repo.manors.keys()[0], "Another House"),
		"a town taken": __take_a_town,
		"a unit's row": func() -> void: __row(code).label = "Renamed",
		"where one stands": func() -> void: Regiment.edit_of(state, code).x_m += 30,
		"the purse": func() -> void: state.realm.treasury = 3.0,
	})


func test_what_is_told_beside_a_name() -> void:
	var id := "char_marshal"
	__turns(func() -> Variant: return PeopleAnswers.new(repo, __now).fates_key(), {
		"held": func() -> void: __person(id).hold(true),
		"gone": func() -> void: __person(id).flags.append(Character.LEFT_COURT),
		"dead": func() -> void: __person(id).attributes["health"] = 0,
		"fallen on the field": func() -> void:
			var led: String = state.force.regiments.keys().filter(func(c: String) -> bool: return UnitAnswers.new(repo, __now).commander_of(c) != "")[0]
			Personnel.move(repo, state, led, "fit", "dead", Personnel.count(state, led, "fit")),
	})


func test_what_is_known_of_the_enemys_roads() -> void:
	__turns(func() -> Variant: return SightAnswers.new(repo, __now).enemy_roads_key(), {
		"the day": __next_day,
		"news of a host's food": func() -> void: state.sight.enemy_food_news.append(EnemyFoodNews.new()),
		"newer news in its place": func() -> void: state.sight.enemy_food_news[0] = EnemyFoodNews.new(),
		"a host": func() -> void: EnemyRoll.raise(state, "a_host", EnemyHost.new()),
		"what was seen": func() -> void: state.sight.sightings["unit:x"] = Sighting.new(),
		"a letter": func() -> void: state.post.next_missive_id += 1,
		"who stands in the way": func() -> void: Regiment.edit_of(state, code).x_m += 30,
		"a town taken": __take_a_town,
	})


## Two reigns begun alike have the same weather: the reign itself is not in the key.
func test_the_weather_of_the_land() -> void:
	var key := func() -> int: return LandAnswers.new(repo, __now).weather_key()
	var was: int = key.call()
	__next_day()
	assert_eq(key.call(), was, "the day is asked for apart")
	__move_a_manor()
	assert_ne(key.call(), was, "a manor in another province")
	__begin()
	assert_eq(key.call(), was)
	state.rng = Rng.new(7)
	assert_ne(key.call(), was, "the reign's dice")


func test_a_reign_has_its_own_number() -> void:
	var time := TimeAnswers.new(repo, __now)
	var first := time.reign()
	assert_eq(time.reign(), first)
	__next_day()
	assert_eq(time.reign(), first, "the same reign on another day")
	__begin()
	assert_ne(time.reign(), first)
	state = null
	assert_eq(time.reign(), 0)


## With no reign a key is asked for too.
func test_with_no_reign_they_stand() -> void:
	state = null
	assert_eq(UnitAnswers.new(repo, __now).drawn_key(), 0)
	assert_eq(UnitAnswers.new(repo, __now).march_key("x"), [])
	assert_eq(LandAnswers.new(repo, __now).holdings_key(), 0)
	assert_eq(CourierAnswers.new(repo, __now).decree_key(), 0)
	assert_eq(PeopleAnswers.new(repo, __now).fates_key(), 0)
	assert_eq(SightAnswers.new(repo, __now).enemy_roads_key(), 0)
	assert_eq(LandAnswers.new(repo, __now).weather_key(), 0)
	assert_eq(MarketAnswers.new(repo, __now).key(), 0)


## Everything an answer about the markets reads, and what makes a lever on a price legal or affordable.
func test_the_markets() -> void:
	var here := func() -> String: return state.land.provinces_of(mine)[0]
	__turns(func() -> Variant: return MarketAnswers.new(repo, __now).key(), {
		"a price": func() -> void: state.market.market_to_write(here.call()).shelf("civil").price += 10,
		"a stock": func() -> void: state.market.market_to_write(here.call()).shelf("strategic").stock += 1,
		"the factor's barns": func() -> void: GoodsFactor.take_in(state, "civil", 100),
		"the roads of the month": func() -> void: state.market.keep_roads([]),
		"the month": func() -> void: state.tick += 1,
		"a law a province follows": func() -> void: LawsHeld.follow(state, LawsHeld.PROVINCE_PREFIX + here.call(), "tariff_rate", LawVersion.new("9", 5)),
		"a decree": func() -> void: state.country.decree("grain_ration", LawDecree.new()),
		"a hazard": func() -> void: Hazards.add(state, "x", "Plague", "x", [], 1, 9, "test"),
		"the people": func() -> void: state.land.set_people(here.call(), "rural_population", 7),
		"a road built": func() -> void: state.land.build_road(here.call(), state.tick),
		"a province": __give_a_province,
		"a manor": __move_a_manor,
		"a town taken": __take_a_town,
		"the crown's goods": func() -> void: state.realm.set_figure("grain", 3.0),
		"the treasury": func() -> void: state.realm.set_figure("treasury", 3.0),
		"the king's own purse": func() -> void: state.realm.set_figure("lord_gold", 3.0),
		"the crown's house": func() -> void: state.family_name = "Another",
		"where one stands": func() -> void: Regiment.edit_of(state, code).x_m += 30,
		"a regiment before a seat": func() -> void: Play.place(repo, state, __besieger(), Play.town_m(repo, __seat()), ArmySystem.ORDER_GARRISON),
		"a seat besieged": __besiege_the_seat,
		"an order that rests": func() -> void: state.orders.rest("GOODS_SELL", 9),
	})


## `key` stands until one of `moves` is made and turns with each; another reign, begun alike, has another.
func __turns(key: Callable, moves: Dictionary[String, Callable]) -> void:
	for what in moves:
		var was: Variant = key.call()
		assert_eq(key.call(), was, "nothing moved before: %s" % what)
		moves[what].call()
		assert_ne(key.call(), was, what)
	__begin()
	var one: Variant = key.call()
	var before := state
	__begin()
	assert_ne(key.call(), one, "another reign")
	assert_not_null(before)


func __now() -> GameState: return state


func __begin() -> void:
	state = SuiteData.campaign(repo, 42)
	code = state.force.regiments.keys()[0]


## A foe on the field, by code.
func __foe() -> String:
	var foe: String = state.force.army_roster.keys().filter(func(c: String) -> bool: return state.force.army_roster[c].kingdom_code == theirs)[0]
	state.force.put_foe(foe, Regiment.new())
	return foe


func __next_day() -> void:
	state.day += 1


func __row(of: String) -> Unit:
	var row := state.force.army_roster[of].to_write() as Unit
	row.touch()
	state.force.put_unit(of, row)
	return row


func __person(id: String) -> Character:
	return Character.edit_of(state, id)


func __give_a_province() -> void:
	MapOwnership.set_owner(repo, state, state.land.provinces_of(mine)[0], theirs, "a test")


func __move_a_manor() -> void:
	state.land.join([repo.manors.keys()[0]], repo.provinces.keys()[-1])


func __take_a_town() -> void:
	var town: String = repo.burgs.keys()[0]
	state.land.occupy(Occupation.make(town, theirs, mine, "", "", "a test", state.absolute_day(), {}))


func __besieger() -> String:
	return Play.land_regiments(repo, 200)[0]


## The seat of the last of the realm's provinces.
func __seat() -> String:
	return state.land.seat_of(state.land.provinces_of(mine)[-1])


func __besiege_the_seat() -> void:
	var siege := Siege.new()
	siege.town = __seat()
	siege.attacker = mine
	siege.units.assign([__besieger()])
	state.siege.put("s", siege)
