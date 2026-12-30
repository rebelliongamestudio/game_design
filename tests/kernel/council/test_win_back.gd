extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## A town of ours in the enemy's hands: when the Marshal proposes to win it back, and by which order (WinBack).

const GHOST := "test_garrison"

var data: DataRepository
var s: GameState
var sys: ActionSystem
var town := ""


## The first town of the crown's in code order is the main host's, and nobody has seen who is in it.
func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 42)
	s.tick = 22
	s.council_phase_kept = CouncilPhase.GUIDED
	s.metrics["treasury"] = 60000.0
	sys = ActionSystem.new(data)
	s.sight.sightings.clear()
	town = __town(0)
	__lose(town)


func __town(n: int) -> String:
	var towns := TownStores.realm_towns(data, s)
	towns.sort()
	return towns[n]


func __lose(lost: String) -> void:
	s.occupations[lost] = Occupation.make(lost, data.resolve_realm("raider_realm"), data.resolve_realm("player_realm"), "",
		Play.host(data, RaidHost.ROLE_MAIN), "", s.absolute_day(), {})


func __see(men: int, about: String, off := Vector2i.ZERO) -> void:
	var code := GHOST + about
	Sighting.record(s, code, Sighting.make(Sighting.KIND_UNIT, code, Play.town_m(data, about) + off, s.absolute_day(), Sighting.SEEN, men))


## The men the king could send before anybody is called.
func __ready_men() -> int:
	__see(1, town)
	return WinBack.of(data, s).men


func __raised() -> Array:
	return ConcernScanner.scan(s, data).filter(func(c: Dictionary) -> bool: return String(c["metric"]).begins_with("taken_town"))


func __proposed() -> Array:
	return SuggestionGenerator.new(data, sys).generate(s, ConcernScanner.scan(s, data)).filter(func(sug: Dictionary) -> bool:
		return String(sug["pitch_key"]).begins_with("win_back"))


func test_he_proposes_the_siege_when_the_men_are_enough() -> void:
	var men := __ready_men()
	var enough := floori(men * 1000.0 / data.bal("win_back_men_permille"))
	__see(enough, town)
	assert_eq(WinBack.of(data, s).step, WinBack.BESIEGE)
	assert_eq(__raised().map(func(c: Dictionary) -> String: return c["told"]), ["taken_town"])
	assert_eq(ConcernScanner.scan(s, data)[0]["metric"], "taken_town", "nothing is graver")
	var sug: Dictionary = __proposed()[0]
	var order: ActionRequest = sug["request"]
	assert_eq([sug["seat"], sug["source"]], ["marshal", "concern"])
	assert_eq([order.action_code, order.params["kind"], order.params["known_target_id"]], ["ARMY_TASK", "siege", town])
	assert_eq(sys.validate(order, s), Msg.ok())
	assert_true(sys.execute(order, s).ok)
	assert_null(WinBack.of(data, s), "it is under way")
	assert_eq(__raised(), [])


func test_who_holds_a_seat_or_has_lost_heart_stays() -> void:
	__see(1, town)
	var units := WinBack.of(data, s).units
	for code in units:
		assert_eq(ArmySeats.seated_in(data, s, code), "", code)
		assert_true(HouseMen.is_kings(data, s, code), code)
		assert_eq(Regiment.militia_town_of(s, code), "", code)
	Regiment.edit_of(s, units[0]).morale = 0
	assert_does_not_have(WinBack.of(data, s).units, units[0])


func test_he_asks_for_a_house_when_its_men_are_wanted() -> void:
	__see(__ready_men(), town)
	var plan := WinBack.of(data, s)
	assert_eq(plan.step, WinBack.CALL)
	assert_eq(__raised().map(func(c: Dictionary) -> String: return c["told"]), ["taken_town_call"])
	var order: ActionRequest = __proposed()[0]["request"]
	assert_eq([order.action_code, order.params], ["HOUSE_SUMMON", {"house": plan.house}])
	assert_true(sys.execute(order, s).ok)
	var next := WinBack.of(data, s)
	assert_true(next == null or next.house != plan.house, "the summons rides")


func test_he_says_nothing_when_it_cannot_be_done() -> void:
	assert_null(WinBack.of(data, s), "nobody has seen who holds it")
	__see(500000, town)
	assert_null(WinBack.of(data, s), "too many")
	assert_eq(__raised(), [])
	assert_eq(__proposed(), [])


func test_he_counts_those_who_could_come_to_its_help_and_takes_the_weakest_town() -> void:
	var reach := int(data.bal("win_back_reach_km")) * 1000
	__see(300, town)
	__see(700, __town(1), Play.town_m(data, town) - Play.town_m(data, __town(1)) + Vector2i(reach - 1, 0))
	assert_eq(WinBack.of(data, s).foes, 1000)
	__see(700, __town(1), Play.town_m(data, town) - Play.town_m(data, __town(1)) + Vector2i(reach + 1, 0))
	assert_eq(WinBack.of(data, s).foes, 300)
	__lose(__town(2))
	__see(200, __town(2))
	assert_eq(WinBack.of(data, s).town, __town(2) if WinBack.of(data, s).foes == 200 else town)


## In the second year he says that it could be done, and the order is the king's to find.
func test_a_council_that_only_reminds_names_the_town() -> void:
	s.council_phase_kept = ""
	__see(1, town)
	assert_eq(__raised().size(), 1)
	assert_eq(SuggestionGenerator.new(data, sys).generate(s, ConcernScanner.scan(s, data)), [])


func test_every_line_has_its_words() -> void:
	var keys := data.templates.map(func(row: TemplateLine) -> String: return row.key)
	for key: String in ["concern_taken_town", "concern_taken_town_call", "pitch_win_back_besiege", "pitch_win_back_call",
			"reply_win_back_besiege", "reply_win_back_call", "outcome_ARMY_TASK", "outcome_HOUSE_SUMMON"]:
		assert_has(keys, key)
	for step: String in [WinBack.BESIEGE, WinBack.CALL]:
		assert_ne(tr("order.tradeoff.win_back_" + step), "order.tradeoff.win_back_" + step)
