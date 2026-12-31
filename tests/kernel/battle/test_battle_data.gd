extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The battle and enemy-AI tables and the foe container: the five outcome tiers
## tile the whole eff range, every stance and host role has its row, every new
## balance key exists, the pack's raid hosts name real regiments of the raider
## realm, and a foe lives in ForceData.foes — readable through
## Units.record_or_start, never in the player's regiments.

var repo: DataRepository

func before_all() -> void:
	repo = SuiteData.repo()

func test_outcomes_tile_the_whole_range() -> void:
	var rows := repo.battle_outcomes
	assert_eq(rows.size(), 5, "five tiers")
	assert_eq(rows[0].eff_min, 0)
	assert_eq(rows[rows.size() - 1].eff_max, 1000)
	for i in rows.size():
		assert_lt(rows[i].eff_min, rows[i].eff_max, "tier %d is not empty" % i)
		if i > 0:
			assert_eq(rows[i].eff_min, rows[i - 1].eff_max,
				"tier %d starts where tier %d ends" % [i, i - 1])

func test_every_stance_has_its_row() -> void:
	for s: String in ["hold", "steady", "evade"]:
		assert_true(repo.battle_stances.has(s), "stance " + s)
	# hold never retreats of its own accord; evade leaves on the first day.
	assert_eq(repo.battle_stances["hold"].retreat_odds_permille, 0)
	assert_false(repo.battle_stances["hold"].retreats_on_contact)
	assert_true(repo.battle_stances["evade"].retreats_on_contact)

func test_doctrines_cover_every_host_role() -> void:
	assert_false(repo.raid_hosts.is_empty())
	for h: RaidHost in repo.raid_hosts:
		assert_true(repo.ai_doctrines.has(h.role), "doctrine for role " + h.role)
	for role: String in ["main", "raider", "reserve"]:
		var doctrine := repo.ai_doctrines[role]
		for kind in doctrine.target_kinds:
			assert_has([EnemyHost.KIND_TOWN, EnemyHost.KIND_MANOR, EnemyHost.KIND_RELIEF], kind, role + "'s target kind")
		var share := 0
		for tactic in doctrine.siege_shares:
			assert_gte(doctrine.siege_shares[tactic], 0, "%s: %s" % [role, tactic])
			share += doctrine.siege_shares[tactic]
		assert_eq(share, 1000, "%s's siege shares sum to 1000" % role)
	assert_eq(repo.ai_doctrines["raider"].target_kinds, [EnemyHost.KIND_MANOR, EnemyHost.KIND_RELIEF] as Array[String],
		"the foray takes manors, never a town, and relieves its own")
	assert_gt(repo.ai_doctrines["raider"].leave_after_days, 0, "and does not stay")

func test_balance_keys_present() -> void:
	for k: String in ["battle_contact_km", "battle_break_morale", "battle_max_units",
			"battle_variance_permille", "battle_spoils_permille", "battle_defeat_treasury_permille",
			"battle_defeat_morale", "battle_defeat_opinion", "ai_think_days", "ai_sight_km", "ai_target_reach_km",
			"ai_target_overlap_permille", "ai_retreat_supply_days", "ai_supply_margin_days",
			 "raid_rumour_lead_days",
			"raid_plunder_permille"]:
		assert_true(repo.balance.has(k), "balance key " + k)
		assert_gt(repo.bal(k), 0.0, "balance key %s reads positive through bal()" % k)

func test_raid_hosts_name_real_regiments() -> void:
	var raiders := repo.resolve_realm("raider_realm")
	assert_eq(repo.raid_hosts.size(), 3, "a main, a raider, a reserve")
	var days: Array = []
	for h: RaidHost in repo.raid_hosts:
		days.append(h.appear_day)
		assert_false(h.regiments.is_empty(), h.host_code + " has regiments")
		for code: String in h.regiments:
			# a pack regiment code raises the units split from it, a unit code that unit
			var units := ArmySystem.host_units(repo, null, SuiteData.filled(RaidHost.new(), {"regiments": [code]}))
			assert_false(units.is_empty(), "regiment " + code + " raises units")
			for u: String in units:
				var reg := Units.row(repo, u)
				assert_true(code in [u, reg.parent_code], u + " is, or is split from, " + code)
				if h.role == "raider":
					assert_eq(Units.arm_of(repo, reg), "cavalry", u + ": the foray is horse only")
				assert_eq(reg.kingdom_code, raiders, u + " is the raider realm's")
	assert_eq(days, [595, 105, 598], "the foray in the first summer, the main hosts in month 20")

func test_state_of_reads_foes() -> void:
	var s := SuiteData.campaign(repo, 11)
	var code := String(ArmySystem.host_units(repo, null, repo.raid_hosts[0])[0])
	s.force.foes.erase(code)   # the campaign spawns every host's regiments (EnemyAi.spawn)
	assert_null(Units.record_or_start(repo, s, code), "not a foe yet, not the player's: nothing")
	assert_false(Units.is_foe(s, code))
	var entry := Regiment.from_dict({"morale": 80, "wounded": 0, "supplies": 40, "x_m": 5, "y_m": 6})
	s.force.put_foe(code, entry)
	assert_true(Units.is_foe(s, code))
	assert_same(Units.record_or_start(repo, s, code), entry)
	assert_null(Units.record_or_start(repo, s, "no_such_regiment"))

func test_foes_never_in_player_iteration() -> void:
	var s := SuiteData.campaign(repo, 11)
	var code := String(ArmySystem.host_units(repo, null, repo.raid_hosts[0])[0])
	s.force.put_foe(code, Regiment.from_dict({"morale": 80}))
	assert_false(s.force.regiments.has(code))

func test_foe_fields_survive_the_save() -> void:
	var s := SuiteData.campaign(repo, 11)
	assert_false(s.force.foes.is_empty(), "the hosts are spawned with the campaign")
	assert_false(s.force.hosts.is_empty())
	s.force.foes.clear()
	SuiteData.clear_hosts(s)
	assert_eq(s.battle.battles, [])
	assert_eq(s.battle.foe_next_id, 0)
	s.force.put_foe("a", Regiment.from_dict({"morale": 80, "x_m": 12}))
	EnemyRoll.raise(s, "h", EnemyHost.from_dict({"mode": "ADVANCE", "plunder": 3}))
	s.battle.add_battle(Battle.from_dict({"id": 1, "rounds": 2}))
	s.battle.foe_next_id = 4
	var back := SuiteData.reloaded(s)
	assert_eq(StateRecord.save_table(back.force.foes), StateRecord.save_table(s.force.foes))
	assert_eq(StateRecord.save_table(back.force.hosts), StateRecord.save_table(s.force.hosts))
	assert_eq(StateRecord.save_list(back.battle.battles), StateRecord.save_list(s.battle.battles))
	assert_eq(back.battle.foe_next_id, 4)
