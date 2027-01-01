extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

## Regression coverage for a verified Godot 4.7.1 engine bug:
## JSON.parse_string(JSON.stringify(x, "", true, true)) mis-decodes a
## meaningful fraction of float64 values by exactly 1 ULP. GameState.to_dict()
## must route every numeric value through a hex-encoded byte-exact round trip
## (SavedValues._float_to_hex / hex_to_float) instead of relying on JSON's
## own float formatting/parsing.

const RunDir := preload("res://tests/run_dir.gd")


func test_hex_round_trip_is_bit_exact_for_10k_random_doubles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 10000:
		var v := (rng.randf() - 0.5) * pow(10.0, rng.randi_range(-3, 6))
		var back := SavedValues._hex_to_float(SavedValues._float_to_hex(v))
		assert_eq(var_to_bytes(back), var_to_bytes(v), "bit mismatch at %d: %.17f" % [i, v])

func test_save_load_bit_exact_for_adversarial_metric_values() -> void:
	var data := SuiteData.repo()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var s := SuiteData.campaign(data, 42)
	# all the values in one save: a whole campaign written and read is most of a second
	for name in RealmData.FIGURES:
		s.realm.set_figure(name, (rng.randf() - 0.5) * pow(10.0, rng.randi_range(-2, 5)))
	for i in 60:
		s.world["a_%d" % i] = (rng.randf() - 0.5) * pow(10.0, rng.randi_range(-2, 5))
	var path := RunDir.dir("float_precision").path_join("float_test.json")
	SaveLoad.save_game(s, path)
	var loaded := SaveLoad.load_game(path)
	assert_eq(SaveLoad._state_hash(loaded), SaveLoad._state_hash(s), "the hash diverged")
	for name in RealmData.FIGURES:
		assert_eq(var_to_bytes(loaded.realm.figure(name)), var_to_bytes(s.realm.figure(name)), "the bits of " + name)
	for name: String in s.world:
		assert_eq(var_to_bytes(loaded.world[name]), var_to_bytes(s.world[name]), "the bits of " + name)
