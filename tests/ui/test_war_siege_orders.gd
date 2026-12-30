extends SessionTest
const CrownSiege := preload("res://tests/crown_siege.gd")
## The siege's block on the docked folio (WarSiegeOrders): shown for a unit before an enemy town, its
## figures sent as the men's division, a figure set but not sent kept while the days go by.

var siege: CrownSiege
var panel: WarFolioPanel


func before_each() -> void:
	siege = CrownSiege.new("walls", session.kernel.data)
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	session.run(&"adopt_state", [siege.state])
	panel = load("res://scenes/war_room/war_folio.tscn").instantiate()
	panel.size = Vector2(1000, 640)
	add_child_autofree(panel)


func _block() -> WarSiegeOrders:
	return panel.get_node("%SiegeOrders") as WarSiegeOrders


func _spin(tactic: String) -> SpinBox:
	for row in _block().get_node("%Works").get_children():
		if row.get_meta("tactic", "") == tactic:
			return row.get_node("Men") as SpinBox
	return null


func test_the_block_stands_only_for_a_unit_of_the_siege() -> void:
	panel.open_for(siege.near)
	assert_true(_block().visible)
	assert_string_contains((_block().get_node("%SiegeTitle") as Label).text, siege.repo.burg_label(siege.town))
	assert_true((_block().get_node("%Storm") as Button).disabled, "no way in yet")
	var other: String = siege.state.regiments.keys().filter(func(code: String) -> bool: return not code in [siege.near, siege.far])[0]
	panel.open_for(other)
	assert_false(_block().visible)


## The siege and its guns lead to THE BOOKS.
func test_its_names_have_entries() -> void:
	panel.open_for(siege.near)
	assert_eq(BookTerm.entry_of(_block().get_node("%SiegeTitle") as Label), "siege")
	assert_eq(BookTerm.entry_of(_spin("bombard").get_parent().get_node("Work") as Label), "artillery")
	assert_eq(BookTerm.entry_of(_spin("ladders").get_parent().get_node("Work") as Label), "")


## Each way to the siege's page asks for it by its town: the town's card, a besieger's and the camp's letter.
func test_the_cards_and_the_letter_lead_to_the_siege() -> void:
	var card: MapDetailPanel = load("res://scenes/panels/map_detail_panel.tscn").instantiate()
	add_child_autofree(card)
	watch_signals(card)
	for shown: FactCard in [MapCards.burg_card(siege.repo, session.kernel.state, siege.town), MapRegiments.army_card(siege.repo, siege.near, session.kernel.state)]:
		card.show_card(shown)
		var button := card.get_node("Col/DetailSiege") as Button
		assert_true(button.visible)
		button.pressed.emit()
		assert_signal_emitted_with_parameters(card, "siege_requested", [siege.town])
	card.show_card(MapCards.burg_card(siege.repo, session.kernel.state, siege.repo.burgs.keys().filter(func(t: String) -> bool: return t != siege.town)[0]))
	assert_false((card.get_node("Col/DetailSiege") as Button).visible, "no other town has one")
	card.show_card(MapCards.burg_card(siege.repo, session.kernel.state, siege.town))
	card.show_list("A list", [])
	assert_false((card.get_node("Col/DetailSiege") as Button).visible, "nor has a list")
	var board: MissiveScreen = load("res://scenes/screens/missive_screen.tscn").instantiate()
	add_child_autofree(board)
	watch_signals(board)
	var letter: Missive = session.kernel.state.post.missives.filter(func(m: Missive) -> bool: return m.kind == SiegeLetters.KIND)[-1] \
		if session.kernel.state.post.missives.any(func(m: Missive) -> bool: return m.kind == SiegeLetters.KIND) else null
	if letter == null:   # the king is away: the camp's letter still rides
		var id: int = session.fixture(func(s: GameState) -> Variant: return MissiveLog.add(siege.repo, s, Missive.new(SiegeLetters.KIND,
			"credible", s.absolute_day(), MapTargets.on_map(siege.repo, MapTarget.burg(siege.town)), "The camp", [])))
		letter = MissiveLog.find(session.kernel.state, id)
	board.select(letter.id)
	await wait_process_frames(1)
	var way := board.get_node("%OpenSiege") as Button
	assert_true(way.visible)
	way.pressed.emit()
	assert_signal_emitted_with_parameters(board, "siege_requested", [siege.town])


## The order just given goes to the siege's commander, and is there.
func _comes() -> void:
	await wait_process_frames(3)
	session.fixture(func(s: GameState) -> void:
		assert_false(s.post.couriers.is_empty(), "a courier has it")
		while not s.post.couriers.is_empty():
			CourierArrivals.deliver(session.kernel.data, s, s.post.couriers.pop_front()))
	await wait_process_frames(3)


func test_the_figures_are_sent_as_the_division() -> void:
	panel.open_for(siege.near)
	_spin("blockade").value = 300
	_spin("ladders").value = 200
	panel.refresh()
	assert_eq(int(_spin("ladders").value), 200, "kept while it is not sent")
	(_block().get_node("%Divide") as Button).pressed.emit()
	await _comes()
	assert_eq(Siege.at_town(session.kernel.state, siege.town).alloc["ladders"], 200)
	assert_eq(Siege.at_town(session.kernel.state, siege.town).alloc["blockade"], 300)


## `men` of the near unit are wounded, and the record's plan is `plan`, as a day of the siege leaves them.
func _men_fall(men: int, plan: Dictionary) -> void:
	session.fixture(func(s: GameState) -> void:
		var left := men
		for id: String in UnitRoster.cohort_ids_of(s, siege.near):
			var cohort := StateRecord.edit(s.military_cohorts, id) as MilitaryCohort
			var hurt := mini(left, cohort.fit)
			cohort.fit -= hurt
			cohort.wounded += hurt
			left -= hurt
		s.siege.siege_to_write(Siege.of_town(s, siege.town))._set_plan(SiegeTactics.whole(plan)))


func test_fewer_men_leave_the_page_with_the_records_division() -> void:
	panel.open_for(siege.near)
	var blockade := int(_spin("blockade").value)
	assert_eq(blockade, int(_spin("blockade").max_value), "all of them blockade at first")
	_men_fall(150, {"blockade": blockade - 300, "ladders": 100})
	panel.refresh()
	assert_eq(int(_spin("blockade").max_value), blockade - 150, "there are fewer men")
	assert_eq(int(_spin("blockade").value), blockade - 300)
	assert_eq(int(_spin("ladders").value), 100, "laying the page is not the player's hand")


func test_a_figure_the_player_left_alone_follows_the_record() -> void:
	panel.open_for(siege.near)
	var blockade := int(_spin("blockade").value)
	_spin("ladders").value = 50
	_men_fall(150, {"blockade": blockade - 300, "ladders": 100})
	panel.refresh()
	assert_eq(int(_spin("ladders").value), 50, "what the player set is kept")
	assert_eq(int(_spin("blockade").value), blockade - 300, "the rest is as it is now")


func test_too_many_men_cannot_be_sent() -> void:
	panel.open_for(siege.near)
	_spin("ladders").value = 200
	assert_true((_block().get_node("%Divide") as Button).disabled, "all of them blockade already")
	assert_ne((_block().get_node("%SiegeQuote") as Label).text, "")


func test_terms_are_offered_as_the_clauses_stand() -> void:
	panel.open_for(siege.near)
	assert_false((_block().get_node("%Terms") as Control).visible, "the men's work first")
	(_block().get_node("%OpenTerms") as Button).pressed.emit()
	assert_true((_block().get_node("%Terms") as Control).visible)
	assert_false((_block().get_node("%Works") as Control).visible, "one in place of the other")
	var garrison := _block().get_node("%Terms").get_node("%Garrison") as OptionButton
	assert_eq(garrison.item_count, SiegeOffer.GARRISON.size())
	garrison.select(SiegeOffer.GARRISON.find(SiegeOffer.UNARMED))
	garrison.item_selected.emit(garrison.selected)
	panel.refresh()
	assert_eq(garrison.get_selected_metadata(), SiegeOffer.UNARMED, "kept while it is not sent")
	var offer := _block().get_node("%Terms").get_node("%OfferTerms") as Button
	assert_false(offer.disabled, offer.tooltip_text)
	offer.pressed.emit()
	await _comes()
	assert_eq(Siege.at_town(session.kernel.state, siege.town).terms.garrison, SiegeOffer.UNARMED)
