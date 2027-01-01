class_name Bond
extends RefCounted
## A bond the king has given his council: figures of the realm that must stand past their lines when
## the month of the reckoning opens (Reckoning), whenever the king hears the branch that reads them. The lines are the branch's own
## (data/story/chapter_branches.csv), never a second copy. The page of it is a letter of kind
## `bond` (MissiveLog): while the bond stands the letter carries `bond` {branches, due_tick} and its
## figures are the realm's now, or the reckoning's once its month has come (`facts`); once read, it keeps the figures it was read at.

## A line's name on the page, by its metric.
const __LABELS := {"treasury": "letter.label.bond_treasury", "grain": "letter.label.bond_grain",
	"unrest": "letter.label.bond_unrest", "peasant_contentment": "letter.label.bond_contentment"}
## The same name inside a sentence.
const __NAMES := {"treasury": "outcome.bond.figure.treasury", "grain": "outcome.bond.figure.grain",
	"unrest": "outcome.bond.figure.unrest", "peasant_contentment": "outcome.bond.figure.contentment"}


## The month opens in which the council reads the figures: they are noted as they stand, for a
## king who has yet to answer what comes before the reckoning as for any other. Waiting gains
## nothing after it.
static func open_month(repo: DataRepository, state: GameState) -> void:
	if state.tick != int(repo.bal("bond_month")):
		return
	var noted := EventState.Reckoning.new()
	noted.tick = state.tick
	for metric: String in __LABELS:
		noted.figures[metric] = state.realm.figure(metric)
	state.court.event_state_to_write().reckoning = noted


## Whether this is the month of the reckoning, its figures noted: nothing done now is in them.
static func is_noted(state: GameState) -> bool:
	return state.court.event_state.reckoning != null and state.court.event_state.reckoning.tick == state.tick


## The figures `branch` is decided on: those of the reckoning's month when the bond that stands
## names the branch, {} (the realm's own, now) otherwise.
static func _figures_for(state: GameState, branch: String) -> Dictionary[String, float]:
	var page := _standing(state)
	var noted := state.court.event_state.reckoning
	if noted == null or page == null or not branch in page.bond.branches:
		return {}
	return noted.figures


## Writes the bond down: the page the player keeps, read when one of `branches` is taken.
static func _write(repo: DataRepository, state: GameState, branches: Array) -> void:
	var letter := CouncilLetters._bond(repo, state, [])
	letter.bond = Missive.Terms.new()
	letter.bond.branches.assign(branches)
	letter.bond.due_tick = int(repo.bal("bond_month"))
	MissiveLog.add(repo, state, letter)


## The page of the bond that stands, null when none does.
static func _standing(state: GameState) -> Missive:
	for m in MissiveLog.letters(state):
		if m.bond != null:
			return m
	return null


## The lines `branch` asks of the king as the road stands: those of its first rule that draws any
## and whose other clauses hold. A rule for a king who burned the mills stands before the rest.
static func _lines(repo: DataRepository, state: GameState, branch: String) -> Array[TriggerDsl.MetricLine]:
	for rule: BranchRule in repo.chapter_branches.get(branch, []):
		var drawn: Array[TriggerDsl.MetricLine] = []
		var others := true
		for clause: String in rule.requires.split("&"):
			var line := TriggerDsl.metric_line(clause)
			if line != null:
				drawn.append(line)
			elif not TriggerDsl.evaluate(clause, state, repo):
				others = false
		if others and not drawn.is_empty():
			return drawn
	return []


## What is written on the page of the bond that stands, `terms`: each line with where the realm is
## today, or was in the reckoning's month once that has come, a figure the road no longer asks for, and the day it is read.
static func facts(repo: DataRepository, state: GameState, terms: Missive.Terms) -> Array[Missive.Fact]:
	var out := __figures(repo, state, terms.branches[0])
	out.append(Missive.Said.new("due", Msg.make("letter.label.bond_due"), Calendar.date(terms.due_tick, 1)))
	return out


## `branch` is taken: the bond that stands and names it is read. The page keeps the figures it
## was decided on, and the reply says which lines decided it (a message). `Msg.ok()` when no bond is read.
static func _read(repo: DataRepository, state: GameState, branch: String) -> Dictionary:
	var page := _standing(state)
	if page == null or not branch in page.bond.branches:
		return Msg.ok()
	var figures := _figures_for(state, branch)
	var missed: Array = _lines(repo, state, branch).filter(func(l: TriggerDsl.MetricLine) -> bool: return not l.holds(state, repo, figures))
	var said := Msg.make("outcome.bond.kept") if missed.is_empty() else Msg.make("outcome.bond.broken",
		{"clauses": missed.map(func(l: TriggerDsl.MetricLine) -> Dictionary: return __missed(repo, state, l, figures))})
	var written := __figures(repo, state, branch)
	written.append(Missive.Said.new("verdict", Msg.make("letter.label.bond_verdict"), said))
	# the one page of its kind (missive_keep_bond): it takes the place of the page it settles
	MissiveLog.add(repo, state, CouncilLetters._bond(repo, state, written))
	return said


static func __figures(repo: DataRepository, state: GameState, branch: String) -> Array[Missive.Fact]:
	var asked := _lines(repo, state, branch)
	var figures := _figures_for(state, branch)
	var out: Array[Missive.Fact] = []
	for l: TriggerDsl.MetricLine in asked:
		var key := ""
		if l.above:
			key = "letter.text.bond_over" if l.holds(state, repo, figures) else "letter.text.bond_over_not"
		else:
			key = "letter.text.bond_under" if l.holds(state, repo, figures) else "letter.text.bond_under_not"
		out.append(Missive.Said.new(l.metric, Msg.make(__LABELS[l.metric]), Msg.make(key, __against_words(repo, state, l, figures))))
	for metric: String in __LABELS:
		if not asked.any(func(l: TriggerDsl.MetricLine) -> bool: return l.metric == metric):
			out.append(Missive.Said.new(metric, Msg.make(__LABELS[metric]),
				Msg.make("letter.text.bond_unasked",
					{"now": GoodsFigure.stored(metric, int(figures.get(metric, RealmFigures.now(repo, state, metric))))})))
	return out


static func __missed(repo: DataRepository, state: GameState, l: TriggerDsl.MetricLine, figures: Dictionary[String, float]) -> Dictionary:
	return Msg.make("outcome.bond.missed.over" if l.above else "outcome.bond.missed.under",
		{"figure": Msg.make(__NAMES[l.metric])}.merged(__against_words(repo, state, l, figures)))


## A figure, its line and how far it is from it: at least 1, where it misses by a fraction.
static func __against_words(repo: DataRepository, state: GameState, l: TriggerDsl.MetricLine, figures: Dictionary[String, float]) -> Dictionary:
	var now := int(l.now(state, repo, figures))
	return {"line": GoodsFigure.stored(l.metric, int(l.bound)), "now": GoodsFigure.stored(l.metric, now),
		"by": GoodsFigure.cost(l.metric, maxi(1, absi(now - int(l.bound))))}
