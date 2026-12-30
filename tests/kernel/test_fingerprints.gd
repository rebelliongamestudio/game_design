extends GutTest
## GameState.fingerprints(), the write seal's view of the state: it covers every
## saved field, and a write inside a held object changes that field's hash.

const SuiteData := preload("res://tests/suite_data.gd")

var state: GameState


func before_each() -> void:
	state = SuiteData.campaign(SuiteData.repo(), 44)


## The fields whose hash `write` changes.
func _changed_by(write: Callable) -> Array:
	var was := state.fingerprints()
	write.call()
	var now := state.fingerprints()
	return now.keys().filter(func(f: String) -> bool: return now[f] != was[f])


static func _fields(o: Object) -> Array:
	return o.get_property_list().filter(func(p: Dictionary) -> bool:
		return p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE).map(func(p: Dictionary) -> String: return p["name"])


static func _other(v: Variant) -> Variant:
	if v is StateRecord:   # a part that may be missing
		return null
	if StateRecord.holds_records(v) and v.is_empty():
		var more: Array = v.duplicate()
		more.append(v.get_typed_script().new())
		return more
	if StateRecord.holds_records(v):   # it takes nothing but records: one goes
		var fewer: Variant = v.duplicate()
		fewer.erase(fewer.keys()[0] if fewer is Dictionary else fewer[0])
		return fewer
	match typeof(v):
		TYPE_BOOL: return not v
		TYPE_INT, TYPE_FLOAT: return v + 1
		TYPE_STRING: return v + "x"
		TYPE_ARRAY: return v.slice(1) if v.is_typed() else v + ["x"]
		TYPE_DICTIONARY: return v.merged({"x": 1})
	return null


static func _holds_object(v: Variant) -> bool:
	if v is Object:
		return true
	if v is Dictionary:
		return v.keys().any(_holds_object) or v.values().any(_holds_object)
	return v is Array and v.any(_holds_object)


func test_every_saved_field_is_covered() -> void:
	var covered := state.fingerprints()
	for field: String in state.to_dict():
		if field == "metrics":   # RealmData saves its figures together
			assert_true(RealmData.FIGURES.all(func(name: String) -> bool: return covered.has(name)), field)
		elif field != "version":
			assert_true(covered.has(field), field)


func test_reading_twice_gives_the_same_hashes() -> void:
	assert_eq(_changed_by(func() -> void: state.to_dict()), [])


## An object in any other field would hash by its identity, and a write inside it would not show.
func test_a_field_that_holds_objects_is_a_known_one() -> void:
	for field: String in _fields(state):
		if not field in GameState.UNSAVED and _holds_object(state.get(field)):
			assert_true(field in GameState.RECORDS or field in GameState.OBJECTS or state.get(field) in state.subjects(), field)


func test_a_write_to_any_field_of_a_held_object_shows() -> void:
	_assert_every_write_shows("characters", state.people.characters.values()[-1])
	for table: String in ["military_cohorts", "military_rosters"]:
		var held: Dictionary = state.force.get(table)
		if table in SuiteData.SHARED_RECORDS:
			StateRecord.edit(held, held.keys()[-1])
		_assert_every_write_shows(table, held.values()[-1])


func test_a_write_to_any_field_of_a_tie_shows() -> void:
	_assert_every_write_shows("relationships", state.people.relationships[-1])


func test_a_write_to_any_field_of_the_war_plans_shows() -> void:
	var plans := WarPlans.edit_of(state)
	var piece := WarPlans.Piece.new()
	var stroke := WarPlans.Stroke.new()
	stroke.pts = [Vector2i(1, 2), Vector2i(3, 4)]
	plans.pieces["p1"] = piece
	plans.strokes["s2"] = stroke
	_assert_every_write_shows("war_plans", piece)
	assert_eq(_changed_by(func() -> void: stroke.pts[0] = Vector2i(5, 6)), ["war_plans"], "one point moved")
	_assert_every_write_shows("war_plans", stroke)
	_assert_every_write_shows("war_plans", plans)   # last: it empties the two tables


func test_a_write_to_any_field_of_a_draft_shows() -> void:
	var draft := WarDraft.new()
	draft.hold = WarDraft.Hold.new()
	draft.waypoints_m = [Vector2i(1, 2)]
	state.orders.pencil("r1", draft)
	_assert_every_write_shows("war_drafts", draft.hold)
	_assert_every_write_shows("war_drafts", draft)


## Writes every saved field of `held`, one at a time: each shows in the hash of `field_of_state` alone.
func _assert_every_write_shows(field_of_state: String, held: Object) -> void:
	for field: String in _fields(held):
		if field in ["revision", "__shared", "__plan_kept", "__read", "__is_read"] and held is StateRecord:   # not saved
			continue
		var changed := _changed_by(func() -> void: held.set(field, _other(held.get(field))))
		assert_eq(changed, [field_of_state], "%s: %s" % [field_of_state, field])


func test_a_draw_shows() -> void:
	assert_eq(_changed_by(func() -> void: state.rng.randf()), ["rng"])


func test_a_nested_write_shows() -> void:
	state.realm.skims_of("char_steward").by_flow.assign({"tax": 1})
	assert_eq(_changed_by(func() -> void: state.realm.skims_of("char_steward").by_flow["tax"] = 2), ["skims"])


# --- What a class saves by hand (StateRecord._by_hand) --------------------------------------------

func test_a_write_inside_a_letter_s_order_or_subject_shows() -> void:
	var offer := OrderOffer.make("GOODS_BUY", {"pool": "civil", "gold": 500}, Msg.make("court.effect"))
	var letter := Missive.new("test", "", 1, MapTarget.burg("a_town"), "", [], [offer])
	state.post.missives.append(letter)
	_assert_shows("missives", {
		"an order's params": func() -> void: offer.request.params["gold"] = 501,
		"an order's code": func() -> void: offer.request.action_code = "GOODS_SELL",
		"an order's target": func() -> void: offer.request.target = "x",
		"an order's words": func() -> void: offer.label["key"] = "court.effect_reason",
		"the subject's code": func() -> void: letter.subject.code = "b_town",
		"the subject's place": func() -> void: letter.subject.at = Vector2i(5, 6)})


func test_a_write_inside_the_month_report_shows() -> void:
	var report := TickReport.new()
	var asked := ActionRequest.make("GOODS_BUY", {"pool": "civil", "gold": 500})
	var suggestion := {"seat": "steward", "request": asked, "pitch_key": "a", "tradeoff": "b", "source": "concern"}
	var reckoning := Claim.Reckoning.new()
	reckoning.claim = Claim.new()
	report.suggestions = [suggestion]
	report.claim_resolutions = [reckoning]
	state.month_report = report
	_assert_shows("month_report", {
		"a suggestion's order": func() -> void: asked.params["gold"] = 501,
		"its seat": func() -> void: suggestion["seat"] = "marshal",
		"its pitch": func() -> void: suggestion["pitch_key"] = "c",
		"its price": func() -> void: suggestion["tradeoff"] = "d",
		"where it came from": func() -> void: suggestion["source"] = "standing",
		"a claim": func() -> void: reckoning.claim.belief = 7.0,
		"what the trust moved by": func() -> void: reckoning.trust_delta = -3.0,
		"the fact a lie became": func() -> void: reckoning.betrayal = "x"})


## A number saved as a whole one or as a fraction is another save.
func test_whether_a_change_is_counted_in_whole_ones_shows() -> void:
	var entry := Change.Entry.new(1, 2.0, "why", false)
	var note := Effect.Note.new("army", "he rides")
	var outcome := OrderOutcome.new("TAX_SET")
	outcome.effects = [note]
	state.realm.world_log.append(entry)
	state.orders.file(outcome)
	_assert_shows("world_log", {"an entry": func() -> void: entry.whole = true})
	_assert_shows("recent_outcomes", {"a note": func() -> void: note.whole = true})


## The land's hashes are of what its save says, the names of what moved: a place that lies elsewhere shows as that.
func test_a_move_in_the_land_shows() -> void:
	var land := state.land
	var codes := land.map.province_ids.keys()
	var from := codes.filter(func(code: String) -> bool: return not land.manors_of(code).is_empty())
	_assert_shows("manor_province", {
		"a manor": func() -> void: land.join([land.manors_of(from[0])[0]], from[1]),
		"another back": func() -> void: land.join([land.joined().keys()[0]], land.map.begins.province_of(land.joined().keys()[0]))})
	var other := land.realms_with_land().filter(func(realm: String) -> bool: return realm != land.realm_of(from[0]))
	_assert_shows("province_owner", {"a province": func() -> void: land.move_province(from[0], other[0])})
	_assert_shows("province_rural", {"its people": func() -> void: land.set_people(from[0], "rural_population", 1)})
	_assert_shows("province_urban", {"its people": func() -> void: land.set_people(from[0], "urban_population", 1)})


## A new field kept by hand needs a test above: nothing else sees that its insides are hashed.
func test_the_fields_kept_by_hand_are_known_ones() -> void:
	var known: Array[String] = ["whole", "subject", "orders", "suggestions", "claim_resolutions",
		"request",   # Effect.Ordered's: no save holds it
		"written", "rest_is_shared",   # SubjectData's: what a copy goes by, no save holds it (test_subject_data.gd)
		"hazards_revision",   # CountryData's: a change key, no save holds it (test_country_data.gd)
		"by_person", "indexed"]   # ForceData's: an index of its cohorts, in no save (test_military_index.gd)
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if String(c["path"]).begins_with("res://scripts/kernel/"):
			var script: Script = load(c["path"])
			for held: Variant in [script] + script.get_script_constant_map().values():
				if held is GDScript and not (held as Script).is_abstract() and (held as Script).get_instance_base_type() == &"RefCounted" \
						and (held as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "_by_hand"):
					var one: Object = (held as GDScript).new()
					if one is Place or one is Land:   # test_a_move_in_the_land_shows
						continue
					for field: String in one._by_hand():
						assert_has(known, field, "%s %s" % [c["class"], field])


## Each of `writes` shows in the hash of `field_of_state`, and in no other.
func _assert_shows(field_of_state: String, writes: Dictionary) -> void:
	for what: String in writes:
		assert_eq(_changed_by(writes[what]), [field_of_state], what)
