extends RefCounted
## The suite's game data and campaigns, made once and handed out as copies.
##
## `DataRepository.load_all("res://data")` parses every table and the whole
## map pack (~200 ms) and `CampaignFactory.new_campaign` seeds the roster, the
## economy and the realm's wealth tiers (~2 s): too much for every test to
## pay in before_each.
##
## `repo()` parses once per run and gives every caller its OWN copy (~50 ms), so a test may change any
## table it likes without reaching another test; only the rows of the large tables are shared until the
## test makes one its own (SHARED_ROWS). `campaign(repo, seed)` keys a pristine campaign by the repository's
## CONTENT (one recursive hash), and keeps the last
## CAMPAIGN_CACHE_SIZE of them for the whole run: a campaign is built once
## (~1.5 s, a third of it MilitaryBootstrap) and every later test of the same data, whatever its
## seed, gets its own `GameState.copy()`, records and all (~40 ms), with the stream of its seed. A test that
## tuned its repository first gets a campaign of that repository, never the pristine one.
## Most builds are real variants (a test's own tuning); the cache
## saves the ones several scripts share.

static var _pristine: DataRepository
## The large tables, nine tenths of all rows. Every repository has these tables to itself, but the rows in
## them are the pristine's: a row can only be copied and hashed field by field by a script, which for
## all of them took a third of a second a test. A test that writes a field of such a row makes it
## its own first (`own`); `shared_rows_written` finds one that did not.
const SHARED_ROWS: Array[StringName] = [&"deals", &"manors", &"production", &"roles", &"burgs", &"market_goods",
	&"templates", &"commissions", &"chapter_event_choices", &"chapter_events", &"events", &"events_by_id",
	&"event_choices"]
static var _shared_hash := {}   # table -> the hash of its pristine rows' values, as read
## Each entry is one campaign state (~12 MB): 12 hold ~150 MB.
const CAMPAIGN_CACHE_SIZE := 12
static var _campaigns := {}   # key -> pristine GameState, least recently used first
const FOUNDED := &"founded"   # a repository's meta: its first campaign, as the cache has it
## The tables that hold most of a campaign's people, half of the time it took to give a test records
## of its own. Tests rarely write them, so their records stay shared with the cached campaign, and a
## test takes one to write as the kernel does (ForceData.cohort_to_write);
## `shared_records_written` finds one that did not.
const SHARED_RECORDS: Array[String] = ["military_cohorts", "military_rosters", "army_roster"]
static var _records_hash := {}   # a cached campaign -> its SHARED_RECORDS' hashes, as built
static var _handed_out := {}   # the cached campaigns handed out since the last check, as keys
static var _records_written: Array[String] = []   # what an evicted campaign was found with
## A row's script -> its fields' names. As StringName: get and set turn a String into one at every
## call, which is most of what reading a row costs.
static var _fields: Dictionary[Script, Array] = {}
## What the kernel works out from a few tables and keeps on the repository (DerivedCache), too dear for
## every test to work out for itself: the land's polygons by place 50 ms, the couriers' network 270.
## By bucket, the tables it is worked out from: a repository in which these are as in
## another gets what was worked out for that one (SharedDerived). test_suite_data.gd holds the lists to
## what the kernel reads.
const SOURCES: Dictionary[StringName, Array] = {
	&"map_economy": [&"burgs", &"production", &"vertices", &"cells"],
	&"land_map": [&"balance", &"kingdoms", &"provinces", &"burgs", &"manors", &"cells", &"vertices"],
	&"road_graph": [&"balance", &"routes", &"rivers", &"road_speed", &"army_height_supply", &"cells", &"vertices"],
}
## So many contents of a bucket's sources are kept, the least recently used going first.
const DERIVED_KEPT := 8
## A shared network keeps the ways found from each node it was asked for; so many at most go from test to test.
const TREES_KEPT := 100
static var _derived := {}   # bucket -> {the hash of its sources -> its contents, {} when asked for once}
static var _grids := {}   # water_open -> the pristine pack's MarchPath (null: none)


## A deep copy of the game's data, parsed once per run, with the battle
## stand-off off (with_standoff turns it on) and every raid host at its camp
## from the first day.
static func repo() -> DataRepository:
	var out := loaded()
	out.balance["battle_standoff_days"] = 0   # the stand-off is off unless a test asks: with_standoff
	for host: RaidHost in out.raid_hosts:   # every host stands at its camp from the first day: loaded() has the pack's camp days
		host.camp_day = 1
	return out


## A deep copy of the game's data as the game loads it. What a test file's session starts on
## (tests/session_test.gd). The numbers the screens draw by are not in it: tests/pre_run.gd.
static func loaded() -> DataRepository:
	if _pristine == null:
		_pristine = DataRepository.load_all("res://data")
		for table in SHARED_ROWS:
			_shared_hash[table] = hash(__cells(_pristine.get(table)))
	_pristine.forget_derived()  # the colours and pictures of the last tests' copies, else the run holds them all
	var out := _copy(_pristine)
	out.derived_cache = SharedDerived.new(out, _fill_derived)
	_install_grids(out)
	return out


## A repository's cache that fills a bucket of SOURCES, as it is first asked for, with what was worked out
## for another repository with the same tables. As with every bucket, a test that changes a table after
## that drops it (`drop`), and the tables are looked at again.
class SharedDerived extends DerivedCache:
	var __repo: WeakRef   # it holds this cache
	var __fill: Callable   # _fill_derived: a class inside a script does not see its functions
	var __asked: Dictionary[StringName, bool] = {}

	func _init(repo: DataRepository, fill: Callable) -> void:
		__repo = weakref(repo)
		__fill = fill

	func bucket(owner: StringName) -> Dictionary:
		var kept := super(owner)
		if kept.is_empty() and SOURCES.has(owner) and not __asked.has(owner):
			__asked[owner] = true   # before: working it out asks for the bucket again
			__fill.call(__repo.get_ref(), owner, kept)
		return kept

	func drop(owner: StringName) -> void:
		__asked.erase(owner)
		super(owner)

	func clear() -> void:
		__asked.clear()
		super()


## Fills `kept`, the empty bucket `owner` of `data`. The first repository with these tables works out what it
## needs itself: many a test's tables are like no other's. The second works out the whole bucket, for all after it.
static func _fill_derived(data: DataRepository, owner: StringName, kept: Dictionary) -> void:
	if owner == &"road_graph" and not MarchPath.of_pack(data, true) in [null, _grids.get(true)]:
		return   # a grid built by hand, which no table tells of
	var key := sources_hash(data, owner)
	var known: Dictionary = _derived.get_or_add(owner, {})
	if not known.has(key):
		while known.size() >= DERIVED_KEPT:
			known.erase(known.keys()[0])
		known[key] = {}
		return
	var whole: Dictionary = known[key]
	known.erase(key)   # re-inserted: most recently used last
	if whole.is_empty():
		work_out(data, owner)
		whole = kept.duplicate()
		for value: Variant in whole.values():
			__lock(value)
	else:
		for value: Variant in whole.values():
			if value is RoadGraph and (value as RoadGraph)._trees.size() > TREES_KEPT:
				(value as RoadGraph)._trees.clear()
		kept.merge(whole)
	known[key] = whole


## A state with nothing in it but the map's land, for a test that needs no campaign. The land answers only once the
## map is laid under it (Land.lay), which `GameState.new()` and `GameState._from_dict` alone do not do: neither knows the map.
static func blank(data: DataRepository) -> GameState:
	var out := GameState.new()
	out.land.lay(LandMap.of(data))
	return out


## Lays the land under `state` anew, for a test that has changed the map's tables since.
static func lay_anew(data: DataRepository, state: GameState) -> void:
	data.derived_cache.drop(&"land_map")
	state.land.lay(LandMap.of(data))


## Has the buildings `codes` stand on the manor `cell`, and no other.
static func stand(state: GameState, cell: int, codes: Array) -> void:
	for code: String in state.land.manor(cell).buildings.duplicate():
		state.land.pull_down(cell, code)
	for code: String in codes:
		state.land.raise_building(cell, code)


## Has the buildings `codes` of the manor `cell` stand idle; the other manors' stay as they are.
static func stand_idle(state: GameState, cell: int, codes: Array) -> void:
	var idle: Dictionary[int, Array] = {cell: codes}
	for other in state.land.cells_where(func(here: Manor) -> bool: return not here.idle.is_empty()):
		if other != cell:
			idle[other] = state.land.manor(other).idle.duplicate()
	state.land.set_idle(idle)


## Has the town `town` hold so much of each pool, in place of what it held.
static func store_in(state: GameState, town: String, crown := 0, lord := 0, house := 0) -> void:
	var stock := state.land.stock_to_fill(town)
	for pool: Array in [["crown", crown], ["lord", lord], ["house", house]]:
		stock.put(pool[0], pool[1])


## Has no regiment sit in any town.
static func no_seats(state: GameState) -> void:
	for town: String in state.land.seated.keys():
		state.land.seat_unit(town, "")


## Takes every town's stores away.
static func no_stores(state: GameState) -> void:
	for town in state.land.stocked_towns():
		state.land.drop_stock(town)


## Those figures of the realm's, by name.
static func figures(state: GameState, to: Dictionary) -> void:
	for name: String in to:
		state.realm.set_figure(name, to[name])


## The tax and the tariff that `province` follows.
static func rates(state: GameState, province: String, tax: String, tariff: String) -> void:
	state.country.hold(LawsHeld.PROVINCE_PREFIX + province, LawsHeld.new({"tax_rate": LawVersion.new(tax), "tariff_rate": LawVersion.new(tariff)}))


## The hazard `id` was never laid.
static func no_hazard(state: GameState, id: String) -> void:
	state.country.hazards.erase(id)
	state.country.touch()
	state.country.hazards_revision = state.country.revision


static func no_hazards(state: GameState) -> void:
	for id: String in state.country.hazards.keys():
		no_hazard(state, id)


## No province's land is stripped.
static func grow_again(state: GameState) -> void:
	for province in state.land.stripped_provinces():
		state.land.strip_to(province, 0)


## `state` saved and loaded again, through JSON as a save file goes, on the same map.
static func reloaded(state: GameState) -> GameState:
	var out := GameState._from_dict(JSON.parse_string(JSON.stringify(state.to_dict(), "", false, true)))
	if state.land.is_laid():
		out.land.lay(state.land.map)
	return out


## The save file at `path`, loaded on the map of `data`; null when it cannot be (SaveLoad.last_error).
static func load_file(data: DataRepository, path: String) -> GameState:
	var out := SaveLoad.load_game(path)
	if out != null:
		out.land.lay(LandMap.of(data))
	return out


## The save `saved` (GameState.to_dict, as a test has changed it) loaded on the map of `data`.
static func load_save(data: DataRepository, saved: Dictionary) -> GameState:
	var out := GameState._from_dict(saved)
	if out != null:
		out.land.lay(LandMap.of(data))
	return out


static func sources_hash(data: DataRepository, owner: StringName) -> int:
	var h := 0
	for table: StringName in SOURCES[owner]:
		h = hash([h, __table_hash(table, data.get(table))])
	return h


## Has the kernel fill the whole bucket `owner` of `data`.
static func work_out(data: DataRepository, owner: StringName) -> void:
	match owner:
		&"map_economy":
			MapEconomy.manors(data)   # the land's grid and the towns' cells on the way
			MapEconomy._province_output(data)
		&"land_map":
			LandMap.of(data)
		&"road_graph":
			RoadGraph.courier_of_pack(data)


## Nobody may write what several repositories hold: a write is a script error, which fails the run.
static func __lock(value: Variant) -> void:
	if value is Dictionary or value is Array:
		for held: Variant in (value.values() if value is Dictionary else value):
			__lock(held)
		value.make_read_only()
	elif value is MapEconomy._LandGrid:
		for table: Dictionary in [value.grid, value.polys, value.boxes, value.centres]:
			__lock(table)
	elif value is MapEconomy.Works:
		__lock((value as MapEconomy.Works).goods)
	elif value is RoadGraph:
		__lock((value as RoadGraph).nodes)
		__lock((value as RoadGraph).edges)


## Makes the row at `key` of a table of SHARED_ROWS the table's own, for a test that then writes a field
## of it: `SuiteData.own(repo.burgs, town)`, `repo.burgs[town].features = ["walls"]`.
static func own(table: Variant, key: Variant) -> void:
	table[key] = __own_row(table[key])


## The tables of SHARED_ROWS whose pristine rows somebody wrote. They are read anew for the next caller.
static func shared_rows_written() -> Array[StringName]:
	var out: Array[StringName] = []
	if _pristine != null:
		out.assign(SHARED_ROWS.filter(func(table: StringName) -> bool:
			return hash(__cells(_pristine.get(table))) != _shared_hash[table]))
		if not out.is_empty():
			_pristine = null
			clear_campaigns()
	return out


## A copy of `src` that counts the balance values read from it (`asked`), for a test that
## holds a reader to how much it reads: a time would depend on what else the machine runs.
static func counting(src: DataRepository) -> CountingRepository:
	var out := CountingRepository.new()
	_copy(src, out)
	_install_grids(out)
	return out


class CountingRepository extends DataRepository:
	var asked := 0

	func bal(key: String) -> float:
		asked += 1
		return super(key)


## The crown's realm has mastered `code` (LearningRule.code), from today on.
static func master(data: DataRepository, state: GameState, code: String) -> void:
	var rule := data.learnings[code]
	state.country.learn(Learning.of(rule, state.absolute_day() - rule.days))


## The battle stand-off on:
## 1 day, lines 3000 m apart, the data's values. Returns `data`.
static func with_standoff(data: DataRepository) -> DataRepository:
	data.balance["battle_standoff_days"] = 1
	data.balance["battle_standoff_gap_m"] = 3000
	return data


## The pack's two march grids (land and water-open) are read and their A*
## built once per run, not once per test: what a copy works out goes with
## it, and each test that asks a courier for a road would read the PNG and
## build the grid again (~200 ms). The grid is geometry only; the road graph
## on it (costs from road_speed, which a test may tune) is built per test.
static func _install_grids(data: DataRepository) -> void:
	for water_open in [false, true]:
		if not _grids.has(water_open):
			_grids[water_open] = MarchPath._load_pack(_pristine, water_open) \
				if int(_pristine.bal("army_march_grid_px")) > 0 else null
		if _grids[water_open] != null:
			MarchPath._use(data, _grids[water_open], water_open)


## Every ground at the base pace (data/army/army_ground_speed.csv all 1000), for
## a test of the march's own mechanics — readiness, weather, the even step —
## that must not depend on the road or the terrain the pack puts under it,
## nor bend round it (open_country); the ground's pace has its own tests
## (test_army_towns.gd). Returns `data`.
static func flat_ground(data: DataRepository) -> DataRepository:
	for k: String in data.army_ground_speed:
		data.army_ground_speed[k] = 1000
	return open_country(data)


## No ground a column must go round (army_march_grid_px 0: MarchPath has no
## grid): every march walks its straight
## line, for a test whose march must not bend round the pack's scarps and
## water (a short hop from the capital to a town across its bay). The detour
## has its own tests (test_march_path.gd). Returns `data`.
static func open_country(data: DataRepository) -> DataRepository:
	data.balance["army_march_grid_px"] = 0
	return data

## No clearance between units (army_clearance_on 0), for a test that stacks
## units on one point on purpose (a siege, a battle fixture) or walks a column
## through another's place. The clearance has its own tests
## (test_army_clearance.gd). Returns `data`.
static func no_clearance(data: DataRepository) -> DataRepository:
	data.balance["army_clearance_on"] = 0
	return data


## What `kernel.land` and `kernel.war_room` answer, for a state no kernel holds.
static func land(data: DataRepository, state: GameState) -> LandAnswers:
	return LandAnswers.new(data, func() -> GameState: return state)


static func war_room(data: DataRepository, state: GameState) -> WarRoomAnswers:
	return WarRoomAnswers.new(data, func() -> GameState: return state)


## What `kernel.court` answers, for a state no kernel holds.
static func court(data: DataRepository, state: GameState) -> CourtAnswers:
	return CourtAnswers.new(data, func() -> GameState: return state)


## A kernel that holds `state`, for what asks several of its answers.
static func kernel(data: DataRepository, state: GameState) -> Kernel:
	var out := Kernel.new(data)
	out.state = state
	return out


## A new campaign of `data` on `seed_value`, exactly as
## CampaignFactory.new_campaign(data, seed_value) would make it (null too). The founding draws nothing from
## the stream and does not read the seed (test_suite_data.gd), so campaigns of all seeds are copies of one.
static func campaign(data: DataRepository, seed_value: int) -> GameState:
	var key := content_hash(data)
	var snapshot: GameState
	if _campaigns.has(key):
		snapshot = _campaigns[key]
		_campaigns.erase(key)   # re-inserted below: most recently used last
	else:
		snapshot = CampaignFactory.new_campaign(data, seed_value)
		if snapshot == null:
			return null   # invalid data: CampaignFactory.last_error says why, as the game reads it
		while _campaigns.size() >= CAMPAIGN_CACHE_SIZE:
			var oldest: int = _campaigns.keys()[0]
			__check_records(_campaigns[oldest])
			_records_hash.erase(_campaigns[oldest])
			_campaigns.erase(oldest)
		_records_hash[snapshot] = __hash_records(snapshot)
	_campaigns[key] = snapshot
	_handed_out[snapshot] = true
	if not data.has_meta(FOUNDED):
		data.set_meta(FOUNDED, snapshot)
	var out := own_records(snapshot.copy(), SHARED_RECORDS)
	out.rng = Rng.new(seed_value)
	return out


## The campaign first founded on `data`, to be read and never written: whoever asks what the reign opens with has it
## without another founding, though the test has tuned a table since.
static func founded(data: DataRepository) -> GameState:
	if not data.has_meta(FOUNDED):
		campaign(data, 42)
	return data.get_meta(FOUNDED)


## The tables of SHARED_RECORDS that a test wrote in a cached campaign, since the last time this was
## asked. The campaigns are then built anew.
static func shared_records_written() -> Array[String]:
	for snapshot: GameState in _handed_out.keys():
		__check_records(snapshot)
	var out := _records_written
	_records_written = []
	if not out.is_empty():
		clear_campaigns()
	return out


static func __check_records(snapshot: GameState) -> void:
	if not _handed_out.erase(snapshot):
		return
	var was: Array[int] = _records_hash[snapshot]
	var now := __hash_records(snapshot)
	for i in SHARED_RECORDS.size():
		if now[i] != was[i] and not SHARED_RECORDS[i] in _records_written:
			_records_written.append(SHARED_RECORDS[i])


static func __hash_records(snapshot: GameState) -> Array[int]:
	var out: Array[int] = []
	for field in SHARED_RECORDS:
		out.append(StateRecord._fingerprint_of(snapshot.force.get(field)))
	return out


## `state` with every record its own but those of the tables `shared`: a test may write a siege's
## field where the kernel would take a clone (StateRecord), and must not reach the state the copy
## was made of.
static func own_records(state: GameState, shared: Array[String] = []) -> GameState:
	for field in GameState._RECORDS:
		if field in shared:
			continue
		var held: Variant = state.get(field)
		if held is Dictionary:
			for key: Variant in held:
				StateRecord._edit_held(held, key)
		elif held is Array:
			for i in (held as Array).size():
				StateRecord._edit_held_at(held, i)
		elif held != null:
			state.set(field, (held as StateRecord).to_write())
	for subject in state.subjects():
		subject.own_records(shared)
	return state


## `state` with every house regiment of the player's realm summoned and come
## today and under the king's orders (ECONOMY_SYSTEM.md §5.4; an order of his
## has reached them, so they no longer defend their house's land by themselves): for a
## test of an order's own rules that gives the order to a house's regiment,
## or of the day loop moving one by hand, which a house's men at home would
## leave for home (HouseLevies.defend_day).
## A plain campaign state only; a kernel's state takes it inside `fixture`.
## Returns `state`.
static func summoned(data: DataRepository, state: GameState) -> GameState:
	HouseLevies.ensure(data, state)
	var player := data.resolve_realm("player_realm")
	for code: String in state.force.regiments:
		if Units.realm_of(data, code, state) == player \
				and not HouseMen.is_kings(data, state, code):
			var stored := Regiment.edit_of(state, code)
			stored.house_service.service = Regiment.Service.new(state.absolute_day())
			if not stored.holds("order_id"):
				stored.order_id = 0
	return state


## How many campaigns the cache holds (tests of the cache itself).
static func cached_campaign_count() -> int:
	return _campaigns.size()

static func clear_campaigns() -> void:
	_campaigns.clear()
	_records_hash.clear()
	_handed_out.clear()


## One hash over every table the repository holds. Memos (`*_cache`, such as
## the repository's derived_cache) are left out: they fill as a test reads, so the
## same data would hash differently after each test's first reads and never hit.
static func content_hash(data: DataRepository) -> int:
	var h := 0
	for p: Dictionary in data.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p["name"]).ends_with("_cache"):
			var held: Variant = data.get(p["name"])
			h = hash([h, p["name"], __table_hash(p["name"], held)])
	return h


## The hash of one table's values. Rows still shared are known by being the same objects: hash() of an
## object is its identity.
static func __table_hash(name: StringName, held: Variant) -> int:
	if not __holds_objects(held):
		return hash(held)
	if name in SHARED_ROWS and _pristine != null and hash(held) == hash(_pristine.get(name)):
		return _shared_hash[name]
	return hash(__cells(held))


## A table of row objects (Burg, ActionSignature, …), by its type.
static func __holds_objects(held: Variant) -> bool:
	return (held is Dictionary and (held as Dictionary).get_typed_value_script() != null) \
		or (held is Array and (held as Array).get_typed_script() != null)


## Every value of every row of a table of objects, in order: what two equal tables have in common.
static func __cells(table: Variant) -> Array:
	var out := []
	for key: Variant in (table if table is Dictionary else range(table.size())):
		out.append(key)
		__add_cells(table[key], out)
	return out


static func __add_cells(row: Object, out: Array) -> void:
	for field in __fields_of(row):
		var held: Variant = row.get(field)
		if typeof(held) < TYPE_OBJECT:   # most fields: a number, a text or a flag
			out.append(held)
		elif held is Object:
			__add_cells(held, out)
		elif __holds_objects(held):
			out.append_array(__cells(held))
		else:
			out.append(held)


## A row of the caller's own, with whatever it holds.
static func __own_row(row: Object) -> Object:
	var out: Object = (row.get_script() as GDScript).new()
	for field in __fields_of(row):
		var held: Variant = row.get(field)
		if typeof(held) < TYPE_OBJECT:   # its own copy
			out.set(field, held)
			continue
		if held is Object:
			held = __own_row(held)
		elif __holds_objects(held):
			held = __own_rows(held)
		elif held is Dictionary or held is Array:
			held = held.duplicate(true)
		out.set(field, held)
	return out


## A table or a list of rows with rows of its own.
static func __own_rows(rows: Variant) -> Variant:
	var out: Variant = rows.duplicate()
	for key: Variant in (out if out is Dictionary else range(out.size())):
		out[key] = __own_row(out[key])
	return out


static func __fields_of(row: Object) -> Array[StringName]:
	var script: Script = row.get_script()
	if not _fields.has(script):
		var names: Array[StringName] = []
		for p: Dictionary in row.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				names.append(StringName(p["name"]))
		_fields[script] = names
	return _fields[script]


## `row` with the fields a test names, for a pack made by hand:
## `SuiteData.filled(Burg.new(), {"code": "a", "at": Vector2(2, 3)})`.
static func filled(row: Object, fields: Dictionary) -> Variant:
	for field: String in fields:
		var held: Variant = row.get(field)
		if held is Array or held is Dictionary:
			held.assign(fields[field])   # a typed one takes no untyped one in its place
		else:
			row.set(field, fields[field])
	return row


## Every round ends in `tier` of the table, whatever its eff.
static func only_tier(repo: DataRepository, tier: String) -> void:
	for row in repo.battle_outcomes:
		if row.tier == tier:
			row.eff_min = 0
			row.eff_max = 1000
			repo.battle_outcomes.assign([row])
			return
	push_error("no tier %s in battle_outcomes.csv" % tier)


static func _copy(src: DataRepository, out := DataRepository.new()) -> DataRepository:
	var names: Array[String] = []
	for p: Dictionary in src.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(p["name"])
	for name in names:
		if name.ends_with("_cache"):
			continue   # memos start empty in every copy
		var v: Variant = src.get(name)
		if name == "provinces_by_id":
			continue   # the copy finds its own provinces again
		if name in SHARED_ROWS:
			out.set(name, v.duplicate())
		elif __holds_objects(v):
			out.set(name, __own_rows(v))
		elif v is Dictionary or v is Array:
			out.set(name, v.duplicate(true))
		else:
			out.set(name, v)
	return out


## `who` as somebody the story has no need of, in `state` from now on: the row goes from `repo` and the table
## that follows from it (StoryWatch) with it.
static func let_go_of(repo: DataRepository, state: GameState, who: String) -> void:
	repo.story_needs.erase(who)
	StoryWatch.settle(repo, state)


## No host is at war with the crown in `state`.
static func clear_hosts(state: GameState) -> void:
	for code: String in state.force.hosts.keys():
		EnemyRoll.dismiss(state, code)
