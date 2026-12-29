class_name FirstMonthLetters
extends RefCounted
## The two letters of the reign's first month that say what the king's orders came to
## (docs/design/PROLOGUE_ACTS.md §3.8): the reeve's, from the first mill or granary the king has begun
## (StoryWorks), and the Steward's account of the month. Each comes once.

## Set once the reeve has written (EventState.flags).
const TOLD := "c0_works_told"


## A day has ended: the reeve writes once the first work has gone on for `works_letter_days`, if there are
## still more days to run than the masons can be hurried by.
static func settle_day(repo: DataRepository, state: GameState) -> void:
	if TOLD in state.event_state.flags:
		return
	var works := StoryWorks.site(repo, state)
	if works.building == "" or works.stands:
		return
	var begun := ManorBuildings.works_of(state, works.cell).filter(
		func(w: ManorWork) -> bool: return w.building == works.building)[0] as ManorWork
	if state.absolute_day() < begun.start + int(repo.bal("works_letter_days")):
		return
	EventState.edit_of(state).flags.append(TOLD)
	if ManorBuildings.work_days_left(repo, state, works.cell, works.building) > int(repo.bal("manor_rush_days_per_click")):
		MissiveLog.add(repo, state, __of_the_works(repo, state, works))


## The month `closed` ends, its purses not yet put away: the Steward writes of the reign's first.
static func settle_month(repo: DataRepository, state: GameState, closed: int) -> void:
	if closed == 1:
		MissiveLog.add(repo, state, __account(repo, state))


static func __of_the_works(repo: DataRepository, state: GameState, works: StoryWorks.Site) -> Missive:
	var days := int(repo.bal("manor_rush_days_per_click"))
	var said := {"building": works.building, "days": ManorBuildings.work_days_left(repo, state, works.cell, works.building),
		"sooner": days}
	var hurry := OrderOffer.make("MANOR_RUSH", {"manor": MapManors.code_of(repo, works.cell), "building": works.building, "days": days},
		Msg.make("card.order.hurry", {"building_upper": works.building, "gold": days * int(repo.bal("build_rush_gold_per_day"))}))
	var facts: Array[Missive.Fact] = [Missive.Said.new("works", "", Msg.make("letter.first_works.text", said))]
	var orders: Array[OrderOffer] = [hurry]
	return Missive.new(MissiveLog.FIRST_WORKS, "truth", state.absolute_day(), MapTargets.on_map(repo, MapTarget.manor(works.cell)),
		Msg.make("letter.title.first_works", {"manor": works.cell}), facts, orders)


static func __account(repo: DataRepository, state: GameState) -> Missive:
	var facts: Array[Missive.Fact] = [
		__line("own", {"gold": __brought(state, "lord_gold"), "goods": __brought(state, "lord_civil")}),
		__line("crown", {"gold": __brought(state, "treasury"), "goods": __brought(state, "grain")})]
	var spent := __ordered(state, "treasury") + __ordered(state, "lord_gold")
	if spent > 0:
		facts.append(__line("orders", {"gold": Msg.num(spent)}))
	var works := StoryWorks.site(repo, state)
	if works.stands:
		var bare := StateTx.trial(state)
		bare.manor_buildings[str(works.cell)] = ManorBuildings.buildings_of(bare, works.cell).filter(
			func(code: String) -> bool: return code != works.building)
		facts.append(__line("works", {"manor": works.cell, "building": works.building,
			"goods": Msg.num(__goods_of(repo, state, works.cell)), "without": Msg.num(__goods_of(repo, bare, works.cell))}))
	facts.append(__line("next", {}))
	return Missive.new(MissiveLog.FIRST_ACCOUNT, "truth", state.absolute_day(), MapManors.home_target(repo, state),
		Msg.make("letter.title.first_account"), facts)


## A sentence of the account.
static func __line(what: String, said: Dictionary) -> Missive.Fact:
	return Missive.Said.new(what, "", Msg.make("letter.first_account." + what, said))


## What the month itself brought the purse, the king's own orders apart.
static func __brought(state: GameState, purse: String) -> Variant:
	return Msg.num(roundi(state.purse_month[purse].gained()) if state.purse_month.has(purse) else 0)


## The gold the king's own orders took from the purse, net.
static func __ordered(state: GameState, purse: String) -> int:
	if not state.purse_month.has(purse):
		return 0
	return -roundi(state.purse_month[purse].moved() - state.purse_month[purse].gained())


static func __goods_of(repo: DataRepository, state: GameState, cell: int) -> int:
	return int(ManorEconomy.line_of(repo, state, cell, state.tick)["civil"])
