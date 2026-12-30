extends SessionTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Who names what the king had prepared (ConversationBeats.prepared), and where it stands: behind the
## scene that tells how the invasion ended, before it is answered.

const WALL := "because you paid for one"

var town := ""


func before_each() -> void:
	var data := SuiteData.repo()
	session.use_data(data)
	session.run(&"adopt_state", [SuiteData.campaign(data, 42)])
	session.fixture(func(s: GameState) -> void:
		var main := Play.host(data, RaidHost.ROLE_MAIN)
		s.tick = Calendar.tick_of_day(EnemyHost.row_of(data, s, main).appear_day) + 1
		s.force.host_to_write(main).mode = EnemyHost.MODE_WITHDRAW
		town = TownStores.realm_towns(data, s)[0]
		s.land.begin_wall(TownWall.new(town, 1, 100))
		s.land.wall_to_write(town).built = 200
		var siege := Siege.new()
		siege.town = town
		siege.hosts = [main]
		siege.opened_day = s.absolute_day()
		s.siege.put("s0", siege))


func __open(event_id: String) -> ConversationScene:
	session.fixture(func(s: GameState) -> void:
		s.court.close_event()
		session.kernel.engine.events._fire(event_id, s))
	var c: ConversationScene = load("res://scenes/screens/conversation.tscn").instantiate()
	add_child_autofree(c)
	c.start([ConversationBeats.OfEvent.of(session.kernel.state.court.pending_event)] as Array[ConversationBeats.Beat], TickReport.new())
	return c


func __prepared(event_id: String) -> ConversationBeats.OfMinister:
	return ConversationBeats.prepared(PendingEvent._of(event_id), session.kernel)


func test_the_marshal_says_it_behind_the_scene_and_it_is_read_from_the_top() -> void:
	var c := __open("war_04b")   # the Steward's to tell
	await wait_until(func() -> bool: return WALL in c.said_text(), 2.0)
	var said := c.said_text()
	assert_gt(said.find(WALL), said.find("It is written down"), "after the scene")
	assert_gt(c.reply_buttons().size(), 1, "and it waits for the king's answer")
	await wait_process_frames(3)
	assert_eq((c.get_node("%SpeechScroll") as ScrollContainer).scroll_vertical, 0)


func test_no_other_event_has_it() -> void:
	assert_null(__prepared("war_03w"))
	assert_null(__prepared("ev_01"))
	assert_eq(__prepared("war_04t").speaker, session.kernel.state.people.council["marshal"])


func test_a_king_who_prepared_nothing_hears_the_scene_alone() -> void:
	session.fixture(func(s: GameState) -> void: s.land.wall_to_write(town).built = 0)
	assert_null(__prepared("war_04t"))


func test_without_a_marshal_whoever_speaks_for_his_chair_says_it() -> void:
	session.fixture(func(s: GameState) -> void: s.people.empty_seat("marshal"))
	var who := __prepared("war_04t").speaker
	assert_has(session.kernel.state.people.council.values(), who)
	session.fixture(func(s: GameState) -> void: s.people.touch(); s.people.council.clear())
	assert_null(__prepared("war_04t"), "nobody is there to say it")
