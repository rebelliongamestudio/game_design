extends GutTest
## The letter of the day the crown's capital is besieged (CapitalLetters): it opens by itself, says that the town may
## fall within days and what else counts, and offers to call regiments back.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const PARTY := "half_brother"

var repo: DataRepository
var s: GameState
var capital := ""
var away := ""   ## another town of the crown's, where its regiments stand
var host := ""
var guard := ""   ## the regiment in the capital


func before_each() -> void:
	repo = Play.open_on_invasion(SuiteData.repo())
	s = SuiteData.campaign(repo, 7)
	s.tick = 1
	s.day = 1
	capital = repo.capital_of(repo.resolve_realm("player_realm")).code
	away = TownStores.realm_towns(repo, s).filter(func(town: String) -> bool: return town != capital)[0]
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, away), ArmySystem.ORDER_STANDBY)
	guard = Play.by_size(repo, Play.land_regiments(repo).filter(func(c: String) -> bool: return HouseMen.is_kings(repo, s, c)), false)[0]
	Play.place(repo, s, guard, Play.town_m(repo, capital), ArmySystem.ORDER_GARRISON)


func __rebels_rise() -> void:
	FactionSystem.found(repo, s, PARTY, "conspiracy", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts._open(repo, s, PARTY))
	host = s.realm.revolt.host


## `of` sits down before the capital; the events of the day.
func __besiege(of: String) -> Array:
	host = of
	for code in EnemyHost.columns_of(s, host):
		Play.place(repo, s, code, Play.town_m(repo, capital), ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, s, host, EnemyHost.MODE_SIEGE, "test")
	s.force.hosts[host].aim(EnemyHost.KIND_TOWN, capital)
	EnemyHostMarch.ensure_deployments(repo, s)
	SiegeOpening.ensure_for(repo, s, host)
	return Play.sieges_day(repo, s, [])


## The capital's letter of a day whose sieges brought `events`.
func __write(events: Array[SiegeNews]) -> void:
	CapitalLetters._route(repo, s, LettersOfTheDay._told_in(repo, events, LettersOfTheDay._Teller.CAPITAL))


func __letters() -> Array:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == CapitalLetters.KIND)


func __rebels_besiege() -> Missive:
	__rebels_rise()
	__write(__besiege(s.realm.revolt.host))
	assert_eq(__letters().size(), 1)
	return __letters()[0] if not __letters().is_empty() else null


func __lines(m: Missive) -> Array:
	return m.facts.map(func(f: Missive.Fact) -> String: return Msg.key_of(f.told()))


func test_the_rebels_siege_of_the_capital_opens_a_letter_of_its_own() -> void:
	var m := __rebels_besiege()
	assert_eq(m.title, Msg.make("letter.title.capital_besieged", {"town": capital}))
	assert_eq(__lines(m), ["letter.battle.siege_sat_down_rebels", "letter.capital.may_fall", "letter.capital.help_none",
		"letter.capital.still_to_win", "letter.text.revolt_ways"])
	assert_true(MissiveBoard.opens_itself(m))


func test_a_foreign_host_makes_the_same_letter_without_the_war_to_win() -> void:
	__write(__besiege(Play.host(repo, RaidHost.ROLE_MAIN)))
	assert_eq(__letters().size(), 1)
	assert_eq(__lines(__letters()[0]), ["letter.battle.siege_sat_down", "letter.capital.may_fall", "letter.capital.help_none"])
	assert_true(MissiveBoard.opens_itself(__letters()[0]))


func test_another_town_and_the_days_after_make_none() -> void:
	var events := __besiege(Play.host(repo, RaidHost.ROLE_MAIN))
	for e: SiegeNews in events:
		if e is SiegeNews:
			(e as SiegeNews).town = away
	__write(events)
	__write(Play.sieges_day(repo, s, []))
	assert_eq(__letters(), [])


func test_it_knows_of_a_regiment_on_its_way() -> void:
	__rebels_rise()
	var events := __besiege(s.realm.revolt.host)
	var code: String = Play.land_regiments(repo).filter(func(c: String) -> bool: return c != guard)[0]
	Play.place(repo, s, code, Play.town_m(repo, away), ArmySystem.ORDER_MARCH)
	var unit := Regiment.edit_of(s, code)
	unit.dest_x_m = Play.town_m(repo, capital).x
	unit.dest_y_m = Play.town_m(repo, capital).y
	unit.tie.disengaging = 0   # it has come away from the rebels it stood among
	__write(events)
	assert_has(__lines(__letters()[0]), "letter.capital.help_coming")


func test_a_regiment_that_only_stands_near_is_help_and_can_still_be_called_in() -> void:
	__rebels_rise()
	var events := __besiege(s.realm.revolt.host)
	var code: String = Play.land_regiments(repo).filter(func(c: String) -> bool: return c != guard and HouseMen.is_kings(repo, s, c))[0]
	Play.place(repo, s, code, Play.town_m(repo, capital) + Vector2i(8000, 0), ArmySystem.ORDER_STANDBY)
	Regiment.edit_of(s, code).tie.disengaging = 0
	__write(events)
	assert_has(__lines(__letters()[0]), "letter.capital.help_coming")
	assert_eq(MissiveBoard._orders_of(repo, s, __letters()[0])[0].request.params["regiment"], code)


func test_a_law_on_yielding_changes_nothing_where_the_player_answers() -> void:
	__rebels_rise()
	var events := __besiege(s.realm.revolt.host)
	for code: String in ArmyGround.defenders_of(repo, s, capital):
		s.country.hold("unit:" + code, LawsHeld.new({"own_surrender": LawVersion.new("forbid", 1)}))
	__write(events)
	assert_eq(__lines(__letters()[0]).slice(1, 3), ["letter.capital.may_fall", "letter.capital.help_none"])


func test_it_offers_to_call_back_the_regiments_that_are_nearest() -> void:
	var m := __rebels_besiege()
	var most := int(repo.bal("capital_call_back_most"))
	var offers := MissiveBoard._orders_of(repo, s, m)
	assert_between(offers.size(), 1, most)
	var days: Array = []
	for offer in offers:
		assert_eq(offer.request.action_code, "ARMY_MARCH")
		assert_eq(Msg.key_of(offer.label), "letter.order.call_back_days")
		var code: String = offer.request.params["regiment"]
		assert_true(Units.can_fight(repo, s, code))
		assert_false(code in ArmyGround.defenders_of(repo, s, capital))
		days.append(int(offer.label["params"]["days"]))
	var sorted := days.duplicate()
	sorted.sort()
	assert_eq(days, sorted, "who is there first comes first")


func test_a_regiment_on_its_way_is_offered_no_more_and_a_lifted_siege_offers_nothing() -> void:
	var m := __rebels_besiege()
	var code: String = MissiveBoard._orders_of(repo, s, m)[0].request.params["regiment"]
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	Regiment.edit_of(s, code).dest_x_m = Play.town_m(repo, capital).x
	Regiment.edit_of(s, code).dest_y_m = Play.town_m(repo, capital).y
	assert_false(MissiveBoard._orders_of(repo, s, m).any(func(o: OrderOffer) -> bool: return o.request.params["regiment"] == code))
	s.siege.sieges.clear()
	assert_eq(MissiveBoard._orders_of(repo, s, m), [])


## The day as the kernel plays it: the capital's siege is told in this letter alone.
func test_the_days_battle_letter_does_not_tell_it_a_second_time() -> void:
	assert_true(CapitalLetters._tells(repo, SiegeNews.of("siege_begin", "", capital, 1)))
	assert_false(CapitalLetters._tells(repo, SiegeNews.of("siege_begin", "", away, 1)))
	assert_false(CapitalLetters._tells(repo, SiegeNews.of("siege_fallen", "", capital, 1)))
