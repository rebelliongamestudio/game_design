extends SessionTest
## Several saves (SavedReigns, SavesPage, GameRoot): two reigns left and gone on with in turn, nothing written over or
## deleted unasked, and what the list shows of a save without reading it.
const RunDir := preload("res://tests/run_dir.gd")
const SavesList := preload("res://tests/ui/saves_list.gd")

static var __made := 0
var root: GameRoot


func before_each() -> void:
	TranslationServer.set_locale("en")
	__made += 1
	session.saves = SavedReigns.new(RunDir.dir("saves_list_%d" % __made))


## The court of a new reign on the day `day`, with the pause menu open.
func __reign(day: int) -> void:
	session.run(&"start_campaign", [44])
	session.run(&"mark_card_seen", ["title"])
	session.fixture(func(s: GameState) -> void: s.day = day)
	clear_event()
	root = load("res://scenes/game_root.tscn").instantiate()
	add_child_autofree(root)
	await wait_process_frames(2)
	TranslationServer.set_locale("en")   # the root applies the saved language as it starts
	root._switch_to(GameShell.State.COURT)
	root.toggle_pause_menu()


func __part(row: int, part: String) -> Control:
	return SavesList.rows(root)[row].get_node("%" + part)


func __press(row: int, part: String) -> void:
	(__part(row, part) as Button).pressed.emit()
	await wait_process_frames(2)


func __pause(row: String) -> void:
	(root.pause_menu().get_node("Panel/Col/" + row) as Button).pressed.emit()


func __status() -> String:
	return (root.pause_menu().get_node("Panel/Col/Status") as Label).text


func __key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	return key


func test_two_reigns_are_left_and_gone_on_with_in_turn() -> void:
	await __reign(5)
	await SavesList.save(root, "The first")
	assert_eq(__status(), Words.say(null, "ui.menu.saved"))
	assert_false(root.saves_page().visible)
	assert_true((root.pause_menu().get_node("Panel") as Control).is_visible_in_tree(), "back in the pause menu")
	session.fixture(func(s: GameState) -> void: s.day = 9)
	await SavesList.save(root)
	assert_eq(session.saves.all().size(), 2, "the second is a new one")
	await SavesList.go_on_with(root, 1)
	assert_eq(session.kernel.state.day, 5)
	assert_eq(root.state, GameShell.State.COURT)
	root.toggle_pause_menu()
	await SavesList.go_on_with(root, 0)
	assert_eq(session.kernel.state.day, 9)


func test_a_row_tells_of_its_save() -> void:
	await __reign(5)
	await SavesList.save(root)
	await SavesList.save(root, "Before the siege")
	__pause("LoadGame")
	var date := Words.text(null, Calendar.date(session.kernel.state.tick, 5))
	var house := Words.say(null, "ui.manors.house", {"family": session.kernel.land.crown()})
	assert_eq([__part(0, "Headline").text, __part(0, "Reign").text], ["Before the siege", "%s · %s" % [date, house]])
	assert_eq([__part(1, "Headline").text, __part(1, "Reign").text], [date, house], "without a name the date heads it")
	assert_string_contains(__part(0, "Written").text, Time.get_date_string_from_system().left(4))
	assert_false(__part(0, "Refused").visible)


func test_a_save_is_written_over_only_after_a_yes() -> void:
	await __reign(5)
	await SavesList.save(root, "Mine")
	session.fixture(func(s: GameState) -> void: s.day = 9)
	__pause("SaveGame")
	await __press(0, "Act")
	assert_eq(__part(0, "Question").text, Words.say(null, "ui.saves.ask_over"))
	assert_eq(SaveLoad.peek(save_path()).day, 5, "the press only asks")
	await __press(0, "No")
	assert_true(__part(0, "Orders").visible)
	assert_eq(SaveLoad.peek(save_path()).day, 5)
	await __press(0, "Act")
	await __press(0, "Yes")
	var saves := session.saves.all()
	assert_eq([saves.size(), saves[0].day, saves[0].given_name], [1, 9, "Mine"], "over it, and its name stays")


func test_a_save_is_deleted_only_after_a_yes() -> void:
	await __reign(5)
	await SavesList.save(root)
	await SavesList.save(root)
	__pause("LoadGame")
	await __press(0, "Delete")
	await __press(1, "Delete")
	assert_false(__part(0, "Asking").visible, "one row asks at a time")
	assert_eq(session.saves.all().size(), 2)
	await __press(1, "Yes")
	assert_eq(SavesList.rows(root).size(), 1)
	assert_eq(session.saves.all().size(), 1)
	await __press(0, "Delete")
	await __press(0, "Yes")
	assert_true(root.saves_page().get_node("%None").visible)
	assert_eq(DirAccess.get_files_at(session.saves.folder), PackedStringArray(), "nothing is left beside it")


func test_a_save_is_given_another_name() -> void:
	await __reign(5)
	await SavesList.save(root)
	__pause("LoadGame")
	await __press(0, "Rename")
	var line := __part(0, "Name") as LineEdit
	assert_true(line.has_focus())
	assert_string_contains(__part(0, "Reign").text, Words.text(null, Calendar.date(session.kernel.state.tick, 5)))
	for typed: Key in [KEY_A, KEY_SPACE, KEY_B]:
		var key := __key(typed)
		key.unicode = typed
		get_viewport().push_input(key)
	assert_eq(line.text, "A B", "the keys are the name's, Space too")
	line.text = "  The long winter "
	line.text_submitted.emit(line.text)
	assert_eq(__part(0, "Headline").text, "The long winter")
	assert_eq(session.saves.all()[0].given_name, "The long winter")
	await __press(0, "Rename")
	line.text = "Another"
	root.saves_page()._input(__key(KEY_ESCAPE))
	assert_true(root.saves_page().visible, "Esc takes the naming back first")
	assert_eq(__part(0, "Headline").text, "The long winter")
	root.saves_page()._input(__key(KEY_ESCAPE))
	assert_false(root.saves_page().visible)
	assert_true(root.pause_menu().visible)


func test_what_cannot_be_read_is_listed_and_says_so() -> void:
	await __reign(5)
	await SavesList.save(root)
	var whole := FileAccess.get_file_as_string(save_path())
	var mine := '"version": %d' % GameState._SAVE_VERSION
	assert_string_contains(whole, mine)
	for other: Array in [["reign_2", whole.replace(mine, '"version": %d' % (GameState._MIN_SAVE_VERSION - 1))],
			["reign_3", whole.replace(mine, '"version": %d' % (GameState._SAVE_VERSION + 1))],
			["reign_4", whole.left(whole.length() / 2)], ["reign_5", "not a save"], ["reign_6", ""]]:
		var file := FileAccess.open(session.saves.folder.path_join(other[0] + ".json"), FileAccess.WRITE)
		file.store_string(other[1])
		file.close()
	var said := {}
	for head in session.saves.all():
		said[head.path.get_file().get_basename()] = Msg.key_of(head.refused)
	assert_eq(said, {"reign_1": "", "reign_2": "ui.saves.older", "reign_3": "ui.saves.newer",
		"reign_4": "ui.saves.damaged", "reign_5": "ui.saves.damaged", "reign_6": "ui.saves.damaged"})
	__pause("LoadGame")
	var shut := 0
	for row in SavesList.rows(root):
		if row.get_node("%Refused").visible:
			shut += 1
			assert_false(row.get_node("%Act").visible, "it cannot be loaded")
	assert_eq(shut, 5)
	assert_eq(session.saves.new_path().get_file(), "reign_7.json", "a new one takes no other's place")


func test_the_one_save_from_before_the_folder_is_listed() -> void:
	await __reign(5)
	await SavesList.save(root)
	var first := RunDir.dir("before_the_folder").path_join("save.json")
	DirAccess.rename_absolute(save_path(), first)
	session.saves = SavedReigns.new("user://no_such_folder", first)
	assert_eq(session.saves.all().map(func(h: SaveHead) -> String: return h.path), [first])
	assert_eq(session.saves.heads()[0].day, 5)


func test_a_write_that_fails_leaves_the_save_that_was_there() -> void:
	await __reign(5)
	await SavesList.save(root)
	var before := FileAccess.get_file_as_bytes(save_path())
	DirAccess.make_dir_absolute(save_path() + ".part")   # the file beside it cannot be opened
	session.fixture(func(s: GameState) -> void: s.day = 9)
	__pause("SaveGame")
	await __press(0, "Act")
	await __press(0, "Yes")
	assert_eq(__status(), Words.say(null, "ui.menu.save_failed"))
	assert_eq(FileAccess.get_file_as_bytes(save_path()), before)
	DirAccess.remove_absolute(save_path() + ".part")


func test_the_picture_is_kept_beside_the_save() -> void:
	await __reign(5)
	await SavesList.save(root)
	assert_null(session.saves.all()[0].picture, "no map is drawn here")
	var shown := Image.create(300, 168, false, Image.FORMAT_RGB8)
	shown.fill(Color.DARK_GREEN)
	session.saves.describe(save_path(), "", "Valorin", shown)
	assert_eq(session.saves.all()[0].picture.get_size(), Vector2(300, 168))
	session.saves.describe(save_path(), "", "Valorin", null)
	assert_null(session.saves.all()[0].picture, "an old picture does not stay with a new save")


## The save of the reign that is played, deleted in the list: the reign is nowhere else.
func test_a_reign_whose_save_is_deleted_counts_as_unsaved() -> void:
	await __reign(5)
	await SavesList.save(root)
	await SavesList.save(root, "The one it stands in")
	var quits := [0]
	root.quit_now = func() -> void: quits[0] += 1
	__pause("LoadGame")
	await __press(1, "Delete")
	await __press(1, "Yes")
	assert_false(session.kernel.unsaved)
	await __press(0, "Delete")
	await __press(0, "Yes")
	root.saves_page().close()
	(root.pause_menu().find_child("Quit", true, false) as Button).pressed.emit()
	assert_eq(quits[0], 0, "it asks")
	assert_eq(__status(), Words.say(null, "ui.menu.unsaved"))
	await SavesList.save(root)
	(root.pause_menu().find_child("Quit", true, false) as Button).pressed.emit()
	assert_eq(quits[0], 1)


func test_another_save_asks_first_once_the_reigns_own_is_deleted() -> void:
	await __reign(5)
	await SavesList.save(root)
	await SavesList.save(root)
	__pause("LoadGame")
	await __press(0, "Delete")
	await __press(0, "Yes")
	await __press(0, "Act")
	assert_true(__part(0, "Asking").visible)


## The title, over a folder in which the newest saves are what `spoil` makes of a good one.
func __title_over(spoil: Array[Callable]) -> Array[Dictionary]:
	await __reign(5)
	await SavesList.save(root)
	var whole := FileAccess.get_file_as_string(save_path())
	for i in spoil.size():
		var file := FileAccess.open(session.saves.folder.path_join("reign_%d.json" % (i + 2)), FileAccess.WRITE)
		file.store_string(spoil[i].call(whole))
		file.close()
	root.restart_reign()
	await wait_process_frames(2)
	var news: Array[Dictionary] = []
	session.news_published.connect(news.append)
	await root.continue_saved_reign()
	await wait_process_frames(2)
	session.news_published.disconnect(news.append)
	return news.filter(func(said: Dictionary) -> bool: return Msg.key_of(said) == "ui.saves.went_on_with_earlier")


func test_continue_goes_past_a_save_it_cannot_read_and_says_so() -> void:
	var cut := func(whole: String) -> String: return whole.left(whole.length() / 2)
	var hurt := func(whole: String) -> String:
		var at := whole.find("\n", 2000)   # between two lines: within a quoted word it would be read all the same
		return whole.left(at) + "}{" + whole.substr(at)
	var news := await __title_over([cut, hurt, hurt])
	assert_eq(root.state, GameShell.State.COURT)
	assert_eq(session.kernel.state.day, 5)
	assert_eq(news.size(), 1)


func test_continue_says_nothing_where_the_last_save_opens() -> void:
	var news := await __title_over([])
	assert_eq(root.state, GameShell.State.COURT)
	assert_eq(news.size(), 0)


func test_a_name_is_shown_as_it_was_written() -> void:
	await __reign(5)
	await SavesList.save(root, "ui.saves.none")
	__pause("LoadGame")
	assert_eq(__part(0, "Headline").text, "ui.saves.none")
	assert_eq(__part(0, "Headline").auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED)
