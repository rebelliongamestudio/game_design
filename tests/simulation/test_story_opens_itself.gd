extends "res://tests/ui/story_table.gd"
## The whole chapter on the game's own screens, played at 4x by a player who answers what opens and
## never clicks a portrait: every event of the main story has opened by itself, none over a battle's
## window or another screen, and the ambient ones still wait (GAME_RULES.md, "Time").

const LAST_MONTH := 36
const STUCK := 400   ## steps without a new day or a new page: the reign has stopped for good

var __opened: Array[String] = []
var __waited: Array[String] = []


func test_every_event_of_the_story_opens_by_itself_through_the_chapter() -> void:
	await _open_game()
	LookTables.numbers["time_day_seconds"] = 0.05
	LookTables.numbers["frame_share_ms"] = 6.0   # a day settles over a few frames, as in the game
	session.frame_share.steps_a_frame = 24                # the same ones on every machine
	await root.begin_new_reign()
	var stands := []
	var since := 0
	while session.kernel.state.tick <= LAST_MONTH and since < STUCK:
		await __step()
		var now := [session.kernel.state.absolute_day(), root.current_screen, _stage().current_beat() if _stage() != null else null]
		since = since + 1 if now == stands else 0
		stands = now
	var state := session.kernel.state
	assert_gt(state.tick, LAST_MONTH, __where())
	var came := state.court.event_state.once.filter(func(id: String) -> bool: return StoryEvent.is_beat(session.kernel.data, id))
	came.sort()
	__opened.sort()
	assert_eq(__opened, came, "each that came has opened, once")
	assert_gt(came.size(), 20)
	assert_gt(__waited.size(), 0, "an ambient one came and waited")
	session.clock.set_speed(0)
	await wait_until(func() -> bool: return not session.clock.settling, 10.0)
	await wait_process_frames(2)


## One frame of the player: what stands before him is read and answered. A battle that asks while he
## reads a talk's outcome has no window yet (GAME_RULES.md, "The start of a battle"), so he reads on.
func __step() -> void:
	await get_tree().process_frame
	__look()
	var battle := __battle_button()
	if root.cards.stands():
		await _click(root.cards.card().get_node("%Continue") as Button)
	elif root.report_popup().visible:
		await _click(root.report_popup().find_child("Seal", true, false) as Button)
	elif root.battles.report_panel != null and root.battles.report_panel.visible:
		await _click(root.battles.report_panel.find_child("Close", true, false) as Button)
	elif battle != null:
		await _click(battle)
	elif _stage() != null:
		await __talk()
	elif root.laws_screen().visible:   # the law an answer sent him to see
		await _click(root.laws_screen().get_node("%Close") as Button)
	elif root.reign_screen().detail_panel().has_content():   # the land an answer sent him to see
		await _click(root.reign_screen().detail_panel().close_button())
	elif session.clock.speed == 0 and not session.clock.held:
		await _click(root.reign_screen().top_bar().clock_button(4))


## What he clicks in the window of a battle that stands: a result read, else its first answer.
func __battle_button() -> Button:
	var wanted := {root.battles.encounter: ["Continue"], root.battles.parley: ["GoOn", "ToBattle", "Options/*", "Answers/*"],
		root.battles.tactics: ["ToBattle"], root.battles.panel: ["Choice*"]}
	for window: Control in wanted:
		if window == null or not window.visible:
			continue
		for name: String in wanted[window]:
			var within := window.find_child(name.get_slice("/", 0), true, false) if "/" in name else window
			for button: Button in within.find_children(name.get_file(), "Button", true, false):
				if button.is_visible_in_tree() and not button.disabled:
					return button
	return null


func __talk() -> void:
	var stage := _stage()
	if stage.current_beat() == null:
		return
	if stage.is_unanswered() and not stage.current_beat() is ConversationBeats.OfDebate:
		await _answer()
	else:
		await _click(stage.continue_button())


## What this frame shows: a story's event that has just opened, or an ambient one that waits.
func __look() -> void:
	var waits := PendingEvent.id_of(session.kernel.state.court.pending_event)
	if waits != "" and not StoryEvent.is_beat(session.kernel.data, waits) and not waits in __waited:
		__waited.append(waits)
	var on_sheet := _on_sheet()
	if on_sheet == "" or on_sheet in __opened:
		return
	__opened.append(on_sheet)
	assert_true(StoryEvent.is_beat(session.kernel.data, on_sheet), "%s waits for a click" % on_sheet)
	assert_eq(session.clock.speed, 0, "the clock stands for %s" % on_sheet)
	var over := [root.report_popup(), root.battles.report_panel, root.battles.encounter, root.battles.parley, root.battles.tactics,
		root.battles.panel, root.cards.card(), root.pause_menu(), root.ledger_screen(), root.war_room_screen(),
		root.missive_screen(), root.laws_screen(), root.economy_screen()].filter(func(o: CanvasItem) -> bool: return o != null and o.visible)
	assert_eq(over, [], "%s opens over nothing" % on_sheet)
	assert_true(session.kernel.query(&"pending_decision").is_empty(), "nor while a battle asks")


## Where a reign that stopped stands.
func __where() -> String:
	var over := root._overlays_in_order().filter(func(o: Node) -> bool: return o != null and (o as CanvasItem).visible)
	return "day %d, %s, on the sheet %s '%s', waiting '%s', the clock at %d held by %s, over it %s" % [session.kernel.state.absolute_day(),
		GameShell.State.keys()[root.state], _stage().current_beat().get_script().get_global_name() if _stage() != null and _stage().current_beat() != null else "-",
		_on_sheet(), PendingEvent.id_of(session.kernel.state.court.pending_event), session.clock.speed, session.clock.held, over.map(func(o: Node) -> String: return String(o.name))]
