class_name Learnings
extends RefCounted
## What the king has his realm learn (GAME_RULES.md, "Development axes"): at each tier a score of the
## player's realm stands on he may choose one of its things (data/realm/learning.csv, the order
## REALM_LEARN), and the others of that tier are closed for good. The choosing is here; what is mastered
## says Learning.mastered, and what it brings DevelopmentSystem, together with the tiers' own.

const ORDER := "REALM_LEARN"
## The story flag of a thing mastered: this and its code.
const FLAG := "learned_"
## The story flag of a choice the king has been told of: this, its axis and its tier.
const TOLD := "learning_told_"


## What may be chosen today, its gold aside, in the table's order.
static func choices(repo: DataRepository, state: GameState) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for code in repo.learnings:
		if Msg.is_ok(refusal(repo, state, code)):
			out.append(repo.learnings[code])
	return out


## How many choices wait for the king: the tiers he stands on and has not chosen at.
static func waiting(repo: DataRepository, state: GameState) -> int:
	var tiers := {}
	for rule in choices(repo, state):
		tiers[Learning.key_of(rule.axis, rule.tier)] = true
	return tiers.size()


## What the king chose at one tier of `axis`, or null.
static func chosen(state: GameState, axis: String, tier: int) -> Learning:
	return state.learning.get(Learning.key_of(axis, tier))


## The things of one tier of `axis`, in the table's order.
static func at_tier(repo: DataRepository, axis: String, tier: int) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for code in repo.learnings:
		if repo.learnings[code].axis == axis and repo.learnings[code].tier == tier:
			out.append(repo.learnings[code])
	return out


## What `code`, once mastered, brings on `channel`.
static func worth(repo: DataRepository, code: String, channel: String) -> float:
	var sum := 0.0
	for row in repo.learning_effects:
		if row.code == code and row.channel == channel:
			sum += row.worth(repo)
	return sum


## Why `code` cannot be chosen today, or Msg.ok(); its gold is the order's to ask.
static func refusal(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	if not repo.learnings.has(code):
		return Msg.make("order.refused.learning_unknown")
	var rule := repo.learnings[code]
	var made := chosen(state, rule.axis, rule.tier)
	if made != null:
		return Msg.make("order.refused.learning_chosen", {"thing": repo.learnings[made.code].named() \
			if repo.learnings.has(made.code) else made.code})
	if DevelopmentSystem.tier(state, repo.resolve_realm("player_realm"), rule.axis) < rule.tier:
		return Msg.make("order.refused.learning_tier", {"dev_axis": rule.axis, "score": score_for(repo, rule.axis, rule.tier)})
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
		var made := state.learning[key]
		if made.ready_day() == state.absolute_day() and repo.learnings.has(made.code):
			EventState.edit_of(state).raise_flag(FLAG + made.code)
			out.append(repo.learnings[made.code])
	return out


## The choices that stand open and that the king has not been told of, one thing of each tier for all of
## them; from now on he has. Told once, even if the score falls and comes back.
static func newly_open(repo: DataRepository, state: GameState) -> Array[LearningRule]:
	var out: Array[LearningRule] = []
	for rule in choices(repo, state):
		var flag := "%s%s_%d" % [TOLD, rule.axis, rule.tier]
		if not flag in state.event_state.flags:
			EventState.edit_of(state).raise_flag(flag)
			out.append(rule)
	return out


## The score `axis` must come to for its `tier`.
static func score_for(repo: DataRepository, axis: String, tier: int) -> int:
	for step in repo.development_axes:
		if step.axis == axis and step.tier == tier:
			return step.min_score
	return DevelopmentSystem.SCORE_MAX
