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
		"LOAN_BORROW": return LoanBorrowOrder.new()
		"LOAN_REPAY": return LoanRepayOrder.new()
		"TREASURY_GIFT": return TreasuryGiftOrder.new()
		"ROYAL_RELIEF": return ReliefOrder.new()
		"GOODS_BUY": return GoodsBuyOrder.new()
		"GOODS_SELL": return GoodsSellOrder.new()
		"GOODS_GIVE": return GoodsGiveOrder.new()
		"DUES_PRESS": return DuesPressOrder.new()
		"DUES_FORGIVE": return DuesForgiveOrder.new()
		"AID_ASK": return AidAskOrder.new()
		"REALM_GIFT": return RealmGiftOrder.new()
		"TRIBUTE_SET": return TributeOrder.new()
		"TRADE_ROUTE_SET": return TradeRouteOrder.new()
		"ARMY_RECRUIT": return RecruitOrder.new()
		Companies.HIRE: return CompanyHireOrder.new()
		Companies.DISMISS: return CompanyDismissOrder.new()
		RealmOrders.DRILL: return ArmyDrillOrder.new()
		CampOrders.DRILL: return CampDrillOrder.new()
		"SPY_SEND": return SpySendOrder.new()
		RealmOrders.WHISPERS: return WhispersOrder.new()
		Inquiries.ORDER: return InquiryOrder.new()
		"PRISONER_PROPOSE": return PrisonerProposeOrder.new()
		"PRISONER_RESPOND": return PrisonerRespondOrder.new()
		"PRISONER_SETTLE": return PrisonerSettleOrder.new()
		"LAW_SET": return LawSetOrder.new()
		Learnings.ORDER: return LearnOrder.new()
		FactionOrders.NEGOTIATE: return NegotiateOrder.new()
		FactionOrders.SPLIT: return SplitOrder.new()
		"HOUSE_SUMMON": return HouseSummonOrder.new()
		"HOUSE_COUNTER": return HouseCounterOrder.new()
		"HOUSE_SEND_HOME": return HouseSendHomeOrder.new()
		IdleRegiments.CROWN_HOME: return CrownSendHomeOrder.new()
		"ARMY_GARRISON": return ArmyGarrisonOrder.new()
		"SUPPLY_POINT_SET": return SupplyPointSetOrder.new()
		"SUPPLY_POINT_CLEAR": return SupplyPointClearOrder.new()
		"SUPPLY_CARRY_SET": return SupplyCarryOrder.new()
		SupplyRelief.ORDER: return SupplyTownChangeOrder.new()
		"BATTLE_ORDER": return BattleWarrantOrder.new()
		"BATTLE_TASK": return BattleTaskOrder.new()
		"BATTLE_TASK_CANCEL": return BattleTaskCancelOrder.new()
	return null
