class_name SessionTest
extends GutTest
## A test file with a session of its own (docs/architecture/KERNEL_INTERFACE.md
## §3): every test file that runs the kernel or puts a view in the tree extends
## this, not GutTest.
##
## The session is made when the test enters the tree, before `before_all`, and
## the test node provides it (`Session.provide`), so every view the test adds
## under itself finds it, a GameRoot included. It is made then, not on first
## read, because a view looks for its provider as it enters the tree: a test
## that adds a GameRoot before it reads `session` must already provide one.
## The tests of one file share it;
## it is freed when the file's tests are done (GUT takes the test out of the
## tree).
##
## The session node itself stands under the tree's root, not under the test:
## GUT warns about children a test leaves behind.
##
## The suite's settings for a session:
## - its data is the game's (SuiteData.loaded);
## - every start_campaign copies a cached campaign of the same data
##   (SuiteData.campaign);
## - every send pumps at once (Session.pump_on_send), so a test reads the
##   state right after a click; the queue's own timing: test_game_queue.gd;
## - the pause menu's Save / Load Game use a folder of the session's own in the run's
##   directory, never the player's saves; `save_path()` is one in it.

## A model that is there and never answers (give_model).
class SilentModel:
	extends Node

	@warning_ignore("unused_signal")   # the voicer listens to it
	signal completed(ok: bool, raw: String)


	func request_completion(_system: String, _user: String, _model: String, _json: bool) -> void:
		pass


## This test file's session.
var session: Session
static var __folders := 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE and session == null:
		session = make_session()
		get_tree().root.add_child(session)
		Session.provide(self, session)
	elif what == NOTIFICATION_EXIT_TREE and session != null:
		remove_meta(Session.PROVIDES)
		session.queue_free()
		session = null


## A save of this test's own, for `save_campaign` and `load_campaign`: the first the list would make.
func save_path() -> String:
	return session.saves.folder.path_join("reign_1.json")


## A 3D map view of this session's data, fed from the session as a screen feeds
## it (MapScreen.feed_from; a view reads no session itself).
## `scene_path`: a fixture world, "" for the pack's build.
func map_view(scene_path := "") -> Map3DView:
	return MapScreen.feed_from(Map3DView.create(session.kernel.data, scene_path), session)


## Somebody to read what the player types, who never answers: the suite runs without a key, and then the
## line to write on and a card's Ask are closed (Session.has_model). A new reign takes them away again.
func give_model() -> void:
	session.use_client_for_tests(autofree(SilentModel.new()))


## Takes the event that waits before the crown off the table: one of the main story would open the talk
## over the court a test lays, and hold its clock.
func clear_event() -> void:
	session.fixture(func(s: GameState) -> void: s.court.close_event())


## A session with the suite's settings (see the header), not yet in the tree.
## (Its preloads are local: test files declare their own RunDir and SuiteData.)
static func make_session() -> Session:
	const RunDir := preload("res://tests/run_dir.gd")
	const SuiteData := preload("res://tests/suite_data.gd")
	var data := SuiteData.loaded()
	var s := Session.new(data)
	s.kernel.campaign_maker = SuiteData.campaign
	s.pump_on_send = true
	__folders += 1
	s.saves = SavedReigns.new(RunDir.dir("saves_%d" % __folders))
	return s
