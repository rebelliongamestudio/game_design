extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The development axes' core: scores, tiers with hysteresis, flags, save.

var repo: DataRepository
var s: GameState
var player: String

func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	player = repo.resolve_realm("player_realm")

func _foreign() -> String:
	for r: String in DevelopmentSystem.realms(repo, s):
		if r != player:
			return r
	return ""

func _flags() -> Array:
	return s.court.event_state.flags

func test_seed_gives_every_realm_start_scores_and_tier_zero() -> void:
	var realms := DevelopmentSystem.realms(repo, s)
	assert_eq(realms.size(), 4)
	for r: String in realms:
		for axis: String in DevelopmentTier.AXES:
			assert_eq(DevelopmentSystem.score(s, r, axis), int(repo.bal("dev_start_" + axis)))
			assert_eq(DevelopmentSystem.tier(s, r, axis), 0)

func test_tier_for_hysteresis() -> void:
	assert_eq(DevelopmentSystem._tier_for(repo, "renaissance", 190, 1), 1)
	assert_eq(DevelopmentSystem._tier_for(repo, "renaissance", 179, 1), 0)
	assert_eq(DevelopmentSystem._tier_for(repo, "renaissance", 199, 0), 0)
	assert_eq(DevelopmentSystem._tier_for(repo, "renaissance", 200, 0), 1)
	assert_eq(DevelopmentSystem._tier_for(repo, "renaissance", 760, 1), 3)

func test_move_clamps_and_returns_applied_delta() -> void:
	s.country.development_to_write(player).renaissance = 995
	var r := DevelopmentSystem.move(repo, s, player, "renaissance", 10, "test")
	assert_eq(DevelopmentSystem.score(s, player, "renaissance"), 1000)
	assert_eq(int(r.delta), 5)
	s.country.development_to_write(player).renaissance = 3
	r = DevelopmentSystem.move(repo, s, player, "renaissance", -10, "test")
	assert_eq(DevelopmentSystem.score(s, player, "renaissance"), 0)
	assert_eq(int(r.delta), -3)
	s.country.development_to_write(player).renaissance = 1000
	assert_null(DevelopmentSystem.move(repo, s, player, "renaissance", 5, "test"))

func test_move_sets_crossing_flag_once_per_crossing() -> void:
	s.country.development_to_write(player).renaissance = 190
	var r := DevelopmentSystem.move(repo, s, player, "renaissance", 20, "a school")
	assert_eq(r.from, "0")
	assert_eq(r.to, "1")
	assert_eq(DevelopmentSystem.tier(s, player, "renaissance"), 1)
	assert_true(_flags().has("dev_renaissance_up_1"))
	DevelopmentSystem.move(repo, s, player, "renaissance", 5, "more")
	assert_eq(_flags().count("dev_renaissance_up_1"), 1)
	var f := _foreign()
	s.country.development_to_write(f).chivalry = 190
	DevelopmentSystem.move(repo, s, f, "chivalry", 20, "a tourney")
	var slot := ""
	for sl: String in ["raider_realm", "neighbor_realm", "empire_realm"]:
		if repo.resolve_realm(sl) == f:
			slot = sl
			break
	assert_ne(slot, "")
	assert_true(_flags().has("dev_foreign_%s_chivalry_up_1" % slot), "foreign flags name the slot")
	assert_eq(s.country.development_log.size(), 3)
	assert_eq(String(s.country.development_log[0].reason), "a school")

func test_save_round_trip_keeps_development() -> void:
	DevelopmentSystem.move(repo, s, player, "renaissance", 200, "x")
	DevelopmentSystem.move(repo, s, _foreign(), "chivalry", 300, "y")
	var back := SuiteData.reloaded(s)
	assert_eq(StateRecord.save_table(back.country.development), StateRecord.save_table(s.country.development))
	assert_eq(StateRecord.save_list(back.country.development_log), StateRecord.save_list(s.country.development_log))

func test_a_reign_without_development_gets_it() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d.erase("development")
	d.erase("development_log")
	var back := SuiteData.load_save(repo, d)
	assert_true(back.country.development.is_empty())
	DevelopmentSystem.ensure(repo, back)
	assert_eq(StateRecord.save_table(back.country.development), StateRecord.save_table(s.country.development))


func test_development_log_is_capped_and_keeps_the_newest() -> void:
	var keep := int(repo.bal("dev_log_keep"))
	var realm := repo.resolve_realm("player_realm")
	for i in keep + 25:
		s.tick = i
		DevelopmentSystem.move(repo, s, realm, "chivalry", 1 if i % 2 == 0 else -1, "test %d" % i)
	assert_eq(s.country.development_log.size(), keep)
	assert_eq(int(s.country.development_log[keep - 1].tick), keep + 24, "the newest is kept")
	assert_eq(int(s.country.development_log[0].tick), 25, "the oldest 25 were dropped")
