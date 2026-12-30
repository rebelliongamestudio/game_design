extends "res://tests/ui/war_room_court.gd"
## The shell has the shut WAR ROOM made ready (WarRoomScreen.make_ready) where frames share their time out, as in
## play: as the room is made and as a reign's screen is laid. What the player finds is his reign's, in his language.


func before_each() -> void:
	session.kernel.data.balance["frame_share_ms"] = 6.0


func after_each() -> void:
	session.kernel.data.balance["frame_share_ms"] = 0.0


func _home() -> int:
	return WarSheets.sheet_of(session.kernel.data, session.kernel.data.provinces[session.kernel.land.home_province()].at)


func test_the_room_is_readied_for_the_reign_that_is_played() -> void:
	var r := await _court()
	assert_null(r._war_room_screen, "nobody has opened it")
	var view := r.war_room_screen().view()
	var key := func() -> String: return view.__relief_work.__draft.key
	assert_eq(key.call(), String(WarSheets.union(session.kernel.data, [_home()])["key"]), "its home sheet")
	r.put_reign_away()
	session.run(&"start_campaign", [7])
	clear_event()
	r._switch_to(GameShell.State.COURT)
	assert_eq(key.call(), String(WarSheets.union(session.kernel.data, [_home()])["key"]), "the next reign's")
	r.bottom_bar().button("WAR ROOM").pressed.emit()
	assert_eq(view.sheet_index(), _home())
	assert_true(r.war_room_is_open())


func test_a_language_chosen_after_it_was_readied_is_the_rooms() -> void:
	var r := await _court()
	r.war_room_screen()
	var was := TranslationServer.get_locale()
	var other := Translation.new()
	other.locale = "xx"
	for key: String in ["ui.war.sheet", "ui.war.sheet_plain"]:
		other.add_message(key, "SHEET-XX {id}")
	TranslationServer.add_translation(other)
	TranslationServer.set_locale("xx")
	r.bottom_bar().button("WAR ROOM").pressed.emit()
	var title: String = r.war_room_screen().get_node("%Title").text
	TranslationServer.set_locale(was)
	TranslationServer.remove_translation(other)
	assert_true(title.begins_with("SHEET-XX"), title)


## In the tests frames share nothing out, and nothing is begun for a room nobody opens.
func test_nothing_is_begun_where_frames_share_nothing_out() -> void:
	session.kernel.data.balance["frame_share_ms"] = 0.0
	var r := await _court()
	assert_null(r.war_room_screen().view().__relief_work)
