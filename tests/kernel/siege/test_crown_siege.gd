extends GutTest
## CrownSiege, the siege many tests begin with: a march that was played before is taken from what was kept,
## and nothing tells the two apart.

const CrownSiege := preload("res://tests/crown_siege.gd")
const SuiteData := preload("res://tests/suite_data.gd")


func _opened() -> CrownSiege:
	var siege := CrownSiege.new("walls")
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	return siege


func test_a_march_kept_is_the_march_played() -> void:
	CrownSiege.forget()
	var played := _opened()
	assert_eq(CrownSiege.marches_kept(), 1)
	var kept := _opened()
	assert_eq(CrownSiege.marches_kept(), 1, "not played again")
	var was := played.state.fingerprints()
	assert_eq(kept.state.fingerprints(), was)
	assert_eq(kept.engine.outside.sieges.map(func(e: SiegeNews) -> Dictionary: return e.to_dict()),
		played.engine.outside.sieges.map(func(e: SiegeNews) -> Dictionary: return e.to_dict()), "the engine tells of the last day")
	played.day()
	kept.day()
	assert_eq(SaveLoad._state_hash(kept.state), SaveLoad._state_hash(played.state), "and they go on alike")
	# what a test writes in place, in the state it played or in one it was given, reaches no other
	for siege: CrownSiege in [played, kept]:
		siege.record().days = 99
		siege.state.force.regiments[siege.near].morale = 1
		siege.state.realm.treasury = 5.0
	assert_eq(_opened().state.fingerprints(), was)


func test_other_tables_are_another_march() -> void:
	var siege := CrownSiege.new("walls")
	siege.repo.balance["test_variant"] = 1
	var before := CrownSiege.marches_kept()
	siege.besiege([siege.near])
	siege.until_open()
	assert_eq(CrownSiege.marches_kept(), before + 1)
	siege = CrownSiege.new("walls")
	siege.repo.balance["test_variant"] = 2
	siege.besiege([siege.near])
	var held := siege.state
	siege.until_open()
	assert_eq(CrownSiege.marches_kept(), before + 2)
	assert_same(siege.state, held, "whoever holds the state holds it still")
