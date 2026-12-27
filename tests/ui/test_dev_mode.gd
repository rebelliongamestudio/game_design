extends SessionTest
## DEV MODE on the screens (#1696): what is open is drawn again as the switch turns, the truth stands
## beside what the king was told, and with the switch off there is no trace of it. What it says: test_dev_truth.gd.

const PARTY := "half_brother"
const EDGAR := "char_lord_edgar"
const QUEEN := "char_queen"
const STORY := preload("res://scenes/panels/chronicle_story.tscn")


func before_each() -> void:
	super()
	DevMode.on = false
	session.run(&"start_campaign", [44])
	session.fixture(func(s: GameState) -> void:
		FactionSystem.found(session.kernel.data, s, PARTY, "obstruction", 75, [EDGAR, "?" + QUEEN])
		s.factions[PARTY].told = "petition")


func after_each() -> void:
	DevMode.on = false
	super()


func __switch(on: bool) -> void:
	DevMode.on = on
	session.redraw()
	await wait_process_frames(1)


func __words_in(node: Node) -> String:
	return "\n".join(node.find_children("*", "", true, false).filter(func(c: Node) -> bool:
		return (c is Label or c is Button) and (c as Control).is_visible_in_tree()).map(func(c: Node) -> String: return String(c.get("text"))))


func test_an_open_page_follows_the_switch() -> void:
	var p := MapDetailPanel.create()
	add_child_autofree(p)
	await wait_process_frames(1)
	p.show_faction(PARTY)
	await wait_process_frames(1)
	var before := __words_in(p)
	await __switch(true)
	var lifted := __words_in(p)
	assert_string_contains(lifted, "Open Obstruction")
	assert_string_contains(lifted, "[unknown to you]")
	assert_true(lifted.to_lower().contains("in truth (dev mode)"), "under a heading of its own")
	await __switch(false)
	assert_eq(__words_in(p), before)


func test_the_dossier_says_what_a_person_keeps_to_himself() -> void:
	var c: ConversationScene = load("res://scenes/screens/conversation.tscn").instantiate()
	add_child_autofree(c)
	c.start([ConversationBeats.OfSummary.new()], TickReport.new())
	await wait_process_frames(2)
	c.dossier.show_speaker(QUEEN, "x")
	assert_eq(c.get_node("%TiesFactions").get_child_count(), 0)
	DevMode.on = true
	c.dossier.show_speaker(QUEEN, "x")
	var box := c.get_node("%TiesFactions")
	assert_string_contains((box.get_child(0) as Label).text, "loyalty")
	assert_string_contains((box.get_child(1) as Button).text, "The Duke's party")


func test_a_storys_column_has_the_truth_in_it_only_then() -> void:
	var column := STORY.instantiate() as ChronicleStory
	add_child_autofree(column)
	var data := session.kernel.data
	var s := session.kernel.state
	assert_eq(Chronicle.stories(data, s).filter(func(one: Chronicle.Story) -> bool: return one.arc == PARTY).size(), 0)
	DevMode.on = true
	var story: Chronicle.Story = Chronicle.stories(data, s).filter(func(one: Chronicle.Story) -> bool: return one.arc == PARTY)[0]
	column.fill(data, s, story)
	assert_string_contains(__words_in(column), "Not opened yet")
	assert_string_contains(__words_in(column), "Open Obstruction")
	assert_false((column.get_node("%Since") as Label).visible)
	story.truth.clear()
	column.fill(data, s, story)
	assert_false((column.get_node("%Truth") as Label).visible)
