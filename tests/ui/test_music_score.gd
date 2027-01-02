extends "res://tests/ui/battle_window_test.gd"
## The score (MusicScore, music_cues.csv, music_pieces.csv): which music is heard when. The silent audio
## driver of a headless run plays the pieces; a test ends one by its own signal.

const LAMENT := "c0_31f"
const SILENCES: Array[String] = ["confession", "crown_lost"]  ## the cues without a piece
const Rows := preload("res://tests/view_rows.gd")


## The fixture's reign opens in the lean year: each test begins after it.
func before_each() -> void:
	super()
	LookTables.numbers["map3d_default"] = 0.0   # no test here looks at the map
	__lean_year(false)


## The game at the title, the score stepped by the test alone.
func __game() -> GameRoot:
	var root: GameRoot = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	root.set_process(false)
	root.score().set_process(false)
	root.score()._process(0.0)
	return root


func __on_court() -> GameRoot:
	var root := await __game()
	root._switch_to(GameShell.State.COURT)
	root.score()._process(0.0)
	return root


func __step(root: GameRoot, seconds := 0.0) -> String:
	root.score()._process(seconds)
	return root.score().cue()


func __lean_year(on: bool) -> void:
	session.fixture(func(s: GameState) -> void:
		if on:
			Hazards.add(s, "dearth", "Dearth", "", [], s.tick, -1, "event")
		else:
			Hazards._end_now(s, "dearth"))


func __month(month: int) -> void:
	session.fixture(func(s: GameState) -> void: s.tick = month)


## The scene of `event_id` waits before the king.
func __open(event_id: String) -> void:
	session.fixture(func(s: GameState) -> void: session.kernel.engine.events._fire(event_id, s))


## The scene of `event_id` on the stage, as the shell lays it.
func __tell(root: GameRoot, event_id: String) -> void:
	root._switch_to(GameShell.State.CONVERSATION)
	var event := PendingEvent._of(event_id)
	(root.current_screen as ConversationScene).start([ConversationBeats.OfEvent.of(event)] as Array[ConversationBeats.Beat], TickReport.new())


func __cue_named(code: String) -> MusicCue:
	for one: MusicCue in LookTables.all().music_cues:
		if one.code == code:
			return one
	return null


func test_the_tables_name_what_is_there() -> void:
	var cues := LookTables.all().music_cues
	assert_eq(cues.back().when, MusicCue.ALWAYS, "whatever happens, a row holds")
	var kinds: Array[String] = ["encounter", BattleParley.KIND, BattleTacticChoice.KIND]
	var hazards: Array = session.kernel.data.hazard_kinds.keys().map(func(kind: String) -> String: return kind.to_lower())
	var events: Array = session.kernel.data.chapter_events.map(func(e: StoryEvent) -> String: return e.event_id)
	var seasons: Array = GameState._SEASONS.duplicate()
	for year: int in [1, 2, 3]:
		seasons.append_array(GameState._SEASONS.map(func(season: String) -> String: return "%s_%d" % [season, year]))
	for cue in cues:
		assert_eq(cue.pieces.is_empty(), cue.code in SILENCES, cue.code + " has a piece")
		for piece in cue.pieces:
			assert_true(FileAccess.file_exists(piece.file), piece.file)
			assert_true(not piece.loops or cue.pieces.size() == 1, "%s never makes room for a next" % piece.file)
			assert_true(not piece.loops or piece.file.ends_with(".ogg"), "%s: only an .ogg loops" % piece.file)
		var known: Array = {MusicCue.ON_RESULT: ["won", "dearly", "lost", "drawn"], MusicCue.ON_DECISION: kinds, MusicCue.ON_HAZARD: hazards,
			MusicCue.ON_SEASON: seasons, MusicCue.ON_YEAR: ["1", "2", "3"],
			MusicCue.ON_HEARD: events.filter(func(id: String) -> bool: return session.kernel.data.events_by_id[id].once),
			MusicCue.ON_CARD: session.kernel.data.chapter_cards.map(func(card: TitleCard) -> String: return card.card_id),
			MusicCue.ON_ANSWERED: events, MusicCue.ON_EVENT: events}.get(cue.when, [])
		for one in cue.of_which:
			assert_has(known, one, cue.code)
		for lower in cue.gives_way_to:
			assert_true(cue.plays_out, cue.code + " plays out, or it would linger")
			assert_true(LookTables.all().music_cues.any(func(other: MusicCue) -> bool:
				return other.code == lower and other.rank > cue.rank), "%s gives way to %s" % [cue.code, lower])


## It stands above the screens: the title's music gives way to the reign's, and a new screen of the
## reign does not start the piece again.
func test_the_title_and_the_reign_have_their_own() -> void:
	var root := await __game()
	assert_eq(root.score().cue(), "title")
	assert_true(root.score().player().playing)
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root), "map")
	var player := root.score().player()
	root._switch_to(GameShell.State.CONVERSATION)
	(root.current_screen as ConversationScene).start(OpeningNarration.beats(session.kernel.data), TickReport.new())
	assert_eq(__step(root), "map", "the opening narration has nobody who speaks")
	assert_eq(root.score().player(), player, "the same piece goes on")
	root._switch_to(GameShell.State.MENU)
	assert_eq(__step(root), "title")
	root._switch_to(GameShell.State.COURT)
	__step(root)
	assert_lt(root.score().player().get_playback_position(), 1.0, "another reign hears it from the start")


## The lean year has two pieces by turns, with silence between them; its end
## brings the realm's, which goes on if it plays already.
func test_the_lean_year_takes_turns() -> void:
	__lean_year(true)
	var root := await __on_court()
	assert_eq(root.score().cue(), "hungry_year")
	var pieces := __cue_named("hungry_year").pieces
	root.score().player().finished.emit()
	assert_null(root.score().player(), "silence")
	__step(root, pieces[0].gap_s - 1.0)
	assert_null(root.score().player(), "and a while of it")
	__step(root, 2.0)
	var second := root.score().player()
	assert_eq(second.stream.resource_path, pieces[1].file, "then the other piece")
	__lean_year(false)
	assert_eq(__step(root), "map")
	assert_eq(root.score().player(), second, "the map has it too, so it goes on")


## The realm's own does not carry three years alone: each winter, the two later years and
## their autumns have a piece of theirs, by turns with it. They follow the date on the disc and nothing else.
func test_the_winters_and_the_later_years_have_their_own() -> void:
	var root := await __on_court()
	var heard: Array[String] = []
	for month in range(1, 37):
		__month(month)
		heard.append(__step(root))
	var winter := ["long_winter", "long_winter", "long_winter"]
	var year := func(cue: String, autumn: String) -> Array:
		var months := []
		months.resize(6)
		months.fill(cue)
		return months + [autumn, autumn, autumn] + winter
	assert_eq(heard, Array(year.call("map", "map") + year.call("wind_rising", "later_autumns") + year.call("reckoning", "later_autumns"), TYPE_STRING, "", null))
	for code: String in ["wind_rising", "reckoning", "long_winter"]:
		var pieces := __cue_named(code).pieces
		assert_eq(pieces.map(func(p: MusicPiece) -> String: return p.file.get_file()), [code + ".mp3", "governing.mp3"])
	assert_eq(__cue_named("later_autumns").pieces[0].file, __cue_named("good_harvest").pieces[0].file, "the harvest's own")


## A good harvest is heard once the king has been told of it, not while the scene waits, and until the
## winter; a thin one has no music.
func test_a_good_harvest_is_heard_until_the_winter() -> void:
	var root := await __on_court()
	__month(9)
	__open("c0_11h")
	assert_eq(__step(root), "map", "nobody has told him yet")
	session.run(&"apply_event_choice", ["read"])
	assert_eq(__step(root), "good_harvest")
	assert_eq(root.score().player().stream.resource_path.get_file(), "days_of_grain.mp3")
	var after: Array[String] = []
	for month: int in [10, 13, 25]:
		__month(month)
		after.append(__step(root))
	assert_eq(after, ["long_winter", "wind_rising", "reckoning"] as Array[String])


func test_a_thin_harvest_has_no_music() -> void:
	var root := await __on_court()
	__month(9)
	__open("c0_11t")
	session.run(&"apply_event_choice", ["read"])
	assert_true(session.kernel.court.has_heard("c0_11t"))
	assert_eq(__step(root), "map")


## The lean year is heard before any season's.
func test_the_lean_year_goes_before_the_season() -> void:
	__lean_year(true)
	__month(10)
	var root := await __on_court()
	assert_eq(root.score().cue(), "hungry_year")


## The council's lies under what its people say, and carries from one audience to the next.
func test_the_council_is_heard_under_the_talk() -> void:
	var root := await __on_court()
	var id: String = session.kernel.state.people.characters.keys()[0]
	root._switch_to(GameShell.State.CONVERSATION)
	(root.current_screen as ConversationScene).start([ConversationBeats.OfMinister.of(id, Msg.ok())] as Array[ConversationBeats.Beat], TickReport.new())
	assert_eq(__step(root), "council")
	var stream := root.score().player().stream as AudioStreamOggVorbis
	assert_eq([stream.loop, stream.loop_offset], [true, __cue_named("council").pieces[0].loop_from_s], "without an end")
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, 1.0), "council")
	assert_eq(__step(root, __cue_named("council").linger_s), "map")


## The lines that face each other are heard at once, and a moment longer than the question stands.
func test_the_stand_off_comes_at_once_and_lingers() -> void:
	var root := await _to_parley(1)
	root.score().set_process(false)
	assert_eq(root.battles.asked_kind(), BattleParley.KIND)
	assert_eq(__step(root), "standoff")
	session.fixture(func(s: GameState) -> void: s.day_resolution = null)
	var linger := __cue_named("standoff").linger_s
	assert_eq(__step(root, linger - 1.0), "standoff", "another question may follow")
	assert_eq(__step(root, 2.0), "map")


## The first blows bring the battle's own, two pieces by turns; the talk goes over it, and it stays a
## moment after the last battle.
func test_the_battle_is_heard_from_the_first_blows() -> void:
	var root := await _to_parley(1)
	root.score().set_process(false)
	assert_eq(__step(root), "standoff")
	session.fixture(func(s: GameState) -> void: s.day_resolution = null)
	assert_eq(__step(root), "standoff", "no blow has fallen")
	__fight()
	assert_eq(__step(root), "battle", "at once, though the stand-off lingers")
	var pieces := __cue_named("battle").pieces
	assert_eq(root.score().player().stream.resource_path, pieces[0].file)
	root.score().player().finished.emit()
	__step(root, pieces[0].gap_s + 0.1)
	assert_eq(root.score().player().stream.resource_path, pieces[1].file, "then the other")
	var id: String = session.kernel.state.people.characters.keys()[0]
	root._switch_to(GameShell.State.CONVERSATION)
	(root.current_screen as ConversationScene).start([ConversationBeats.OfMinister.of(id, Msg.ok())] as Array[ConversationBeats.Beat], TickReport.new())
	assert_eq(__step(root), "council", "words are heard over it")
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, __cue_named("council").linger_s), "battle")
	session.fixture(func(s: GameState) -> void: Battle.take_off(s, Battle.ids(s)))
	assert_eq(__step(root, 1.0), "battle", "it does not stop with the last blow")
	assert_eq(__step(root, __cue_named("battle").linger_s), "map")


## The result of a battle as its window opens, once, to its end; then a quiet before the realm's music.
func test_a_battles_result_is_heard_as_it_opens() -> void:
	var root := await __on_court()
	root.battles.open_reports()
	assert_eq(__step(root), "map", "the list of them all has no music")
	var told := BattleView.Result.new()
	told.told = KingReport.Told.new()
	told.told.read({"battle_id": 7, "place": "The ford", "participants": [{"unit_code": "u", "side": "att"}], "outcome": {"why": "routed", "winner": "def"}})
	root.battles.report_panel.show_view(Rows.fill(BattleView.new(), {"detailed_reports": [told]}), 7)
	assert_eq(__step(root), "lost")
	var ending := root.score().player()
	root.battles.report_panel.close()
	assert_eq(__step(root, 5.0), "lost", "it is heard out though the window closes")
	ending.finished.emit()
	var quiet := __cue_named("lost").pieces[0].gap_s
	assert_eq([__step(root, quiet - 1.0), root.score().player()], ["lost", null], "then a quiet")
	__step(root, 2.0)
	assert_eq(__step(root), "map")


## The lament is sung once, to its end, though the scene closes before it.
func test_the_lament_is_heard_out_once() -> void:
	var root := await __on_court()
	__tell(root, LAMENT)
	assert_eq(__step(root), "lament")
	var song := root.score().player()
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, 60.0), "lament", "the street goes on singing")
	song.finished.emit()
	assert_eq(__step(root), "map")
	__tell(root, LAMENT)
	__step(root)
	root.score().player().finished.emit()
	__step(root, 60.0)
	assert_eq([root.score().cue(), root.score().player()], ["lament", null], "it is not begun again while the scene stands")


## The old teacher confesses in silence; the viol begins with the king's answer and is heard to its end.
func test_the_last_night_is_silent_until_the_answer() -> void:
	var root := await __on_court()
	__open("c0_30")
	__tell(root, "c0_30")
	assert_eq([__step(root), root.score().player()], ["confession", null])
	assert_eq([__step(root, 100.0), root.score().player()], ["confession", null], "however long he reads")
	session.run(&"apply_event_choice", ["bury_it"])
	assert_eq(__step(root), "last_night")
	var viol := root.score().player()
	assert_eq(viol.stream.resource_path.get_file(), "last_night.mp3")
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, 5.0), "last_night", "it is heard out though the scene closes")
	viol.finished.emit()
	__step(root, __cue_named("last_night").pieces[0].gap_s + 0.1)
	assert_eq(__step(root), "map")


## The cards that end the first act and the chapter bring the title's close; the opening's has nothing
## of its own, and the lost crown's is silent.
func test_the_end_of_an_act_has_the_titles_close() -> void:
	var root := await __on_court()
	root.cards.show_due()
	var screen := root.cards.card()
	assert_not_null(screen, "the prologue's title card is due")
	var heard: Dictionary[String, String] = {}
	for card: TitleCard in session.kernel.data.chapter_cards:
		screen.open(session.kernel.names, card)
		heard[card.card_id] = __step(root)
		screen.close()
		if heard[card.card_id] == "act_end":
			assert_eq(__step(root, 5.0), "act_end", "it is heard out though the card is gone")
			root.score().player().finished.emit()
			__step(root, 60.0)
		assert_eq(__step(root), "map")
	assert_eq(heard, {"title": "map", "act1": "act_end", "close": "act_end", "lost": "crown_lost"} as Dictionary[String, String])


## The two brothers: whichever scene opens the revolt or deposes the king has the one piece, and every
## scene of the peace and of the Duke alone has the other. The scenes between them are talk.
func test_the_brothers_have_a_piece_each() -> void:
	var heard: Dictionary[String, String] = {}
	var root := await __on_court()
	for event: StoryEvent in session.kernel.data.chapter_events:
		var part := event.event_id.left(5)
		if not part in ["c0_34", "c0_35", "c0_36", "c0_37"]:
			continue
		__tell(root, event.event_id)
		heard[event.event_id] = __step(root)
		if part == "c0_34" and heard[event.event_id] == "council":
			heard.erase(event.event_id)
		if root.score().player() != null:
			root.score().player().finished.emit()
		root._switch_to(GameShell.State.COURT)
		__step(root, 60.0)
		assert_eq(__step(root), "map")
	var due: Dictionary[String, String] = {}
	for id: String in ["c0_34", "c0_34a", "c0_34k", "c0_34o", "c0_35", "c0_35n", "c0_35s"]:
		due[id] = "brothers_part"
	for id: String in ["c0_36", "c0_36k", "c0_37", "c0_37g", "c0_37s", "c0_37se", "c0_37sc"]:
		due[id] = "one_candle"
	assert_eq_deep(heard, due)


## The deposition's music is heard out over the lost crown's card, which is silent after it.
func test_the_lost_crown_is_silent_after_the_deposition() -> void:
	var root := await __on_court()
	__tell(root, "c0_35")
	assert_eq(__step(root), "brothers_part")
	root._switch_to(GameShell.State.COURT)
	root.cards.show_due()
	for card: TitleCard in session.kernel.data.chapter_cards:
		if card.card_id == "lost":
			root.cards.card().open(session.kernel.names, card)
	assert_eq(__step(root, 5.0), "brothers_part", "it goes on under the card")
	root.score().player().finished.emit()
	__step(root, __cue_named("brothers_part").pieces[0].gap_s + 0.1)
	assert_eq([__step(root), root.score().player()], ["crown_lost", null])


## A battle of the crown's is heard from its first blows although the revolt's music has not ended,
## but not over the scene that opens the revolt, nor over the lost crown's card. The peace is heard out.
func test_a_battle_cuts_the_revolts_music_short() -> void:
	var root := await _to_parley(1)
	root.score().set_process(false)
	session.fixture(func(s: GameState) -> void: s.day_resolution = null)
	__tell(root, "c0_34")
	assert_eq(__step(root), "brothers_part")
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, 60.0), "brothers_part", "no blow has fallen")
	__fight()
	assert_eq(__step(root), "battle")
	assert_eq(root.score().player().stream.resource_path, __cue_named("battle").pieces[0].file)
	__tell(root, "c0_35")
	assert_eq(__step(root), "brothers_part", "words are heard over the battle")
	root._switch_to(GameShell.State.COURT)
	root.cards.show_due()
	for card: TitleCard in session.kernel.data.chapter_cards:
		if card.card_id == "lost":
			root.cards.card().open(session.kernel.names, card)
	assert_eq(__step(root, 5.0), "brothers_part", "the deposition's goes on under the card")
	root.cards.card().close()
	root.score().player().finished.emit()
	__tell(root, "c0_36")
	__step(root, __cue_named("brothers_part").pieces[0].gap_s + 0.1)
	assert_eq(__step(root), "one_candle")
	root._switch_to(GameShell.State.COURT)
	assert_eq(__step(root, 5.0), "one_candle", "the peace is heard to its end")


## The first blows of the battle that waits have fallen.
func __fight() -> void:
	session.fixture(func(s: GameState) -> void: Battle.edit_all(s)[0].rounds = 1)


func test_the_switch_stops_it_where_it_is() -> void:
	var root := await __on_court()
	root.score().switch(false)
	assert_true(root.score().player().stream_paused)
	__lean_year(true)
	__step(root, 100.0)
	assert_eq(root.score().cue(), "hungry_year", "what is due is followed")
	assert_true(root.score().player().stream_paused, "in silence")
	root.score().switch(true)
	assert_false(root.score().player().stream_paused)
