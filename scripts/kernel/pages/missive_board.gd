class_name MissiveBoard
extends RefCounted
## The letters as the king has them before him: what one says today and the orders it offers today.
## MissiveLog keeps them.


## A letter as the king opens it. What it takes long to work out, the towns that can take over from a low one and
## the supply orders, comes a little at a time (`work`); till then `facts` are what was written, and `orders` none.
class Page:
	extends RefCounted
	var facts: Array[Missive.Fact] = []
	var orders: Array[OrderOffer] = []
	## Whether all is there.
	var whole: bool:
		get: return __reading == null
	var __reading: SupplyReading

	## `then` is the state a letter on supplies is read from until the page is whole: a copy (`StateTx.trial`) for
	## whoever lets days pass between its turns.
	func _init(repo: DataRepository, then: GameState, m: Missive) -> void:
		if m.supply != null:
			facts = m.facts.duplicate()
			__reading = SupplyReading.new(repo, then, m.supply)
		else:
			facts = MissiveBoard._facts_of(repo, then, m)
			orders = MissiveBoard._orders_of(repo, then, m)

	## Does a little more; true when the page is whole. Its orders are checked against `state` as it is then.
	func work(repo: DataRepository, state: GameState) -> bool:
		if __reading != null and __reading.step():
			facts.append_array(__reading.facts)
			orders = __reading.orders
			ActionSystem.check_offers(orders, repo, state)
			__reading = null
		return whole

	## The page in one go.
	static func of(repo: DataRepository, state: GameState, m: Missive) -> Page:
		var out := Page.new(repo, state, m)
		while not out.work(repo, state):
			pass
		return out


## Whether a letter stops the king and is laid before him as it comes: a spy's report, the first day of his
## siege, a town he has taken, one the enemy has, one that is or will soon be the enemy's for good, the first day of a siege of his capital, and the end of a revolt.
static func opens_itself(m: Missive) -> bool:
	return m.kind == "spy" or SiegeLetters.opens_itself(m) or RealmLetters.tells_the_wars_end(m) \
		or MissiveWriter.tells_a_town_lost(m) or m.kind == CapitalLetters.KIND or TownLetters.opens_itself(m)


## A letter's orders as the screen draws them, each checked against the
## state now. A letter about a faction keeps no orders: who stands in
## it and at what price changes, so they are the faction's now; so are the supply letter's, the
## siege's, the battle's marches, the missed pay's and the prices of the Spymaster's.
static func _orders_of(repo: DataRepository, state: GameState, m: Missive) -> Array[OrderOffer]:
	if m.supply != null:
		return Page.of(repo, state, m).orders
	var out: Array[OrderOffer] = []
	if RealmLetters.tells_the_wars_end(m):
		pass   # what the king might have offered before the war is no answer to its end
	elif m.kind == "faction":
		out = FactionOrders.offers(repo, state, m.subject.code)
	elif m.kind == "debate":
		out = CouncilDebates.offers(state, m.day)
	elif m.kind == MissiveLog.INQUIRY:
		out = Inquiries.offers(repo, state, m)
	elif m.kind == SiegeLetters.KIND:
		out = SiegeLetters.offers(repo, state, m)
	elif m.kind == CapitalLetters.KIND:
		out = CapitalLetters.offers(repo, state)
	elif m.kind == "pay_missed":
		out = IdleRegiments.offers(repo, state)
	else:
		for kept in m.orders:
			out.append(kept.copy())
	ActionSystem.check_offers(out, repo, state)
	if m.battle != null:
		out.append_array(__marches_again(repo, state, m))
	return out


## What a letter says, its facts as the screens show them: the letter's own, but for the page of a
## bond that stands, whose figures are the realm's now (Bond.facts), with a supply letter's how its
## regiments stand and the towns that can feed them (SupplyReading), and with a receipt's the regiments that its
## order still rides to (OrderLetters.riding).
static func _facts_of(repo: DataRepository, state: GameState, m: Missive) -> Array[Missive.Fact]:
	if m.bond != null:
		return Bond.facts(repo, state, m.bond)
	if m.kind in MissiveLog.RECEIPT_KINDS:
		return m.facts + OrderLetters.riding(repo, state, m)
	return m.facts if m.supply == null else Page.of(repo, state, m).facts


## The orders a battle's letter offers: to march again, for each regiment that gave its march up and is
## neither there nor on the way, each checked against the state now. While a march order rides to it the
## letter says so in the order's place, so that nobody pays for it twice.
static func __marches_again(repo: DataRepository, state: GameState, letter: Missive) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	for fact in letter.facts:
		if Msg.key_of(fact.told()) != "letter.battle.march_given_up":
			continue
		var told: Dictionary = fact.told()["params"]
		var code: String = told["regiment"]
		var bound := Vector2i(int(told["x_m"]), int(told["y_m"]))
		var entry: Regiment = state.force.regiments.get(code)
		if entry == null or __is_bound_for(repo, entry, bound):
			continue
		var to := MapCoords.metres_to_pack(repo, bound)
		var offer := OrderOffer.make("ARMY_MARCH", {"regiment": code, "x": to.x, "y": to.y},
			Msg.make("letter.order.march_again", {"regiment": code, "place": told["place"]}))
		if not Msg.is_ok(HouseLevies.order_refusal(repo, state, offer.request)):
			continue
		ActionSystem.check_offers([offer], repo, state)
		if CourierSystem.riding_march(state, code) != null:
			offer.error = Msg.make("order.refused.march_rides", {"regiment": code,
				"days": maxi(CourierSystem.days_left(repo, state, CourierSystem.pending_for(state, code)), 1)})
			offer.label = offer.error
		out.append(offer)
	return out


## Whether the regiment stands at `at` (whole metres) or marches there: at most as far from it as a battle
## reaches, or in the camp round its town.
static func __is_bound_for(repo: DataRepository, entry: Regiment, at: Vector2i) -> bool:
	var reach := roundi(repo.bal("battle_contact_km") * 1000.0)
	var town := ArmyTerrain.town_at(repo, MapCoords.metres_to_pack(repo, at))
	return MapCoords.within_m(entry.at(), at, reach) or MapCoords.within_m(Vector2i(entry.dest_x_m, entry.dest_y_m), at, reach) \
		or (town != "" and entry.camp_town == town)
