class_name GameRoot
extends GameShell
## Flow state machine. Owns exactly one screen scene at a time; screens
## signal upward, GameRoot decides what comes next.
## Also owns the pause menu: the TopBar's MENU
## button (via session.menu_requested) or Esc opens Resume / Save / Load /
## Restart / Quit to Desktop. No single press ends a reign that is not saved
## ("Leaving a reign").
##
## Read in this order: Boot (the launch up to the title and the overlays),
## Entering a reign (the four ways a reign starts or ends: begin_new_reign,
## continue_saved_reign, load_saved_reign, restart_reign), Overlays (each made
## with its rule for a screen switch), the clock (_process steps a PlayClock;
## DayNews words each day), Settings (GameSettings keeps them, this applies
## them), the tools over the map (one door, one at a time), then the screens.
##
## This is the flow (layer 4): the launch, the title, entering and
## leaving a reign, the play clock's frame, the pause menu, the settings and the
## music. The in-game shell it runs is GameShell (scripts/ui/game_shell.gd), which
## it extends; the shell's hooks (toggle_pause_menu, quit_button, _apply_dev_mode,
## _build_pause_menu) are overridden here.

var _pause_status: Label
var __dev_tools: DevTools
var __dev_numbers: DevNumbersPanel
var _pause_said := Msg.ok()
## The pause menu's row for the council's help. No setting of the player's file: it belongs to the
## reign and is saved with it (CourtData.council_phase_kept).
var __council_help: Button
var __score: MusicScore  ## null until the overlays stand
## The design viewport (project.godot window/size): all UI is authored
## against this and scaled to the player's screen by the canvas_items+expand
## stretch. The OS window may never shrink below it, or panels would clip.
const MIN_WINDOW_SIZE := Vector2i(1280, 720)

## The kept 3D world (Map3DWorldCache) outlives the screens, not the game:
## the showing screen's world is handed back first so the clear frees it
## (a world still lent would be kept by its view's own teardown, and leak).
func _exit_tree() -> void:
	get_tree().auto_accept_quit = true
	if reign_screen() != null and reign_screen().map3d_view() != null:
		reign_screen().map3d_view().release_world()
	Map3DWorldCache.clear()
	if session != null:   # one handed in is not left held by a page that goes with this root
		session.clock.set_speed(0)
		session.clock.release(PAGE)
	# a session handed in outlives this root, its share does not
	if session != null and session.frame_share != null and session.frame_share.get_parent() == self:
		session.frame_share = null

func _enter_tree() -> void:
	# every scene that enters reads its own texts in the current language
	# (SceneWords), before its script's _ready
	if not get_tree().node_added.is_connected(__scene_entered):
		get_tree().node_added.connect(__scene_entered)
		SceneWords.apply(self)
	get_tree().auto_accept_quit = false   # the window's close asks first ("Leaving a reign")
	if session != null:
		return
	session = Session.of(self)
	if session == null:
		var repo := DataRepository.load_all("res://data")
		if repo == null:
			__stop_without_data()
			return
		session = Session.new(repo)
		add_child(session)
	Session.provide(self, session)
	if session.frame_share == null:
		session.frame_share = FrameShare.new()
		add_child(session.frame_share)

## The tables did not load (a build without its files, a damaged install): nothing of the game
## can be right without them. Says why in a window of the system's and ends the game.
func __stop_without_data() -> void:
	push_error("the game's data did not load: " + DataRepository.last_error)
	process_mode = Node.PROCESS_MODE_DISABLED
	OS.alert(Words.say(null, "ui.launch.no_data", {"why": DataRepository.last_error}),
		String(ProjectSettings.get_setting("application/config/name")))
	get_tree().quit(1)

## A scene root entering the tree reads its texts from the table (SceneWords).
func __scene_entered(node: Node) -> void:
	if node.scene_file_path != "":
		SceneWords.apply(node)

func _ready() -> void:
	if session == null:   # __stop_without_data
		return
	if OS.get_environment("CC_FORCE_OFFLINE") != "1":
		# the player's files from before the user folder's rename
		UserDirMigration.copy_missing(UserDirMigration.legacy_dir(), OS.get_user_data_dir(),
			PackedStringArray(["save.json", "config.json", "settings.cfg"]))
	__prepare()
	overlays_ready.connect(__start_score, CONNECT_ONE_SHOT)
	if stepwise_overlays:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	__show_title()
	if stepwise_overlays:   # made at once, each overlay reads its own scene instead
		BootLoads.start(session.kernel.data, OVERLAY_SCENES)
		while not BootLoads.step():
			await get_tree().process_frame
			if not is_inside_tree():
				return
	await make_overlays()

## Everything the first frame needs, before any screen.
func __prepare() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Fit-any-screen guarantee: fullscreen scales the whole UI to the monitor
	# (stretch settings in project.godot); a windowed player cannot drag the
	# window smaller than the design size.
	get_window().min_size = MIN_WINDOW_SIZE
	# One game-wide Theme, inherited by every screen (see UiPalette).
	theme = UiPalette.build_theme()
	LookTables.all()   # read before its numbers are handed over whole
	add_child(InterfaceSounds.new(LookTables.numbers))
	session.menu_requested.connect(toggle_pause_menu)
	session.on(&"decision", battles.on_decision_changed)
	session.on(&"day_stopped", day.on_day_stopped)
	day.listen()
	game_settings.load_saved(LookTables.numbers)
	game_settings.changed.connect(__on_setting_changed)
	game_settings.graphics_asked.connect(open_graphics_page)
	EffectsLoudness.apply(game_settings.effects_percent())
	DevMode.on = game_settings.dev_mode()
	Map3DDaylight.mode = game_settings.daylight()
	Map3DFireShadows.on = game_settings.fire_shadows()

## The title, and the title's own curtain (and its wheel) takes the launch
## black over.
func __show_title() -> void:
	_switch_to(State.MENU)
	var black := get_node_or_null("PreMenuBlack")
	if black != null:
		black.queue_free()

# --- Entering a reign ---------------------------------------------------------
# Four ways a reign replaces whatever ran before, each a public entry:
#   begin_new_reign       the title's Take the Throne
#   continue_saved_reign  the title's Continue the Chronicle
#   load_saved_reign      a save chosen in the list, from the pause menu's Load Game or the lost reign's end card
#   restart_reign         the pause menu's Restart / the end card (back to the title)
# The title's two are guarded: one entry per launch black, and a click in the
# launch's first frames waits for the overlays. The three that open a reign
# clear the old one's panels (__reign_replaced) and end on the table
# (__lay_reign); restart only clears and returns to the title.

var __entering := false

## Whether a title entry is under way (waiting for the overlays, or making
## the campaign): a second Start or Continue meanwhile is dropped.
func is_entering_reign() -> bool:
	return __entering

## Takes the title's entry guard, waiting for the overlays if they are still
## being made. False when another entry already holds it.
func __claim_entry() -> bool:
	if __entering:
		return false
	__entering = true
	if not _overlays_made:
		await overlays_ready
	return true

## Whatever the old reign left on the screen goes; the letters' badge counts the new one's.
func __reign_replaced() -> void:
	put_reign_away()
	tools.refresh_missive_badge()

## The reign laid on the table (the title's map goes with it: _switch_to); the opening
## narration (when `story` has beats) or the court; the matter waiting is
## announced; the map is laid from the title's last frame when the title
## swept into it; a card of the chapter that is due stands over the court (ShellCards).
func __lay_reign(story: Array[ConversationBeats.Beat] = []) -> void:
	if not story.is_empty():
		_switch_to(State.CONVERSATION)
		(current_screen as ConversationScene).start(story, session.kernel.current_report)
	else:
		_switch_to(State.COURT)
		(current_screen as CourtScreen).enter_court(session.kernel.current_report)
	day.announce_waiting_matter()
	_land_on_table()
	cards.show_due()

## Take the Throne. The reign begins over two frames (no
## stall as the game opens): the campaign and its opening month are made in
## this one, under the title as it lies; the title hands its map over and the
## screen is laid in the next, so no single frame does both. It opens with the
## game background as a nameless narration beat —
## and only that: the first event of the main story opens behind it (ShellDay.bring_story), and the
## council's other matters wait on the table by the seal until the player
## clicks that minister (audience_with).
func begin_new_reign() -> void:
	var claimed: bool = await __claim_entry()
	if not claimed:
		return
	# The reign and its opening month go in one step: the month runs only on a
	# reign that started (the kernel's next_tick does nothing without one).
	var started := {}
	__stands_in = ""
	session.send(&"start_campaign", [int(LookTables.number("ui_title_seed"))], func(r: Kernel.Result) -> void: started["result"] = r)
	await session.ask(&"next_tick")   # the opening month
	if started["result"] != Kernel.Result.OK:
		__entering = false
		if current_screen is MainMenu:
			(current_screen as MainMenu).show_load_failed(CampaignMessages.message(started["result"], session.kernel.last_error_detail))
		return
	__reign_replaced()
	var began := session.kernel.realm.opening_news()
	began.reverse()   # the strip reads the newest first, so the worst is published last
	for said: Dictionary in began:
		session.publish_news(said)
	await get_tree().process_frame
	__entering = false
	__lay_reign(OpeningNarration.beats(session.kernel.data))

## Continue the Chronicle, with the save written last: it is read first (a missing one says so and
## the title stays), then the title leaves exactly as Take the Throne does —
## the sweep to the loaded reign's home, the map laid on the table. Where the last one cannot be read,
## the one before it is tried, and the news say so.
## A save of another pack swaps the world under the title, so
## that one goes straight in. An event still pending opens or waits as it does in play.
func continue_saved_reign() -> void:
	var claimed: bool = await __claim_entry()
	if not claimed:
		return
	__entering = false
	var pack := session.kernel.data.map_id
	var saves := session.saves.heads()
	var to_try := saves.filter(func(head: SaveHead) -> bool: return head.is_readable())
	if to_try.is_empty():
		to_try = saves.slice(0, 1)   # it says why
	var on: SaveHead = null
	var why := CampaignMessages.message(Kernel.Result.NO_SAVE, "")
	for head: SaveHead in to_try:
		var refused: Dictionary = await __load(head.path)
		if Msg.is_ok(refused):
			on = head
			break
		if head == to_try[0]:
			why = refused
	if on == null:
		if current_screen is MainMenu:
			(current_screen as MainMenu).show_load_failed(why)
		return
	__reign_replaced()
	if on != saves[0]:
		session.publish_news(Msg.make("ui.saves.went_on_with_earlier", {"when": on.written()}))
	var menu := current_screen as MainMenu
	if menu != null and session.kernel.data.map_id == pack and menu.leave(__lay_reign, session.kernel.state):
		return
	__lay_reign()

## A save chosen in the list (open_saves_to_load): the court reconvenes on the loaded state,
## suggestions returning next tick; an event still pending opens or waits as it does in play.
func load_saved_reign(path: String) -> void:
	var why: Dictionary = await __load(path)
	if not Msg.is_ok(why):
		__say_in_pause(why)
		cards.say(why)
		return
	__reign_replaced()
	__lay_reign()

## Reads the save at `path` into the kernel; why it would not, Msg.ok() where it did.
func __load(path: String) -> Dictionary:
	var loaded: Kernel.Result = await session.ask(&"load_campaign", [path])
	if loaded == Kernel.Result.OK:
		__stands_in = path
	return CampaignMessages.message(loaded, session.kernel.last_error_detail)

## Restart: back to the title with a clean campaign and LLM seam.
func restart_reign() -> void:
	reports.reset()
	_pause_menu.visible = false
	__stands_in = ""
	session.send(&"restart")
	_switch_to(State.MENU)

## THE MAP LAID ON THE TABLE: from the title's last frame,
## when the title left through its sweep (Take the Throne or Continue the
## Chronicle); nothing otherwise.
func _land_on_table() -> void:
	var frame := session.landing_frame
	session.landing_frame = null
	var table_pieces: Array[Control] = [_bottom_bar, _news_ticker]
	var landing := TableLanding.play(self, reign_screen(), frame, table_pieces)
	if landing != null and _pause_menu != null:
		move_child(_pause_menu, get_child_count() - 1)


## The frame: the map, the main story's event, then the play clock while time may run.
func _process(delta: float) -> void:
	day.refresh_map()
	reports.open_held()
	day.bring_story()
	battles.bring_decision()
	var runs := day.time_may_run()
	session.clock.waits = session.clock.speed > 0 and not runs
	if runs:
		session.clock.step(delta, reports.none_waiting, day.on_day_ended)

## The play clock (session.clock): days run only through it.
func play_clock() -> PlayClock:
	return session.clock

## Space pauses and resumes the game on every screen of play — taken in _input, before a focused button
## could read it as ui_accept, but never from a text box (the talk box) and
## never under the pause menu.
func _input(event: InputEvent) -> void:
	if state == State.MENU or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.keycode != KEY_SPACE \
			or key.ctrl_pressed or key.alt_pressed or key.meta_pressed or key.shift_pressed:
		return
	if _pause_menu != null and _pause_menu.visible:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	ClockControls.toggle(session.clock)
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if state == State.MENU:
		return
	if not _overlays_made:
		return
	if event.is_action_pressed("ui_cancel"):
		# with no window over the map, what the player is doing there is given up first
		if is_under_window() or not reign_screen().step_back():
			toggle_pause_menu()

## The pause menu lives above every screen (built last, kept as a sibling
## that survives _switch_to's screen swaps). Its look is scenes/screens/pause_menu.tscn:
## a window of dark leather, the primary row first; the settings rows and Quit, made here
## for both menus, stand before its status line.
func _build_pause_menu() -> void:
	_pause_menu = load("res://scenes/screens/pause_menu.tscn").instantiate()
	var col := _pause_menu.get_node("Panel/Col")
	(col.get_node("Resume") as Button).pressed.connect(toggle_pause_menu)
	(col.get_node("SaveGame") as Button).pressed.connect(open_saves_to_save)
	(col.get_node("LoadGame") as Button).pressed.connect(open_saves_to_load)
	var restart := col.get_node("Restart") as Button
	restart.pressed.connect(__press_to_leave.bind(restart, restart_reign))
	_pause_status = col.get_node("Status")
	__council_help = GameSettings.menu_button("", __turn_council_help, "CouncilHelp")
	__quit = quit_button()
	for b: Button in [__council_help] + game_settings.buttons() + [__quit]:
		col.add_child(b)
		col.move_child(b, col.get_node("KeyNote").get_index())
	for b: Button in col.find_children("*", "Button", false, false):
		if b != restart and b != __quit:
			b.pressed.connect(__ask_no_more)
	__dev_tools = load("res://scenes/panels/dev_tools.tscn").instantiate()
	__dev_tools.event_opened.connect(__hear_opened_event)
	__dev_tools.ran_on.connect(__catch_up)
	_pause_menu.add_child(__dev_tools)
	__dev_numbers = load("res://scenes/panels/dev_numbers.tscn").instantiate()
	_pause_menu.add_child(__dev_numbers)
	place_overlay(_pause_menu, func(new_state: State) -> void: if new_state == State.MENU: _pause_menu.hide())

## The event DEV MODE opened, heard at once.
func __hear_opened_event() -> void:
	_pause_menu.visible = false
	__leave_the_talk()
	bring_event()

## DEV MODE has run the reign on: what stood before the king is of days that are over.
func __catch_up() -> void:
	battles.catch_up()
	__leave_the_talk()
	__dev_numbers.refresh()

## Back to the court from a talk that DEV MODE's orders have overtaken.
func __leave_the_talk() -> void:
	if current_screen is ConversationScene:
		_switch_to(State.COURT)
		(current_screen as CourtScreen).enter_court(session.kernel.current_report)

## Test seam.
func dev_tools() -> DevTools:
	return __dev_tools

## Test seam.
func dev_numbers() -> DevNumbersPanel:
	return __dev_numbers

## The Graphics page over the title or the pause menu, whose window waits hidden meanwhile
## (the menu itself stays open, and the clock with it). Made at its first opening.
func open_graphics_page() -> void:
	if _graphics_page == null:
		_graphics_page = new_overlay("res://scenes/screens/graphics_page.tscn", "GraphicsPage")
		_graphics_page.take_rows(game_settings.buttons(GameSettings.GRAPHICS))
		_graphics_page.closed.connect(__show_pause_window.bind(true))
		place_overlay(_graphics_page, func(_new_state: State) -> void: _graphics_page.close())
	_graphics_page.open()
	__show_pause_window(false)

func __show_pause_window(shown: bool) -> void:
	if _pause_menu != null:
		for part: CanvasItem in [_pause_menu.get_node("Dim"), _pause_menu.get_node("Panel")]:
			part.visible = shown
		if shown:
			__refresh_dev_panels()
		else:
			__dev_tools.hide()
			__dev_numbers.hide()

## DEV MODE's two panels, one on each side of the pause menu.
func __refresh_dev_panels() -> void:
	__dev_tools.refresh()
	__dev_numbers.refresh()

## The music starts once the overlays stand. It draws nothing and lies below everything, so the
## pause menu stays topmost.
func __start_score() -> void:
	__score = MusicScore.new(self)
	__score.switch(game_settings.music_on())
	add_child(__score)
	move_child(__score, 0)

func __on_setting_changed(kind: String) -> void:
	match kind:
		"music":
			if __score != null:
				__score.switch(game_settings.music_on())
		"effects":
			EffectsLoudness.apply(game_settings.effects_percent())
		"fps":
			if _fps_counter != null:
				_fps_counter.visible = game_settings.show_fps()
		"daylight":
			Map3DDaylight.mode = game_settings.daylight()
		"fire_shadows":
			Map3DFireShadows.on = game_settings.fire_shadows()
		"dev":
			_apply_dev_mode()
			if session.kernel.state != null:
				session.redraw()
			if _pause_menu != null and _pause_menu.visible:
				__refresh_dev_panels()
		"quality":
			# worn at once by the showing 3D map and the war room
			if reign_screen() != null:
				var v := reign_screen().map3d_view()
				if v != null:
					v.set_quality(game_settings.quality_here())
			if _war_room_screen != null:
				_war_room_screen.set_tier(game_settings.quality_here())

## A language change (GameSettings.set_language sets the locale, and Godot
## tells every node in the tree, a parent before its children) re-words what is
## open: here every scene's own texts (SceneWords) and the menu rows, then each
## node that says its own lines words them in its own `_notification` (the top
## bar, the bottom bar's badges, the title), after the scene texts it builds on.
## A screen built later is worded when it is built.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		__asked = null   # every row is worded afresh, and asks afresh
		__reword_scenes()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		__close_asked()

func __reword_scenes() -> void:
	game_settings.reword()
	var nodes: Array[Node] = [self]
	nodes.append_array(find_children("*", "", true, false))
	for n: Node in nodes:
		if n.scene_file_path != "":
			SceneWords.apply(n)
	if _pause_status != null:
		__say_in_pause(_pause_said)
		__word_council_help()

## DEV MODE: the showing map follows at once, a map made later on its first
## sync; the LEDGER's fog lifts on its next snapshot.
func _apply_dev_mode() -> void:
	DevMode.on = game_settings.dev_mode()
	if reign_screen() != null:
		var v := reign_screen().map3d_view()
		if v != null:
			v.dev_mode_switched()
	if _ledger_screen != null:
		_ledger_screen.refresh()

## Test seam.
func score() -> MusicScore:
	return __score

## Both menus' last row, the same words in both.
func quit_button() -> Button:
	var b := game_settings.quit_button(func() -> void: pass)
	b.pressed.connect(__press_to_leave.bind(b, __quit_game))
	return b

# --- Leaving a reign ----------------------------------------------------------
# A reign that holds what its save does not is ended only by a second press on the
# same row: Restart, Quit to Desktop, or the window's own close. The first press
# says so. A load asks in the list of saves, in the row that is chosen (SavesPage).

## Ends the program. A test puts its own here.
var quit_now: Callable = func() -> void: get_tree().quit()
## The pause menu's Quit row; whichever row waits for its second press, the words
## it had, and the status line that asked.
var __quit: Button
var __asked: Button
var __asked_words := ""
var __asked_line := Msg.ok()

func __quit_game() -> void:
	tools.leave_war_room(quit_now)

## Whether leaving now would lose what can still be saved (a lost reign cannot): it holds what its save does not, or
## that save has been deleted since.
func __would_lose() -> bool:
	var deleted := __stands_in != "" and not FileAccess.file_exists(__stands_in)
	return state != State.MENU and (session.kernel.unsaved or deleted) and not session.kernel.court.is_crown_lost()

## A press on `button`, which ends the reign by `leave`; the first press says what would be lost.
func __press_to_leave(button: Button, leave: Callable) -> void:
	var asked := __asked == button
	__ask_no_more()
	if asked or not __would_lose():
		leave.call()
		return
	__asked = button
	__asked_words = button.text
	button.text = Words.say(null, "ui.dossier.press_again", {"order": __asked_words})
	__asked_line = Msg.make("ui.menu.unsaved")
	__say_in_pause(__asked_line)

## Takes the question back: another row is pressed, or the menu shuts or opens.
func __ask_no_more() -> void:
	if __asked == null:
		return
	__asked.text = __asked_words
	__asked = null
	if _pause_said == __asked_line:
		__say_in_pause(Msg.ok())

## The window's close (its button, or the system's quit key) is Quit to Desktop by
## another way: the menu opens, so that the question is seen.
func __close_asked() -> void:
	if _pause_menu == null or not __would_lose():
		quit_now.call()
		return
	if not _pause_menu.visible:
		toggle_pause_menu()
	if _graphics_page != null and _graphics_page.visible:
		_graphics_page.close()
	if _saves_page != null:
		_saves_page.close()
	__press_to_leave(__quit, __quit_game)

func toggle_pause_menu() -> void:
	if state == State.MENU or _pause_menu == null:
		return
	__ask_no_more()
	__say_in_pause(Msg.ok())
	__word_council_help()
	__offer_save()
	(_pause_menu.get_node("Panel/Col/KeyNote") as Label).visible = not session.has_model()
	_pause_menu.visible = not _pause_menu.visible
	__refresh_dev_panels()


## The council proposes orders for ever, or only in its first year.
func __turn_council_help() -> void:
	var kept := session.kernel.court.keeps_to_a_phase()
	var reminded := not session.kernel.court.proposes_orders()
	await session.ask(&"keep_council_phase", ["" if kept else CouncilPhase.GUIDED])
	__word_council_help()
	if current_screen is CourtScreen and session.kernel.current_report != null:   # its column shows what may be proposed now
		(current_screen as CourtScreen).enter_court(session.kernel.current_report)
	# the proposals are made at a month's close: past the first year they come back with the next
	__say_in_pause(Msg.make("ui.menu.council_help_next_month") if reminded else Msg.ok())


func __word_council_help() -> void:
	if session.kernel.state != null:
		__council_help.text = Words.say(null, "ui.settings.council_help_first_year" if not session.kernel.court.keeps_to_a_phase() \
			else "ui.settings.council_help_always")


## A lost reign is not saved: there is nothing in it to go on with.
func __offer_save() -> void:
	(_pause_menu.get_node("Panel/Col/SaveGame") as Button).visible = not session.kernel.court.is_crown_lost()


# --- The saves -----------------------------------------------------------------
# One page (SavesPage) over the pause menu, whose window waits hidden meanwhile, or over the card that ends a reign.
# The page signals; the files are SavedReigns' (session.saves), the reign in them the kernel's.

## The save that the reign was written to or read from last; "" for a new one.
var __stands_in := ""

func open_saves_to_save() -> void:
	if session.kernel.state == null:
		__say_in_pause(Msg.make("ui.menu.nothing_to_save"))
		return
	__lay_saves_page()
	_saves_page.open_to_save(session.saves.all())


func open_saves_to_load() -> void:
	__lay_saves_page()
	_saves_page.open_to_load(session.saves.all(), __would_lose())


func __lay_saves_page() -> void:
	if _saves_page == null:
		_saves_page = new_overlay("res://scenes/screens/saves_page.tscn", "SavesPage") as SavesPage
		_saves_page.save_asked.connect(func(given_name: String) -> void: __save_reign(session.saves.new_path(), given_name))
		_saves_page.save_over_asked.connect(func(head: SaveHead) -> void: __save_reign(head.path, head.given_name))
		_saves_page.load_asked.connect(__load_chosen)
		_saves_page.rename_asked.connect(session.saves.rename)
		_saves_page.delete_asked.connect(__delete_save)
		_saves_page.closed.connect(__show_pause_window.bind(true))
		place_overlay(_saves_page, func(_new_state: State) -> void: _saves_page.close())
		cards.step_under(_saves_page)
	__say_in_pause(Msg.ok())
	__show_pause_window(false)
	raise_from(_saves_page)


## The reign as it stands into the save at `path`, with what the list shows of it; the pause menu says how it went.
func __save_reign(path: String, given_name: String) -> void:
	_saves_page.close()
	var written: bool = await session.ask(&"save_campaign", [path, session.clock.resume_speed])
	if written:
		__stands_in = path
		var map := reign_screen().map3d_view() if reign_screen() != null else null
		session.saves.describe(path, given_name, session.kernel.land.crown(),
			map.picture(SavedReigns.PICTURE_SIZE) if map != null else null)
	__say_in_pause(Msg.make("ui.menu.saved" if written else "ui.menu.save_failed"))


func __load_chosen(head: SaveHead) -> void:
	_saves_page.close()
	load_saved_reign(head.path)


func __delete_save(head: SaveHead) -> void:
	session.saves.delete(head)
	_saves_page.show_saves(session.saves.all(), __would_lose())


## The pause menu's status line: `said`, worded again when the language changes.
func __say_in_pause(said: Dictionary) -> void:
	_pause_said = said
	_pause_status.text = Words.text(session.kernel.names, said)

## The title's two doors into a reign (the shell's hook, called as it shows the title).
func _wire_title(menu: Node) -> void:
	(menu as MainMenu).world_ready = overlays_are_ready   # by then nothing is loading (BootLoads)
	menu.start_requested.connect(begin_new_reign)
	menu.load_requested.connect(continue_saved_reign)
