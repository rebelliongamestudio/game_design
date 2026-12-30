class_name OrdersData
extends SubjectData
## What the orders leave behind them: how long each rests, what came of those of this month, what the council
## has proposed of late, and what lies pencilled in the WAR ROOM. What an order does: ActionSystem and the
## classes of the orders (CrownOrder).

## An order's code, or the key it rests under (CrownOrder.rest_key) -> the first month in which it may be given again.
var cooldowns: Dictionary[String, int] = {}
## What came of the orders given since the month began, the oldest first. The month's effects of the laws and what
## moved the realm's development stand among them.
var recent_outcomes: Array[OrderOutcome] = []
## A regiment's code -> the order pencilled for it (WarDrafts).
var war_drafts: Dictionary[String, WarDraft] = {}
## What the council has proposed (SuggestionGenerator.order_key) -> the month in which it last did.
var advice: Dictionary[String, int] = {}
## The staff's own paper on the plotting table. Never null.
var war_plans := WarPlans.new()


# --- The orders given --------------------------------------------------------------

## `what` may not be ordered again before the month `until`.
func rest(what: String, until: int) -> void:
	touch()
	cooldowns[what] = until


## Whether `what` may not be ordered yet in the month `now`.
func is_resting(what: String, now: int) -> bool:
	return cooldowns.get(what, 0) > now


func file(outcome: OrderOutcome) -> void:
	_add(recent_outcomes, outcome)


## `lines` more in the one outcome of the kind `code` that a month has, begun with them and called `named`.
func file_lines(code: String, named: Dictionary, lines: Array[Change.OfMetric]) -> void:
	var at := recent_outcomes.rfind_custom(func(o: OrderOutcome) -> bool: return o.action_code == code)
	if at < 0:
		at = recent_outcomes.size()
		_add(recent_outcomes, OrderOutcome.new(code, named))
	(_edit_at(recent_outcomes, at) as OrderOutcome).add(lines)


## The outcomes of the month that ends; the next begins with none.
func take_outcomes() -> Array[OrderOutcome]:
	touch()
	var out := recent_outcomes
	recent_outcomes = []
	return out


func note_advice(key: String, month: int) -> void:
	touch()
	advice[key] = month


# --- The WAR ROOM's paper ----------------------------------------------------------

func pencil(code: String, draft: WarDraft) -> void:
	_put(war_drafts, code, draft)


## The draft of `code`, to be written.
func draft_to_write(code: String) -> WarDraft:
	return _edit(war_drafts, code) as WarDraft


## Whether there was a draft for `code` to strike.
func strike_draft(code: String) -> bool:
	if not war_drafts.has(code):
		return false
	touch()
	return war_drafts.erase(code)


func strike_every_draft() -> void:
	touch()
	war_drafts.clear()


## The plans, to be written.
func plans_to_write() -> WarPlans:
	war_plans = _to_edit(war_plans) as WarPlans
	return war_plans


# --- Saving ------------------------------------------------------------------------

## The plans hold whole numbers and the player's own words: they are written plain, so that a name shaped like the
## save's own "i5" stays a name.
func save_into(saved: Dictionary) -> void:
	super(saved)
	saved["war_plans"] = war_plans.to_dict()


func load_from(saved: Dictionary) -> void:
	var own := saved.duplicate()
	own.erase("war_plans")
	super(own)
	war_plans.read(GameState.whole(saved.get("war_plans", {})))
