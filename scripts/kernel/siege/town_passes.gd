class_name TownPasses
extends RefCounted
## A town that whoever took it has held for town_passes_days is his: it and its country change realm, by the same rule
## for the crown and for its enemies (docs/design/ECONOMY_SYSTEM.md §3, "Land taken by arms"). A day under siege is not
## counted (Occupation.days_held). The rebels' towns are none of it: their war ends by its own rules (Revolts).
##
## The land joins the province of his that it borders (Annexation); a province with no other town left goes over whole.
## Land that borders none of his waits, held, until some does: no realm gets an island. The manors keep the houses that
## have them that day, and the garrison stays, at home now (EnemyMuster._fed_by_the_land). No RNG.


## The end of a siege day: every held town that is full changes realm, the first to be full first; the others count the day.
static func _settle_day(repo: DataRepository, state: GameState) -> void:
	var towns: Array = state.land.occupied_towns()
	towns.sort_custom(func(a: String, b: String) -> bool:
		var more := state.land.occupation_of(a).days_held - state.land.occupation_of(b).days_held
		return more > 0 or (more == 0 and a < b))
	for town: String in towns:
		if not counts(repo, state, town) or is_besieged(repo, state, town):
			continue
		if days_left(repo, state, town) > 0:
			state.land.occupation_to_write(town).count_day()
			if days_left(repo, state, town) == int(repo.bal("town_passes_warning_days")):
				var soon := SiegeNews.Nears.new()
				soon.kind = SiegeNews.NEAR
				soon.town = town
				soon.day = state.absolute_day()
				soon.from = state.land.occupation_of(town).from
				NewsBus.post(repo, state, SiegeTold.of(soon))
			continue
		var into := goes_to(repo, state, town)
		if into != "":
			NewsBus.post(repo, state, SiegeTold.of(__pass(repo, state, town, into)))


## Whether the days `town` is held count towards its change of realm.
static func counts(repo: DataRepository, state: GameState, town: String) -> bool:
	var held: Occupation = state.land.occupation_of(town)
	if held == null or state.land.realm_of_town(town) == held.occupier:
		return false
	return state.realm.revolt == null or not state.realm.revolt.realm in [held.occupier, held.from]


## The days the holder of `town` must still have it in peace; 0 once it is full.
static func days_left(repo: DataRepository, state: GameState, town: String) -> int:
	return maxi(int(repo.bal("town_passes_days")) - state.land.occupation_of(town).days_held, 0)


## Whether a siege of the held `town` is under way, by either side.
static func is_besieged(repo: DataRepository, state: GameState, town: String) -> bool:
	var id := Siege.of_town(state, town)
	return SiegeGround.besieged(repo, state, town) or (id != "" and SiegeSystem.record_active(repo, state, id))


## The seats of the realm's provinces that are under siege, by either side: no goods go to or from them.
static func besieged_seats(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for code: String in state.land.provinces_of(repo.resolve_realm("player_realm")):
		var seat := state.land.seat_of(code)
		if seat != "" and is_besieged(repo, state, seat):
			out.append(seat)
	return out


## Every town of the realm that is under siege, by either side, its besieged seats among them: what lies in one is
## not taken while the realm's other towns have goods (TownStores.reconcile, ArmyGear).
static func besieged_towns(repo: DataRepository, state: GameState) -> Array[String]:
	var out := besieged_seats(repo, state)
	for town: String in TownStores.realm_towns(repo, state):
		if not town in out and is_besieged(repo, state, town):
			out.append(town)
	return out


## The manors that go with `town`: its country (TownStores.country_of) and those that fell with it, as far as they lie in
## its province now. In cell order.
static func land_of(repo: DataRepository, state: GameState, town: String) -> Array[int]:
	var province := state.land.province_of_town(town)
	var held: Occupation = state.land.occupation_of(town)
	var out: Array[int] = []
	for cell: int in state.land.manors_of(province):
		if cell in TownStores.country_of(repo, town) or (held != null and held.took_cell(cell)):
			out.append(cell)
	return out


## The province of its holder's that the land of `town` would join today: the one the map gives it, if that is his and
## they touch, else the richest they touch; "" while they touch none.
static func goes_to(repo: DataRepository, state: GameState, town: String) -> String:
	var beside := Annexation.provinces_beside(repo, state, land_of(repo, state, town), state.land.occupation_of(town).occupier)
	var home := repo.province_of_burg(town)
	return home if home in beside else "" if beside.is_empty() else beside[0]


## The manors `held` took, which stands yet, are its house's for good: what took them before it gives none back any more,
## and what took one since gives it to that house.
static func _keep_for_good(state: GameState, held: Occupation) -> void:
	for key: String in held.cells:
		if held.cells[key] == null:   # given to somebody else since: whoever took it from him gives it back to him
			continue
		for town in Occupation.over(state, int(key)):
			if town == held.town:
				break
			state.land.occupation_to_write(town).let_go_of(int(key))


static func __pass(repo: DataRepository, state: GameState, town: String, into: String) -> SiegeNews.Passed:
	var held := state.land.occupation_of(town)
	var province := state.land.province_of_town(town)
	var reason := Msg.make("manor.reason.town_passed", {"town": town, "days": int(repo.bal("town_passes_days"))})
	var land := land_of(repo, state, town)
	var whole := state.land.towns_of(province).size() == 1
	if whole:
		MapOwnership.set_owner(repo, state, province, held.occupier, reason)
	else:
		Annexation.join(repo, state, land, into, reason, MilitaryCohort.held_by_field(state, province))
	HostDepots.take_in(repo, state, held.host, held.stores)
	_keep_for_good(state, held)
	state.land.end_occupation(town)
	var news := SiegeNews.Passed.new()
	news.kind = SiegeNews.PASSED
	news.town = town
	news.day = state.absolute_day()
	news.from = held.from
	news.to = held.occupier
	news.province = province
	news.into = province if whole else into
	news.whole = whole
	news.manors = land.size()
	return news
