extends GutTest
## What the king is told of a faction in arms (RevoltReport; COUNCIL_SYSTEM.md, "Open revolt"): on its page, in the
## letter of the rising, by his ministers and in the CHRONICLE.

const SuiteData := preload("res://tests/suite_data.gd")
const PARTY := "half_brother"
const UNSEEN := "nobody has seen them yet"

var data: DataRepository
var s: GameState


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 7)
	s.tick = 33
	s.day = 1
	s.court.close_event()
	s.sight.sightings.clear()
	FactionSystem.found(data, s, PARTY, "obstruction", 70, ["char_lady_corina", "char_lord_edgar"])
	Faction.edit_of(s, PARTY).told = "obstruction"
	assert_true(Revolts._open(data, s, PARTY))


func __said(text: Variant) -> String:
	return Words.text(NameAnswers.of(data, s), text)


func __rows(code: String) -> Array:
	return FactionCards.card(data, s, PARTY).facts.filter(func(f: FactCard.Fact) -> bool: return f.code == code) \
		.map(func(f: FactCard.Fact) -> String: return __said(f.text))


## The ministers' lines about the war, {metric: words}, as the talk says them.
func __lines() -> Dictionary:
	var out := {}
	for c: Dictionary in ConcernScanner._scan(s, data):
		if String(c["metric"]).begins_with("revolt_"):
			out[c["metric"]] = [c["seat"], c["told"], __said(TemplateVoicer.line(data, "concern_" + String(c["told"]), [], s.tick, c["said"]))]
	return out


## The first regiment of the rebels, seen today with `men`.
func __see(men: int) -> void:
	var code: String = EnemyHost.columns_of(s, s.realm.revolt.host)[0]
	Sighting._record(s, code, Sighting.unit_entry(s, code, Sighting.SEEN, men))


func __town(code: String) -> String:
	return data.burg_label(code)


func test_the_page_tells_the_war_and_no_terms() -> void:
	for house in s.realm.revolt.houses:
		assert_string_contains(__rows("revolt_houses")[0], house)
	assert_eq(__rows("revolt_men"), [UNSEEN])
	assert_string_contains(__rows("revolt_until")[0], "(180 days)")
	assert_eq(__rows("revolt_win").size(), data.revolt_ends.filter(func(e: RevoltEnd) -> bool: return e.verdict == Revolt.WON).size() + 1)
	assert_string_contains(__rows("revolt_win")[0] + __rows("revolt_win")[1], __town(s.realm.revolt.seat))
	assert_true("They hold 8 of your towns for 30 days." in __rows("revolt_lose"), str(__rows("revolt_lose")))
	for code: String in ["faction_next", "faction_asks", "faction_strength", "faction_helped", "faction_hurt"]:
		assert_eq(__rows(code), [], code)
	assert_eq(FactionCards.card(data, s, PARTY).actions.size(), 0)
	assert_gt(__rows("faction_member").size(), 0)


func test_no_line_leaves_a_slot_or_a_key() -> void:
	__see(1200)
	for language: String in ["en", "zh"]:
		TranslationServer.set_locale(language)
		var said: Array = __lines().values().map(func(line: Array) -> String: return line[2])
		for f in FactionCards.card(data, s, PARTY).facts:
			said.append(__said(f.text))
		for f in s.post.missives.back().facts:
			said.append_array([__said(f.label), __said(f.told())])
		for text: String in said:
			assert_false("{" in text or "revolt." in text, text)
	TranslationServer.set_locale("en")


func test_only_what_was_seen_of_them_is_counted() -> void:
	__see(1200)
	assert_eq(__rows("revolt_men"), ["about 1,200 when last seen"])
	s.sight.sightings.clear()
	assert_eq(__rows("revolt_men"), [UNSEEN])


func test_the_letter_of_the_rising_tells_it_too() -> void:
	var letter: Missive = s.post.missives.back()
	var codes := letter.facts.map(func(f: Missive.Fact) -> String: return f.key)
	for code: String in ["houses", "land", "win", "lose", "until"]:
		assert_has(codes, code)
	for house in s.realm.revolt.houses:
		assert_does_not_have(codes, "obstructs@" + house)


func test_the_marshal_speaks_of_what_presses_most() -> void:
	assert_eq(__lines()["revolt_field"].slice(0, 2), ["marshal", "revolt_unseen"])
	__see(1200)
	assert_eq(__lines()["revolt_field"][1], "revolt_seen")
	assert_string_contains(__lines()["revolt_field"][2], "1,200")
	s.enemy.mind_to_write(s.realm.revolt.host).field_lost_day = s.absolute_day()
	assert_eq(__lines()["revolt_field"][1], "revolt_beaten")
	assert_string_contains(__lines()["revolt_field"][2], __town(s.realm.revolt.seat))
	var siege := Siege.new()
	siege.town = data.capital_of(data.resolve_realm("player_realm")).code
	siege.hosts = [s.realm.revolt.host] as Array[String]
	s.siege.put("a siege", siege)
	assert_eq(__lines()["revolt_field"][1], "revolt_capital")


func test_the_spymaster_speaks_of_the_time() -> void:
	assert_eq(__lines()["revolt_time"].slice(0, 2), ["spymaster", "revolt_time"])
	s.realm.revolt_to_write().day -= 90
	assert_eq(__lines()["revolt_time"][1], "revolt_time_short")
	assert_string_contains(__lines()["revolt_time"][2], __said(Calendar.date_of_day(s.absolute_day() + 90)))


func test_the_war_comes_first_and_the_chancellors_line_goes() -> void:
	var concerns := ConcernScanner._scan(s, data)
	assert_false(concerns.any(func(c: Dictionary) -> bool: return c["metric"] == "faction"))
	assert_eq(concerns.filter(func(c: Dictionary) -> bool: return c["seat"] == "marshal")[0]["metric"], "revolt_field")


func test_the_end_is_on_the_page_and_the_ministers_fall_silent() -> void:
	Revolts._end(data, s, Revolt.LOST, Msg.make("revolt.reason.out_of_patience"))
	assert_eq(__rows("revolt_over"), ["The king has lost."])
	assert_eq(__rows("revolt_why").size(), 1)
	assert_eq(__rows("revolt_win") + __rows("revolt_until"), [])
	assert_eq(__lines(), {})


func test_the_chronicle_names_the_day() -> void:
	ChapterArcs.settle_month(data, s)
	var story: Chronicle.Story = Chronicle.stories(data, s).filter(func(one: Chronicle.Story) -> bool: return one.arc == PARTY)[0]
	assert_string_contains(__said(story.stands), __said(RevoltReport.last_day(data, s)))


func test_the_scenes_of_the_rising_are_known() -> void:
	for event_id: String in ["c0_34", "c0_34a", "c0_34k", "c0_34o"]:
		assert_true(FactionBeat.opens_war(data, event_id), event_id)
	assert_false(FactionBeat.opens_war(data, "c0_35"))
