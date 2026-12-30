class_name HeldLand
extends RefCounted
## What land taken by arms pays, either side's (docs/design/ECONOMY_SYSTEM.md §3): the manors that fell
## with a town (Town.occupation) give the holder of the town a share of their month that grows with
## the months he has held it (repo.held_shares), and the realm that lost them nothing. What the holder does not get
## is nobody's. Each manor's share is rounded down once, by itself. Pure but for pay_foes; no RNG.


## The month of its hold the town is in, counted from 1.
static func month_of_hold(state: GameState, town: String) -> int:
	@warning_ignore("integer_division")  # whole months
	return maxi(state.absolute_day() - state.land.occupation_of(town).day, 0) / Calendar.DAYS_PER_TICK + 1


## What the holder of the taken `town` gets now, per mille of what its land makes.
static func share_of(repo: DataRepository, state: GameState, town: String) -> int:
	var month := month_of_hold(state, town)
	var out := 0
	for row in repo.held_shares:
		if month >= row.from_month:
			out = row.share_permille
	return out


## The share that comes after today's, null when he has the last.
static func next_share(repo: DataRepository, state: GameState, town: String) -> HeldShare:
	var month := month_of_hold(state, town)
	for row in repo.held_shares:
		if row.from_month > month:
			return row
	return null


## The absolute day on which `row` begins for the holder of `town`.
static func day_of(state: GameState, town: String, row: HeldShare) -> int:
	return state.land.occupation_of(town).day + (row.from_month - 1) * Calendar.DAYS_PER_TICK


## The taken town abroad with which the crown holds manor `cell`: an occupation of the crown's took it, the
## crown's house still owns it, and its province is another realm's. "" for none; the first in code order
## where two list it. The crown's side of MapManors.foe_town_of.
static func crown_town_of(repo: DataRepository, state: GameState, cell: int) -> String:
	if state.land.occupied.is_empty():
		return ""
	var realm := repo.resolve_realm("player_realm")
	var key := str(cell)
	var found := ""
	for id in state.land.occupied:   # by id: it is asked manor by manor
		var occ := state.land.towns[id - Place.TOWN].occupation
		if occ.occupier == realm and occ.cells.has(key) and (found == "" or occ.town < found) \
				and MapManors.owner_of(repo, state, cell) == occ.house \
				and state.land.realm_of(state.land.province_of(cell)) != realm:
			found = occ.town
	return found


## The manors that pay the holder of the taken `town`, in cell order.
static func cells_of(repo: DataRepository, state: GameState, town: String) -> Array[int]:
	var out: Array[int] = []
	var occ: Occupation = state.land.occupation_of(town)
	if occ == null:
		return out
	var ours := occ.occupier == repo.resolve_realm("player_realm")
	for key: String in occ.cells:
		var cell := int(key)
		if (crown_town_of(repo, state, cell) if ours else MapManors.foe_town_of(repo, state, cell)) == town:
			out.append(cell)
	out.sort()
	return out


## What those manors make in a month, all of it.
static func makes(repo: DataRepository, state: GameState, town: String) -> MonthYield:
	return __sum(repo, state, cells_of(repo, state, town), 1000)


## What they give the holder of `town` this month.
static func month_of(repo: DataRepository, state: GameState, town: String) -> MonthYield:
	return __sum(repo, state, cells_of(repo, state, town), share_of(repo, state, town)) if state.land.occupation_of(town) != null else MonthYield.new()


## What manor `cell` gives the player's realm this month: nothing while a foe holds it, the crown's share of
## one it holds abroad, else all it makes.
static func gives_the_realm(repo: DataRepository, state: GameState, cell: int) -> MonthYield:
	if MapManors.foe_town_of(repo, state, cell) != "":
		return MonthYield.new()
	var town := crown_town_of(repo, state, cell)
	return __part(RealmEconomy.line_of(repo, state, cell), share_of(repo, state, town) if town != "" else 1000)


## The towns abroad the crown has taken, sorted.
static func crowns_towns(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for town: String in state.land.occupied_towns():
		if not cells_of(repo, state, town).is_empty() and state.land.occupation_of(town).occupier == repo.resolve_realm("player_realm"):
			out.append(town)
	out.sort()
	return out


## The people on the manors of `kingdom` that another realm holds.
static func people_lost(repo: DataRepository, state: GameState, kingdom: String) -> int:
	var out := 0
	for town: String in state.land.occupied_towns():
		if state.land.occupation_of(town).from == kingdom:
			for cell in cells_of(repo, state, town):
				out += int(RealmEconomy.line_of(repo, state, cell)["people"])
	return out


## The month's tax and civil goods of the land foes hold go to their realms' treasuries, a town at a time
## in code order. Their strategic goods stay in the town, for the host there (TownStores).
static func pay_foes(repo: DataRepository, state: GameState) -> void:
	var towns: Array = state.land.occupied_towns()
	towns.sort()
	for town: String in towns:
		var kingdom := state.land.occupation_of(town).occupier
		if kingdom == repo.resolve_realm("player_realm"):
			continue
		var month := month_of(repo, state, town)
		if month.tax + month.civil > 0:
			WorldLedger.apply(repo, state, "economy.kingdoms.%s.treasury" % kingdom, float(month.tax + month.civil),
				Msg.make("realm.reason.held_land", {"town": town}), "realm:" + kingdom)


## Which month of its hold every taken town is in, as part of a cache's key.
static func key_of(state: GameState) -> int:
	return hash(state.land.occupied_towns().map(func(town: String) -> Array: return [town, month_of_hold(state, town)]))


static func __sum(repo: DataRepository, state: GameState, cells: Array[int], permille: int) -> MonthYield:
	var out := MonthYield.new()
	var lines := RealmEconomy.lines_table(repo, state, cells)
	for cell: int in lines:
		out.add(__part(lines[cell], permille))
	return out


static func __part(line: Dictionary, permille: int) -> MonthYield:
	@warning_ignore("integer_division")  # whole gold, rounded down once at the manor
	return MonthYield.new(int(line["tax"]) * permille / 1000, int(line["strategic"]) * permille / 1000, int(line["civil"]) * permille / 1000)
