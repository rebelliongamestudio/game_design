extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## Governance.

var data: DataRepository
var s: GameState

func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 42)

func _steward() -> Character:
	return s.people.characters[String(s.people.council["steward"])]

func _plain(c: Character, skill: String, value: int) -> void:
	c.skills[skill] = value
	c.opinion = 50
	c.traits = []
	c.attributes["integrity"] = 50

func test_the_seat_holder_governs_by_default() -> void:
	assert_eq(Governance.governor_of(data, s, "workshop"), String(s.people.council["steward"]))
	assert_eq(Governance.governor_of(data, s, "supply_line"), String(s.people.council["marshal"]))

func test_a_gone_governor_falls_back_to_the_seat() -> void:
	s.realm.governors["workshop"] = "char_nobody"
	assert_eq(Governance.governor_of(data, s, "workshop"), String(s.people.council["steward"]))

func test_a_governor_who_leaves_the_council_loses_the_flow() -> void:
	# A governor given a flow who no longer sits on the
	# council loses it, falling back to the seat holder, same as a governor
	# who never existed.
	var former := String(s.people.council["chancellor"])
	s.realm.governors["workshop"] = former
	assert_eq(Governance.governor_of(data, s, "workshop"), former, "still on the council")
	s.people.empty_seat("chancellor")
	assert_eq(Governance.governor_of(data, s, "workshop"), String(s.people.council["steward"]),
		"passed over a councillor, he loses the flow")

func test_skill_sets_the_ceiling() -> void:
	_plain(_steward(), "sk_steward", 8)
	assert_eq(int(Governance.factors(data, s, "workshop")["efficiency"]), 850)
	_steward().skills["sk_steward"] = 12
	assert_eq(int(Governance.factors(data, s, "workshop")["efficiency"]), 930)
	_steward().skills["sk_steward"] = 20
	assert_eq(int(Governance.factors(data, s, "workshop")["efficiency"]), 1000, "capped")
	_steward().skills["sk_steward"] = 0
	assert_eq(int(Governance.factors(data, s, "workshop")["efficiency"]), 690)

func test_a_sour_governor_gives_less() -> void:
	_plain(_steward(), "sk_steward", 12)
	_steward().opinion = -20
	var f := Governance.factors(data, s, "workshop")
	assert_eq(int(f["efficiency"]), 830, "930 less 20 × 5")
	assert_eq(f["reasons"].size(), 2, "the skill and the opinion each give their reason")

func test_the_venal_skim_the_low_skim_less_the_honest_never() -> void:
	var c := _steward()
	_plain(c, "sk_steward", 8)
	assert_eq(Governance.skim_of(data, c), 0)
	c.traits = ["venal"]
	assert_eq(Governance.skim_of(data, c), 200)
	c.traits = []
	c.attributes["integrity"] = 20
	assert_eq(Governance.skim_of(data, c), 100)
	c.traits = ["honest"]
	assert_eq(Governance.skim_of(data, c), 0, "honest never skims, whatever his integrity")

func test_an_empty_seat_runs_at_the_floor() -> void:
	s.people.empty_seat("steward")
	var f := Governance.factors(data, s, "workshop")
	assert_eq(String(f["governor"]), "")
	assert_eq(int(f["efficiency"]), 600)
	assert_eq(int(f["skim"]), 0)

func test_the_new_state_survives_a_save() -> void:
	s.realm.governors["workshop"] = "char_x"
	s.realm.skims_of("char_x").by_flow.assign({"workshop": 12, "supply_line": 3})
	s.court.caught.append(CaughtSkim.new("char_x", "workshop", 40, 12))
	s.people.add_to_record("char_x", Msg.make("record.caught_skimming", {"flow": "workshop"}))
	var back := SuiteData.reloaded(s)
	assert_eq(back.realm.governors, s.realm.governors)
	assert_eq(Governance.skimmed_on(back, "char_x", "workshop"), 12)
	assert_eq(Governance.skimmed_on(back, "char_x", "supply_line"), 3)
	assert_eq(s.to_dict()["caught"], {"char_x": [{"flow": "workshop", "day": "i40", "amount": "i12"}]}, "the save keeps them by man")
	assert_eq(back.to_dict()["caught"], s.to_dict()["caught"])
	assert_eq(back.people.record_of("char_x"), s.people.record_of("char_x"))


## A man whose skill runs past the ceiling can sulk and still run the flow
## in full: his opinion holds nothing back (the card only says so when it does).
func test_held_back_only_when_his_opinion_costs_something() -> void:
	var c := Character.edit_of(s, String(s.people.council["steward"]))
	c.skills["sk_steward"] = 20  # 850 + 12 × 20 = 1090, over the 1000 ceiling
	c.opinion = -1               # −5‰: 1085, still clamped to 1000
	var f := Governance.factors(data, s, "workshop")
	assert_eq(int(f["efficiency"]), 1000)
	assert_false(bool(f["held_back"]))
	c.opinion = -30              # −150‰: 940
	f = Governance.factors(data, s, "workshop")
	assert_eq(int(f["efficiency"]), 940)
	assert_true(bool(f["held_back"]))
