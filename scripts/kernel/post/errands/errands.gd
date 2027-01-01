class_name Errands
extends RefCounted
## The orders that ride with a courier, each a class of its own (Errand): one line each.


## The errand of `order`, which courier `c` carries.
static func of(repo: DataRepository, state: GameState, c: Courier, order: CourierOrder) -> Errand:
	return __new_one(order.action_code)._setup(repo, state, c, order)


## All that he carries, in the sequence it was given.
static func all_of(repo: DataRepository, state: GameState, c: Courier) -> Array[Errand]:
	var out: Array[Errand] = []
	for order in c.orders:
		out.append(of(repo, state, c, order))
	return out


static func __new_one(code: String) -> Errand:
	match code:
		"ARMY_MARCH": return MarchErrand.new()
		"ARMY_GARRISON": return GarrisonErrand.new()
		"ARMY_SEAT": return SeatErrand.new()
		CampOrders.PITCH: return CampErrand.new()
		CampOrders.STRIKE: return CampStrikeErrand.new()
		"ARMY_STANCE": return StanceErrand.new()
		"ARMY_TASK": return AreaTaskErrand.new()
		"SUPPLY_POINT_SET", "SUPPLY_POINT_CLEAR": return SupplyErrand.new()
		"SUPPLY_CARRY_SET": return CarryErrand.new()
		"BATTLE_ORDER": return BattleWarrantErrand.new()
		"BATTLE_TASK": return UnitTaskErrand.new()
		"SIEGE_PLAN": return SiegePlanErrand.new()
		"SIEGE_ASSAULT": return SiegeAssaultErrand.new()
		"SIEGE_TERMS": return SiegeTermsErrand.new()
		CourierOrder.Decree.ACTION: return DecreeErrand.new()
		CourierOrder.WASTE: return WasteErrand.new()
		CourierOrder.Summons.ACTION: return SummonsErrand.new()
		"KING_REPORT": return ReportErrand.new()
		CourierOrder.Letter.ACTION: return LetterErrand.new()
		"SPY_SEND": return SpyErrand.new()
	return ColumnErrand.new()
