extends GutTest
## The envoys before a field battle (docs/design/BATTLE_PARLEY.md §5.1), played through the day: the
## day stops on them first, and each agreement does to the two armies, the treasury and the court
## what the window told the king it would.
const SuiteData := preload("res://tests/suite_data.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")
const Play := preload("res://tests/invasion_play.gd")

const PRICE := 200


## A field battle of the crown against one unit of the `role` host, its lines formed.
func _field(role: String) -> Dictionary:
	var repo := SuiteData.with_standoff(SuiteData.loaded())
	var s := Scenario.contact(repo, 10)
	var foe := String(s.foes.keys()[0])
	var own := String(Play.land_regiments(repo, 400)[0])
	var host := Play.host(repo, role)
	Regiment.edit_of(s, foe).host = host
	EnemyAi.raise(s, host, EnemyHost.from_dict({"mode": EnemyHost.MODE_ADVANCE, "target_kind": "", "target_id": "", "think_day": 0, "plunder": 0}))
	repo.balance["envoys_price_permille"] = 0   # whatever its target yields, it asks the least
	repo.balance["envoys_price_min"] = PRICE
	s.metrics["treasury"] = 1000.0
	return {"repo": repo, "state": s, "engine": TickEngine.new(repo), "own": own, "foe": foe, "host": host}


## Every threshold the enemy's answers turn on, moved so that he opens with `opening` and takes
## (`takes`) or refuses whatever the king offers.
func _mind(f: Dictionary, opening: String, takes: bool) -> void:
	var b: Dictionary = f.repo.balance
	b["envoys_open_truce"] = -9999 if opening == "truce" else 9999
	b["envoys_open_defiance"] = 9999 if opening == "defiance" else -9999
	b["envoys_open_leave"] = 9999 if opening == "leave" else -9999
	for key: String in ["envoys_take_truce", "envoys_take_leave", "envoys_take_gold"]:
		b[key] = -9999 if takes else 9999


## Plays on until a day stops on a parley's step; that reply, or the last one within 8 days.
func _to_parley(f: Dictionary) -> TickEngine.Day:
	var engine: TickEngine = f.engine
	var out: TickEngine.Day = null
	for i: int in 8:
		out = engine.resolve_day(f.state)
		while out.status == "blocked" and out.decision["kind"] == "encounter":
			engine.resolve_decision(f.state, String(out.decision["token"]), "continue")
			out = engine.resolve_day(f.state)
		if out.status == "blocked":
			return out
	return out


## Plays to the envoys and gives them `choice`: {decision, reply}.
func _answer(f: Dictionary, choice: String) -> Dictionary:
	var out := _to_parley(f)
	assert_eq(out.status, "blocked", "the day stops on the envoys")
	if out.status != "blocked":
		return {}
	var decision: Dictionary = out.decision
	assert_eq(decision["step"], "envoys", "the envoys come first")
	assert_has(decision["choices"], choice)
	return {"decision": decision, "reply": (f.engine as TickEngine).resolve_decision(f.state, String(decision["token"]), choice)}


func _seat(f: Dictionary, seat: String, boldness: int) -> Character:
	var c := Character.edit_of(f.state, String(f.state.people.council[seat]))
	c.attributes["boldness"] = boldness
	return c


func test_no_terms_bring_the_champions_the_same_day_across_a_save() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", false)
	var out := _to_parley(f)
	assert_eq(String(out.decision["called"]), "pay:%d" % PRICE)
	f.state = Scenario.roundtrip(f.state)
	var day: int = f.state.absolute_day()
	var reply := (f.engine as TickEngine).resolve_decision(f.state, String(out.decision["token"]), "offer:truce")
	assert_eq(reply.status, "accepted")
	assert_eq(reply.talk.agreed, "", "he will not have it")
	assert_eq(float(f.state.metrics["treasury"]), 1000.0, "an offer refused costs nothing")
	f.state = Scenario.roundtrip(f.state)
	var next := (f.engine as TickEngine).resolve_day(f.state)
	assert_eq(next.status, "blocked", "the day stops again")
	assert_eq(next.decision["step"], "duel", "on the champions")
	assert_eq(f.state.absolute_day(), day, "the same day")
	assert_eq(f.state.battle.battles.size(), 1, "and the battle stands")


func test_the_riders_are_shown_to_the_crown_and_to_no_other_realm() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", false)
	_to_parley(f)
	var shown := func(realm: String) -> int:
		return BattlePresentation.map_snapshot(f.repo, f.state, f.repo.resolve_realm(realm)).envoy_shows.size()
	assert_eq(shown.call("player_realm"), 1, "the king sees them ride out")
	assert_eq(shown.call("raider_realm"), 0, "and the snapshot of another realm has nothing of it")


func test_a_foray_paid_goes_home_loaded_and_the_court_remembers() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", false)
	var bold := _seat(f, "marshal", 90)
	var mild := _seat(f, "chancellor", 50)
	var before := [bold.opinion, mild.opinion, float(f.state.metrics["legitimacy"])]
	var done := _answer(f, "accept")
	assert_eq(done["reply"]["talk"]["agreed"], "paid_home")
	assert_eq(float(f.state.metrics["treasury"]), 1000.0 - PRICE)
	assert_eq(int(f.state.force.hosts[f.host].plunder), PRICE, "the gold goes home with him")
	assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_WITHDRAW)
	assert_eq(f.state.battle.battles, [], "there is no battle")
	assert_eq(bold.opinion, int(before[0]) - 2)
	assert_eq(mild.opinion, int(before[1]))
	assert_almost_eq(float(f.state.metrics["legitimacy"]), float(before[2]) - 2.0, 0.001)
	var end := (f.engine as TickEngine).resolve_day(f.state)
	assert_eq(end.status, "complete", "the day goes on")
	var kinds: Array = end.journal.battles.map(func(e: BattleNews) -> String: return e.kind)
	assert_has(kinds, "envoys")
	assert_has(kinds, "end")
	assert_does_not_have(kinds, "round", "nobody fought")
	assert_false(f.state.enemy.minds[f.host].holds("field_lost_day"), "terms are no lost field")
	assert_eq(JSON.stringify(StateRecord.save_list(Scenario.roundtrip(f.state).battle.battle_records)), JSON.stringify(StateRecord.save_list(f.state.battle.battle_records)),
		"the record reads back from a save as it was written")


func test_a_truce_holds_its_days_across_a_save_then_the_host_marches_again() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_mind(f, "defiance", true)
	var done := _answer(f, "offer:truce")
	assert_eq(done["reply"]["talk"]["agreed"], "truce")
	assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_TRUCE)
	var camp := Units.at_m(f.repo, f.state, f.foe)
	var saved := false
	var last: int = f.state.absolute_day() + int(f.repo.bal("parley_truce_days"))
	var middle: int = last - int(f.repo.bal("parley_truce_days")) / 2
	assert_eq(Play.day(f.engine, f.state, true).status, "complete")
	while f.state.absolute_day() <= last:
		assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_TRUCE, "day %d" % f.state.absolute_day())
		assert_eq(f.state.battle.battles, [], "the crown beside it meets nobody")
		assert_eq(Units.at_m(f.repo, f.state, f.foe), camp, "it stays where it camped")
		if f.state.absolute_day() == middle:
			f.state = Scenario.roundtrip(f.state)
			f.engine = TickEngine.new(f.repo)
			saved = true
		assert_eq(Play.day(f.engine, f.state, true).status, "complete")
	Play.day(f.engine, f.state, true)
	assert_ne(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_TRUCE, "and then it is over")
	assert_true(saved, "the reign was saved and loaded in the middle of the truce")
	for i: int in 5:
		if Units.at_m(f.repo, f.state, f.foe) != camp:
			break
		Play.day(f.engine, f.state, true)
	assert_ne(Units.at_m(f.repo, f.state, f.foe), camp, "the host has set out again")


func test_a_main_host_paid_keeps_a_truce_and_does_not_go_home() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_mind(f, "pay", false)
	var done := _answer(f, "accept")
	assert_eq(done["reply"]["talk"]["agreed"], "paid_truce")
	assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_TRUCE)
	assert_eq(int(f.state.force.hosts[f.host].plunder), PRICE)
	assert_does_not_have(done["decision"]["choices"], "offer:leave", "no king can bid it go home")


func test_the_guard_of_a_camp_keeps_a_truce_where_it_stands() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_mind(f, "truce", true)
	var guard := EnemyGarrison._key_of(f.host, EnemyGarrison._CAMP)
	EnemyHost.row_of(f.repo, f.state, f.host).start_px = MapCoords.metres_to_pack(f.repo, f.state.foes[f.foe].at())
	EnemyAi.raise(f.state, guard, EnemyHost.make(EnemyHost.MODE_ASSEMBLE, "", "", f.state.absolute_day(), f.host))
	Regiment.edit_of(f.state, f.foe).host = guard
	assert_eq(_answer(f, "accept").reply.talk.agreed, "truce")
	assert_true(f.state.battle.battles.is_empty())
	assert_true(EnemyHost.guards_camp(f.state, guard), "it is no host in the field for it")
	assert_gt(f.state.foes[f.foe].tie.let_go_until, f.state.absolute_day())
	for i in int(f.repo.bal("parley_truce_days")) + 1:
		Play.day(f.engine, f.state, true)
	assert_true(EnemyHost.guards_camp(f.state, guard), "nor when the truce is out")


## The king was at the talk: that the host turns for home on its terms is told on the bus, and no letter says it to him.
func test_no_letter_tells_the_king_of_the_terms_he_made() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "truce", true)
	assert_eq(_answer(f, "offer:leave")["reply"]["talk"]["agreed"], "foe_leaves")
	var told := NewsBus.waiting(f.state, LettersListener.NAME).filter(func(news: News) -> bool:
		return news is HostTold and (news as HostTold).what.host == f.host)
	assert_eq(told.map(func(news: HostTold) -> Array: return [(news.what as HostNews.Turn).mode, (news.what as HostNews.Turn).cause]),
		[[EnemyHost.MODE_WITHDRAW, HostNews.Turn.TERMS]])
	var before: int = f.state.post.next_missive_id
	assert_eq(Play.day(f.engine, f.state, true).status, "complete")
	assert_eq(f.engine.host_news.filter(func(news: HostNews) -> bool: return news.host == f.host), [])
	assert_eq(f.state.post.missives.filter(func(m: Missive) -> bool: return m.id > before and m.kind == "host_news"), [])


func test_a_foray_bidden_goes_home_with_nothing() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "truce", true)
	var done := _answer(f, "offer:leave")
	assert_eq(done["reply"]["talk"]["agreed"], "foe_leaves")
	assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_WITHDRAW)
	assert_eq(int(f.state.force.hosts[f.host].plunder), 0)
	assert_eq(float(f.state.metrics["treasury"]), 1000.0)


func test_the_crown_leaves_with_honour_whole_and_unpursued() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "leave", false)
	var bold := _seat(f, "marshal", 90)
	var cautious := _seat(f, "chancellor", 20)
	var before := [bold.opinion, cautious.opinion]
	var out := _to_parley(f)
	var unit: Regiment = f.state.regiments[f.own]
	var kept := [unit.morale, unit.supplies]
	(f.engine as TickEngine).resolve_decision(f.state, String(out.decision["token"]), "accept")
	unit = f.state.regiments[f.own]
	assert_eq([unit.morale, unit.supplies], kept, "with nothing lost")
	assert_eq(unit.order, ArmySystem.ORDER_MARCH, "they march off")
	assert_eq(bold.opinion, int(before[0]) - 5)
	assert_eq(cautious.opinion, int(before[1]) + 2)
	assert_eq(String(f.state.force.hosts[f.host].mode), EnemyHost.MODE_ADVANCE, "the enemy goes on")
	assert_eq(Play.day(f.engine, f.state, true).status, "complete")
	assert_eq(f.state.battle.battles, [], "and does not fall on them")


func test_a_poor_king_is_not_offered_what_he_cannot_pay() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", true)
	f.state.metrics["treasury"] = PRICE / 2.0
	var out := _to_parley(f)
	assert_does_not_have(out.decision["choices"], "accept")
	assert_has(out.decision["choices"], "offer:pay:%d" % int(PRICE / 2.0), "the half he has, he may offer")


## The king half the realm away: his men on the field put the terms to him all the same.
func test_the_terms_are_the_players_wherever_the_king_is() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", true)
	assert_eq(_answer(f, "accept")["reply"]["talk"]["agreed"], "paid_home")
	assert_eq(float(f.state.metrics["treasury"]), 1000.0 - PRICE)


## The enemy's mind, on the shipped numbers: hunger and weakness make him ask, strength and
## boldness make him defiant.
func test_a_starving_weak_enemy_asks_a_truce_and_a_strong_bold_one_offers_nothing() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_to_parley(f)
	var battle: Battle = f.state.battle.battles[0]
	var chief := Character.edit_of(f.state, BattleEnvoys.speaker(f.repo, f.state, battle, BattleParley.other_side(BattleParley.crown_side(f.state, battle))))
	battle.talk.rites = null
	var theirs := Regiment.edit_of(f.state, f.foe)
	theirs.supplies = 0
	theirs.morale = 30
	chief.attributes["boldness"] = 20
	assert_eq(BattleEnvoys._opening(f.repo, f.state, battle), "truce")
	theirs.morale = 100
	Regiment.edit_of(f.state, f.own).morale = 5
	theirs.supplies = ArmyStores.supply_use(f.repo, Units.row(f.repo, f.foe, f.state), f.state) * 30
	chief.attributes["boldness"] = 100
	chief.attributes["temper"] = 100
	assert_eq(BattleEnvoys._opening(f.repo, f.state, battle), "defiance")


## The letters about battles the king has had.
func _battle_letters(s: GameState) -> Array:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "battle")


## Finishes the day, every question answered as the crown's men on the spot would.
func _finish_day(f: Dictionary) -> void:
	var out := Play.day(f.engine, f.state, true)
	assert_eq(out.status, "complete", str(out.error))


func test_a_talk_that_ends_in_no_terms_waits_for_the_battles_next_letter() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_mind(f, "truce", false)
	assert_eq(_to_parley(f).status, "blocked")
	var had := _battle_letters(f.state).size()
	Play.ask_again(_answer.bind(f, "refuse"))
	_finish_day(f)
	assert_eq(_battle_letters(f.state).size(), had, "the parley window has told the king: no letter for it")
	var told := func(m: Missive) -> bool:
		return m.facts.any(func(fact: Missive.Fact) -> bool: return Msg.key_of(fact.label) == "letter.label.envoys")
	for i: int in 25:
		if _battle_letters(f.state).size() > had:
			break
		_finish_day(f)
	assert_eq(_battle_letters(f.state).filter(told).size(), 1, "the next letter tells the talk, once")


func test_an_agreement_writes_one_letter_that_opens_no_result() -> void:
	var f := _field(RaidHost.ROLE_MAIN)
	_mind(f, "truce", true)
	assert_eq(_to_parley(f).status, "blocked")
	var had := _battle_letters(f.state).size()
	Play.ask_again(_answer.bind(f, "accept"))
	_finish_day(f)
	var letters := _battle_letters(f.state)
	assert_eq(letters.size(), had + 1)
	assert_eq(letters.back().battle.details["outcome"]["why"], "truce", "ShellReports knows by the code that nobody fought")


## A truce ends the battle before anyone has chosen a tactic; when they meet again after it, that is a
## new battle and the king chooses anew.
func test_a_truce_leaves_no_tactic_and_the_next_battle_asks_again() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	var met := [Units.at_m(f.repo, f.state, f.own), Units.at_m(f.repo, f.state, f.foe)]
	_mind(f, "truce", true)
	var done := _answer(f, "accept")
	assert_eq(done["reply"]["talk"]["agreed"], "truce")
	var first := int(done["decision"]["battle_id"])
	var record: Dictionary = BattleRecord.find(f.state, first).to_dict()
	assert_false((record["participants"] as Array).any(func(unit: Dictionary) -> bool: return unit.has("tactic")), "nobody chose one")
	var engine: TickEngine = f.engine
	var until := Units.record(f.state, f.foe).tie.let_go_until
	while f.state.absolute_day() <= until:
		assert_ne(String(engine.resolve_day(f.state).status), "blocked", "no question while the truce runs")
	Play.place(f.repo, f.state, f.own, met[0], ArmySystem.ORDER_STANDBY)
	Play.place(f.repo, f.state, f.foe, met[1], ArmySystem.ORDER_STANDBY)
	Regiment.edit_of(f.state, f.foe).extra["battle_plan"] = "attack"
	var asked := _through_the_parley(f)
	assert_eq(asked.get("kind", ""), "tactics")
	assert_ne(int(asked.get("battle_id", first)), first, "another battle")


func test_with_no_terms_the_tactics_follow_the_champions_the_same_day() -> void:
	var f := _field(RaidHost.ROLE_RAIDER)
	_mind(f, "pay", false)
	_answer(f, "refuse")
	var day: int = f.state.absolute_day()
	assert_eq(_through_the_parley(f).get("kind", ""), "tactics")
	assert_eq(f.state.absolute_day(), day)


## Plays on, sending no champion and granting no terms, until the day stops on another question.
func _through_the_parley(f: Dictionary) -> Dictionary:
	var out := _to_parley(f)
	while out.status == "blocked" and out.decision["kind"] == "parley":
		var choices: Array = out.decision["choices"]
		(f.engine as TickEngine).resolve_decision(f.state, String(out.decision["token"]), String(choices[-1]))
		out = _to_parley(f)
	return out.decision
