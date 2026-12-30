extends GutHookScript
## GUT post-run hook (run_tests.sh -gpost_run_script): the kept 3D world
## (Map3DWorldCache) is detached from every tree, so nothing frees it at exit
## — free it here, or the suite ends leaking a node. The ears for shared writes
## and for waiting days (tests/pre_run.gd) go too: a static that holds a script's lambda crashes the engine as it
## exits. Any other lambda a static still holds then fails the run (tests/static_lambdas.gd). It also removes this run's own directory under user:// (tests/run_dir.gd).

const RunDir := preload("res://tests/run_dir.gd")
const StaticLambdas := preload("res://tests/static_lambdas.gd")


func run() -> void:
	Map3DWorldCache.clear()
	StateRecord.on_shared_write = Callable()
	TickEngine.on_waiting_day = Callable()
	for where in StaticLambdas.found():
		gut.logger.error("a static holds a lambda, which crashes the engine as it exits: %s (tests/static_lambdas.gd)" % where)
		set_exit_code(1)
	RunDir.sweep()
