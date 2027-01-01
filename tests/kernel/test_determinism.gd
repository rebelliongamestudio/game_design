extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

const RunDir := preload("res://tests/run_dir.gd")
const Play := preload("res://tests/invasion_play.gd")
const MONTHS := 48
var data: DataRepository
## The seed-1234 run's last state, played once and shared by the three tests.
var _base_run: GameState

func before_each() -> void:
	data = SuiteData.repo()

## Scripted year: on listed ticks, execute the listed request.
func _scripted_inputs() -> Dictionary:
	return {
		2: ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": "6"}),
		5: ActionRequest.make("LAW_SET", {"law": "church_policy", "value": "tithe"}),
		9: ActionRequest.make("LEVY_RAISE"),
		14: ActionRequest.make("LAW_SET", {"law": "grain_ration", "value": "ration"}),
		20: ActionRequest.make("CHARACTER_REWARD", {"mode": "gold"}, "char_marshal"),
		30: ActionRequest.make("BUILD_ECONOMIC", {"project": "road", "province": ProvinceRoads.sites(data, SuiteData.campaign(data, 42))[0]}),
		41: ActionRequest.make("LAW_SET", {"law": "justice_severity", "value": "4"}),
	}

## MONTHS months of a reign by their last days, the war's questions answered as the crown's commanders would.
func _run_campaign(seed_value: int, reload_at: int = -1) -> GameState:
	var engine := TickEngine.new(data)
	var s := CampaignFactory.new_campaign(data, seed_value)
	var inputs := _scripted_inputs()
	for i in MONTHS:
		Play.month_end(engine, s)
		if inputs.has(s.tick) and Msg.is_ok(engine.actions.validate(inputs[s.tick], s)):
			engine.actions.execute(inputs[s.tick], s)
		if s.tick == reload_at:
			var path := RunDir.dir("determinism").path_join("det_test.json")
			SaveLoad.save_game(s, path)
			s = SuiteData.load_file(data, path)
		if s.court.pending_event != null:
			engine.events.apply_choice(s.court.pending_event.choices[0].choice_id, s)
	assert_eq(s.tick, MONTHS, "a question nobody answers stops the reign, and then nothing is compared")
	return s

func _base() -> GameState:
	if _base_run == null:
		_base_run = _run_campaign(1234)
	return _base_run

func test_twin_runs_identical() -> void:
	assert_eq(SaveLoad._state_hash(_run_campaign(1234)), SaveLoad._state_hash(_base()))

func test_save_load_mid_run_changes_nothing() -> void:
	assert_eq(SaveLoad._state_hash(_run_campaign(1234, 24)), SaveLoad._state_hash(_base()))

## A loop may follow the order a table's keys were added in (KERNEL_INTERNALS.md §8). The hash sorts
## them, so it does not see a save that loses it: "u_100" sorts before "u_98".
func test_a_save_keeps_the_order_of_every_table() -> void:
	var s := CampaignFactory.new_campaign(data, 1234)
	for unit: String in ["u_98", "u_99", "u_100"]:
		s.army.unit_prize_gold[unit] = 1
	var path := RunDir.dir("determinism").path_join("order.json")
	SaveLoad.save_game(s, path)
	var back := SuiteData.load_file(data, path)
	assert_eq(back.army.unit_prize_gold.keys(), ["u_98", "u_99", "u_100"])
	var was := s.to_dict()
	var is_now := back.to_dict()
	for table: String in was:
		assert_eq(JSON.stringify(is_now[table], "", false, true), JSON.stringify(was[table], "", false, true), table)

func test_different_seeds_diverge() -> void:
	# through what is played: the stream itself, whose seed the save holds, is left out
	var other := _run_campaign(9999).to_dict()
	var base := _base().to_dict()
	other.erase("rng")
	base.erase("rng")
	assert_ne(JSON.stringify(other, "", true, true).sha256_text(), JSON.stringify(base, "", true, true).sha256_text())
