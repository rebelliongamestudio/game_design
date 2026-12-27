class_name MissiveBoard
extends RefCounted
## The letters as the king has them before him: what one says today and the orders it offers today.
## MissiveLog keeps them.


## A letter as the king opens it.
class Page:
	extends RefCounted
	var facts: Array[Missive.Fact] = []  ## `facts_of`
	var orders: Array[OrderOffer] = []  ## `orders_of`


## What a letter says and the orders it offers, both from one search for the towns that can take over from a low one.
static func page_of(repo: DataRepository, state: GameState, m: Missive) -> Page:
	var out := Page.new()
	var plans := __reliefs(repo, state, m)
	out.facts = __facts(repo, state, m, plans)
	out.orders = __orders(repo, state, m, plans)
	return out


## A letter's orders as the screen draws them, each checked against the
## state now. A letter about a faction keeps no orders: who stands in
## it and at what price changes, so they are the faction's now; so are the supply letter's, the
## siege's, the battle's marches, the missed pay's and the prices of the Spymaster's.
static func orders_of(repo: DataRepository, state: GameState, m: Missive) -> Array[OrderOffer]:
	return __orders(repo, state, m, __reliefs(repo, state, m))


static func __orders(repo: DataRepository, state: GameState, m: Missive, plans: Array[SupplyRelief.Plan]) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	if m.kind == "faction":
		# one of an older save is about the realm's home
		if m.subject.kind == MapTarget.Kind.FACTION:
			out = FactionOrders.offers(repo, state, m.subject.code)
	elif m.kind == "debate":
		out = CouncilDebates.offers(state, m.day)
	elif m.kind == MissiveLog.INQUIRY:
		out = Inquiries.offers(repo, state, m)
	elif m.kind == SiegeLetters.KIND:
		out = SiegeLetters.offers(repo, state, m)
	elif m.kind == "pay_missed":
		out = IdleRegiments.offers(repo, state)
	elif m.supply != null:
		out = ArmyLetters.offers(repo, state, m.supply, plans)
	else:
		for kept in m.orders:
			out.append(kept.copy())
	ActionSystem.check_offers(out, repo, state)
	if m.battle != null:
		out.append_array(BattleLetters.offers(repo, state, m))
	return out


## What a letter says, its facts as the screens show them: the letter's own, but for the page of a
## bond that stands, whose figures are the realm's now (Bond.facts), with a supply letter's the towns that
## can take over from one that runs low (ArmyLetters.relief_facts), and with a receipt's the regiments that its
## order still rides to (OrderLetters.riding).
static func facts_of(repo: DataRepository, state: GameState, m: Missive) -> Array[Missive.Fact]:
	return __facts(repo, state, m, __reliefs(repo, state, m))


static func __facts(repo: DataRepository, state: GameState, m: Missive, plans: Array[SupplyRelief.Plan]) -> Array[Missive.Fact]:
	if m.bond != null:
		return Bond.facts(repo, state, m.bond)
	if m.kind in MissiveLog.RECEIPT_KINDS:
		return m.facts + OrderLetters.riding(repo, state, m)
	if m.supply == null:
		return m.facts
	var out := m.facts.duplicate()
	out.append_array(ArmyLetters.relief_facts(plans))
	return out


static func __reliefs(repo: DataRepository, state: GameState, m: Missive) -> Array[SupplyRelief.Plan]:
	return ArmyLetters.reliefs(repo, state, m.supply) if m.supply != null else ([] as Array[SupplyRelief.Plan])
