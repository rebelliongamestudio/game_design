extends GutTest
## DEV MODE shows what is true beside what the king knows (DevTruth, #1696): the factions, the
## CHRONICLE, an enemy host's mind, houses, people and towns. Off it writes nothing anywhere, and on or
## off the days run the same.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const Corpus := preload("res://tests/state_corpus.gd")

const BROTHER := "half_brother"
const CORINA := "char_lady_corina"
const QUEEN := "char_queen"

var data: DataRepository
var s: GameState
var __twentieth: GameState = null


func before_each() -> void:
	DevMode.on = false
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 7)
	s.tick = 20
	FactionSystem.found(data, s, BROTHER, "petition", 75, [CORINA, "?" + QUEEN])
	var f := Faction.edit_of(s, BROTHER)
	f.told = "petition"
	FactionSystem.log_line(s, f, "stage", "", 1, Msg.make("faction.reason.stronger"))
	FactionSystem.log_line(s, f, "stage", "", 1, Msg.make("faction.reason.stronger"))
	f.stage = "conspiracy"


## DEV MODE is a static: one test's switch must not outlive it.
func after_each() -> void:
	DevMode.on = false


func __truths(card: FactCard) -> String:
	return "\n".join(card.facts.filter(func(f: FactCard.Fact) -> bool: return f.code == DevTruth.FACT).map(
		func(f: FactCard.Fact) -> String: return Words.text(NameAnswers.of(data, s), f.text)))


func __log(card: FactCard) -> String:
	return "\n".join(card.facts.filter(func(f: FactCard.Fact) -> bool: return f.code == "").map(
		func(f: FactCard.Fact) -> String: return Words.text(NameAnswers.of(data, s), f.label)))


func __story(arc: String) -> Chronicle.Story:
	for story in Chronicle.stories(data, s):
		if story.arc == arc:
			return story
	return null


## A campaign with a host over the border, some days in.
func __invaded(days: int) -> void:
	data = Play.open_on_invasion(SuiteData.repo())
	var engine := TickEngine.new(data)
	s = Play.opened(data, engine)
	for i in days:
		Play.day(engine, s, true)


## The same twenty days in, played once with DEV MODE off: each test has a copy.
func __on_the_twentieth_day() -> void:
	if __twentieth == null:
		__invaded(20)
		__twentieth = s
	data = Play.open_on_invasion(SuiteData.repo())
	s = SuiteData.own_records(__twentieth.copy())


func test_with_dev_mode_off_nothing_is_written() -> void:
	__on_the_twentieth_day()
	FactionSystem.found(data, s, BROTHER, "petition", 75, [CORINA, "?" + QUEEN])
	Faction.edit_of(s, BROTHER).told = "petition"
	s.realm.skims_of("char_steward").by_flow.assign({"workshop": 40})
	assert_eq(DevTruth.of_faction(data, s, BROTHER), [] as Array[Dictionary])
	assert_eq(DevTruth.of_members(data, s, BROTHER), [] as Array[Dictionary])
	assert_eq(DevTruth.armies_of_others(data, s).size(), 0)
	assert_eq(DevTruth.of_house(s, "Malvern"), [] as Array[Dictionary])
	assert_eq(DevTruth.of_person(s, CORINA), [] as Array[Dictionary])
	for arc in ChapterArcs.ids(data):
		assert_eq(DevTruth.of_story(data, s, arc), [] as Array[Dictionary], arc)
	assert_gt(s.force.foes.size(), 0, "a host is in the field")
	for code: String in s.force.foes:
		assert_eq(DevTruth.of_host(data, s, code), [] as Array[Dictionary], code)
		assert_eq(__truths(MapRegiments.army_card(data, code, s)), "", code)
	for town: String in data.burgs:
		assert_eq(DevTruth.of_town(data, s, town), [] as Array[Dictionary], town)
	assert_eq(__truths(FactionCards.card(data, s, BROTHER)), "")


func test_a_faction_shows_the_stage_told_and_the_true_one() -> void:
	DevMode.on = true
	var card := FactionCards.card(data, s, BROTHER)
	assert_eq(Words.text(NameAnswers.of(data, s), card.fact("faction_stage").text), "Formal Petition", "what he was told stays")
	var truth := __truths(card)
	assert_string_contains(truth, "Conspiracy")
	assert_string_contains(truth, "Formal Petition")
	assert_string_contains(truth, "[unknown to you] " + Words.person_name(NameAnswers.of(data, s), QUEEN))
	assert_string_contains(truth, "commitment 75")
	assert_string_contains(__log(card), "[unknown to you]")


func test_a_faction_nobody_told_the_king_of_has_a_page() -> void:
	Faction.edit_of(s, BROTHER).told = ""
	assert_null(FactionCards.card(data, s, BROTHER))
	assert_eq(FactionCards.shown_of(data, s, QUEEN), [])
	DevMode.on = true
	assert_string_contains(__truths(FactionCards.card(data, s, BROTHER)), "Conspiracy")
	assert_eq(FactionCards.shown_of(data, s, QUEEN), [BROTHER])


func test_the_chronicle_tells_the_stories_whole() -> void:
	assert_null(__story(BROTHER), "not opened, so not on the page")
	DevMode.on = true
	var story := __story(BROTHER)
	assert_false(story.opened)
	assert_string_contains(str(story.truth.map(func(m: Dictionary) -> String: return Words.text(NameAnswers.of(data, s), m))), "Conspiracy")
	assert_string_contains(str(story.moves.map(func(m: Chronicle.Move) -> String: return Words.text(NameAnswers.of(data, s), m.said))),
		"[unknown to you]")
	ChapterArcs.settle_month(data, s)
	assert_true(__story(BROTHER).opened)
	assert_gt(__story(BROTHER).truth.size(), 0)


## The mode, the target and why of every host in the field.
func test_a_hosts_card_tells_its_mind() -> void:
	__on_the_twentieth_day()
	DevMode.on = true
	var aims := 0
	for code: String in s.force.foes:
		var record := EnemyHost.of(s, s.force.foes[code].host)
		if record == null:
			continue
		var truth := __truths(MapRegiments.army_card(data, code, s))
		assert_string_contains(truth, Words.text(NameAnswers.of(data, s), DevTruth.mode_word(record.mode)))
		if record.target_id != "" and record.mode in EnemyHost.TARGETING:
			aims += 1
			assert_string_contains(truth, "Its target: ")
			assert_string_contains(truth, "Goes home if")
	assert_gt(aims, 0, "some host has a target")


## The score on the card is the one the host chose by.
func test_a_target_is_weighed_as_the_host_weighs_it() -> void:
	__on_the_twentieth_day()
	var weighed := 0
	for host: String in EnemyHost.host_codes(s):
		var pick := EnemyTargets._choose_target(data, s, host)
		if pick.is_empty():
			continue
		s.force.host_to_write(host).aim(String(pick["kind"]), String(pick["id"]))
		var worth := EnemyTargets.weigh_target(data, s, host)
		assert_eq(worth["distance_days"], pick["distance_days"], host)
		assert_eq(worth["score"], EnemyTargets._rank([pick], EnemyHost.doctrine_of(data, s, host),
			EnemyTargets._taken_by_others(data, s, host), int(data.bal("ai_target_overlap_permille"))).get("score", 0), host)
		weighed += 1
	assert_gt(weighed, 0)


func test_a_house_and_a_person_keep_nothing_back() -> void:
	var house := (s.people.characters[CORINA] as Character).family_name
	HouseContract.log_line(data, s, house, HouseBook.PLOT, 300, Msg.make("faction.reason.stronger"))
	assert_string_contains(__log(MapCards.house_card(data, s, house)), Words.say(NameAnswers.of(data, s), "house.reason.unknown"))
	DevMode.on = true
	var card := MapCards.house_card(data, s, house)
	assert_string_contains(__truths(card), Msg.grouped(HouseContract.purse_of(s, house)))
	assert_string_contains(__log(card), "[unknown to you]")
	s.realm.skims_of(CORINA).by_flow.assign({"workshop": 40})
	var said := str(DevTruth.of_person(s, CORINA).map(func(m: Dictionary) -> String: return Words.text(NameAnswers.of(data, s), m)))
	assert_string_contains(said, "loyalty %d" % int((s.people.characters[CORINA] as Character).attributes["loyalty"]))
	assert_string_contains(said, "40 gold")


func test_the_war_room_is_told_where_the_armies_of_others_stand() -> void:
	__on_the_twentieth_day()
	DevMode.on = true
	var armies := DevTruth.armies_of_others(data, s)
	var men := 0
	for army in armies:
		men += army.men
	var there := 0
	for unit: Unit in ArmySystem.roster(data, s).values():
		if unit.kingdom_code != data.resolve_realm("player_realm") or Units.is_foe(s, unit.regiment_code):
			there += ArmySystem.living_count(data, s, unit.regiment_code)
	assert_eq(men, there, "every man that is not the crown's")
	assert_true(armies.any(func(army: DevTruth.Army) -> bool: return s.force.hosts.has(army.whose)))


## What a rule asks does not hear of DEV MODE: no town becomes known by it, and no hazard named.
func test_dev_mode_makes_no_order_legal() -> void:
	var known := func() -> Array: return data.burgs.keys().filter(func(town: String) -> bool:
		return ArmyTasks.known_town(data, s, town))
	var before: Array = known.call()
	assert_lt(before.size(), data.burgs.size(), "some town is unknown")
	DevMode.on = true
	assert_eq(known.call(), before)


## The same days, from a battle, a paused day and an invasion, with DEV MODE on and off; and reading
## every card writes nothing.
func test_the_days_run_the_same_with_dev_mode_on() -> void:
	for name: String in ["opening", "battle"]:
		assert_eq(__after(name, true), __after(name, false), name)
	var hashes: Array = []
	for on: bool in [false, true]:
		DevMode.on = on
		__invaded(35)
		hashes.append(SaveLoad.state_hash(s))
		if on:
			for code: String in ArmySystem.roster(data, s):
				MapRegiments.army_card(data, code, s)
			Chronicle.stories(data, s)
			DevTruth.armies_of_others(data, s)
			assert_eq(SaveLoad.state_hash(s), hashes[1], "reading writes nothing")
	assert_eq(hashes[1], hashes[0])


func __after(name: String, on: bool) -> String:
	DevMode.on = on
	var repo := Corpus.repo_for(name)
	var state := Corpus.build(name)
	var engine := TickEngine.new(repo)
	for i in 32:   # over a month's close
		assert_eq(Play.day(engine, state, true).status, Progress.COMPLETE, "%s: day %d was played" % [name, i])
	return SaveLoad.state_hash(state)
