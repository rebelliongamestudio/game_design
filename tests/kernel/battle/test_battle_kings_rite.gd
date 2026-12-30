extends GutTest
## The king's rite before a field battle (docs/design/BATTLE_PARLEY.md §5.3): when it is offered, what
## each does to the men, the court and the first round, and what it costs.
const SuiteData := preload("res://tests/suite_data.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")
const Play := preload("res://tests/invasion_play.gd")

const HOST := "host_test"


## Two units of the crown ("def") drawn up against one of HOST ("att"), the king far away.
## Nobody calls a champion, and the men are plain: no traits, prestige 50.
func _field() -> Dictionary:
	var f := Scenario.formed(true)
	var s: GameState = f.state
	for code: String in f.battle.att.units:
		Regiment.edit_of(s, code).host = HOST
	EnemyAi.raise(s, HOST, EnemyHost.from_dict({}))
	f["men"] = BattleParley.champions(f.repo, s, f.battle, "def")
	f["commander"] = BattleEnvoys.speaker(f.repo, s, f.battle, "def")
	f["other"] = f.men[1] if f.men[0] == f.commander else f.men[0]
	for id: String in f.men + BattleParley.champions(f.repo, s, f.battle, "att"):
		var c := Character.edit_of(s, id)
		c.traits = []
		c.attributes.merge({"boldness": 0, "temper": 0, "prestige": 50}, true)
	for code: String in f.battle.att.units + f.battle.def.units:
		Regiment.edit_of(s, code).morale = 60
	return f


## Passes the champions' step over and returns the rite's, {} when none waits.
func _to_rite(f: Dictionary) -> Dictionary:
	var asked := BattleParley.offer(f.repo, f.state, f.battle.id)
	if asked.status == "blocked" and asked.decision["step"] == "duel":
		assert_eq(BattleParley.choose(f.repo, f.state, String(asked.decision["token"]), "pass").status, "accepted")
		asked = BattleParley.offer(f.repo, f.state, f.battle.id)
	return asked.decision if asked.status == "blocked" else {}


func _do(f: Dictionary, choice: String) -> BattleParley.Reply:
	var asked := _to_rite(f)
	assert_has(asked.get("choices", []), choice)
	return BattleParley.choose(f.repo, f.state, String(asked.get("token", "")), choice)


func _told(line: BattleNews.Rite) -> Array:
	return line.effects.map(func(e: BattleRite.Moved) -> String: return "%s %s %d" % [e.kind, e.who, int(e.delta)])


func _morale(f: Dictionary, code: String) -> int:
	return Units.record(f.state, code).morale


func _permille(f: Dictionary, code: String) -> Array:
	return BattleEvents._factors(f.state, f.battle, code).map(func(row: Dictionary) -> int: return int(row["permille"]))


func test_the_step_follows_the_champions_and_waits_across_a_save() -> void:
	var f := _field()
	var asked := _to_rite(f)
	assert_eq(asked["step"], "rite")
	assert_eq(asked["kind"], "parley")
	assert_eq(asked["choices"], ["raise:" + String(f.other), "pray", "banner", "strike", "pass"])
	var loaded := Scenario.roundtrip(f.state)
	assert_eq(BattleParley.offer(f.repo, loaded, f.battle.id).decision, asked, "a load waits on the same choice")
	for s: GameState in [f.state, loaded]:
		assert_eq(BattleParley.choose(f.repo, s, String(asked["token"]), "nonsense").status, "invalid")
		assert_eq(BattleParley.choose(f.repo, s, String(asked["token"]), "pray").status, "accepted")
		assert_eq(BattleParley.offer(f.repo, s, f.battle.id).status, "complete", "one rite a battle")
	assert_eq(SaveLoad.state_hash(loaded), SaveLoad.state_hash(f.state), "the answer after a load")


func test_it_stands_alone_where_neither_side_has_a_man_to_send() -> void:
	var f := _field()
	for code: String in f.battle.att.units + f.battle.def.units:
		f.state.force.roster_to_write(code).commander_id = ""
	var asked := BattleParley.offer(f.repo, f.state, f.battle.id)
	assert_eq([asked.status, asked.decision.get("step"), asked.decision.get("choices")], ["blocked", "rite", ["pray", "banner", "strike", "pass"]])
	assert_eq(BattleParley.choose(f.repo, f.state, String(asked.decision["token"]), "pass").status, "accepted")
	assert_eq(BattleParley.offer(f.repo, f.state, f.battle.id).status, "none")
	assert_eq(int(f.state.force.hosts[HOST].parley_after_day), -1, "nobody talked with the host")


func test_passing_it_over_changes_nothing() -> void:
	var f := _field()
	_to_rite(f)
	var before := Scenario.roundtrip(f.state)
	(before.battle.battles[0] as Battle).talk.rites.pending = null
	var reply := _do(f, "pass")
	assert_eq([reply.status, reply.rite, reply.events], ["accepted", null, [] as Array[BattleNews]])
	assert_eq(SaveLoad.state_hash(f.state), SaveLoad.state_hash(before), "as though it had never been asked")


func test_a_banneret_is_raised_once_in_his_life() -> void:
	var f := _field()
	var man := String(f.other)
	var other := String(f.commander)
	var c: Character = f.state.people.characters[man]
	var envious := Character.edit_of(f.state, other)
	var kinsman := Character.edit_of(f.state, "char_marshal")
	kinsman.family_name = c.family_name
	envious.family_name = "Elsewhere"
	var before := [c.opinion, kinsman.opinion, envious.opinion]
	var own := BattleParley.unit_of(f.state, f.battle, "def", man)
	var line := _do(f, "raise:" + man).rite
	assert_true(c.is_banneret())
	assert_eq([c.opinion, kinsman.opinion, envious.opinion], [before[0] + 12, before[1] + 4, before[2] - 3])
	assert_eq(int(c.attributes["prestige"]), 60)
	assert_eq(_morale(f, own), 70)
	assert_eq(_morale(f, BattleParley.unit_of(f.state, f.battle, "def", other)), 60, "his unit alone")
	assert_eq([line.rite, line.man], ["raise", man])
	assert_has(_told(line), "opinion %s -3" % other)
	assert_true(f.battle.book.report_events.any(line._says_the_same))
	assert_false(man in BattleKingsRite._may_be_raised(f.repo, f.state, f.battle), "once in his life")
	assert_true(Scenario.roundtrip(f.state).people.characters[man].is_banneret(), "for good")


func test_the_commander_raises_others_never_himself() -> void:
	var f := _field()
	var asked := _to_rite(f)
	var commander := String(f.commander)
	assert_false(commander in BattleKingsRite._may_be_raised(f.repo, f.state, f.battle))
	var reply := BattleParley.choose(f.repo, f.state, String(asked["token"]), "raise:" + commander)
	assert_eq([reply.status, reply.error.key], ["invalid", "battle.rite.refused.raise_self"])
	assert_false((f.state.people.characters[commander] as Character).is_banneret())
	assert_eq(BattleParley.offer(f.repo, f.state, f.battle.id).decision, asked, "the rite still waits")


func test_a_man_of_less_prestige_does_not_mind() -> void:
	var f := _field()
	Character.edit_of(f.state, f.men[1]).attributes["prestige"] = 49
	Character.edit_of(f.state, f.men[1]).family_name = "Elsewhere"
	assert_eq(BattleKingsRite.slighted(f.repo, f.state, f.battle, f.men[0]), [])
	assert_eq(BattleKingsRite.slighted(f.repo, f.state, f.battle, f.men[1]), [f.men[0]])


func test_a_prayer_lifts_the_men_and_gives_the_enemy_the_first_blow() -> void:
	for church: float in [40.0, 60.0]:
		var f := _field()
		f.state.metrics["church_opinion"] = church
		var line := _do(f, "pray").rite
		for code: String in f.battle.def.units:
			assert_eq(_morale(f, code), 66 if church >= 60.0 else 65, "church %d" % church)
			assert_eq(_permille(f, code), [])
		assert_eq(float(f.state.metrics["church_opinion"]), church + 2.0)
		var foe := String(f.battle.att.units[0])
		assert_eq(_morale(f, foe), 60)
		assert_eq(_permille(f, foe), [1100])
		f.state.day += 1
		assert_eq(_permille(f, foe), [1100], "the day the lines close")
		f.state.day += 1
		assert_eq(_permille(f, foe), [], "the first round only")
		assert_has(_told(line), "church %s 2" % f.repo.resolve_realm("player_realm"))


## No rite is always the best: a prayer lifts the men no more than the banner does, and its line says what the
## church's good opinion adds.
func test_a_prayer_is_worth_no_more_than_the_banner() -> void:
	var f := _field()
	for church: float in [0.0, 59.0, 60.0, 100.0]:
		f.state.metrics["church_opinion"] = church
		assert_lte(BattleKingsRite.prayer_morale(f.repo, f.state), int(f.repo.bal("rite_banner_morale")), "church %d" % church)
		var prayer: DecisionView.RiteAnswer = BattleRiteView.asked(f.repo, f.state, f.battle, {"choices": [BattleKingsRite.PRAY]}).options.filter(
			func(o: DecisionView.RiteAnswer) -> bool: return o.choice == BattleKingsRite.PRAY)[0]
		assert_eq(prayer.gains.map(func(m: Dictionary) -> String: return Msg.key_of(m)),
			["battle.rite.gain.pray"] + (["battle.rite.gain.pray_pious"] if church >= 60.0 else []))


## Ends the battle as a rout of `beaten`, whose units are gone from the field; the day's events of it.
func _routed(f: Dictionary, beaten: String) -> Array[BattleNews]:
	var events: Array[BattleNews] = []
	f.battle.side(beaten).units.clear()
	BattleSystem.close(f.repo, f.state, f.battle, "rout_attacker" if beaten == "att" else "rout_defender", events)
	return events


func test_the_banner_lifts_the_men_to_the_end_of_the_battle() -> void:
	var f := _field()
	var line := _do(f, "banner").rite
	for code: String in f.battle.def.units:
		assert_eq(_morale(f, code), 60 + int(f.repo.bal("rite_banner_morale")))
	assert_eq(_morale(f, String(f.battle.att.units[0])), 60, "the enemy's men see nothing in it")
	var king: BattleRite.KingsRite = f.battle.talk.rites.king
	assert_eq([king.kind, king.man, StateRecord.save_list(king.effects)], ["banner", "", StateRecord.save_list(line.effects)])
	assert_ne(king.effects[0], line.effects[0], "each has its own")
	assert_true(BattleKingsRite._banner_flies(Scenario.roundtrip(f.state).battle.battles[0]), "a save keeps it")
	f.state.day += 20
	assert_eq(BattleKingsRite._morale_decay_permille(f.repo, f.state, f.battle, f.battle.def.units[0]),
		int(f.repo.bal("rite_banner_decay_permille")), "to the end of the battle")
	assert_eq(BattleKingsRite._morale_decay_permille(f.repo, f.state, f.battle, f.battle.att.units[0]), 1000)


func test_a_field_lost_under_the_banner_costs_the_king_and_no_other_does() -> void:
	for case: Array in [["banner", "def", true], ["banner", "att", false], ["pray", "def", false]]:
		var f := _field()
		_do(f, case[0])
		var seated: Array = f.state.people.council.values().filter(func(id: String) -> bool: return f.state.people.characters.get(id) is Character)
		var before := seated.map(func(id: String) -> int: return (f.state.people.characters[id] as Character).opinion)
		var legitimacy := float(f.state.metrics["legitimacy"])
		var events := _routed(f, case[1])
		var paid := 1 if case[2] else 0
		assert_eq(float(f.state.metrics["legitimacy"]), legitimacy - 6.0 * paid, str(case))
		assert_eq(seated.map(func(id: String) -> int: return (f.state.people.characters[id] as Character).opinion),
			before.map(func(was: int) -> int: return was - 3 * paid), str(case))
		var told := events.filter(func(e: BattleNews) -> bool: return e.kind == "rite")
		assert_eq(told.size(), paid, str(case))
		if paid == 1:
			assert_eq([told[0]["rite"], told[0]["crown_side"]], ["banner_lost", "def"])
			assert_false(Words.text(NameAnswers.of(f.repo, f.state), BattleRiteView.letter(told[0], "the ford")).contains("letter."))


func test_a_merged_line_keeps_the_banner() -> void:
	var f := _field()
	_do(f, "banner")
	var gone: Battle = f.battle
	var survivor := Battle.from_dict({"id": 99, "att": {"units": gone.def.codes()}, "def": {"units": gone.att.codes()}, "rounds": 0, "start_day": 5,
		"town": "", "place_x_m": 0, "place_y_m": 0})
	for of_its_own: String in ["", "pray"]:
		survivor.talk.rites = BattleRite.new()
		if of_its_own != "":
			survivor.talk.rites.king = BattleRite.KingsRite.new()
			survivor.talk.rites.king.kind = of_its_own
		BattleKingsRite._fold(survivor, gone)
		assert_true(BattleKingsRite._banner_flies(survivor), "it flies over the whole line")


func test_a_strike_finds_the_enemy_unready_and_costs_the_kings_honour() -> void:
	var f := _field()
	var seats: Dictionary = f.state.people.council
	for seat: String in seats:
		Character.edit_of(f.state, seats[seat]).attributes.merge({"piety": 0, "integrity": 0}, true)
	var pious := Character.edit_of(f.state, seats["chaplain"])
	var honest := Character.edit_of(f.state, seats["marshal"])
	pious.attributes["piety"] = 60
	honest.attributes["integrity"] = 60
	var before := [pious.opinion, honest.opinion, float(f.state.metrics["legitimacy"])]
	var realm := String(f.repo.resolve_realm("player_realm"))
	DevelopmentSystem.seed(f.repo, f.state)
	var chivalry := DevelopmentSystem.score(f.state, realm, "chivalry")
	var line := _do(f, "strike").rite
	assert_eq([pious.opinion, honest.opinion, float(f.state.metrics["legitimacy"])], [before[0] - 4, before[1] - 4, before[2] - 2.0])
	assert_eq(line.effects.filter(func(e: BattleRite.Moved) -> bool: return e.kind == "opinion").size(), 2, "nobody else at court minds")
	assert_eq(DevelopmentSystem.score(f.state, realm, "chivalry"), chivalry - 20)
	assert_eq(_permille(f, String(f.battle.att.units[0])), [800])
	assert_eq(BattleOrders.kind(f.battle, "def"), "attack")
	assert_true(BattleKingsRite._struck(f.state, f.battle))
	f.state.force.hosts[HOST].hold_talks_until(f.state.absolute_day() + 10)
	f.state.day += 20
	assert_true(BattleParley._in_cooldown(f.state, f.battle, "att"), "that host never talks again")
	assert_false(BattleKingsRite._struck(f.state, f.battle))
	for e in line.effects:
		assert_true(Msg.is_message(e.reason), "every effect carries its reason")


func test_an_honour_bound_realm_does_not_strike() -> void:
	var f := _field()
	DevelopmentSystem.move(f.repo, f.state, f.repo.resolve_realm("player_realm"), "chivalry", 1000, Msg.make("test"))
	assert_eq(BattleKingsRite.strike_refusal(f.repo, f.state, f.battle).key, "battle.rite.refused.honour_bound")
	assert_false("strike" in _to_rite(f)["choices"])


## A host that would not take the fight draws off on the morning after the talks; one struck at once
## has no such morning.
func test_a_struck_host_fights_the_first_round() -> void:
	var repo := SuiteData.with_standoff(SuiteData.loaded())
	for doctrine in repo.ai_doctrines.values():
		doctrine.engage_odds_permille = 2000   # it never likes the odds
	for choice: String in ["pass", "strike"]:
		var s := Scenario.contact(repo, 10)
		var foe := String(s.foes.keys()[0])
		var host := Play.host(repo, RaidHost.ROLE_RAIDER)
		Regiment.edit_of(s, foe).host = host
		EnemyAi.raise(s, host, EnemyHost.from_dict({"mode": EnemyHost.MODE_ADVANCE, "target_kind": "", "target_id": "", "think_day": 0, "plunder": 0}))
		var engine := TickEngine.new(repo)
		var told: Array = []
		var asked := false
		var leaving := []   # whether the foe drew off before the first round
		for i: int in 8:
			var out := engine.resolve_day(s)
			while out.status == "blocked":
				var step := String(out.decision.get("step", ""))
				var answer := Play.unattended_choice(repo, s, out.decision)
				if step == "rite":
					asked = true
					answer = choice
				elif step != "":
					answer = "refuse" if "refuse" in out.decision["choices"] else "pass"
				elif answer == "":
					answer = String(out.decision["choices"][0])
				engine.resolve_decision(s, String(out.decision["token"]), answer)
				out = engine.resolve_day(s)
			told.append_array(out.journal.battles)
			if leaving.is_empty() and not s.battle.battles.is_empty():
				var draws_off: bool = s.battle.battles[0].side(Battle.side_of(s.battle.battles[0], foe)).order.kind == "retreat"
				if draws_off or s.battle.battles[0].rounds > 0:
					leaving = [draws_off]
		assert_true(asked, "the day stopped on the rite")
		assert_eq(leaving, [choice == "pass"], choice)
		assert_eq(told.filter(func(e: BattleNews) -> bool: return e.kind == "rite").size(), 0 if choice == "pass" else 1,
			"the day tells a rite once, and nothing of none")


## The lines stand some days before anybody attacks: the enemy still fights the first round, and only
## that one, as the rite left him, and one struck at once has no morning in which to draw off.
func test_a_rite_tells_on_the_first_round_however_long_the_lines_wait() -> void:
	for choice: String in ["pray", "strike"]:
		var f := _field()
		var foe := String(f.battle.att.units[0])
		_do(f, choice)
		var struck_at_once := choice == "strike"
		for side: String in Battle.SIDES:
			f.battle.side(side).order = Battle.Order.new("hold", Msg.make("test"))
		for waited: int in 4:
			assert_false(BattleSystem._fight(f.repo, f.state, f.battle, []).get("ended", true), "nobody attacks, nobody leaves")
			f.state.day += 1
			assert_eq(_permille(f, foe), [800 if struck_at_once else 1100], "%s, %d days on" % [choice, waited + 1])
			assert_eq(BattleKingsRite._struck(f.state, f.battle), struck_at_once)
		assert_eq(f.battle.rounds, 0)
		f.battle.rounds = 1   # the first round is fought on this day
		f.state.day += 1
		assert_eq(_permille(f, foe), [], "%s: the first round only" % choice)
		assert_false(BattleKingsRite._struck(f.state, f.battle))


## The crown's commander rides himself and is killed: another of its officers performs the rite.
func test_a_commander_who_fell_in_the_duel_performs_no_rite() -> void:
	var f := _field()
	var s: GameState = f.state
	f.repo.duel_fates = [SuiteData.filled(DuelFate.new(), {"fate": "killed", "weight": 1})] as Array[DuelFate]
	f.repo.balance["duel_odds_min_permille"] = 0.0
	f.repo.balance["duel_odds_max_permille"] = 0.0
	f.repo.balance["duel_accept_odds_permille"] = 0.0
	var fallen := String(f.men[0])
	f.battle.def.commander = fallen
	SuiteData.own(f.repo.commissions, fallen)
	f.repo.commissions[fallen].story_cast = false
	var asked := BattleParley.offer(f.repo, s, f.battle.id)
	assert_eq(BattleParley.choose(f.repo, s, String(asked.decision["token"]), "champion:" + fallen).duel.fate, "killed")
	var rite := BattleParley.offer(f.repo, s, f.battle.id).decision
	assert_eq((BattlePresentation.decision(f.repo, s, rite) as DecisionView.Rite).leader.id, String(f.men[1]))
	assert_eq(BattleParley.choose(f.repo, s, String(rite["token"]), "pray").status, "accepted")
	var show: BattleMapView.RiteShow = BattlePresentation.map_snapshot(f.repo, s, f.repo.resolve_realm("player_realm")).rite_shows[0]
	assert_eq(show.lead_code, BattleParley.unit_of(s, f.battle, "def", f.men[1]))


func test_the_map_is_told_of_the_rite_on_its_day_only() -> void:
	var f := _field()
	var s: GameState = f.state
	var realm: String = f.repo.resolve_realm("player_realm")
	var shows := func(state: GameState) -> Array[BattleMapView.RiteShow]:
		return BattlePresentation.map_snapshot(f.repo, state, realm).rite_shows
	_to_rite(f)
	assert_eq(shows.call(s).size(), 0, "nothing while he chooses")
	_do(f, "raise:" + String(f.other))
	for state: GameState in [s, Scenario.roundtrip(s)]:
		assert_eq(shows.call(state).size(), 1)
		var show: BattleMapView.RiteShow = shows.call(state)[0]
		assert_eq([show.key, show.kind, show.realm], ["rite:%d" % f.battle.id, "raise", realm])
		assert_eq(show.man_code, BattleParley.unit_of(s, f.battle, "def", f.other))
		assert_has(show.line_codes, show.lead_code)
		assert_eq(show.line_codes.size(), f.battle.def.units.size())
	assert_eq(shows.call(s)[0].lead_code, BattleParley.unit_of(s, f.battle, "def", BattleEnvoys.speaker(f.repo, s, f.battle, "def")),
		"the side's commander does it, before his own men")
	f.battle["rounds"] = 1
	assert_eq(shows.call(s).size(), 0, "not once they fight")
	f.battle["rounds"] = 0
	s.day += 1
	assert_eq(shows.call(s).size(), 0, "nor the day after")
