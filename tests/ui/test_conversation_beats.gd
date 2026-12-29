extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository

func before_each() -> void:
	data = SuiteData.repo()

## What a beat says (messages, or a list of them) as the stage words it.
func _said(what: Variant, state: GameState) -> String:
	return " ".join(Words.each(data, state, what if what is Array else [what]))

## The first beat of minister `id`, null when they have none.
func _beat_of(id: String, beats: Array[ConversationBeats.Beat]) -> ConversationBeats.OfMinister:
	for b in beats:
		if b is ConversationBeats.OfMinister and b.portrait_id == id:
			return b
	return null

func test_minister_beats_group_concern_with_pitch() -> void:
	var s := SuiteData.campaign(data, 42)
	var engine := TickEngine.new(data)
	var r := engine.advance(s)
	# The month's settlement fills the civil pool, so
	# the stores are emptied after it and the concerns rescanned; what this
	# test is about is the steward speaking to a low pool.
	s.metrics["grain"] = 10.0
	s.tick = 2   # the first month leaves the stores to the thin ledger (PROLOGUE_ACTS.md §3.8)
	r.concerns = ConcernScanner.scan(s, data)
	r.suggestions = engine.suggestions.generate(s, r.concerns)
	if s.pending_event != null:
		engine.events.apply_choice(s.pending_event.choices[0].choice_id, s)
		r.event = null
	var beats := ConversationBeats.build(r, s, data, SuiteData.court(data, s))
	assert_gt(beats.size(), 1)
	var steward_beat := _beat_of("char_steward", beats)
	assert_not_null(steward_beat, "steward speaks about grain")
	assert_string_contains(_said(steward_beat.text, s), "Grain")
	assert_gt(steward_beat.suggestions.size(), 0)
	# no numeric metric values spoken beyond the template's own {value} fills:
	assert_true(beats[-1] is ConversationBeats.OfSummary)

## A standing-menu suggestion raises no topic, so it
## neither speaks a pitch line nor renders a reply option in conversation —
## the court screen's order bar is its home.
func test_standing_suggestions_stay_off_the_conversation_stage() -> void:
	var s := SuiteData.campaign(data, 42)
	var r := TickReport.new()
	r.tick = 1
	r.suggestions = [{"seat": "marshal", "request": ActionRequest.make("LEVY_RAISE"),
		"pitch_key": "raise_levies", "tradeoff": "Gold and grumbling.",
		"source": "standing"}]
	var beats := ConversationBeats.build(r, s, data, SuiteData.court(data, s))
	for b in beats:
		if b is ConversationBeats.OfMinister:
			assert_eq((b as ConversationBeats.OfMinister).suggestions.size(), 0,
				"no beat may carry a standing suggestion as a reply option")
	# The same suggestion tagged as concern-driven does reach the stage.
	r.suggestions[0]["source"] = "concern"
	assert_eq(_beat_of("char_marshal", ConversationBeats.build(r, s, data, SuiteData.court(data, s))).suggestions.size(), 1, "a concern-driven suggestion renders on its minister's beat")

func test_event_beat_first_when_pending() -> void:
	var s := SuiteData.campaign(data, 42)
	var engine := TickEngine.new(data)
	var r := engine.advance(s)
	engine.events._fire("ev_01", s)
	r.event = s.pending_event
	var beats := ConversationBeats.build(r, s, data, SuiteData.court(data, s))
	assert_true(beats[0] is ConversationBeats.OfEvent)

## The summary beat carries no "text" at
## build time - it's computed at display time by ConversationBeats.summary_lines
## so a quick-reply/free-text order taken later in the SAME conversation can
## still be reflected. This test covers the "last tick's already-decided
## outcomes" half of that (report.outcomes -> council_summary_open + one
## council_summary_decision per outcome); the "resolved this session" half
## (state.recent_outcomes -> council_summary_now) is covered in
## tests/ui/test_conversation_scene.gd, since it needs a live quick-reply.
func test_summary_reflects_outcomes_without_numbers() -> void:
	var s := SuiteData.campaign(data, 42)
	var engine := TickEngine.new(data)
	engine.advance(s)
	engine.actions.execute(ActionRequest.make("LEVY_RAISE"), s)
	var r2 := engine.advance(s)
	if s.pending_event != null:
		r2.event = null
	var beats := ConversationBeats.build(r2, s, data, SuiteData.court(data, s))
	assert_true(beats[-1] is ConversationBeats.OfSummary)
	var summary := _said(ConversationBeats.summary_lines(r2, s, data, SuiteData.court(data, s)), s)
	assert_string_contains(summary, "Train the standing army")
	for ch in ["0","1","2","3","4","5","6","7","8","9"]:
		assert_false(ch in summary, "no digits in summary (COUNCIL_SYSTEM.md): " + summary)

## A broken promise (report.promise_events) is narrated: the wronged minister
## gets a minister beat about it, inserted before any concern/pitch beat
## (right after the event beat, if any) - here it lands first outright since
## r.event is cleared and no other minister beat can precede index 0.
func test_broken_promise_becomes_minister_beat_before_concerns() -> void:
	var s := SuiteData.campaign(data, 42)
	var engine := TickEngine.new(data)
	var r := engine.advance(s)
	if s.pending_event != null:
		engine.events.apply_choice(s.pending_event.choices[0].choice_id, s)
		r.event = null
	var broken := RoyalPromise.new("char_marshal", "LEVY_RAISE")
	broken.status = RoyalPromise.BROKEN
	r.promise_events.append(broken)
	var beats := ConversationBeats.build(r, s, data, SuiteData.court(data, s))
	assert_true(beats[0] is ConversationBeats.OfMinister)
	assert_eq(beats[0].portrait_id, "char_marshal")
	assert_gt(_said((beats[0] as ConversationBeats.OfMinister).text, s).length(), 0, "promise beat is spoken")

## The Steward's warning that the pay empties the treasury names the day it
## runs dry, worded from the concern's date.
func test_the_treasury_months_concern_names_the_day_it_runs_dry() -> void:
	var s := SuiteData.campaign(data, 42)
	var r := TickReport.new()
	r.concerns = [{"seat": "steward", "metric": "treasury_months", "told": "treasury_months", "value": 3,
		"day": Calendar.date(5), "severity": 0.5}]
	var text := _said(_beat_of("char_steward", ConversationBeats.build(r, s, data, SuiteData.court(data, s))).text, s)
	assert_string_contains(text, Words.text(data, s, Calendar.date(5)))
	assert_false(text.contains("missing template"), text)


## A word about what the king once did stands behind that minister's matter, in its month alone,
## however often the beat is built again.
func test_a_remark_ends_its_ministers_matter() -> void:
	var s := SuiteData.campaign(data, 42)
	s.tick = 10
	var r := TickReport.new()
	r.tick = 10
	r.concerns = [{"seat": "steward", "metric": "grain", "told": "grain", "value": 10.0, "line": 20.0},
		{"seat": "marshal", "metric": "army_quality", "told": "army_quality", "value": 10.0, "line": 20.0}]
	var remark := Msg.make("council.template.deed_wax_stopped_steward.any.0.text")
	s.tick = 2
	EventEffects.apply("flag:wax_stopped", s, data)
	s.tick = 10
	var said := Change.Entry.of(10, Deeds.standing(data, s)[0].id, "wax_stopped", remark)
	said.source = "char_steward"
	ChangeLog.add(s.remarks, said)
	for again in 2:
		var beats := ConversationBeats.build(r, s, data, SuiteData.court(data, s))
		var lines: Array = _beat_of("char_steward", beats).text
		assert_eq(lines.back(), remark)
		assert_eq(lines.count(remark), 1)
		assert_false(remark in (_beat_of("char_marshal", beats).text as Array))
	r.tick = 11
	assert_false(remark in (_beat_of("char_steward", ConversationBeats.build(r, s, data, SuiteData.court(data, s))).text as Array))
