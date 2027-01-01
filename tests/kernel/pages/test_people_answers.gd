extends GutTest
## `kernel.people` (PeopleAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what a view asks about the
## people at court is what the kernel's rules hold of them.

const SuiteData := preload("res://tests/suite_data.gd")
const ANSEL := "char_player_ansel_harrow"
const PARTY := "half_brother"

var data: DataRepository
var state: GameState
var people: PeopleAnswers


func before_each() -> void:
	data = SuiteData.repo()
	people = PeopleAnswers.new(data, func() -> GameState: return state)


## A reign's first day; the king elsewhere, with things said and heard; and a court that some have left.
func __situations() -> Dictionary[String, GameState]:
	var out: Dictionary[String, GameState] = {}
	out["first day"] = SuiteData.campaign(data, 42)
	var talked := SuiteData.campaign(data, 7)
	for place: String in LocationSystem.reachable(data, talked):
		if place != talked.people.current_location and not LocationSystem.occupants(data, talked, place).is_empty():
			talked.people.current_location = place
			break
	CourtSpeech.hear(data, talked, "you", "The granary must be filled.", talked.people.characters.keys())
	out["elsewhere"] = talked
	var left := SuiteData.campaign(data, 42)
	for seat: String in ["chancellor", "steward"]:
		EventEffects.apply("leave_court:%s:gone" % left.people.council[seat], left, data)
	out["empty chairs"] = left
	return out


func test_who_is_where_and_who_hears() -> void:
	var situations := __situations()
	for name in situations:
		state = situations[name]
		assert_eq(people.present(), LocationSystem.occupants(data, state, state.people.current_location), name)
		assert_gt(people.present().size(), 0, name)
		assert_eq(people.reachable(), LocationSystem.reachable(data, state), name)
		for place in people.reachable():
			assert_eq(people.present(place), LocationSystem.occupants(data, state, place), "%s, %s" % [name, place])
		assert_eq(people.listeners([]), people.present(), "%s: everybody there" % name)
		var one := [people.present()[0]]
		assert_eq(people.listeners(one), one, "%s: those the king chose" % name)
		for text: String in ["How is my army?", "What is in the treasury?", "zzzz"]:
			assert_eq(people.speaker_for(text, "", people.present()),
				CourtSpeech.speaker_for(data, state, text, "", people.present()), "%s: %s" % [name, text])
		var named: Array[String] = [people.present()[0]]
		assert_true(people.addressed_absent(named, []), name)
		assert_false(people.addressed_absent(named, named), name)


## What a role brings to the model: every person's ties, memory and knowledge, word for word.
func test_what_each_person_carries() -> void:
	var situations := __situations()
	var said := {"ties": 0, "memory": 0, "knowledge": 0}
	for name in situations:
		state = situations[name]
		for id: String in state.people.characters:
			assert_eq(people.ties_of(id), RelationshipGraph.ties_for(state, id), "%s, %s" % [name, id])
			assert_eq(people.memory_of(id), AgentMemory.describe_for(state, id), "%s, %s" % [name, id])
			assert_eq(people.knowledge_of(id), KnowledgeBase.describe_for(data, state, id), "%s, %s" % [name, id])
			said["ties"] += people.ties_of(id).size()
			said["memory"] += people.memory_of(id).length()
			said["knowledge"] += people.knowledge_of(id).length()
	for kind: String in said:
		assert_gt(int(said[kind]), 0, "somebody has %s" % kind)


## The persona sheet holds those three under their heads, and nothing for one who has none.
func test_the_persona_is_made_of_the_answers() -> void:
	state = __situations()["elsewhere"]
	for id: String in state.people.characters:
		var sheet := PromptBuilder.persona_context(id, SuiteData.kernel(data, state))
		var ties := Words.each(NameAnswers._of(data, state), people.ties_of(id))
		var tail := "\nRelationships:\n" + "\n".join(ties) if not ties.is_empty() else ""
		if people.memory_of(id) != "":
			tail += "\nWhat you remember being said:\n" + people.memory_of(id)
		if people.knowledge_of(id) != "":
			tail += "\nWhat you know and believe:\n" + people.knowledge_of(id)
		var opinion := "\nOpinion of the ruler: %d." % (state.people.characters[id] as Character).opinion
		assert_true(sheet.ends_with(opinion + tail), id)


func test_what_it_costs_to_take_one_off_the_court() -> void:
	state = SuiteData.campaign(data, 42)
	FactionSystem.found(data, state, PARTY, "conspiracy", 45, [ANSEL])
	for told: String in ["", "conspiracy"]:
		Faction.edit_of(state, PARTY).told = told
		var price := people.removal_of(ANSEL)
		assert_eq(price.proven, told != "", "proven once the king is told of the faction")
		assert_eq(price.proven, Punishments.is_proven(data, state, ANSEL))
		assert_eq(price.kin, Punishments.kin_of(data, state, ANSEL).size())
		assert_eq(price.cell, Punishments.legitimacy_of(data, state, ANSEL, Punishments.IMPRISON))
		assert_eq(price.exile, Punishments.legitimacy_of(data, state, ANSEL, Punishments.EXILE))


func test_the_inquiry_that_stands() -> void:
	state = SuiteData.campaign(data, 42)
	CrownOrders.of(data, state, ActionRequest.make(Inquiries.ORDER, {}, ANSEL)).carry_out()
	assert_eq(people.inquiry_told(), Inquiries.begun(state))
	assert_eq(String(people.inquiry_told()["params"]["character"]), ANSEL)


func test_who_is_dead() -> void:
	state = SuiteData.campaign(data, 42)
	assert_false(people.is_dead(ANSEL))
	assert_false(people.is_dead("nobody"))
	for id: String in state.people.characters:
		assert_eq(people.is_dead(id), MilitaryIndex.is_dead(state, id), id)


func test_a_person_is_a_copy() -> void:
	state = SuiteData.campaign(data, 42)
	assert_eq(people.everybody(), Array(state.people.characters.keys(), TYPE_STRING, &"", null), "in the reign's order")
	var who := people.person(ANSEL)
	assert_eq(who.to_dict(), state.people.characters[ANSEL].to_dict())
	var before: int = state.people.characters[ANSEL].fingerprint()
	who.change_opinion(-30, "a test's", 1)
	who.hold(true)
	assert_eq(state.people.characters[ANSEL].fingerprint(), before, "what a view does to it does not reach the reign")
	assert_true(people.has(ANSEL))
	assert_false(people.has("nobody"))
	assert_null(people.person("nobody"))


func test_where_the_king_is_and_whom_he_has_looked_into() -> void:
	state = SuiteData.campaign(data, 42)
	assert_eq(people.king_is_at(), state.people.current_location)
	assert_false(people.is_inquired_into(ANSEL))
	CrownOrders.of(data, state, ActionRequest.make(Inquiries.ORDER, {}, ANSEL)).carry_out()
	assert_true(people.is_inquired_into(ANSEL))
	assert_false(people.is_inquired_into("you"))


func test_with_no_reign_there_is_nobody() -> void:
	state = null
	assert_null(people.person(ANSEL))
	assert_false(people.has(ANSEL))
	assert_eq(people.everybody(), [] as Array[String])
	assert_eq(people.king_is_at(), "")
