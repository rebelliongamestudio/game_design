class_name WorkshopSystem
extends RefCounted
## The war workshops: each standing
## war workshop turns up to workshop_capacity_gold of the LORD's civil goods
## a month, times its rate, into workshop_ratio_permille as much strategic
## goods. Whole gold, cell order; plan() is the one function the tick, the
## cards and the LEDGER read.


## A war workshop works for the LORD only while the crown's own house holds
## its manor: sold or seized away, it stands idle.
static func cells(repo: DataRepository, state: GameState) -> Array:
	var out: Array = []
	for cell in state.land.built():
		if ManorBuildings.WORKSHOP in state.land.manor(cell).buildings and MapManors.is_crowns(repo, state, cell):
			out.append(cell)
	return out


## The rate a workshop runs at, per mille; 1000 (in full, the default) for
## a cell with no war workshop standing — a rate never outlives its
## workshop, whatever the state still holds.
static func rate_of(state: GameState, cell: int) -> int:
	if not ManorBuildings.WORKSHOP in ManorBuildings.buildings_of(state, cell):
		return 1000
	return state.land.manor(cell).rate


static func set_rate(state: GameState, cell: int, rate: int) -> void:
	state.land.set_rate(cell, rate)


## The rates WORKSHOP_RATE accepts (data/economy/workshop_rates.csv), lowest first.
static func rates(repo: DataRepository) -> Array:
	return repo.workshop_rates.map(func(rate: WorkshopRate) -> int: return rate.rate_permille)


## A manor's workshop over a month.
class Works:
	var cell := 0
	var rate := 0        ## permille of its room
	var take := 0        ## civil goods worked up
	var made := 0        ## strategic goods made
	var skimmed := 0     ## of those, the governor's own
	var make := 0        ## of those, the lord's
	var claimed := 0     ## what the governor says he made
	var governor := ""


## Cell order, running out the lord's civil goods as it goes. Never reaches
## into anyone's civil goods but the LORD's, and never takes more than what
## is left once every cell before it has taken its share. The workshops run
## as their governor runs them:
## `made` = take × ratio × his efficiency / 10⁶ is the truth, `skimmed` =
## made × his skim / 1000 goes into his own purse, `make` = made − skimmed
## is what REACHES the lord's strategic goods, and `claimed` = made is what
## he reports — the flow whole.
static func plan(repo: DataRepository, state: GameState) -> Array[Works]:
	var out: Array[Works] = []
	var left := maxi(int(state.realm.lord_civil), 0)
	var cap := int(repo.bal("workshop_capacity_gold"))
	var ratio := int(repo.bal("workshop_ratio_permille"))
	var g := Governance.factors(repo, state, "workshop")
	var eff := g.efficiency
	var skim := g.skim
	var governor := g.governor
	for cell: int in cells(repo, state):
		var rate := rate_of(state, cell)
		@warning_ignore("integer_division")
		var take := mini(cap * rate / 1000, left)
		left -= take
		@warning_ignore("integer_division")
		var made := take * ratio * eff / 1000000
		@warning_ignore("integer_division")
		var skimmed := made * skim / 1000
		var works := Works.new()
		works.cell = cell
		works.rate = rate
		works.take = take
		works.made = made
		works.skimmed = skimmed
		works.make = made - skimmed
		works.claimed = made
		works.governor = governor
		out.append(works)
	return out


## The month's lines for the tick to apply (it owns the report).
## What the governor skims goes to his own purse (RealmData.skims), never
## to the lord's stores.
static func settle_month(repo: DataRepository, state: GameState) -> Array[Change.OfMetric]:
	var took := 0
	var reached := 0
	var rows := plan(repo, state)
	for row in rows:
		took += row.take
		reached += row.make
	Governance.add_skims(state, rows, "workshop")
	# Its goods are stored in the workshop's own town; the line below raises
	# the lord's metric by the same.
	for row in rows:
		TownStores.add(state, TownStores._town_of_cell(repo, state, row.cell), "lord",
			row.make * TownStores.units_per_gold(repo))
	if took == 0:
		return []
	return [Change.OfMetric.new("lord_civil", -took, Msg.make("world.reason.war_workshops_take"), true),
		Change.OfMetric.new("lord_strategic", reached, Msg.make("world.reason.war_workshops_make"), true)]
