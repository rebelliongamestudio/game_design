extends GutTest
const Rows := preload("res://tests/view_rows.gd")
const SuiteData := preload("res://tests/suite_data.gd")


func test_campaign_cache_is_bounded_and_keeps_the_recently_used() -> void:
	SuiteData.clear_campaigns()
	var tuned := func(i: int) -> DataRepository:
		var repo := SuiteData.repo()
		repo.balance["test_variant"] = i
		return repo
	var cap := SuiteData.CAMPAIGN_CACHE_SIZE
	var first := SuiteData.campaign(tuned.call(0), 1000)
	var first_hash := SaveLoad._state_hash(first)
	for i in range(1, cap):
		SuiteData.campaign(tuned.call(i), 1000)
	assert_eq(SuiteData.cached_campaign_count(), cap, "the cache fills to its bound")
	SuiteData.campaign(tuned.call(0), 1000)   # used again: now the most recent
	SuiteData.campaign(tuned.call(cap), 1000)   # one more evicts the least recent (variant 1)
	assert_eq(SuiteData.cached_campaign_count(), cap, "never above its bound")
	assert_eq(SaveLoad._state_hash(SuiteData.campaign(tuned.call(0), 1000)), first_hash,
		"the recently used campaign stays and stays pristine")
	SuiteData.clear_campaigns()


## The founding neither draws from the stream nor reads the seed: a campaign of one seed is any other's with
## its own stream. Where a rule of the founding comes to do either, the cache must know a campaign by its seed again.
func test_a_campaign_of_another_seed_is_the_one_the_factory_makes() -> void:
	SuiteData.clear_campaigns()
	var repo := SuiteData.repo()
	SuiteData.campaign(repo, 42)
	assert_eq(SuiteData.cached_campaign_count(), 1)
	for seed_value: int in [7, 994]:
		var made := CampaignFactory.new_campaign(repo, seed_value)
		assert_eq(made.rng.to_dict(), Rng.new(seed_value).to_dict(), "nothing drawn")
		assert_eq(SaveLoad._state_hash(SuiteData.campaign(repo, seed_value)), SaveLoad._state_hash(made), "seed %d" % seed_value)
	assert_eq(SuiteData.cached_campaign_count(), 1, "built once")


func test_eviction_preserves_live_state_and_deterministic_rebuild() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 917)
	var before := SaveLoad._state_hash(state)
	assert_gt(SuiteData.cached_campaign_count(), 0)
	SuiteData.clear_campaigns()
	assert_eq(SuiteData.cached_campaign_count(), 0)
	assert_eq(SaveLoad._state_hash(state), before, "Eviction leaves an already returned state intact")
	var rebuilt := SuiteData.campaign(repo, 917)
	assert_eq(SaveLoad._state_hash(rebuilt), before, "A cold rebuild of the same input stays identical")
	rebuilt.realm.treasury += 1
	assert_eq(SaveLoad._state_hash(state), before, "Returned campaigns remain independent")
	assert_eq(SaveLoad._state_hash(SuiteData.campaign(repo, 917)), before, "The cached snapshot remains pristine")


func test_two_copies_of_the_same_data_share_a_campaign() -> void:
	assert_eq(SuiteData.content_hash(SuiteData.repo()), SuiteData.content_hash(SuiteData.repo()),
		"else every test builds a campaign of its own, two seconds each")


func test_a_shared_record_written_in_place_is_found() -> void:
	SuiteData.shared_records_written()
	var repo := SuiteData.repo()
	var first := func(state: GameState, field: String) -> StateRecord: return (state.force.get(field) as Dictionary).values()[0]
	var state := SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		assert_true(first.call(state, field)._is_shared(), field)
		var table: Dictionary = state.force.get(field)
		StateRecord._edit_held(table, table.keys()[0]).extra["x"] = 1
	assert_eq(SuiteData.shared_records_written(), [] as Array[String], "taken first: his own")
	state = SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		first.call(state, field).extra["x"] = 1   # the forbidden write, on purpose
	assert_eq(SuiteData.shared_records_written(), SuiteData.SHARED_RECORDS)
	state = SuiteData.campaign(repo, 42)
	for field in SuiteData.SHARED_RECORDS:
		assert_true(first.call(state, field).extra.is_empty(), "built anew for the next test")


## A repository with nothing but the tables SOURCES names for a bucket has the same bucket: the kernel reads
## no other for it. A table missing from the list would let two tests that differ in it share.
func test_a_shared_bucket_is_worked_out_from_its_sources_alone() -> void:
	var full := SuiteData.repo()
	for owner: StringName in SuiteData.SOURCES:
		assert_eq(_contents(_alone(full, owner), owner), _contents(full, owner), owner)


func test_a_table_changed_is_not_shared_with_the_others() -> void:
	var plain := SuiteData.repo()
	for owner: StringName in SuiteData.SOURCES:
		for table: StringName in SuiteData.SOURCES[owner]:
			var changed := SuiteData.repo()
			_change(changed, table)
			assert_ne(SuiteData.sources_hash(changed, owner), SuiteData.sources_hash(plain, owner), "%s: %s" % [owner, table])
	for change: Array in [[&"map_economy", &"production"], [&"road_graph", &"routes"]]:
		var before := _contents(SuiteData.repo(), change[0])
		var changed := SuiteData.repo()
		_change(changed, change[1])
		assert_ne(_contents(changed, change[0]), before, "worked out from its own tables")
		assert_eq(_contents(SuiteData.repo(), change[0]), before, "and the others have what they had")


func test_a_third_repository_gets_what_the_second_worked_out() -> void:
	SuiteData.repo().derived_cache.bucket(&"map_economy")
	var second := MapEconomy._land_grid(SuiteData.repo())
	var third := SuiteData.repo()
	assert_same(MapEconomy._land_grid(third), second)
	assert_true(second.grid.is_read_only(), "nobody writes what the others read")
	third.cells.erase(third.cells.keys()[0])
	assert_same(MapEconomy._land_grid(third), second, "as any bucket: until it is dropped")
	third.derived_cache.drop(&"map_economy")
	assert_not_same(MapEconomy._land_grid(third), second)


func test_a_network_on_a_grid_built_by_hand_is_not_shared() -> void:
	for i in 2:
		RoadGraph.courier_of_pack(SuiteData.repo())
	var shared := RoadGraph.courier_of_pack(SuiteData.repo())
	assert_same(RoadGraph.courier_of_pack(SuiteData.repo()), shared)
	var walled := SuiteData.repo()
	MarchPath._use(walled, MarchPath._build(walled, 9, 5, 1000, PackedByteArray(range(45).map(func(_i: int) -> int: return 0)), true), true)
	assert_not_same(RoadGraph.courier_of_pack(walled), shared)
	assert_same(RoadGraph.courier_of_pack(SuiteData.repo()), shared, "nor does it take the others' place")


## A repository that shares with nobody and has the tables of `owner` alone, on the grid that `data` has.
func _alone(data: DataRepository, owner: StringName) -> DataRepository:
	var out := DataRepository.new()
	for table: StringName in SuiteData.SOURCES[owner]:
		out.set(table, data.get(table))
	if owner == &"road_graph":
		MarchPath._use(out, MarchPath.of_pack(data, true), true)
	return out


## The whole bucket `owner` of `data`, as a hash of its values.
func _contents(data: DataRepository, owner: StringName) -> int:
	SuiteData.work_out(data, owner)
	var kept := data.derived_cache.bucket(owner).values().filter(func(value: Variant) -> bool: return not value is Land)   # the map's places over again
	return hash(kept.map(func(value: Variant) -> Variant:
		return [value.nodes, value.edges] if value is RoadGraph else __of_land(value) if value is LandMap else Rows.of(value)))


func __of_land(map: LandMap) -> Array:
	var places: Array = map.realms + map.provinces + map.towns + map.manors
	return [map.homes, map.own_manors, map.rank, map.seats, map.wild, map.provinces.map(func(p: Province) -> Array: return p.manors),
		map.towns.map(func(t: Town) -> Array: return t.near), places.map(func(p: Place) -> int: return p.fingerprint())]


## Takes one row out of `table`.
func _change(data: DataRepository, table: StringName) -> void:
	var rows: Variant = data.get(table)
	if rows is Dictionary:
		rows.erase(rows.keys()[rows.size() / 2])
	else:
		rows.remove_at(rows.size() / 2)
