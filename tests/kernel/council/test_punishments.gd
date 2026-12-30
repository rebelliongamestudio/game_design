extends GutTest
## CHARACTER_PUNISH (COUNCIL_SYSTEM.md, "Arrest and exile"): whom the king may lock up or send
## away and what says no, what it costs with proof and without, the way out of the cell, and the
## kin's feud that no month heals.

const SuiteData := preload("res://tests/suite_data.gd")
const StateRules := preload("res://tools/state_rules.gd")
const Play := preload("res://tests/invasion_play.gd")

const ANSEL := "char_player_ansel_harrow"
const EDGAR := "char_lord_edgar"
const CORINA := "char_lady_corina"
const BRANDT := "char_marshal"
const CHANCELLOR := "char_chancellor"
const DUKE := "char_duke_tomas"
const PARTY := "half_brother"
const KING := "you"

var data: DataRepository
var s: GameState
var sys: ActionSystem


func before_all() -> void:
	data = SuiteData.repo()
	sys = ActionSystem.new(data)


func before_each() -> void:
	s = SuiteData.campaign(data, 7)
	s.tick = 17


## `state`, with whom the story needs written down as its conditions are now (StoryWatch).
func __settled(state: GameState) -> GameState:
	StoryWatch.settle(data, state)
	return state


func after_each() -> void:
	TranslationServer.set_locale("en")


func __exile(who: String) -> ActionRequest:
	return ActionRequest.make(Punishments.ORDER, {"mode": Punishments.EXILE}, who)


func __why(who: String) -> String:
	return Msg.key_of(sys.validate(__exile(who), __settled(s)))


func __jail(who: String) -> ActionRequest:
	return ActionRequest.make(Punishments.ORDER, {"mode": Punishments.IMPRISON}, who)


func __free(who: String) -> ActionRequest:
	return ActionRequest.make(Punishments.FREE, {}, who)


func test_an_order_without_a_mode_is_a_reprimand() -> void:
	var before := (s.people.characters[ANSEL] as Character).opinion
	assert_true(sys.execute(ActionRequest.make(Punishments.ORDER, {}, ANSEL), __settled(s)).ok)
	assert_eq((s.people.characters[ANSEL] as Character).opinion - before, int(data.bal("punish_opinion")))
	assert_true(FactionSystem.at_court(s, ANSEL))
	assert_eq(Msg.key_of(sys.validate(ActionRequest.make(Punishments.ORDER, {"mode": "behead"}, EDGAR), __settled(s))), "order.refused.cooldown")
	s.orders.cooldowns.clear()
	assert_eq(Msg.key_of(sys.validate(ActionRequest.make(Punishments.ORDER, {"mode": "behead"}, EDGAR), __settled(s))), "order.refused.punish_bad_mode")


func test_whom_the_king_may_not_send_away() -> void:
	FactionSystem.found(data, s, PARTY, "petition", 45, [CORINA])
	assert_eq(__why(ANSEL), "")
	assert_eq(__why(KING), "order.refused.punish_king")
	assert_eq(__why("char_king_osric"), "order.refused.punish_out_of_reach", "a foreigner")
	assert_eq(__why("nobody"), "order.refused.no_target_character")
	assert_eq(__why("char_chaplain"), "order.refused.punish_no_successor", "nobody can be asked to his seat")
	assert_eq(__why(BRANDT), "order.refused.punish_unsettled", "the second wave is still to come")
	assert_eq(__why("char_queen"), "order.refused.punish_unsettled", "the chapter needs her")
	assert_eq(__why(CORINA), "order.refused.punish_unsettled", "while the Duke's party stands")
	FactionSystem.end(data, s, PARTY, "it broke up")
	assert_eq(__why(CORINA), "")
	EventEffects.apply("leave_court:%s:gone" % CORINA, s, data)
	assert_eq(__why(CORINA), "order.refused.punish_out_of_reach", "she has left already")


## A Marshal, a Steward or a Spymaster can be taken once the council after the second wave is over and the
## king has been told of a faction the minister stands in; the Chaplain never.
func test_a_minister_of_a_faction_the_king_knows_can_be_taken() -> void:
	const MINISTERS: Array[String] = [BRANDT, "char_steward", "char_spymaster"]
	s.tick = 24
	FactionSystem.found(data, s, PARTY, "petition", 45, MINISTERS + ["char_chaplain"])
	Faction.edit_of(s, PARTY).told = "petition"
	for who in MINISTERS:
		assert_eq(__why(who), "order.refused.punish_unsettled", "%s before the second wave is over" % who)
	s.court.event_state_to_write().flags.append("spears_turned")
	assert_eq(__why("char_chaplain"), "order.refused.punish_no_successor")
	for who in MINISTERS:
		assert_eq(__why(who), "", who)
		var one := s.copy()
		Faction.edit_of(one, PARTY).members[who].hidden = true
		assert_eq(Msg.key_of(sys.validate(__exile(who), __settled(one))), "order.refused.punish_no_faction", "one who hides is not given away")
		FactionSystem.end(data, one, PARTY, "it broke up")
		assert_eq(Msg.key_of(sys.validate(__exile(who), __settled(one))), "order.refused.punish_no_faction")
		var seat := (s.people.characters[who] as Character).seat
		assert_true(sys.execute(__jail(who), __settled(s)).ok, who)
		assert_has(CouncilSeats.to_fill(data, s), seat)
		assert_eq(Msg.key_of(sys.validate(__free(who), __settled(s))), "", "the way out is open again")
		s.orders.cooldowns.clear()
	assert_eq(StateRules.broken(data, s), [] as Array[String])


## The refusal is the same for one who hides in a faction as for one who stands in none.
func test_a_refusal_does_not_give_a_hidden_member_away() -> void:
	FactionSystem.found(data, s, PARTY, "conspiracy", 45, ["?" + ANSEL])
	Faction.edit_of(s, PARTY).told = "conspiracy"
	assert_eq(__why(ANSEL), "")
	assert_false(Punishments.is_proven(data, s, ANSEL))
	Faction.edit_of(s, PARTY).members[ANSEL].hidden = false
	assert_true(Punishments.is_proven(data, s, ANSEL))


func test_he_is_gone_from_the_court_the_council_and_his_faction() -> void:
	FactionSystem.found(data, s, PARTY, "petition", 45, [CHANCELLOR])
	assert_true(sys.execute(__exile(CHANCELLOR), __settled(s)).ok)
	assert_false(FactionSystem.at_court(s, CHANCELLOR))
	assert_false(s.people.council.has("chancellor"))
	assert_false(s.realm.factions[PARTY].members.has(CHANCELLOR))
	assert_has(CouncilSeats.to_fill(data, s), "chancellor", "somebody can be asked to his seat")
	assert_eq(StateRules.broken(data, s), [] as Array[String])


## An officer leaves his regiment, which is one man and its commander the fewer.
func test_an_officer_leaves_his_regiment() -> void:
	var place := String(MilitaryIndex.cohorts_of(s, ANSEL)[0])
	var code := s.military_cohorts[place].unit_code
	var men := MilitaryRoster.living(s, code)
	assert_true(sys.execute(__exile(ANSEL), __settled(s)).ok)
	assert_eq(MilitaryRoster.living(s, code), men - 1)
	assert_ne(UnitRoster.commander_of(s, code), ANSEL)
	assert_eq(s.military_cohorts[place].released, 1)
	assert_eq(StateRules.broken(data, s), [] as Array[String])
	assert_eq(TickEngine.new(data).resolve_day(s).status, "complete")


## An officer whose regiment stands in a battle or holds a town under siege is not taken from it. A reprimand
## reaches him there.
func test_an_officer_in_a_battle_or_a_siege_is_not_taken() -> void:
	var code := s.military_cohorts[MilitaryIndex.cohorts_of(s, ANSEL)[0]].unit_code
	var refused := Msg.make("order.refused.punish_engaged", {"character": ANSEL, "regiment": code})
	var fighting := s.copy()
	Play.in_battle(fighting, [code])
	var sieged := s.copy()
	__besiege(sieged, code)
	for one: GameState in [fighting, sieged]:
		assert_eq(sys.validate(__exile(ANSEL), __settled(one)), refused)
		assert_eq(sys.validate(__jail(ANSEL), __settled(one)), refused)
		assert_eq(sys.validate(ActionRequest.make(Punishments.ORDER, {}, ANSEL), __settled(one)), Msg.ok())
	assert_eq(__why(ANSEL), "")


## One the enemy holds is not the king's to lock up or send away.
func test_one_the_enemy_holds_is_not_punished() -> void:
	var place := String(MilitaryIndex.cohorts_of(s, ANSEL)[0])
	var foe := String(s.foes.keys()[0])
	assert_true(PrisonerSystem.capture(data, s, PrisonerSystem.Capture.new("taken", 0, {foe: 1},
		[MenMove.OfCohort.new(place, "fit", "captured_current", 1)], "taken", {ANSEL: foe})).is_ok())
	assert_eq(sys.validate(__exile(ANSEL), __settled(s)), Msg.make("order.refused.punish_captive", {"character": ANSEL}))
	assert_eq(sys.validate(__jail(ANSEL), __settled(s)), Msg.make("order.refused.punish_captive", {"character": ANSEL}))


## The raiders' main host lies in siege before the town the regiment `code` holds.
func __besiege(one: GameState, code: String) -> void:
	var town := HouseLevies._home_town(data, one, code)
	var at := Play.town_m(data, town)
	var host := Play.host(data, "main")
	Play.place(data, one, code, at, ArmySystem.ORDER_GARRISON)
	for c: String in EnemyHost.regiments_of(one, host):
		Play.place(data, one, c, at, ArmySystem.ORDER_GARRISON)
	HostIntent.turn(data, one, host, EnemyHost.MODE_SIEGE, "test")
	one.force.host_to_write(host).aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch._ensure_deployments(data, one)
	assert_true(SiegeGround.besieged(data, one, town), "besieged")
	assert_eq(ArmyGround.garrison_town(data, one, code), town)


func test_legitimacy_pays_less_where_the_king_has_proof() -> void:
	for case: Array in [[func(_one: GameState) -> void: pass, "exile_legitimacy"],
			[func(one: GameState) -> void: one.court.caught.append(CaughtSkim.new(CHANCELLOR, "taxes", 1, 50)), "exile_legitimacy_proven"],
			[func(one: GameState) -> void: one.court.event_state_to_write()._raise_flag("knife_traced"), "exile_legitimacy_proven"]]:
		var one := s.copy()
		(case[0] as Callable).call(one)
		var before := float(one.metrics["legitimacy"])
		assert_true(sys.execute(__exile(CHANCELLOR), __settled(one)).ok)
		assert_eq(float(one.metrics["legitimacy"]) - before, data.bal(case[1]), case[1])


## His kin at court hold it against the king for good: years later the tie stands where it fell,
## and no gift since makes them think better of him in a faction's reckoning.
func test_the_kins_feud_does_not_heal() -> void:
	var kin := Punishments.kin_of(data, s, ANSEL)
	assert_has(kin, EDGAR)
	assert_has(kin, BRANDT)
	assert_does_not_have(kin, ANSEL)
	assert_does_not_have(kin, CORINA, "another house")
	assert_eq(kin, [EDGAR, BRANDT] as Array[String], "an officer of the house who is not close to him has no feud")
	var before := (s.people.characters[EDGAR] as Character).opinion
	sys.execute(__exile(ANSEL), __settled(s))
	assert_eq((s.people.characters[EDGAR] as Character).opinion - before, int(data.bal("feud_opinion")))
	var fell := Tie.feeling(s, EDGAR, KING)
	assert_lte(fell, data.bal("feud_tie"))
	RelationshipGraph.adjust(s, EDGAR, KING, 30.0, "a gift", s.tick)
	for month in 120:
		RelationshipGraph.drift(s, data)
	assert_almost_eq(Tie.feeling(s, EDGAR, KING), fell, 0.001)
	assert_eq(Tie.edge(s, EDGAR, KING).type, Tie.FEUD)
	Character.edit_of(s, EDGAR).opinion = 100
	assert_eq(FactionSystem.resolve_of(s, EDGAR, DUKE),
		clampi(50 + roundi((Tie.feeling(s, EDGAR, DUKE) - fell) / 2.0), 0, 100))
	assert_eq(SaveLoad.state_hash(SuiteData.reloaded(s)), SaveLoad.state_hash(s))


## Kin with no love for him have no feud over him, and one without kin leaves none.
func test_who_does_not_take_it_up() -> void:
	RelationshipGraph.adjust(s, EDGAR, ANSEL, -40.0, "an old quarrel", s.tick)
	assert_does_not_have(Punishments.kin_of(data, s, ANSEL), EDGAR)
	assert_eq(Punishments.kin_of(data, s, "char_bard_corvin"), [] as Array[String])


func test_the_ledger_says_it_in_both_languages() -> void:
	var said := sys.execute(__exile(ANSEL), __settled(s)).effects.map(func(e: Effect) -> String: return Words.text(NameAnswers.of(data, s), e.line(data)))
	assert_has(said, "Ser Ansel Harrow is taken to the border, and may not come back")
	TranslationServer.set_locale("zh")
	for key: String in ["punish_king", "punish_bad_mode"]:
		assert_ne(Words.text(NameAnswers.of(data, s), Msg.make("order.refused." + key)), "order.refused." + key)


## A cell takes the same things from him as exile, and his kin the same; but the king holds him, and
## can let him go. Then he is at court with nothing, and the feud stands.
func test_a_cell_and_the_way_out_of_it() -> void:
	assert_eq(Msg.key_of(sys.validate(__free(ANSEL), __settled(s))), "order.refused.free_not_held")
	var before := float(s.metrics["legitimacy"])
	assert_true(sys.execute(__jail(ANSEL), __settled(s)).ok)
	assert_eq(float(s.metrics["legitimacy"]) - before, data.bal("imprison_legitimacy"))
	assert_true((s.people.characters[ANSEL] as Character).is_held())
	assert_true(FactionSystem.in_a_cell(s, ANSEL))
	assert_true(TriggerDsl.evaluate("held=" + ANSEL, s, data), "the story reads the same mark")
	assert_eq(Tie.edge(s, EDGAR, KING).type, Tie.FEUD)
	s.orders.cooldowns.clear()
	assert_eq(__why(ANSEL), "order.refused.punish_in_a_cell")
	assert_eq(StateRules.broken(data, s), [] as Array[String])
	before = float(s.metrics["legitimacy"])
	var opinion := (s.people.characters[ANSEL] as Character).opinion
	var fell := Tie.feeling(s, EDGAR, KING)
	assert_true(sys.execute(__free(ANSEL), __settled(s)).ok)
	assert_eq(float(s.metrics["legitimacy"]) - before, data.bal("free_legitimacy"))
	assert_eq((s.people.characters[ANSEL] as Character).opinion - opinion, int(data.bal("free_opinion")))
	assert_false((s.people.characters[ANSEL] as Character).is_held())
	assert_true(FactionSystem.at_court(s, ANSEL))
	assert_eq(MilitaryIndex.cohorts_of(s, ANSEL).filter(func(id: String) -> bool:
		return s.military_cohorts[id].fit + s.military_cohorts[id].wounded > 0), [], "no command comes back with him")
	assert_eq(Tie.feeling(s, EDGAR, KING), fell, "his kin have not forgotten")
	assert_eq(StateRules.broken(data, s), [] as Array[String])


## Whom the story put in a cell the king may let go once no scene counts on finding them there.
func test_the_storys_prisoners_are_the_kings_too() -> void:
	EventEffects.apply("hold:%s:taken; leave_court:%s:taken" % [CHANCELLOR, CHANCELLOR], s, data)
	assert_true(FactionSystem.in_a_cell(s, CHANCELLOR))
	s.tick = 13
	assert_eq(Msg.key_of(sys.validate(__free(CHANCELLOR), __settled(s))), "order.refused.punish_unsettled")
	s.tick = 17
	assert_true(sys.execute(__free(CHANCELLOR), __settled(s)).ok)
	assert_true(FactionSystem.at_court(s, CHANCELLOR))
	assert_false(s.people.council.has("chancellor"), "his seat does not come back with him")


## One held at court under the king's eye is not in a cell, and can be put in one.
func test_a_hostage_at_court_can_go_to_a_cell() -> void:
	FactionSystem.end(data, s, PARTY, "it broke up")
	EventEffects.apply("hold:char_aymer:his father's sake", s, data)
	assert_false(FactionSystem.in_a_cell(s, "char_aymer"))
	assert_true(sys.execute(__jail("char_aymer"), __settled(s)).ok)
	assert_true(FactionSystem.in_a_cell(s, "char_aymer"))


## What the person's page offers: the cell and the border, or for one he holds the way out.
func test_the_orders_for_a_persons_page() -> void:
	assert_eq(Punishments.offers(ANSEL, false).map(func(o: OrderOffer) -> Variant: return o.request.params.get("mode")),
		[Punishments.IMPRISON, Punishments.EXILE])
	assert_eq(Punishments.offers(ANSEL, true).map(func(o: OrderOffer) -> String: return o.request.action_code), [Punishments.FREE])
