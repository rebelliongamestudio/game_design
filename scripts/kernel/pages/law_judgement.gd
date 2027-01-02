class_name LawJudgement
extends RefCounted
## What the council thinks of a decree: foretold before the king gives it, and the one who minds most once he
## has. The opinions themselves are the order's own (OpinionDrift, DevelopmentSystem, the law's cost_ops).

const __TROUBLE := "outcome.decree.cost"


## Who speaks against a decree, and why.
class Objection:
	extends RefCounted
	var speaker := ""   ## the person's id
	var points := 0     ## by how much his opinion of the king fell
	var why := ""       ## what he minds: an axis and the side of it he stands on ("orthodoxy_more"), a development axis ("dev_chivalry"), or "trouble": the work it makes


## What a decree of `law` to `value` would move in the council, as an outcome of the order: `work` is a copy
## of the state, and is written. Who proposed it this month is not moved against the king by it, as when the order is given.
static func _foretell(repo: DataRepository, work: GameState, law: String, value: String) -> OrderOutcome:
	var out := OrderOutcome.new(CourierOrder.Decree.ACTION)
	var was := LawSystem.decreed(repo, work, law)
	if was == value:
		return out
	var rule := LawRule.def(repo, law)
	var adviser := SuggestionGenerator.adviser(work, ActionRequest.make(out.action_code, {"law": law, "value": value}))
	out.effects = EventEffects.apply(rule.cost_ops, work, repo, Msg.make(__TROUBLE, {"law": law}), rule.line_of("cost_ops"), adviser)
	var row := OpinionDrift.row_for(repo, out.action_code, LawDecrees.judged_params(repo, law, was, value))
	if row != null:
		out.drift = OpinionDrift.apply(repo, work, row.leaning, repo.action_named(out.action_code), row.monthly, adviser)
	out.drift.append_array(OpinionDrift.decree_opinions(repo, work, law, value, adviser))
	return out


## Whom a decree moved, the one who minds most first and the one it pleases most last.
static func in_order(outcome: OrderOutcome) -> Array[String]:
	var sums := outcome.judged()
	var out: Array[String] = []
	for id in sums:
		if not is_zero_approx(sums[id]):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return sums[a] < sums[b] or (sums[a] == sums[b] and a < b))
	return out


## Who at the table minds the decree that was given most, null where nobody does.
static func _objection(state: GameState, outcome: OrderOutcome) -> Objection:
	if not outcome.ok:
		return null
	var sums := outcome.judged()
	for id in in_order(outcome):
		if sums[id] >= 0.0:
			return null
		if not id in state.people.council.values():
			continue
		var out := Objection.new()
		out.speaker = id
		out.points = roundi(-sums[id])
		out.why = __why(state.people.characters[id], outcome.opinions().filter(func(line: Change.OfOpinion) -> bool: return line.character_id == id))
		return out
	return null


## What weighs most with him of the lines that moved him.
static func __why(who: Character, lines: Array[Change.OfOpinion]) -> String:
	var most := lines[0]
	for line in lines:
		if line.delta < most.delta:
			most = line
	var said: Dictionary = most.reason["params"] if most.reason is Dictionary else {}
	if said.has("dev_axis"):
		return LawEffect.DEV_PREFIX + String(said["dev_axis"])
	if said.has("axis"):
		var axis := String(said["axis"])
		return axis + ("_more" if float(who.ideology.get(axis, 0)) > 0.0 else "_less")
	return "trouble"
