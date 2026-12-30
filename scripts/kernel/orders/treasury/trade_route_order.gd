class_name TradeRouteOrder
extends CrownOrder
## TRADE_ROUTE_SET: the king closes a trade route or opens it again (docs/design/ECONOMY_SYSTEM.md §7). A closed one pays
## nothing, and costs the realm's standing and the guildmaster's goodwill. params: kingdom, open (0 or 1).


func refusal(_fee: float) -> Dictionary:
	var kingdom := str(params.get("kingdom", ""))
	# A missing or unknown kingdom is refused on its own: "no trade route to %s" is for a real one the realm merely has
	# no route to.
	if kingdom == "":
		return Msg.make("order.refused.no_kingdom")
	if not data.kingdoms.has(kingdom):
		return Msg.make("order.refused.unknown_kingdom", {"kingdom": kingdom})
	var route := {}
	for r: Dictionary in MarketSystem.routes(data, state):
		if String(r["kingdom"]) == kingdom:
			route = r
	if route.is_empty():
		return Msg.make("order.refused.no_trade_route", {"kingdom": kingdom})
	var open := __open_asked()
	if open == -1:
		return Msg.make("order.refused.bad_open")
	if bool(route["open"]) == (open == 1):
		return Msg.make("order.refused.trade_already_open" if open == 1 else "order.refused.trade_already_closed", {"kingdom": kingdom})
	return Msg.ok()


func carry_out() -> void:
	var kingdom := str(params["kingdom"])
	if int(params["open"]) == 1:
		state.closed_routes.erase(kingdom)
		note("trade", Msg.make("outcome.trade.opened", {"kingdom": kingdom}))
		return
	state.closed_routes.append(kingdom)
	state.closed_routes.sort()
	note("trade", Msg.make("outcome.trade.closed", {"kingdom": kingdom}))
	var closed := Msg.make("realm.reason.route_closed", {"kingdom": kingdom})
	effects.append(Change.OfMetric.new("standing",
		float(ForeignCourts.move(data, state, kingdom, int(data.bal("standing_trade_closed")), closed)), closed))
	if state.characters.has(CrownLoans.GUILDMASTER):
		(state.characters[CrownLoans.GUILDMASTER] as Character).change_opinion(
			int(data.bal("trade_close_opinion")), Msg.make("opinion.reason.trade_closed", {"kingdom": kingdom}), state.tick)


## 0 or 1, as a number or a string; -1 for anything else. int() of a stray word is 0, which would close the route.
func __open_asked() -> int:
	var open: Variant = params.get("open")
	if (open is int or open is float) and int(open) in [0, 1]:
		return int(open)
	return int(String(open)) if open is String and String(open) in ["0", "1"] else -1
