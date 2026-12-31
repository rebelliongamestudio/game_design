extends GutTest
## A day run in parts (TickEngine.resolve_day's `parts`, KERNEL_INTERFACE.md §5): it
## ends as the same day run whole, and no command meets half of it.

const Corpus := preload("res://tests/state_corpus.gd")
const Play := preload("res://tests/invasion_play.gd")
const SuiteData := preload("res://tests/suite_data.gd")


## A view reads between the parts; what a read keeps must not change the day.
func _look(repo: DataRepository, s: GameState) -> void:
	RealmEconomy.realm(repo, s)
	Sight.seen_foes(repo, s)
	Units.regiments_of(repo, repo.resolve_realm("player_realm"), s)


func _run_day(engine: TickEngine, s: GameState, repo: DataRepository) -> int:
	var parts := 0
	while true:
		var out := engine.resolve_day(s, false, 1)
		parts += 1
		if out.status == "complete":
			return parts
		if out.status == "blocked":
			engine.resolve_decision(s, String(out.decision["token"]), String(out.decision["choices"][0]))
		elif out.status != "running":
			fail_test("the day stopped: %s" % out)
			return parts
		_look(repo, s)
	return parts


func test_a_day_in_parts_ends_as_the_day_run_whole() -> void:
	for name: String in ["opening", "day20", "battle"]:
		var repo := Corpus.repo_for(name)
		var whole := Corpus.build(name)
		var parted := Corpus.build(name)
		var a := TickEngine.new(repo)
		var b := TickEngine.new(repo)
		Play.answer_waiting(a, whole)   # the battle's day waits for its first answer
		Play.answer_waiting(b, parted)
		for i in 12:   # day20 closes its month on the way
			var out := a.resolve_day(whole)
			while out.status == "blocked":
				a.resolve_decision(whole, String(out.decision["token"]), String(out.decision["choices"][0]))
				out = a.resolve_day(whole)
			assert_gt(_run_day(b, parted, repo), DayResolution.PHASES.size(), "a phase or a substep a part")
		assert_eq(SaveLoad.state_hash(parted), SaveLoad.state_hash(whole), name)


func test_a_part_fights_one_battle_at_most_and_none_beside_the_march() -> void:
	var repo := Corpus.repo_for("battle")
	var s := Corpus.build("battle")
	assert_false(s.battle.battles.is_empty())
	var engine := TickEngine.new(repo)
	Play.answer_waiting(engine, s)
	var fought := 0
	while true:
		var day := s.day_resolution
		var before := day.processed_battle_ids.size() if day != null else 0
		var marched := day != null and day.battle_step == "fighting"
		var out := engine.resolve_day(s, false, 1)
		var now := s.day_resolution.processed_battle_ids.size() if s.day_resolution != null else before
		if now > before:
			assert_eq(now, before + 1, "one battle")
			assert_true(marched, "the march and its contacts were a part before")
			fought += 1
		if out.status == "blocked":
			engine.resolve_decision(s, String(out.decision["token"]), String(out.decision["choices"][0]))
		elif out.status != "running":
			break
	assert_gt(fought, 0, "a battle was fought")


func test_a_command_runs_after_the_rest_of_the_day() -> void:
	var k := Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [7])
	k.step()
	k.drain_outbox()
	var day := k.state.absolute_day()
	var revision := k.revision
	k.post(&"advance_day", [1])
	k.step()
	assert_eq((k.drain_outbox().back()["reply"] as DayReply).status, "running")
	assert_eq(k.revision, revision, "half a day is no new revision")
	var seen := []
	k.post(&"fixture", [func(s: GameState) -> void: seen.append([s.absolute_day(), s.day_resolution])])
	k.step()
	assert_eq(seen, [[day + 1, null]], "the command found the next day, whole")
	k.drain_outbox()
	k.post(&"advance_day", [1])
	k.step()
	var reply: DayReply = k.drain_outbox().back()["reply"]
	assert_eq([reply.status, reply.ended], ["complete", day], "the clock still hears of the day")
	assert_eq(k.state.absolute_day(), day + 1, "and no other day began")


const COLUMNS := 30  ## on the march: more than two parts' worth
const AFAR := Vector2i(150000, 0)
const ASIDE := Vector2i(120000, 60000)


## A state with COLUMNS regiments on the march, whose day has set out: they walk the road it found them on.
func _crowded_march(repo: DataRepository) -> Array:
	var s := SuiteData.campaign(repo, 42)
	var codes: Array = s.force.regiments.keys().filter(func(c: String) -> bool: return not ArmyRoute.is_naval(repo, s, c))
	codes.sort()
	codes = codes.slice(0, COLUMNS)
	for code: String in codes:
		ArmyRoute.set_march_m(repo, s, code, Units.at_m(repo, s, code) + AFAR)
		Regiment.edit_of(s, code).march.unset("departure")   # struck camp already
	return [s, codes]


## Runs the parts of the day up to its first substep, then sends every one of `codes` another way.
func _turn_all(engine: TickEngine, repo: DataRepository, s: GameState, codes: Array) -> void:
	while s.day_resolution == null or s.day_resolution.phase != "FIXED_TACTICAL_SUBSTEPS":
		engine.resolve_day(s, false, 1)
	for code: String in codes:
		ArmyRoute.set_march_m(repo, s, code, Units.at_m(repo, s, code) + ASIDE)
		Regiment.edit_of(s, code).march.unset("departure")


func _at(s: GameState, codes: Array) -> Array:
	return codes.map(func(c: String) -> Vector2i: return (s.force.regiments[c] as Regiment).at())


func _roads(s: GameState, codes: Array) -> Array:
	return codes.map(func(c: String) -> Array: return (s.force.regiments[c] as Regiment).march.route_m)


static func _moved(before: Array, after: Array) -> int:
	var n := 0
	for i in before.size():
		n += int(before[i] != after[i])
	return n


func test_a_part_walks_a_few_columns_whatever_the_number_on_the_march() -> void:
	var repo := SuiteData.repo()
	var made := _crowded_march(repo)
	var s: GameState = made[0]
	var codes: Array = made[1]
	assert_eq(codes.size(), COLUMNS)
	var engine := TickEngine.new(repo)
	var most := 0
	var walked := 0
	var status := "running"
	while status == "running":
		var before := _at(s, codes)
		status = engine.resolve_day(s, false, 1).status
		var now := _moved(before, _at(s, codes))
		most = maxi(most, now)
		walked += now
	assert_eq(status, "complete")
	assert_gt(walked, COLUMNS, "they marched")
	assert_lte(most, TickEngine.COLUMNS_A_PART, "the frame that runs a part never walks them all")


func test_a_new_order_has_its_road_laid_once_as_the_day_s_march_ends() -> void:
	var repo := SuiteData.repo()
	var made := _crowded_march(repo)
	var s: GameState = made[0]
	var codes: Array = made[1]
	var engine := TickEngine.new(repo)
	_turn_all(engine, repo, s, codes)
	var at_first := _at(s, codes)
	var laid := 0
	var most := 0
	var status := "running"
	while status == "running":
		var before := _roads(s, codes)
		var last := s.day_resolution.substep_index == s.day_resolution.substep_count - 1
		status = engine.resolve_day(s, false, 1).status
		var now := _moved(before, _roads(s, codes))
		assert_true(now == 0 or last, "no road is searched before the last substep")
		laid += now
		most = maxi(most, now)
	assert_eq(status, "complete")
	assert_gt(_moved(at_first, _at(s, codes)), 0, "they walked today's road all the same")
	assert_gt(laid, 0, "tomorrow's road was laid")
	assert_lte(laid, COLUMNS, "once each")
	assert_lte(most, TickEngine.ROADS_A_PART, "a few in a part")
	for code: String in codes:
		var entry: Regiment = s.force.regiments[code]
		if entry.order != ArmySystem.ORDER_MARCH:
			continue
		var road := ArmyRoute.route_m_of(repo, entry.at(), [], Vector2i(entry.dest_x_m, entry.dest_y_m))
		assert_eq(ArmyRoute.path_of(entry), road, "%s starts tomorrow from where today left it" % code)


func test_a_crowded_march_in_parts_ends_as_the_day_run_whole() -> void:
	var repo := SuiteData.repo()
	var ends: Array = []
	for parts: int in [0, 1]:
		var made := _crowded_march(repo)
		var s: GameState = made[0]
		var engine := TickEngine.new(repo)
		_turn_all(engine, repo, s, made[1])
		for day in 3:
			var out := engine.resolve_day(s, false, parts)
			while out.status == "running" or out.status == "blocked":
				if out.status == "blocked":
					engine.resolve_decision(s, String(out.decision["token"]), String(out.decision["choices"][0]))
				out = engine.resolve_day(s, false, parts)
			assert_eq(out.status, "complete")
		ends.append(SaveLoad.state_hash(s))
	assert_eq(ends[1], ends[0])
