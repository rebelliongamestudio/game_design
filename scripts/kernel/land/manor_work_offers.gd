class_name ManorWorkOffers
extends RefCounted
## The orders that set a crown manor to other work (MANOR_FOCUS). Each says what the manor's goods are
## worth a month now, what they would be worth and from when, and what the change throws away. The
## figures are the manor's month as the kernel works it out (ManorEconomy.line_of), on today's people,
## buildings, growth and weather.


## One for each chief good the land allows but the one it works, in the table's order.
static func of(repo: DataRepository, state: GameState, cell: int) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	var working := ManorFocus.focus_of(repo, state, cell)
	for focus: String in ManorFocus.focuses_for(repo, cell):
		if focus != working:
			out.append(__offer(repo, state, cell, working, focus))
	return out


static func __offer(repo: DataRepository, state: GameState, cell: int, working: String, focus: String) -> OrderOffer:
	var rule := repo.manor_focus[focus]
	var now := __goods_of(repo, state, cell, "", 1.0)
	var at_first := __goods_of(repo, state, cell, focus, 0.0)
	var settled := __goods_of(repo, state, cell, focus, 1.0)
	var offer := OrderOffer.make("MANOR_FOCUS", {"manor": MapManors.code_of(repo, cell), "focus": focus},
		Msg.make("card.order.work", {"focus_upper": focus, "gold": rule.switch_cost_gold}))
	offer.changes = Msg.make("card.work.changes", {"worth_from": now, "worth_to": settled, "ticks": rule.transition_ticks})
	var people := MapManors.people_of(repo, state, cell)
	var made := ManorEconomy.focus_units(repo, state, cell, people, state.tick)
	var would := ManorEconomy.focus_units(repo, state, cell, people, state.tick, focus)
	offer.hint = Msg.make("card.work.hint", {"carts_from": GoodsFigure.of_good(repo, made["good"], int(made["units"])), "good_from": made["good"], "worth_from": now,
		"carts_to": GoodsFigure.of_good(repo, would["good"], int(would["units"])), "good_to": would["good"], "worth_to": settled, "ticks": rule.transition_ticks})
	if now > at_first:
		offer.loses = Msg.make("card.work.loses", {"focus": working, "worth_from": now, "worth_to": at_first})
	return offer


## What all the goods of the manor's month are worth, whole gold: as it works now, or for `focus` settled in so far.
static func __goods_of(repo: DataRepository, state: GameState, cell: int, focus: String, settled: float) -> int:
	var line := ManorEconomy.line_of(repo, state, cell, state.tick, Vector2i(-1, -1), -1, focus, settled)
	return int(line["strategic"]) + int(line["civil"])
