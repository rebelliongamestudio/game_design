class_name RealmRear
extends RefCounted
## The realm's rear: where the crown's couriers and spies set out from and the letters to the king ride
## to, and what its supply towns are measured from.

## In pack px: the capital while the realm holds its province; else the most populous town of the first
## province the realm holds, in order: the crown's home province, its controlled provinces, then any
## province by code.
static func of(repo: DataRepository, state: GameState) -> Vector2:
	var realm := repo.resolve_realm("player_realm")
	var capital := repo.capital_of(realm)
	if capital != null and TownLand.realm_of(repo, state, capital.code) == realm:
		return capital.at
	var order: Array = []
	var home := MapManors.home_province(repo, state)
	if home != "":
		order.append(home)
	for p: String in MapManors.controlled_provinces(repo, state):
		if not p in order:
			order.append(p)
	var rest := repo.provinces.keys()
	rest.sort()
	for p: String in rest:
		if not p in order:
			order.append(p)
	var codes := repo.burgs.keys()
	codes.sort()
	for p: String in order:
		if not __holds(repo, state, p, realm):
			continue
		var best: Burg = null
		for b: String in codes:
			var burg := repo.burgs[b]
			if TownLand.province_of(repo, state, b) == p and (best == null or burg.population > best.population):
				best = burg
		if best != null:
			return best.at
	return capital.at if capital != null else Vector2.ZERO


## The same in whole metres.
static func at_m(repo: DataRepository, state: GameState) -> Vector2i:
	return MapCoords.pack_to_metres(repo, of(repo, state))


static func __holds(repo: DataRepository, state: GameState, province: String, realm: String) -> bool:
	return MapOwnership.owner_of(repo, state, province) == realm
