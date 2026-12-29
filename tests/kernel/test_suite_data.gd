extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")


func test_campaign_cache_is_bounded_and_keeps_the_recently_used() -> void:
	SuiteData.clear_campaigns()
	var repo := SuiteData.repo()
	var cap := SuiteData.CAMPAIGN_CACHE_SIZE
	var first := SuiteData.campaign(repo, 1000)
	var first_hash := SaveLoad.state_hash(first)
	for i in range(1, cap):
		SuiteData.campaign(repo, 1000 + i)
	assert_eq(SuiteData.cached_campaign_count(), cap, "the cache fills to its bound")
	SuiteData.campaign(repo, 1000)   # used again: now the most recent
	SuiteData.campaign(repo, 2000)   # one more evicts the least recent (seed 1001)
	assert_eq(SuiteData.cached_campaign_count(), cap, "never above its bound")
	assert_eq(SaveLoad.state_hash(SuiteData.campaign(repo, 1000)), first_hash,
		"the recently used campaign stays and stays pristine")
	SuiteData.clear_campaigns()


func test_eviction_preserves_live_state_and_deterministic_rebuild() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 917)
	var before := SaveLoad.state_hash(state)
	assert_gt(SuiteData.cached_campaign_count(), 0)
	SuiteData.clear_campaigns()
	assert_eq(SuiteData.cached_campaign_count(), 0)
	assert_eq(SaveLoad.state_hash(state), before, "Eviction leaves an already returned state intact")
	var rebuilt := SuiteData.campaign(repo, 917)
	assert_eq(SaveLoad.state_hash(rebuilt), before, "A cold rebuild of the same input stays identical")
	rebuilt.metrics["treasury"] += 1
	assert_eq(SaveLoad.state_hash(state), before, "Returned campaigns remain independent")
	assert_eq(SaveLoad.state_hash(SuiteData.campaign(repo, 917)), before, "The cached snapshot remains pristine")


func test_two_copies_of_the_same_data_share_a_campaign() -> void:
	assert_eq(SuiteData.content_hash(SuiteData.repo()), SuiteData.content_hash(SuiteData.repo()),
		"else every test builds a campaign of its own, two seconds each")


func test_a_shared_record_written_in_place_is_found() -> void:
	SuiteData.shared_records_written()
	var repo := SuiteData.repo()
	var first := func(state: GameState, field: String) -> StateRecord: return (state.get(field) as Dictionary).values()[0]
	var state := SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		assert_true(first.call(state, field).is_shared(), field)
		var table: Dictionary = state.get(field)
		StateRecord.edit(table, table.keys()[0]).extra["x"] = 1
	assert_eq(SuiteData.shared_records_written(), [] as Array[String], "taken first: his own")
	state = SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		first.call(state, field).extra["x"] = 1   # the forbidden write, on purpose
	assert_eq(SuiteData.shared_records_written(), SuiteData.SHARED_RECORDS)
	state = SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		assert_true(first.call(state, field).extra.is_empty(), "built anew for the next test")
