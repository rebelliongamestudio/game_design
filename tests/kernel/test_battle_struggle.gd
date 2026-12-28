extends GutTest
## Which battles stop the clock as they begin, how the king hears of the others, and what each is called
## (docs/design/GAME_RULES.md, "The start of a battle").

const SuiteData := preload("res://tests/suite_data.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var state: GameState


## Two contacts on one day `apart_m` from each other, the king away from both and no odds bad enough.
func __two(apart_m: int) -> void:
	repo = SuiteData.open_country(SuiteData.with_standoff(SuiteData.loaded()))
	repo.balance["battle_stop_odds_permille"] = 0
	state = Scenario.two_battles(repo, 10)
	var mine: Array = Play.land_regiments(repo, 400)
	var at := state.regiments[String(mine[0])].at() + Vector2i(0, apart_m)
	Play.place(repo, state, String(mine[1]), at, ArmySystem.ORDER_STANDBY)
	var foes: Array = state.foes.keys()
	var second: String = foes.filter(func(code: String) -> bool:
		return absi(state.foes[code].y_m - state.regiments[String(mine[0])].y_m) > 50000)[0]
	Play.place(repo, state, second, at + Vector2i(1000, 0), ArmySystem.ORDER_STANDBY)
	var king := King.edit_of(state)
	king.stand(at + Vector2i(0, 400000))
	assert_false(KingSystem.attends_event(repo, state, {"place_x_m": at.x, "place_y_m": at.y}), "the king is away")


## The battles a stop was made for in one day, each answered.
func __stops(engine: TickEngine) -> Array[int]:
	var out: Array[int] = []
	var day := engine.resolve_day(state)
	while day.status == "blocked" and out.size() < 9:
		if day.decision["kind"] == "encounter":
			out.append(int(day.decision["battle_id"]))
		engine.resolve_decision(state, String(day.decision["token"]), String(day.decision["choices"][0]))
		day = engine.resolve_day(state)
	assert_eq(day.status, "complete")
	return out


func test_only_the_first_contact_of_a_struggle_stops_the_clock() -> void:
	__two(20000)
	var engine := TickEngine.new(repo)
	assert_eq(__stops(engine).size(), 1)
	assert_eq(state.battles.size(), 2, "both are fought")


func test_two_far_from_each_other_are_two_struggles() -> void:
	__two(100000)
	assert_eq(__stops(TickEngine.new(repo)).size(), 2)


func test_bad_odds_stop_it_again() -> void:
	__two(20000)
	repo.balance["battle_stop_odds_permille"] = 1000
	assert_eq(__stops(TickEngine.new(repo)).size(), 2)


func test_a_battle_the_king_is_at_stops_it() -> void:
	__two(20000)
	BattleContacts.detect_contacts(repo, state)
	var later := state.battles[-1]
	assert_false(BattleStruggle.stops_the_clock(repo, state, later, 500))
	King.edit_of(state).stand(later.at())
	assert_true(BattleStruggle.stops_the_clock(repo, state, later, 500))


## The one that made no stop: its tag is on the map the same day, and its report is on the road.
func test_the_king_hears_of_a_battle_that_made_no_stop() -> void:
	__two(20000)
	var stopped := __stops(TickEngine.new(repo))
	var silent := state.battles.filter(func(b: Battle) -> bool: return not b.id in stopped)[0] as Battle
	var crown := repo.resolve_realm("player_realm")
	var sites: Array = BattlePresentation.map_snapshot(repo, state, crown).fields.map(func(s: BattleMapView.Site) -> int: return s.id)
	assert_has(sites, silent.id)
	var told := state.couriers.filter(func(c: Courier) -> bool:
		return c.kind == CourierKind.KING_REPORT and (c.orders[0] as CourierOrder.Report).battle_id == silent.id)
	assert_eq(told.size(), 1, "one rider brings its report")


func test_a_struggle_ends_with_time_and_with_another_foe() -> void:
	__two(20000)
	BattleContacts.detect_contacts(repo, state)
	var later := state.battles[-1]
	var first := state.battles[0]
	state.battles.erase(first)
	var record := BattleRecord.new()
	record.battle_id = first.id
	record.place_x_m = first.at().x
	record.place_y_m = first.at().y
	record.end_day = later.start_day - int(repo.bal("battle_struggle_days"))
	for unit: BattleRecord.UnitEntry in first.book.unit_entries.values():
		var one := BattleRecord.Participant.new()
		one.read(unit.to_dict())
		record.participants.append(one)
	state.battle_records[str(first.id)] = record
	assert_false(BattleStruggle.stops_the_clock(repo, state, later, 500), "it goes on")
	record.end_day -= 1
	assert_true(BattleStruggle.stops_the_clock(repo, state, later, 500), "it was over")
	record.end_day += 1
	for one in record.participants:
		one.realm = "another" if one.realm != repo.resolve_realm("player_realm") else one.realm
	assert_true(BattleStruggle.stops_the_clock(repo, state, later, 500), "another foe is another war")


func test_a_second_battle_at_one_place_is_numbered() -> void:
	__two(20000)
	BattleContacts.detect_contacts(repo, state)
	var first := state.battles[0]
	var later := state.battles[-1]
	assert_eq(BattleStruggle.name_of(repo, state, first), MapManors.field_label(repo, state, "", first.at()))
	later.spot = Battle.Spot.new(first.at())
	var place: Variant = MapManors.field_label(repo, state, "", later.at())
	assert_eq(BattleStruggle.name_of(repo, state, later), Msg.make("battle.name.again", {"place": place, "nth": 2}))
	assert_eq(BattleReport.snapshot(repo, state, later.id).place, BattleStruggle.name_of(repo, state, later), "its report keeps the name")


## The foe counts for the men he is seen to have.
func test_the_odds_are_the_commanders_own() -> void:
	__two(20000)
	BattleContacts.detect_contacts(repo, state)
	var battle := state.battles[0]
	var odds := BattleStruggle.crown_odds(repo, state, battle)
	assert_between(odds, 1, 999)
	var foe := battle.att.units.filter(func(code: String) -> bool: return Units.is_foe(state, code)) \
		+ battle.def.units.filter(func(code: String) -> bool: return Units.is_foe(state, code))
	assert_gt(KnownStrength.of(repo, state, battle, foe[0]).men, 0)
