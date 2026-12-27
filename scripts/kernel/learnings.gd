class_name Learnings
extends RefCounted
## What the king has his realm learn (GAME_RULES.md, "Development axes"): at each tier a score of the
## player's realm stands on he may choose one of its things (data/realm/learning.csv, the order
## REALM_LEARN), and the others of that tier are closed for good. The choosing is here; what is mastered
## says Learning.mastered, and what it brings DevelopmentSystem, together with the tiers' own.

const ORDER := "REALM_LEARN"
## The story flag of a thing mastered: this and its code.
const FLAG := "learned_"


## What may be chosen today, its gold aside, in the table's order.
static func choices(repo: DataRepository, state: GameState) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for code in repo.learnings:
		if Msg.is_ok(refusal(repo, state, code)):
			out.append(repo.learnings[code])
	return out


## Why `code` cannot be chosen today, or Msg.ok(); its gold is the order's to ask.
static func refusal(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	if not repo.learnings.has(code):
		return Msg.make("order.refused.learning_unknown")
	var rule := repo.learnings[code]
	var chosen: Learning = state.learning.get(Learning.key_of(rule.axis, rule.tier))
	if chosen != null:
		return Msg.make("order.refused.learning_chosen", {"thing": repo.learnings[chosen.code].named() \
			if repo.learnings.has(chosen.code) else chosen.code})
	if DevelopmentSystem.tier(state, repo.resolve_realm("player_realm"), rule.axis) < rule.tier:
		return Msg.make("order.refused.learning_tier", {"dev_axis": rule.axis, "score": __score_of(repo, rule)})
	return Msg.ok()


## The realm begins to learn `code`, which refusal() lets be chosen, and leans away from the other axis.
## Returns the line of that score, null when it did not move.
static func begin(repo: DataRepository, state: GameState, code: String) -> Change.Entry:
	var rule := repo.learnings[code]
	state.learning[Learning.key_of(rule.axis, rule.tier)] = Learning.new(code, state.absolute_day(), rule.days)
	return DevelopmentSystem.move(repo, state, repo.resolve_realm("player_realm"), rule.other_axis(), rule.other_score,
		Msg.make("development.reason.learning_chosen", {"thing": rule.named()}))


## The day's end of learning: what is mastered from today on, each with its story flag raised.
static func settle_day(repo: DataRepository, state: GameState) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for key in state.learning:
		var chosen := state.learning[key]
		if chosen.ready_day() == state.absolute_day() and repo.learnings.has(chosen.code):
			EventState.edit_of(state).raise_flag(FLAG + chosen.code)
			out.append(repo.learnings[chosen.code])
	return out


## The score the axis must come to for `rule`'s tier.
static func __score_of(repo: DataRepository, rule: LearningRule) -> int:
	for step in repo.development_axes:
		if step.axis == rule.axis and step.tier == rule.tier:
			return step.min_score
	return DevelopmentSystem.SCORE_MAX
