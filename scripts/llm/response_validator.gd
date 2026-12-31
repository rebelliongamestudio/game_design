class_name ResponseValidator
extends RefCounted
## Reads the model's reply to a typed order into a CourtAnswer and to a council debate into
## DebateLines, and lets in only what a rule allows (root CLAUDE.md, invariant 1).

const TONES := ["respectful", "neutral", "curt", "flattering", "threatening", "dismissive"]


## The two-part order reply. Malformed JSON or an unknown action fails the whole
## reply; an impact the court may not have is left out of it. The flat shape
## (actions at the top level) is read too, so older canned replies keep working.
static func parse_order(json_text: String, data: DataRepository, realm: RealmAnswers) -> CourtAnswer:
	var parsed: Variant = JSON.parse_string(json_text)
	if not parsed is Dictionary:
		return __unread("not valid JSON")
	var impacts: Variant = parsed.get("impacts", parsed)
	if not impacts is Dictionary:
		return __unread("impacts must be an object")
	var answer := CourtAnswer.new()
	var why := __read_actions(answer, impacts.get("actions", []), data)
	if why == "":
		why = __read_reaction(answer, impacts.get("court_reaction", null), data)
	if why != "":
		return __unread(why)
	answer.narrative = String(parsed.get("narrative", "")).strip_edges().left(int(data.bal("order_narrative_max_chars")))
	var world: Variant = impacts.get("world", [])
	if world is Array:
		for imp: Variant in world:
			var impact := __impact_of(imp, data, realm)
			if impact != null:
				answer.world.append(impact)
	# An empty reply (no words, no actions, no impacts) is not an error: the
	# screens fall back to "So noted."
	return answer


## A reply no rule can use: the player is told that it was not read, the log what was wrong with it.
static func __unread(what: String) -> CourtAnswer:
	print("The model's reply to a typed order was refused: ", what)
	return CourtAnswer.refused(Msg.make("ui.court.unread"))


## The two speeches of a council debate; null unless both are there. Whatever else the reply
## holds is not read.
static func parse_debate(json_text: String, data: DataRepository) -> DebateLines:
	var parsed: Variant = JSON.parse_string(json_text)
	if not parsed is Dictionary or not parsed.get("favours") is String or not parsed.get("opposes") is String:
		return null
	var cap := int(data.bal("order_narrative_max_chars"))
	var lines := DebateLines.new()
	lines.favours = String(parsed["favours"]).strip_edges().left(cap)
	lines.opposes = String(parsed["opposes"]).strip_edges().left(cap)
	return lines if lines.favours != "" and lines.opposes != "" else null


## One proposed world delta, clamped to its cap; null when the court may not have
## it. It needs a reason, a number, a schema row the model may move (llm_cap > 0,
## not an enum), and a field of the player's own realm. A delta on a goods field
## is told in carts and read here, before the clamp, into whole units.
static func __impact_of(imp: Variant, data: DataRepository, realm: RealmAnswers) -> CourtAnswer.Impact:
	if not imp is Dictionary:
		return null
	var path := String(imp.get("path", ""))
	var reason := String(imp.get("reason", "")).strip_edges()
	var delta: Variant = imp.get("delta", null)
	if reason == "" or not (delta is float or delta is int):
		return null
	var row := WorldField.schema_for(data, path)
	if row == null or row.type == "enum":
		return null
	var cap := WorldField.llm_cap_of(data, path)
	if cap <= 0.0 or not realm.is_own_field(path):
		return null
	var asked := float(delta)
	var pool := GoodsFigure.pool_of_path(path)
	if pool != "":
		asked = roundf(asked * GoodsFigure.units_a_cart(pool, data))
	return CourtAnswer.Impact.new(path, clampf(asked, -cap, cap), reason)


## Fills in the answer's actions; "", or why the reply is refused.
static func __read_actions(answer: CourtAnswer, raw: Variant, data: DataRepository) -> String:
	if not raw is Array:
		return "actions must be a list"
	for entry: Variant in raw:
		if not entry is Dictionary or not entry.get("action_code") is String:
			return "malformed action entry"
		var code: String = entry["action_code"]
		var params: Variant = entry.get("params", {})
		if not params is Dictionary:
			return "params must be an object"
		if not entry.get("target", "") is String:
			return "target must be a string"
		if code != "EVENT_CHOICE" and not data.actions.has(code):
			return "unknown action: " + code
		answer.actions.append(ActionRequest.make(code, params, String(entry.get("target", ""))))
	return ""


## Fills in how the ruler spoke, to whom and what he promised; "", or why the reply is refused.
static func __read_reaction(answer: CourtAnswer, raw: Variant, data: DataRepository) -> String:
	if raw == null:
		return ""
	if not raw is Dictionary:
		return "court_reaction must be an object"
	answer.tone = String(raw.get("tone", "neutral"))
	if not answer.tone in TONES:
		return "invalid tone: " + answer.tone
	var addressed: Variant = raw.get("addressed", null)
	if addressed != null:
		if not addressed is Array:
			return "addressed must be a list"
		for id: Variant in addressed:
			answer.addressed.append(String(id))
	var promises: Variant = raw.get("promises", null)
	if promises != null:
		if not promises is Array:
			return "promises must be a list"
		for p: Variant in promises:
			if p is Dictionary and p.has("character_id") and p.has("promise_code"):
				var code := String(p["promise_code"])
				if not data.actions.has(code):
					return "unknown promise action: " + code
				answer.promises.append(CourtAnswer.Promise.new(String(p["character_id"]), code, int(p.get("tick_due", 0))))
	return ""
