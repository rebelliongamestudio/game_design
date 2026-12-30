class_name CrownOrders
extends RefCounted
## The orders that stand each in a class of its own: one line each.


## The order `req` asks for; null for one that ActionSystem carries out itself.
static func of(repo: DataRepository, state: GameState, req: ActionRequest) -> CrownOrder:
	var order := __new_one(req.action_code)
	return order.setup(repo, state, req) if order != null else null


static func __new_one(code: String) -> CrownOrder:
	match code:
		"MANOR_BUILD": return ManorBuildOrder.new()
		"MANOR_BUY": return ManorBuyOrder.new()
		"ARMY_MARCH": return ArmyMarchOrder.new()
		"COUNCIL_CONSULT": return ConsultOrder.new()
		CouncilDebates.RULE: return DebateRuleOrder.new()
		CouncilSeats.RECRUIT: return SeatFillOrder.new()
		"CHARACTER_REWARD": return RewardOrder.new()
		"CHARACTER_CONFIDE": return ConfideOrder.new()
		Punishments.ORDER: return PunishOrder.new()
		Punishments.FREE: return FreeOrder.new()
		"GOVERNOR_SET": return GovernorOrder.new()
		"LEDGER_AUDIT": return AuditOrder.new()
	return null
