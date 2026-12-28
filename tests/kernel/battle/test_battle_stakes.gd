extends GutTest
## What the king staked before the lines met, as a battle's result and its letter tell it (BattleStakes):
## his champion's duel, his rite and the price of his banner, with the figures the rules applied.
const SuiteData := preload("res://tests/suite_data.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")

const ME := "char_test_ours"
const HIM := "char_test_theirs"


func _duel(row: Dictionary, effects: Array) -> Dictionary:
	var line := {"kind": "duel", "battle_id": 7, "crown_side": "att", "crown": ME, "enemy": HIM, "refused_by": "", "winner": "", "fate": "",
		"effects": effects.map(func(e: Array) -> Dictionary: return {"kind": e[0], "who": e[1], "delta": e[2], "reason": Msg.make("test")})}
	line.merge(row, true)
	return line


func _stakes(lines: Array) -> Array[BattleView.Stake]:
	var record := BattleRecord.new()
	record.events = lines
	return BattleStakes.of_record(record)


## Each figure as its key's last part, whose or how many, and by how much.
func _moved(stake: BattleView.Stake) -> Array:
	return stake.moved.map(func(m: Dictionary) -> Array:
		var p: Dictionary = m["params"]
		return [Msg.key_of(m).get_slice(".", 2), p.get("character", p.get("regiment", p.get("n", ""))), p["delta_signed"]])


func test_a_lost_duel_names_the_man_his_fate_and_the_crowns_figures_alone() -> void:
	var lost := _stakes([{"kind": "round", "battle_id": 7}, _duel({"winner": "def", "fate": "captured"}, [
		["captured", ME, -1], ["opinion", "kin_a", -4], ["opinion", "kin_b", -4], ["morale", "foe_1", 8], ["morale", "ours_1", -8],
		["morale", "ours_2", -8], ["prestige", HIM, 3], ["prestige", ME, -3], ["opinion", ME, 2], ["opinion", ME, -5]])])
	assert_eq(lost.size(), 1, "a round is no stake")
	assert_eq([lost[0].kind, lost[0].man, lost[0].enemy, lost[0].fate], ["duel_lost", ME, HIM, "captured"])
	assert_eq(_moved(lost[0]), [["opinion_many", 2, -4], ["opinion", ME, -3], ["morale_many", 2, -8], ["prestige", ME, -3]])


func test_a_won_duel_and_a_call_refused_on_either_side() -> void:
	var told := _stakes([
		_duel({"winner": "att", "fate": "unhorsed"}, [["morale", "ours_1", 8], ["morale", "foe_1", -8], ["prestige", ME, 3], ["prestige", HIM, -3]]),
		_duel({"refused_by": "att", "crown": ""}, [["morale", "ours_1", -5], ["legitimacy", "realm", -2]]),
		_duel({"refused_by": "def"}, [["morale", "foe_1", -5]])])
	assert_eq(told.map(func(s: BattleView.Stake) -> String: return s.kind), ["duel_won", "duel_refused", "duel_declined"])
	assert_eq(told.map(_moved), [[["morale", "ours_1", 8], ["prestige", ME, 3]], [["morale", "ours_1", -5], ["legitimacy", "", -2]], []])


func test_an_older_battle_with_no_record_stakes_nothing() -> void:
	assert_eq(BattleStakes.of_record(null), [] as Array[BattleView.Stake])


## Played through the day: the king sends a man, raises his banner and loses the field.
func test_a_field_lost_under_the_banner_is_told_with_what_it_cost() -> void:
	var f := Scenario.formed(true)
	var s: GameState = f.state
	var battle: Battle = f.battle
	var realm := String(f.repo.resolve_realm("player_realm"))
	var at := Units.at_m(f.repo, s, String(battle.def.units[0]))
	s.king_state.x_m = at.x
	s.king_state.y_m = at.y
	for kind: String in ["duel", "rite"]:
		var asked := BattleParley.offer(f.repo, s, battle.id)
		assert_eq(asked.decision.get("step", ""), kind)
		var choice := "banner" if kind == "rite" else String(asked.decision["choices"].filter(
			func(c: String) -> bool: return c.begins_with("champion:"))[0])
		assert_eq(BattleParley.choose(f.repo, s, String(asked.decision["token"]), choice).status, "accepted")
	var legitimacy := float(s.metrics["legitimacy"])
	var fought: Array = battle.book.report_events.duplicate(true)
	battle.def.units.clear()
	BattleSystem.close(f.repo, s, battle, "rout_defender", fought)
	BattleLetters.route(f.repo, s, fought)
	s = Scenario.roundtrip(s)
	var results := BattlePresentation.detailed_reports(s, realm)
	assert_eq(results.size(), 1)
	var stakes := results[0].stakes
	assert_eq(stakes.map(func(k: BattleView.Stake) -> String: return k.kind).slice(1), ["banner", "banner_lost"])
	assert_string_starts_with(stakes[0].kind, "duel_")
	assert_ne(stakes[0].man, "")
	assert_eq(_moved(stakes[1]), [["morale_many", 2, int(f.repo.bal("rite_banner_morale"))]])
	var councillors := s.council.values().filter(func(id: String) -> bool: return s.characters.has(id)).size()
	assert_eq(_moved(stakes[2]), [["legitimacy", "", roundi(float(s.metrics["legitimacy"]) - legitimacy)],
		["councillors", councillors, -int(f.repo.bal("rite_banner_lost_opinion"))]], "what the realm paid")
	var letter: Missive = s.missives[-1]
	var keys := letter.facts.map(func(fact: Missive.Fact) -> String:
		var m: Variant = fact.told()
		return Msg.key_of(m["params"]["text"] if Msg.key_of(m) == "letter.battle.staked" else m))
	assert_eq(keys.slice(1, 3), ["letter.battle.rite_banner", "letter.battle.rite_banner_lost"], "the letter's first facts")
	assert_true(String(keys[0]).begins_with("letter.battle.duel_"))
	for language: String in ["en", "zh"]:
		TranslationServer.set_locale(language)
		var words := Words.text(f.repo, s, letter.facts[2].told())
		TranslationServer.set_locale("en")
		assert_string_contains(words, "−6")
		assert_false("{" in words or "battle." in words, words)


func test_the_battles_beginning_stands_before_the_stakes() -> void:
	var f := Scenario.formed()
	var codes := {"battle_id": f.battle.id, "att": f.battle.att.codes(), "def": f.battle.def.codes(), "town": "", "place_x_m": 0, "place_y_m": 0}
	var events: Array = [codes.merged({"kind": "start"}), codes.merged({"kind": "join", "code": f.battle.def.codes()[0], "side": "def"}),
		codes.merged({"kind": "rite", "rite": "pray", "man": "", "effects": []}),   # the day has the rite as it is answered, the duel after
		_duel({"refused_by": "att"}, []).merged(codes, true)]
	var keys := MissiveWriter.battle_report(f.repo, f.state, events).facts.map(func(fact: Missive.Fact) -> String: return Msg.key_of(fact.told()))
	assert_eq(keys, ["letter.battle.battle_start", "letter.battle.duel_refused_crown", "letter.battle.rite_pray", "letter.battle.battle_join_def"])
