extends GutTest
## A host at war with the crown is kept in two halves (docs/architecture/KERNEL_INTERNALS.md §3.4): what anybody may find
## of it (ForceData.hosts) and what it thinks (EnemyData.minds). Neither is ever without the other.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

const HALVES := "\\.(?:force|enemy)\\.(add_host|drop_host|add_mind|drop_mind)\\("


func test_a_host_and_its_mind_come_and_go_together() -> void:
	var s := SuiteData.campaign(SuiteData.repo(), 7)
	assert_gt(s.force.hosts.size(), 0, "a host stands at its camp")
	assert_eq(s.enemy.minds.keys(), s.force.hosts.keys())
	EnemyRoll.raise(s, "one", EnemyHost.make(EnemyHost.MODE_HOLD))
	assert_eq(EnemyHost.of(s, "one").mode, EnemyHost.MODE_HOLD)
	assert_not_null(s.enemy.mind_of("one"))
	s.enemy.mind_to_write("one")._lost_field(4)
	EnemyRoll.dismiss(s, "one")
	assert_null(EnemyHost.of(s, "one"))
	assert_null(s.enemy.mind_of("one"))
	EnemyRoll.raise(s, "one", EnemyHost.make(EnemyHost.MODE_HOLD))
	assert_eq(s.enemy.mind_of("one").field_lost_day, -1, "a new one remembers nothing")


## A guard left at the camp, and called in again.
func test_a_garrison_has_both_halves() -> void:
	var repo := SuiteData.repo()
	var s := SuiteData.campaign(repo, 7)
	var main := Play.host(repo, "main")
	if not s.force.hosts.has(main):
		EnemyAi.spawn(repo, s, repo.raid_hosts[repo.raid_hosts.find_custom(func(h: RaidHost) -> bool: return h.host_code == main)])
	var guard := EnemyGarrison._key_of(main, EnemyGarrison._CAMP)
	EnemyGarrison._leave_guard(repo, s, main)
	assert_true(s.force.hosts.has(guard) and s.enemy.minds.has(guard), "the guard at the camp")
	EnemyGarrison._call_in_guard(s, main)
	assert_false(s.force.hosts.has(guard) or s.enemy.minds.has(guard), "part of its host again")


func test_only_one_function_makes_a_host_and_one_drops_it() -> void:
	for path: String in SourceCode.scripts():
		if path.get_file() in ["force_data.gd", "enemy_data.gd"]:
			continue
		var found: Array = RegEx.create_from_string(HALVES).search_all(SourceCode.of(path)).map(func(m: RegExMatch) -> String: return m.get_string(1))
		assert_eq(found, ["add_host", "add_mind", "drop_host", "drop_mind"] if path.get_file() == "enemy_roll.gd" else [], path)


## What a host is about is written by ForceData.turn_host, and that is called by HostIntent, which tells of it, and where
## a host sets out from its camp, which is told as such.
func test_only_one_function_writes_what_a_host_is_about() -> void:
	for path: String in SourceCode.scripts():
		var asked := SourceCode.of(path).count(".turn_host(")
		assert_eq(asked, 1 if path.get_file() in ["host_intent.gd", "enemy_ai.gd"] else 0, path)
	var writes := RegEx.create_from_string("(host_to_write\\([^\\n]*\\)|\\bhosts\\[[^\\n]*\\]|\\brecord)\\.mode\\s*=[^=]")
	for path: String in SourceCode.scripts():
		if path.begins_with("res://scripts/kernel/"):
			assert_null(writes.search(SourceCode.of(path)), path)
