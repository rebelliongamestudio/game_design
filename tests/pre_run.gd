extends GutHookScript
## GUT pre-run hook (run_tests.sh -gpre_run_script): the suite's settings
## that are not a session's. Each test file's session gets its own settings
## where it is made (tests/session_test.gd).

const RunDir := preload("res://tests/run_dir.gd")

## Every scene a test has put in the tree, by its path, held until the run ends.
static var _scenes := {}
## The numbers the screens draw by (LookTables.numbers) as every test begins with them.
var __numbers: Dictionary[String, float] = {}


func run() -> void:
	# the suite runs at high quality
	Map3DQuality.forced = "high"
	# never a frame-rate cap: it would slow every wait in a headless run
	FrameCap.forced = 0
	# a write to a record that two states hold fails the test it happens in
	StateRecord.on_shared_write = func(what: String) -> void: gut.logger.error(what)
	# what a test's rules tell each other is heard, whether or not it begins a reign
	NewsRegister.open()
	# a test that asks for a day while the last one waits for an answer stands still and does not know it
	TickEngine.on_waiting_day = func(what: String) -> void: gut.logger.error(what)
	# The player's settings (music on/off) live in user://; the suite reads
	# its own file so a developer's choice never reaches a test — in this
	# run's own directory (tests/run_dir.gd), which no other suite running
	# at the same time can delete.
	RunDir.sweep()  # a crashed run with this pid may have left it
	# the overlays are made in _ready, not a frame apiece (a test reads them at once)
	GameShell.stepwise_overlays = false
	GameSettings.path = RunDir.dir("suite").path_join("test_settings.cfg")
	# nothing waits for what is left of a frame, so a test that steps one frame sees the day done
	# (tests/ui/test_day_over_frames.gd spreads it)
	LookTables.all()
	__numbers = LookTables.numbers.duplicate()
	__numbers["frame_share_ms"] = 0.0
	# the 3D map unloaded: a machine with a built scene would load Terrain3D into every GameRoot a test
	# makes, and a headless run cannot render it (tests/map3d/test_map3d_tab.gd lifts this for itself)
	__numbers["map3d_default"] = 0.0
	restore_numbers()
	gut.end_test.connect(restore_numbers)
	gut.end_script.connect(restore_numbers)
	gut.end_script.connect(free_finished)
	gut.end_script.connect(check_shared_rows)
	gut.get_tree().node_added.connect(hold_scene)


## Frees the test file that has just finished, at the end of the frame. GUT
## keeps every file's instance until the run ends, and with it the repository
## and the campaign in its fields (~35 MB a file, gigabytes over a whole run);
## nothing reads a finished instance (tests/test_suite_memory.gd). Not at once:
## a file whose last test ended in an await is still inside the signal that
## woke it (GUT's awaiter), and freeing it there leaves the engine returning
## into freed memory, which crashes the next file.
func free_finished() -> void:
	var finished: Variant = gut.get_current_script_object()   # untyped: it may be freed already
	if is_instance_valid(finished):
		(finished as Object).free.call_deferred()


## A number of the screens that a test changed is what it was for the next one. So a file that wants a
## number for all its tests sets it in before_each, not in before_all.
func restore_numbers() -> void:
	LookTables.all()   # a test may have had them forgotten
	if LookTables.numbers != __numbers:
		LookTables.numbers = __numbers.duplicate()


## Holds the scene `node` was made from, and with it the art the scene names. Nothing else does once
## a test has freed its view, so the next test's `load` would read it all from the disk again
## (the war room: over a second).
func hold_scene(node: Node) -> void:
	var path := node.scene_file_path
	if not path.is_empty() and not _scenes.has(path):
		_scenes[path] = load(path)


## A test that wrote a row or a record all tests share would change what the tests after it read.
func check_shared_rows() -> void:
	var records := preload("res://tests/suite_data.gd").shared_records_written()
	if not records.is_empty():
		gut.logger.error("records of %s were written: StateRecord._edit_held(state.table, key) first" % ", ".join(records))
	var written := preload("res://tests/suite_data.gd").shared_rows_written()
	if not written.is_empty():
		gut.logger.error("rows of %s were written: SuiteData.own(table, key) first" % ", ".join(written))
