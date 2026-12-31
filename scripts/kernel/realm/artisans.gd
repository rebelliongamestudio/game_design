class_name Artisans
extends RefCounted
## The works under way on the manors, as the realm's artisans get on with them: their pace, which goes by the governor of
## the works too (Governance), the days a work still needs, the days gold cuts off it, and the day's step
## (docs/design/MANOR_SYSTEM.md §7). What stands, and where a building may be begun: ManorBuildings.


## How fast a province's works go: 1000 per mille a day, plus its townsfolk's
## bonus scaled by the master of works' efficiency (Governance flow "works"),
## exactly as every other governed flow reads it (WorkshopSystem,
## SupplyRoad) — an empty Master of Works seat (never filled by
## data/council/founding_council.csv on a fresh campaign) is not a special
## case: Governance.factors gives a vacant flow the row's min_permille (600)
## like any other, which is also the FLOOR a seated governor's efficiency
## clamps to — so appointing anyone, however unskilled or resentful, can never
## make the artisans slower than having no Master of Works at all (no
## appointment is ever WORSE than an empty seat).
static func work_speed_permille(repo: DataRepository, state: GameState, province: String) -> int:
	# The artisans are the LEDGER's own: a province the crown does not
	# control has no master of works speeding anything, so a manor bought
	# abroad builds at the plain pace, like the LEDGER's own artisans:<p>
	# node, which names nothing there either.
	if not MapManors.controlled_provinces(repo, state).has(province):
		return 1000
	var urban := WorldFigures.whole(repo, state, "economy.provinces.%s.urban_population" % province)
	@warning_ignore("integer_division")
	var bonus := mini(int(repo.bal("artisan_speed_cap_permille")),
		urban / maxi(int(repo.bal("artisan_per_step")), 1) * int(repo.bal("artisan_step_permille")))
	var eff := int(Governance.factors(repo, state, "works")["efficiency"])
	@warning_ignore("integer_division")
	return 1000 + bonus * eff / 1000


## Days a building not yet begun would take at its province's CURRENT artisan pace.
static func days_to_build(repo: DataRepository, state: GameState, cell_id: int, building_code: String) -> int:
	return ManorWork.new(cell_id, building_code, 0, repo.manor_buildings[building_code].build_days).days_left(0,
		work_speed_permille(repo, state, state.land.province_of(cell_id)))


## Days a work still needs at its province's CURRENT artisan pace (ManorWork.days_left), 0 when it
## is done; -1 for no such work. MANOR_RUSH caps its cut by the same figure and prices it in gold,
## so a province with faster artisans shows fewer days to go and costs less to hurry.
static func work_days_left(repo: DataRepository, state: GameState, cell_id: int, building_code: String) -> int:
	var here := state.land.manor(cell_id)
	var at := here.work_at(building_code) if here != null else -1
	return -1 if at < 0 else here.works[at].days_left(state.absolute_day(),
		work_speed_permille(repo, state, state.land.province_of(cell_id)))


## Cut `days` off a work in progress (gold hurries the masons), never past what work_days_left
## reports. The work gains the days at the artisans' pace, so a rush in a faster province ends it
## the same number of DAYS sooner. Returns the days actually cut; 0 for no such work or an empty reason. Logs it as RUSHED,
## by the days cut.
static func rush_work(repo: DataRepository, state: GameState, cell_id: int, building_code: String,
		days: int, reason: Variant) -> int:
	if days <= 0 or MapManors.no_reason(reason):
		return 0
	var cut := mini(days, work_days_left(repo, state, cell_id, building_code))
	if cut <= 0:
		return 0
	var work := state.land.work_to_write(cell_id, building_code)
	work.done = work.progress_on(state.absolute_day()) \
		+ cut * maxi(work_speed_permille(repo, state, state.land.province_of(cell_id)), 1)
	state.country.log_manor(Change.Entry.of(state.tick, str(cell_id), ChangeLog.RUSHED, reason)
		.between("", building_code).by(cut, true))
	return cut


## The day's step for every work: each gains a day at the artisans' pace (ManorWork.done), and
## those that have their days become buildings. One not stepped before is first given the days
## since it was begun, at the plain pace. Tells of each building finished today (BuildingStands), cell order.
static func advance_works(repo: DataRepository, state: GameState) -> void:
	var today := state.absolute_day()
	for cell in state.land.cells_where(func(here: Manor) -> bool: return not here.works.is_empty()):
		var speed := work_speed_permille(repo, state, state.land.province_of(cell))
		var over: Array[String] = []
		var stand: Array[String] = []
		for building: String in state.land.manor(cell).works.map(func(work: ManorWork) -> String: return work.building):
			var work := state.land.work_to_write(cell, building)
			if work.done == ManorWork.NOT_STEPPED:
				work.done = maxi(today - 1 - work.start, 0) * ManorWork.DAY
			work.done += speed
			if work.done >= work.days * ManorWork.DAY:
				over.append(building)
				if ManorBuildings.build(repo, state, cell, work.building, Msg.make("manor.reason.finished", {"days": work.days})):
					stand.append(building)
		for building in over:
			state.land.end_work(cell, building)
		for building in stand:
			NewsBus.post(repo, state, BuildingStands.of(cell, building))
