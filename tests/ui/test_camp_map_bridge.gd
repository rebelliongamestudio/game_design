extends SessionTest

const SuiteData := preload("res://tests/suite_data.gd")
const Bridge := preload("res://scripts/ui/camp_map_bridge.gd")

var _previous_data: DataRepository

func before_each() -> void:
	_previous_data = session.kernel.data

func after_each() -> void:
	session.run(&"restart")
	session.use_data(_previous_data)

## Changes the reign of `kernel` as a command would: its revision moves.
## `edit` in a step of the kernel's; `bridge` hears what the kernel tells of it, as the shell has it do.
func _edit(kernel: Kernel, edit: Callable, bridge: Bridge) -> void:
	kernel.post(&"fixture", [edit])
	kernel.step()
	for told: Dictionary in kernel.drain_outbox():
		if told["kind"] == &"state_changed":
			bridge.state_moved()

## Regiment `code` of `state` packs its camp, in place of whatever it did.
func _packs(state: GameState, code: String) -> void:
	var camp := Regiment.Camp.new()
	camp.phase = "packing"
	camp.build_progress = 1
	Regiment.edit_of(state, code).camp_state = camp

func test_camps_hide_unseen_enemies_and_keep_attacked_packing_progress() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 994)
	var kernel := SuiteData.kernel(repo, state)
	var code := String(state.force.regiments.keys()[0])
	var camp := Regiment.Camp.new()
	Regiment.edit_of(state, code).camp_state = camp
	camp.phase = "packing"
	camp.build_progress = 1
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(Battle.from_dict({"id": 33, "att": {"units": [code]}, "def": {"units": []}, "status": "active"}))
	var bridge := Bridge.new()
	var snapshot := bridge.make(kernel)
	assert_true(snapshot.camps.has(code))
	assert_eq(snapshot.camps[code].stands.phase, "packing")
	assert_true(snapshot.camps[code].under_attack)
	var visible: Array = kernel.sight.units()
	for shown: String in snapshot.camps:
		assert_true(shown in visible)

func test_the_snapshot_names_the_abandoned_camps_the_crown_knows_of() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 994)
	var kernel := SuiteData.kernel(repo, state)
	var bridge := Bridge.new()
	assert_eq(bridge.make(kernel).abandoned_camps, [] as Array[Vector2i])
	var at: Vector2i = state.force.regiments[state.force.regiments.keys()[0]].at()
	_edit(kernel, func(s: GameState) -> void: AbandonedCamps._leave(s, at), bridge)
	assert_eq(bridge.make(kernel).abandoned_camps, [at] as Array[Vector2i])
	_edit(kernel, func(s: GameState) -> void:
		s.tick = maxi(s.tick, 1) + ceili(repo.bal("army_camp_abandoned_days") / Calendar.DAYS_PER_TICK)
		AbandonedCamps._fall(repo, s), bridge)
	assert_eq(bridge.make(kernel).abandoned_camps, [] as Array[Vector2i])


func test_the_snapshot_is_made_again_when_a_paused_camp_changes() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 995)
	var kernel := SuiteData.kernel(repo, state)
	var code := String(state.force.regiments.keys()[0])
	var bridge := Bridge.new()
	bridge.make(kernel)
	_edit(kernel, func(s: GameState) -> void: _packs(s, code), bridge)
	var snapshot := bridge.make(kernel)
	assert_eq(snapshot.camps[code].stands.phase, "packing")
	snapshot.camps[code].stands.phase = "camped"
	assert_eq(state.force.regiments[code].camp_state.phase, "packing", "the map owns a copy")

func test_the_snapshot_is_checked_only_when_the_kernel_steps() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 995)
	var kernel := SuiteData.kernel(repo, state)
	var code := String(state.force.regiments.keys()[0])
	var bridge := Bridge.new()
	bridge.make(kernel)
	var built := bridge.revision
	assert_false(bridge.is_stale(kernel))
	_edit(kernel, func(_s: GameState) -> void: pass, bridge)
	assert_true(bridge.is_stale(kernel), "a step may have moved something")
	bridge.make(kernel)
	assert_eq(bridge.revision, built, "it did not: the snapshot stands")
	_edit(kernel, func(s: GameState) -> void: _packs(s, code), bridge)
	assert_eq(bridge.make(kernel).camps[code].stands.phase, "packing", "a new one is made")


class SnapshotView extends Map3DView:
	var received: Map3DSnapshot
	var forwards := 0
	func apply_snapshot(snapshot: Map3DSnapshot) -> void:
		received = snapshot
		forwards += 1

class SnapshotScreen extends ReignScreen:
	var view: Map3DView:
		set(v):
			view = v
			_map3d = v
	func _refresh_left() -> void: pass
	func map_panel() -> PanelContainer: return null
	func left_column() -> PanelContainer: return null
	func top_bar() -> TopBar: return null
	func detail_panel() -> MapDetailPanel: return null
	func army_orders() -> ArmyOrderMenu: return null
	func ask_about(_text: String) -> void: pass
	func text_box() -> LineEdit: return null
	func leave_council() -> void: pass
	func council_handle() -> Button: return null

## A manor bought across the border may bring a town to look out from.
func test_land_that_joins_the_realm_makes_the_snapshot_anew() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 998)
	var kernel := SuiteData.kernel(repo, state)
	var bridge := CampMapBridge.new()
	bridge.make(kernel)
	var made := bridge.revision
	var abroad: Array = state.land.manors_of(state.land.provinces_of(repo.resolve_realm("raider_realm"))[0])
	_edit(kernel, func(s: GameState) -> void:
		Annexation.join(repo, s, [abroad[0]], s.land.provinces_of(repo.resolve_realm("player_realm"))[0], "a test", MilitaryCohort.held_by_field(s, s.land.province_of(abroad[0]))), bridge)
	bridge.make(kernel)
	assert_gt(bridge.revision, made)

## A town the foe has taken is looked out from no more.
func test_a_town_that_falls_makes_the_snapshot_anew() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 998)
	var kernel := SuiteData.kernel(repo, state)
	var bridge := CampMapBridge.new()
	bridge.make(kernel)
	var made := bridge.revision
	var town: String = TownStores.realm_towns(repo, state)[0]
	_edit(kernel, func(s: GameState) -> void:
		s.land.occupy(Occupation.make(town, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"), "", "", "a test",
			s.absolute_day(), {})), bridge)
	bridge.make(kernel)
	assert_gt(bridge.revision, made)

func test_a_paused_root_forwards_only_a_changed_snapshot() -> void:
	session.use_data(SuiteData.repo())
	session.run(&"adopt_state", [SuiteData.campaign(session.kernel.data, 998)])
	session.clock.set_speed(0)
	var root := GameRoot.new()
	autofree(root)
	# the root never enters the tree: it is handed the session it would provide, and its day hears the kernel
	root.session = session
	Session.provide(root, session)
	root.day.listen()
	var screen := SnapshotScreen.new()
	root.add_child(screen)
	var view := SnapshotView.new()
	screen.add_child(view)
	screen.view = view
	root.current_screen = screen
	root.state = GameShell.State.COURT
	root._process(0.0)
	assert_eq(view.forwards, 1)
	root._process(0.0)
	assert_eq(view.forwards, 1, "unchanged paused frames reuse the projection")
	var code := String(session.kernel.state.force.regiments.keys()[0])
	session.fixture(func(s: GameState) -> void: _packs(s, code))
	root._process(0.0)
	assert_eq(view.forwards, 2)
	assert_eq(view.received.camps[code].stands.phase, "packing")
