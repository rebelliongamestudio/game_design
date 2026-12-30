extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## What the king had prepared that told in the invasion (WarPreparation, PROLOGUE_ACTS.md §4.1): each
## preparation is named where it is true of that war and not where it is not, and the first that is true is.

var repo: DataRepository
var s: GameState
var main: String
var town: String
var came: int
var codes: Array = []
var fought := 0


func before_all() -> void:
	codes = Play.land_regiments(SuiteData.repo())


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	came = EnemyHost.row_of(repo, s, main).appear_day
	__at_day(came + 40)
	s.force.host_to_write(main).mode = EnemyHost.MODE_WITHDRAW
	town = TownStores.realm_towns(repo, s)[0]
	fought = 0


func __at_day(absolute: int) -> void:
	s.tick = Calendar.tick_of_day(absolute)
	s.day = 1 + absolute - Calendar.absolute_day(s.tick, 1)


func __named() -> String:
	var named := WarPreparation.of(repo, s)
	return named.kind if named != null else ""


## A battle of `code`'s with the main host, over on day `day`; `won`: the host left the field to the crown.
func __fight(code: String, won := true, day := came + 10, at_town := "", dead := 100) -> BattleRecord:
	fought += 1
	var record := BattleRecord.new()
	record.battle_id = fought
	record.start_day = day
	record.end_day = day + 1
	record.rounds = 2
	record.town = at_town
	record.place = "the ford"
	record.outcome = BattleRecord.Outcome.new()
	record.outcome.why = "rout_attacker" if won else "rout_defender"
	record.outcome.winner = "def" if won else "att"
	record.outcome.town = at_town
	record.personnel.att.dead = dead
	for unit: Array in [[EnemyHost.regiments_of(s, main)[0], "att", "raider_realm"], [code, "def", "player_realm"]]:
		var row := BattleRecord.Participant.new()
		row.code = unit[0]
		row.side = unit[1]
		row.realm = repo.resolve_realm(unit[2])
		row.day = day
		if (row.side == "def") != won:
			row.exit_supplies = 0
		record.participants.append(row)
	s.battle.add_record(record)
	return record


func __wall(built: int) -> void:
	s.land.begin_wall(TownWall.new(town, 1, 100))
	s.land.wall_to_write(town).built = built


func __raise(code: String, done := true) -> void:
	var request := RecruitmentProject.Request.new()
	request.request_id = code
	var quote := RecruitmentProject.Quote.new()
	quote.unit_code = code
	var levy := RecruitmentProject.of(request, quote, [], 5, Change.OfMetric.new())
	if done:
		levy.complete(30, {})
	s.army.add_project(levy)


## The house whose men `code` is, summoned on `sent` and there from `from_day`.
func __summon(code: String, sent: int, from_day: int) -> String:
	var family := HouseMen.house_of(repo, s, code)
	HouseContract.ensure(repo, s)
	var summons := HouseBook.Summons.new()
	summons.sent_day = sent
	summons.answer = "all"
	summons.answered_day = sent + 5
	HouseBook.edit_of(s, family).summons = summons
	Regiment.edit_of(s, code).house_service.service = Regiment.Service.new(from_day)
	return family


func __of_a_house() -> String:
	for code: String in codes:
		if HouseMen.house_of(repo, s, code) != MapManors.crown(s):
			return code
	return ""


func test_a_king_who_prepared_nothing_hears_nothing() -> void:
	assert_eq(__named(), "")
	__fight(codes[0])
	__fight(codes[1], false)
	assert_eq(__named(), "", "the men he had won and lost without his doing")


func test_a_wall_counts_where_a_host_came_to_it() -> void:
	__wall(came - 5)
	assert_eq(__named(), "", "nobody came to it")
	__fight(codes[0], true, came + 10, town)
	assert_eq(__named(), WarPreparation._WALL)
	assert_eq(WarPreparation.of(repo, s).params, {"town": town})
	s.land.wall_to_write(town).built = came + 11
	assert_eq(__named(), "", "it stood only after they had been there")
	s.land.wall_to_write(town).built = 0
	assert_eq(__named(), "", "a wall in building is none")


func test_a_wall_besieged_and_never_stormed_is_known_by_the_siege_or_its_letter() -> void:
	__wall(came - 5)
	var siege := Siege.new()
	siege.town = town
	siege.hosts = [main]
	siege.opened_day = came + 9
	s.siege.put("s0", siege)
	assert_eq(__named(), WarPreparation._WALL, "they sit there still")
	s.siege.sieges.clear()
	assert_eq(__named(), "")
	for told: Array in [[came - 20, ""], [came + 20, main]]:
		__at_day(told[0])
		var letter := MissiveWriter.battle_report(repo, s, [], SiegeNews.of_rows([{"kind": "siege_lifted", "host": main, "town": town,
			"day": s.absolute_day(), "why": "hungry"}]))
		MissiveLog.add(repo, s, letter)
		__at_day(came + 40)
		assert_eq(__named(), WarPreparation._WALL if told[1] != "" else "", "a siege on day %d" % told[0])


func test_a_letter_of_another_town_or_of_the_crowns_own_siege_is_none() -> void:
	__wall(came - 5)
	__at_day(came + 20)
	for event: Array in [["siege_lifted", TownStores.realm_towns(repo, s)[1]], ["siege_ours_lifted", town]]:
		MissiveLog.add(repo, s, MissiveWriter.battle_report(repo, s, [], SiegeNews.of_rows([{"kind": event[0], "host": main, "town": event[1],
			"day": s.absolute_day(), "why": "recalled"}])))
	assert_eq(__named(), "")


func test_a_wall_that_did_not_save_its_town_is_not_named() -> void:
	__wall(came - 5)
	__fight(codes[0], false, came + 10, town)
	s.town_losses.append(TownTake.Loss.lost(town, main, came + 11))
	assert_eq(__named(), "")
	__raise(codes[1])
	__fight(codes[1])
	assert_eq(__named(), WarPreparation._REGIMENT, "what told is")


func test_a_raised_regiment_counts_where_it_held_a_field() -> void:
	__raise(codes[0], false)
	var record := __fight(codes[0])
	assert_eq(__named(), "", "a levy that never mustered")
	__raise(codes[0])
	assert_eq(__named(), WarPreparation._REGIMENT)
	assert_eq(WarPreparation.of(repo, s).params, {"regiment": codes[0], "place": "the ford"})
	record.participants[1].exit_supplies = 0
	assert_eq(__named(), "", "it left the field to others")
	record.participants[1].exit_supplies = null
	record.outcome.winner = "att"
	assert_eq(__named(), "", "the field was lost")
	record.outcome.winner = "def"
	record.rounds = 0
	assert_eq(__named(), "", "nobody fought")


func test_people_who_joined_an_old_regiment_raised_none() -> void:
	__raise(codes[0])
	RecruitmentProject.find(s, codes[0]).request.mode = RecruitmentProject.Request.REINFORCE
	__fight(codes[0])
	assert_eq(__named(), "")


func test_the_field_that_cost_them_most_is_named() -> void:
	for i in 2:
		__raise(codes[i])
		__fight(codes[i], true, came + 10 + i, "", 100 + i)
	assert_eq(WarPreparation.of(repo, s).params["regiment"], codes[1])


func test_a_battle_of_another_war_is_not_this_ones() -> void:
	__raise(codes[0])
	__fight(codes[0], true, came - 30)
	assert_eq(__named(), "", "before they crossed")
	__fight(codes[0]).participants[0].code = EnemyHost.regiments_of(s, Play.host(repo, RaidHost.ROLE_RAIDER))[0]
	assert_eq(__named(), "", "the foray's riders")


func test_a_hired_company_counts_where_it_held_a_field() -> void:
	var company: String = repo.companies.keys()[0]
	s.army.hire(company, CompanyService._of(came - 40, 8))
	__fight(Companies.unit_of(s, company), false)
	assert_eq(__named(), "")
	__fight(Companies.unit_of(s, company))
	assert_eq(__named(), WarPreparation._COMPANY)
	assert_eq(WarPreparation.of(repo, s).params["company"], repo.companies[company].named())


func test_a_house_counts_where_it_was_called_before_they_crossed_and_fought() -> void:
	var code := __of_a_house()
	__fight(code, false)
	assert_eq(__named(), "", "its men fought for their own land")
	var family := __summon(code, came - 30, came - 25)
	assert_eq(__named(), WarPreparation._HOUSE, "though the field was lost")
	assert_eq(WarPreparation.of(repo, s).params["house"], family)
	__summon(code, came + 1, came + 6)
	assert_eq(__named(), "", "called once they had come")
	__summon(code, came - 30, came + 12)
	assert_eq(__named(), "", "they came after the battle")


func test_the_articles_count_where_men_who_follow_them_fought() -> void:
	__fight(codes[0], false)
	var now := s.absolute_day()
	__at_day(came - 100)
	LawDecrees.impose(repo, s, "obey_command", "on")
	__at_day(now)
	assert_eq(__named(), WarPreparation._ARTICLES)
	s.country.decree_to_write("obey_command").day = came + 11
	assert_eq(__named(), "", "written after the battle")
	s.country.decree_to_write("obey_command").day = came - 5
	s.country.decree_to_write("obey_command").sent = ["unit:" + codes[0]] as Array[String]
	assert_eq(__named(), "", "a courier may not have been there yet")
	s.battle.battle_records.clear()
	s.battle.touch()
	s.country.decree_to_write("obey_command").day = came - 100
	assert_eq(__named(), "", "nobody fought")


## The order in which they count: each stands behind all that come before it.
func test_the_first_that_is_true_is_named() -> void:
	var code := __of_a_house()
	__fight(code)
	var now := s.absolute_day()
	__at_day(came - 100)
	LawDecrees.impose(repo, s, "obey_command", "on")
	__at_day(now)
	assert_eq(__named(), WarPreparation._ARTICLES)
	__summon(code, came - 30, came - 25)
	assert_eq(__named(), WarPreparation._HOUSE)
	var company: String = repo.companies.keys()[0]
	s.army.hire(company, CompanyService._of(came - 40, 8))
	__fight(Companies.unit_of(s, company))
	assert_eq(__named(), WarPreparation._COMPANY)
	s.battle.battle_records.erase(BattleRecord.find(s, 2))
	s.battle.touch()
	__raise(code)
	assert_eq(__named(), WarPreparation._REGIMENT)
	__wall(came - 5)
	__fight(code, true, came + 12, town)
	assert_eq(__named(), WarPreparation._WALL)


func test_every_line_is_there_in_both_languages_with_its_names() -> void:
	var params := {WarPreparation._WALL: {"town": town},
		WarPreparation._REGIMENT: {"regiment": codes[0], "place": "the ford"},
		WarPreparation._COMPANY: {"company": repo.companies.values()[0].named(), "place": "the ford"},
		WarPreparation._HOUSE: {"house": "Hale", "place": "the ford"}, WarPreparation._ARTICLES: {}}
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		for kind: String in params:
			var said := Words.text(NameAnswers.of(repo, s), TemplateVoicer.line(repo, "prepared_" + kind, [], s.tick, params[kind]))
			assert_false("{" in said or "missing" in said or "council." in said, said)
	TranslationServer.set_locale("en")
