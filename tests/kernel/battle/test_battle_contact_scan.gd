extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The contact scan runs once per tactical substep of every day, over every
## crown unit against every foe: it must not pay the town check per pair.


func test_a_quiet_scan_reads_far_less_than_a_town_check_per_pair() -> void:
	var repo := SuiteData.counting(SuiteData.repo())
	var state := SuiteData.campaign(repo, 11)
	assert_gt(state.force.foes.size(), 0, "the campaign raises the hosts")
	BattleContacts._detect_contacts(repo, state)   # warm the grids and the roster
	assert_eq(state.battle.battles.size(), 0, "nobody is in contact as the reign opens")
	var mine: Array = state.force.regiments.keys()
	var theirs: Array = state.force.foes.keys()
	repo.asked = 0
	for f: String in theirs:
		for p: String in mine:
			BattleContacts.town_contact(repo, state, ArmyGround.garrison_town(repo, state, p), f)
	var per_pair := repo.asked
	repo.asked = 0
	BattleContacts._detect_contacts(repo, state)
	var scan := repo.asked
	gut.p("%d pairs: a scan reads %d balance values, a town check per pair %d" % [mine.size() * theirs.size(), scan, per_pair])
	assert_gt(scan, 0, "the scan's reads are counted")
	assert_lt(scan * 3, per_pair, "a scan reads %d values, a town check per pair %d" % [scan, per_pair])


const Personnel := preload("res://tests/kernel/personnel_helpers.gd")


## One crown unit with every foe of the campaign stood 2 km off it, on ground where no line can
## be drawn up (10 m cells, only the anchors' own cells open): every contact is declined.
func _crowded() -> Dictionary:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := SuiteData.campaign(repo, 9445)
	SuiteData.no_seats(state)
	var codes := state.force.regiments.keys()
	codes.sort()
	var own := String(codes[0])
	for code: String in codes:   # the one crown unit alone: the scan's own cost is its pairs
		if code != own:
			state.force.regiments.erase(code)
	Regiment.edit_of(state, own).x_m = 1000
	Regiment.edit_of(state, own).y_m = 2000
	Regiment.edit_of(state, own).facing_deg = 90
	Personnel.replace(repo, state, own, 200)
	for foe: String in state.force.foes:
		Regiment.edit_of(state, foe).x_m = 1000
		Regiment.edit_of(state, foe).y_m = 4000
		Regiment.edit_of(state, foe).facing_deg = 270
		Personnel.replace(repo, state, foe, 200)
	repo.balance.army_march_grid_px = 1
	MarchPath._use(repo, _grid(repo, false))
	return {"repo": repo, "state": state, "own": own}


func _grid(repo: DataRepository, open: bool) -> MarchPath:
	var cells := PackedByteArray()
	cells.resize(500 * 500)
	cells.fill(0 if open else 255)
	for cell: Vector2i in [Vector2i(100, 200), Vector2i(100, 400), Vector2i(100, 408)]:
		cells[cell.y * 500 + cell.x] = 0
	return MarchPath._build(repo, 500, 500, 10, cells)


## How many contacts five more scans draw up. A contact drawn up and declined notes its foe on
## the crown's unit (`contact_declined`, which no refusal reads), so a note torn off before a
## scan is back after it only if the contact was drawn up in between.
func _drawn_up(repo: DataRepository, state: GameState, own: String, forget: bool) -> int:
	var drawn := 0
	for i: int in 5:
		if forget:
			state.cache.bucket(&"contacts_refused").clear()
		Regiment.edit_of(state, own).tie.unset("contact_declined")
		BattleContacts._detect_contacts(repo, state)
		drawn += (state.force.regiments[own].tie.contact_declined as Dictionary).size()
	return drawn


## The scan runs every tactical substep: a contact refused once must not be drawn up again
## (a candidate battle, its rows, every overlap check) while nothing it read has changed.
func test_a_refused_contact_is_not_drawn_up_again_until_something_changes() -> void:
	var f := _crowded()
	var repo: DataRepository = f.repo
	var state: GameState = f.state
	var first: Array[BattleNews] = []
	BattleContacts._detect(repo, state, first)
	assert_eq(state.battle.battles, [], "no line can be drawn up: nobody fights")
	assert_eq(first.filter(func(e: BattleNews) -> bool: return e.kind == "declined").size(), state.force.foes.size(),
		"every foe's contact is declined, and told once")
	# the same scans with the memory wiped before each: every refusal retried
	var plain := SuiteData.reloaded(state)
	for i: int in 5:
		plain.cache.bucket(&"contacts_refused").clear()
		BattleContacts._detect_contacts(repo, plain)
	var again: Array[BattleNews] = []
	for i: int in 5:
		BattleContacts._detect(repo, state, again)
	assert_eq(again, [] as Array[BattleNews], "a remembered refusal tells nothing new")
	assert_eq(state.to_dict(), plain.to_dict(), "and leaves the very state the retries leave")
	assert_eq(_drawn_up(repo, plain, String(f.own), true), 5 * state.force.foes.size(), "with the memory wiped, every scan draws every contact up")
	assert_eq(_drawn_up(repo, state, String(f.own), false), 0, "a remembered refusal is not drawn up again")
	# the ground opens: what the refusals read has changed, so the contact is drawn up again
	MarchPath._use(repo, _grid(repo, true))
	BattleContacts._detect_contacts(repo, state)
	assert_eq(state.battle.battles.size(), 1, "a refusal is forgotten once its ground changes")


const Play := preload("res://tests/invasion_play.gd")
const FIELD := Vector2i(300000, 300000)


## One crown unit and one foe standing 40 km apart in the open, and three scans that found nothing:
## the pair is passed over from the first of them on (QuietPairs).
func _standing() -> Dictionary:
	var repo := SuiteData.with_standoff(SuiteData.open_country(SuiteData.repo()))
	var state := SuiteData.campaign(repo, 42)
	var own := String(Play.land_regiments(repo, 400)[0])
	Play.park_army(repo, state, FIELD)
	SuiteData.clear_hosts(state)
	var foe := String(state.force.foes.keys()[0])
	var kept := state.force.foes[foe].clone() as Regiment
	state.force.foes.clear()
	state.force.put_foe(foe, kept)
	var f := {"repo": repo, "state": state, "own": own, "foe": foe}
	_put(f, own, FIELD)
	_put(f, foe, FIELD + Vector2i(40000, 0))
	for i: int in 3:
		BattleContacts._detect_contacts(repo, state)
	assert_eq(state.battle.battles, [], "forty kilometres apart nobody meets")
	assert_false(_looks_at(f, foe) or _looks_at(f, own), "a pair that stood is not looked at again")
	return f


func _put(f: Dictionary, code: String, at: Vector2i) -> void:
	Play.place(f.repo, f.state, code, at, ArmySystem.ORDER_STANDBY)
	var entry := Regiment.edit_of(f.state, code)
	entry.camp_state = null
	entry.march.departure = null
	entry.host = ""


func _looks_at(f: Dictionary, code: String) -> bool:
	return QuietPairs._recall(f.repo, f.state, [f.own, f.foe])._has_stirred(code)


func _meets(f: Dictionary) -> bool:
	BattleContacts._detect_contacts(f.repo, f.state)
	return not f.state.battle.battles.is_empty()


func test_who_comes_within_reach_after_standing_is_met_in_that_very_scan() -> void:
	for mover: String in ["own", "foe"]:
		var f := _standing()
		var reach := BattleApproach._contact_m(f.repo)
		var other: Vector2i = Units.at_m(f.repo, f.state, f.foe if mover == "own" else f.own)
		_put(f, f[mover], other + Vector2i(reach + 1, 0))
		assert_false(_meets(f), "%s a metre out of reach" % mover)
		_put(f, f[mover], other + Vector2i(reach, 0))
		assert_true(_meets(f), "%s within reach" % mover)


func test_a_march_is_looked_at_in_every_scan() -> void:
	var f := _standing()
	var foe: String = f.foe
	var entry := Regiment.edit_of(f.state, foe)
	entry.order = ArmySystem.ORDER_MARCH
	entry.dest_x_m = FIELD.x
	entry.dest_y_m = FIELD.y
	for km: int in [30, 20, 13]:
		entry.x_m = FIELD.x + km * 1000
		assert_false(_meets(f), "%d km off" % km)
		assert_true(_looks_at(f, foe))
	entry.x_m = FIELD.x + BattleApproach.sight_m(f.repo)
	assert_true(_meets(f), "he comes on and is seen")


func test_what_a_scan_reads_of_all_makes_it_look_again() -> void:
	var f := _standing()
	var state: GameState = f.state
	var changes: Dictionary[String, Callable] = {
		"a seat": func() -> void: state.land.seat_unit(f.repo.burgs.keys()[-1], f.own),
		"a province": func() -> void: state.land.move_province(f.repo.provinces.keys()[0], ""),
		"a manor": func() -> void: state.land.join([f.repo.manors.keys()[0]], f.repo.provinces.keys()[-1]),
		"a host's aim": func() -> void:
			EnemyRoll.raise(state, "host", EnemyHost.new())
			state.force.hosts["host"].target_id = "nowhere",
		"the reach of a contact": func() -> void: f.repo.balance["battle_contact_km"] += 1.0,
	}
	for what: String in changes:
		changes[what].call()
		assert_true(_looks_at(f, f.foe) and _looks_at(f, f.own), what)
		BattleContacts._detect_contacts(f.repo, state)
		assert_false(_looks_at(f, f.foe) or _looks_at(f, f.own), "%s, scanned once" % what)
	assert_eq(state.battle.battles, [])
