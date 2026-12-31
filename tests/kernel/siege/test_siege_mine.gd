extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## The mine under a besieged town's walls (SiegeMine): how fast it is dug and what it costs, the breach it
## makes, the danger in it (EV-36) and its four answers, and who answers.

var siege: CrownSiege
var repo: DataRepository
var state: GameState


## Two regiments of the king's lie before a town of `works`, two hundred men at the mine; no alarm by itself.
func _dig(works := "walls") -> void:
	siege = CrownSiege.new(works)
	repo = siege.repo
	state = siege.state
	repo.battle_events[SiegeMine.EVENT].chance_permille = 0
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	assert_eq(siege.give(ActionRequest.make("SIEGE_PLAN", {"town": siege.town, "alloc": {"mine": 200}})), Msg.ok())


func _id() -> String:
	return Siege.of_town(state, siege.town)


## The mine half dug, and the timbers begin to give today; the king is far away.
func _alarm() -> Dictionary:
	_dig()
	state.siege.siege_to_write(_id())._set_mine(1500)
	repo.battle_events[SiegeMine.EVENT].chance_permille = 1000
	return SiegeMine.question(repo, state)


func _kinds() -> Array:
	return siege.record().history.map(func(line: Siege.Line) -> String: return line.kind)


func test_two_hundred_men_dig_at_most_and_pay_by_the_day() -> void:
	_dig()
	state.siege.siege_to_write(_id())._set_plan({"mine": 300})
	var gold := state.realm.treasury
	SiegeMine._dig(repo, state, _id())
	assert_eq(siege.record().mine, 200, "no more find room")
	assert_almost_eq(state.realm.treasury, gold - 10.0, 0.01, "200 of 3,000 man-days of 150 gold")
	assert_eq(SiegeMine.days_left(repo, state, siege.record(), 300), 14)
	state.realm.treasury = 5
	SiegeMine._dig(repo, state, _id())
	assert_eq(siege.record().mine, 200, "a day that cannot be paid is not dug")


func test_the_map_is_told_of_the_mine_while_there_is_one() -> void:
	_dig()
	assert_false(_told().mined, "nobody has dug yet")
	SiegeMine._dig(repo, state, _id())
	assert_true(_told().mined)
	state.siege.siege_to_write(_id())._set_mine(0)
	assert_false(_told().mined, "it fell in, or was given up")


func _told() -> BattleMapView.Ring:
	return BattlePresentation.map_snapshot(repo, state, repo.resolve_realm("player_realm")).sieges[0]


func test_the_whole_mine_costs_its_price_and_breaches_the_walls() -> void:
	_dig()
	state.siege.siege_to_write(_id())._set_mine(2800)
	assert_false(SiegeStorm.possible(repo, state, siege.record()))
	siege.day()
	assert_true(siege.record().breach)
	assert_true(SiegeStorm.possible(repo, state, siege.record()), "as through any breach")
	assert_true("breach" in _kinds())
	assert_eq(SiegeMine.gold_a_day(repo, state, siege.record(), 200), 0)
	var mine := Siege.new()
	mine.town = siege.town
	var paid := 0
	while SiegeMine.wanted(repo, state, mine):
		paid += SiegeMine.gold_a_day(repo, state, mine, 130)
		mine.mine = mini(mine.mine + 130, 3000)
	assert_eq(paid, 150, "whatever the men, the same price in all")


func test_no_mine_under_a_citadel_or_an_open_town() -> void:
	for works: String in ["citadel", "town"]:
		_dig(works)
		SiegeMine._dig(repo, state, _id())
		assert_eq(siege.record().mine, 0, works)


func test_the_player_is_asked_and_the_day_waits() -> void:
	_alarm()
	state.siege.sieges[_id()].tunnel = null
	var day := siege.engine.resolve_day(state)
	assert_eq(day.status, Progress.BLOCKED)
	assert_eq(day.decision["kind"], SiegeMine.KIND)
	var view := BattlePresentation.decision(repo, state, day.decision) as DecisionView.Event
	assert_eq(view.event_id, "ev_36")
	assert_eq(view.options.size(), 4)
	var saved := SuiteData.reloaded(state)
	assert_true(saved.day_resolution.refusal().is_empty(), "a save made while it waits is read")
	var token := String(day.decision["token"])
	for s: GameState in [state, saved]:
		assert_true(siege.engine.resolve_decision(s, token, "reroute").is_ok())
		assert_eq(siege.engine.resolve_day(s).status, Progress.COMPLETE)
		assert_eq(s.siege.sieges[_id()].mine, 1400, "a fifth lost, and the day's digging")
	assert_eq(SaveLoad.state_hash(saved), SaveLoad.state_hash(state))


## What an unattended run answers, and a host's commander for his own mine.
func test_a_commander_takes_the_steadiest_answer_he_can_pay_for() -> void:
	assert_false(_alarm().is_empty())
	assert_eq(SiegeMine.commander_choice(repo, state, _id()), "shore")


func test_shoring_is_paid_and_stops_the_work_two_days() -> void:
	var asked := _alarm()
	var gold := state.realm.treasury
	var goods := state.realm.grain
	assert_true(SiegeMine.choose(repo, state, asked, "shore").is_ok())
	assert_almost_eq(state.realm.treasury, gold - 7.0, 0.01)
	assert_almost_eq(state.realm.grain, goods - 20.0, 0.01)
	SiegeMine._dig(repo, state, _id())
	assert_eq(siege.record().mine, 1500, "nobody digs today")
	assert_eq(SiegeMine.choose(repo, state, asked, "stop").status, DecisionReply.STALE, "it is answered")


func test_without_timber_it_cannot_be_shored() -> void:
	var asked := _alarm()
	state.realm.grain = 10
	assert_eq(SiegeMine.choose(repo, state, asked, "shore").error, Msg.make("siege.mine.no_timber"))
	assert_false("shore" in SiegeMine.question(repo, state)["choices"])


func test_digging_on_may_bury_men_and_the_work() -> void:
	var asked := _alarm()
	var lead := SiegeOrders.commander(repo, state, siege.town)
	var men := ArmySystem.fit_count(repo, state, lead)
	__risk(1000)
	assert_true(SiegeMine.choose(repo, state, asked, "continue").is_ok())
	assert_eq(siege.record().mine, 0)
	assert_eq(ArmySystem.fit_count(repo, state, lead), men - int(repo.bal("siege_mine_collapse_dead")))
	assert_eq(_kinds().back(), SiegeMine.COLLAPSED)


func test_digging_on_may_hold() -> void:
	var asked := _alarm()
	__risk(0)
	SiegeMine.choose(repo, state, asked, "continue")
	assert_eq(siege.record().mine, 1500)
	assert_eq(_kinds().back(), "tunnel_held")


func __risk(permille: int) -> void:
	for row in repo.battle_event_choices:
		if row.event_id == SiegeMine.EVENT and row.choice_id == "continue":
			row.risk_permille = permille


func test_a_mine_given_up_sends_its_men_to_the_blockade() -> void:
	SiegeMine.choose(repo, state, _alarm(), "stop")
	assert_eq(siege.record().mine, 0)
	assert_eq([siege.record().alloc["mine"], siege.record().alloc["blockade"]], [0, 200])
	assert_true(SiegeMine.question(repo, state).is_empty())


func test_the_alarm_waits_its_days_and_a_part_of_the_work() -> void:
	SiegeMine.choose(repo, state, _alarm(), "continue")
	__risk(0)
	var first := state.siege.sieges[_id()].tunnel.token
	state.siege.siege_to_write(_id())._set_mine(1500)
	assert_true(SiegeMine.question(repo, state).is_empty(), "not twice a day")
	assert_eq(state.siege.sieges[_id()].tunnel.token, first)
	_dig()
	state.siege.siege_to_write(_id())._set_mine(500)
	repo.battle_events[SiegeMine.EVENT].chance_permille = 1000
	assert_true(SiegeMine.question(repo, state).is_empty(), "too short to fall in")
	repo.battle_events.clear()
	state.siege.siege_to_write(_id())._set_mine(1500)
	assert_true(SiegeMine.question(repo, state).is_empty(), "no such event, no danger")
	assert_null(siege.record().tunnel, "and not looked at")


## The phase begins again after an answer: a siege already looked at today is not drawn a second time.
func test_of_two_sieges_the_first_is_drawn_once_when_the_second_asks() -> void:
	_dig()
	state.siege.siege_to_write(_id())._set_mine(1500)
	var first := _id()
	var second := "zz"
	assert_lt(first, second, "it is looked at after the first")
	state.siege.put(second, state.siege.sieges[first].clone())
	repo.battle_events[SiegeMine.EVENT].chance_permille = 500
	# a stream whose first draw brings nothing and whose second asks
	for tried: int in 200:
		var stream_of := Rng.new(tried)
		if stream_of.randi_range(0, 999) >= 500 and stream_of.randi_range(0, 999) < 500:
			state.rng = Rng.new(tried)
			break
	var asked := SiegeMine.question(repo, state)
	assert_eq(asked["siege"], second)
	assert_eq(state.siege.sieges[first].tunnel.checked, state.absolute_day())
	assert_true(SiegeMine.choose(repo, state, asked, "reroute").is_ok())
	var stream: Dictionary = state.rng.to_dict()
	assert_true(SiegeMine.question(repo, state).is_empty())
	assert_eq(state.rng.to_dict(), stream, "nothing is drawn again")
	assert_eq(state.siege.sieges[first].tunnel.token, "")


func test_an_old_save_has_no_mine() -> void:
	_dig()
	var row := siege.record().to_dict()
	assert_false(row.has("mine") or row.has("tunnel"), "nothing dug, nothing saved")
	var back := Siege.from_dict(row)
	assert_eq(back.mine, 0)
	assert_null(back.tunnel)


## --- the enemy's ---

func test_a_hosts_spare_diggers_go_to_the_blockade() -> void:
	_dig()
	var rec := siege.record().clone()
	rec.attacker = repo.resolve_realm("raider_realm")
	var plan := {"blockade": 600, "mine": 1200, "bombard": 0, "ladders": 100, "engines": 100}
	assert_eq(SiegeMine._spare(repo, state, rec, plan), {"blockade": 1600, "mine": 200, "bombard": 0, "ladders": 100, "engines": 100},
		"no more find room")
	rec._write_tunnel()._answer("stop")
	assert_eq(SiegeMine._spare(repo, state, rec, plan)["mine"], 0, "a mine given up is not begun again")
	rec.tunnel = null
	rec.breach = true
	assert_eq(SiegeMine._spare(repo, state, rec, plan)["mine"], 0, "nor behind a breach")


func test_a_host_digs_without_gold_and_the_king_is_told() -> void:
	repo = SuiteData.open_country(SuiteData.repo())
	Play.no_terms(repo)
	state = SuiteData.campaign(repo, 7)
	var host := Play.host(repo, "main")
	var town := __walled_town_of_ours()
	Play.park_army(repo, state, Play.town_m(repo, town))
	for code: String in EnemyHost.regiments_of(state, host):
		Play.place(repo, state, code, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var record: EnemyHost = state.force.hosts[host]
	HostIntent.turn(repo, state, host, "SIEGE", "test")
	record.target_kind = "town"
	record.target_id = town
	EnemyHostMarch._ensure_deployments(repo, state)
	state.siege.sieges.clear()
	SiegeOpening.ensure_for(repo, state, host)
	var events := HostSieges.settle_day(repo, state)
	assert_eq(Siege.at_town(state, town).mine, 200)
	assert_eq(events.filter(func(e: WarNews) -> bool: return e.get("kind") == "siege_mining").size(), 1)


func __walled_town_of_ours() -> String:
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		if MapOwnership.town_holder(repo, state, code) == repo.resolve_realm("player_realm"):
			SuiteData.own(repo.burgs, code)
			repo.burgs[code].features = ["walls"]
			return code
	return ""
