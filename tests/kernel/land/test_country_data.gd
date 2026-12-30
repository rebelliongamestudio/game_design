extends GutTest
## What holds in the country (CountryData). The save, the copy and the write guards of any subject: test_subject_data.gd.

const SuiteData := preload("res://tests/suite_data.gd")


func test_the_hazards_key_moves_with_the_hazards_alone() -> void:
	var country := CountryData.new()
	country.lay("fire", Hazard.new())
	var laid := country.hazards_revision
	country.decree("tax_rate", LawDecree.new("5", 1, 1))
	country.learn(Learning.new())
	assert_eq(country.hazards_revision, laid)
	var other := country.copy() as CountryData
	assert_eq(other.hazards_revision, laid, "a copy has the same hazards")
	other.hazard_to_write("fire").end = 4
	assert_ne(other.hazards_revision, laid)
	assert_eq([country.hazards_revision, country.hazards["fire"].end], [laid, -1])
	country.take_over(other)
	assert_eq([country.hazards_revision, country.hazards["fire"].end], [other.hazards_revision, 4])


func test_a_law_decreed_and_followed_in_a_copy() -> void:
	var state := SuiteData.campaign(SuiteData.repo(), 42)
	var other := state.copy()
	var place: String = state.country.law_in_force.keys()[0]
	var was := LawsHeld.at(state, place, "tax_rate").value
	var id := LawSystem.decree_anew(other, "tax_rate", "11")
	LawsHeld.follow(other, place, "tax_rate", LawVersion.new("11", id))
	assert_eq([LawDecree.id_of(other, "tax_rate"), LawsHeld.at(other, place, "tax_rate").value, LawSystem.figure(SuiteData.repo(), other, "tax_rate")],
		[LawDecree.id_of(state, "tax_rate") + 1, "11", 11.0])
	assert_eq(LawsHeld.at(state, place, "tax_rate").value, was)
	other.country.let_go_of_laws(place)
	assert_null(LawsHeld.at(other, place, "tax_rate"))
	assert_not_null(LawsHeld.at(state, place, "tax_rate"))


func test_the_logs_keep_what_they_are_told_to() -> void:
	var country := CountryData.new()
	for i in 5:
		country.log_development(Change.Entry.of(i, "a", "", "because"), 3)
		country.log_manor(Change.Entry.of(i, "7", ChangeLog.OWNER, "because"))
	assert_eq(country.development_log.map(func(line: Change.Entry) -> int: return line.tick), [2, 3, 4])
	assert_eq(country.manor_log.size(), 5)
