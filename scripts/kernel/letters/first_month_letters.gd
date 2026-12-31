class_name FirstMonthLetters
extends RefCounted
## The letters of the reign's first month
## (docs/design/PROLOGUE_ACTS.md §3.8): the reeve's, from the first mill or granary the king has begun
## (StoryWorks), the Marshal's of the horses bought in the west, and the Steward's account of the month. Each
## comes once.

## The reeve writes once the first work has gone on for `works_letter_days`, if there are
## still more days to run than the masons can be hurried by.
static func settle_works(repo: DataRepository, state: GameState) -> void:
	if state.letters.works_told:
		return
	var works := StoryWorks.site(repo, state)
	if works.building == "" or works.stands:
		return
	var begun := ManorBuildings.works_of(state, works.cell).filter(
		func(w: ManorWork) -> bool: return w.building == works.building)[0] as ManorWork
	if state.absolute_day() < begun.start + int(repo.bal("works_letter_days")):
		return
	state.letters.tell_of_works()
	if Artisans.work_days_left(repo, state, works.cell, works.building) > int(repo.bal("manor_rush_days_per_click")):
		MissiveLog.add(repo, state, __of_the_works(repo, state, works))


## The month `closed` ends, its purses not yet put away: the Steward writes of the reign's first.
static func settle_month(repo: DataRepository, state: GameState, closed: int) -> void:
	if closed == 1:
		MissiveLog.add(repo, state, __account(repo, state))


static func __of_the_works(repo: DataRepository, state: GameState, works: StoryWorks.Site) -> Missive:
	var days := int(repo.bal("manor_rush_days_per_click"))
	var words := {"building": works.building, "days": Artisans.work_days_left(repo, state, works.cell, works.building),
		"sooner": days}
	var hurry := OrderOffer.make("MANOR_RUSH", {"manor": MapManors.code_of(repo, works.cell), "building": works.building, "days": days},
		Msg.make("card.order.hurry", {"building_upper": works.building, "gold": days * int(repo.bal("build_rush_gold_per_day"))}))
	var facts: Array[Missive.Fact] = [Missive.Said.new("works", "", Msg.make("letter.first_works.text", words))]
	var orders: Array[OrderOffer] = [hurry]
	return Missive.new(MissiveLog.FIRST_WORKS, "truth", state.absolute_day(), MapTargets.on_map(repo, MapTarget.manor(works.cell)),
		Msg.make("letter.title.first_works", {"manor": works.cell}), facts, orders)


## The Marshal names the open town of the march the raiders ride at (the pack's `western` command), while it
## is the realm's, has no wall and he sits at the council.
## Called once the days to it are worked out (`horse_fair_days`): two long roads.
static func settle_horse_fair(repo: DataRepository, state: GameState, horse: int, foot: int) -> void:
	var town := __horse_fair_town(repo, state)
	if town == "":
		return
	var words := {"town": town, "horse": horse, "foot": foot, "times": roundi(1000.0 / repo.bal("army_pay_home_permille"))}
	var facts: Array[Missive.Fact] = [Missive.Said.new("fair", "", Msg.make("letter.horse_fair.text"))]
	if horse > 0 and foot > 0:
		facts.append(Missive.Said.new("town", "", Msg.make("letter.horse_fair.town", words)))
	MissiveLog.add(repo, state, Missive.new(MissiveLog.HORSE_FAIR, "truth", state.absolute_day(),
		MapTargets.on_map(repo, MapTarget.burg(town)), Msg.make("letter.title.horse_fair"), facts))


## The town today's letter names; "" on any other day and when there is none.
static func __horse_fair_town(repo: DataRepository, state: GameState) -> String:
	if state.absolute_day() != int(repo.bal("horse_fair_day")):
		return ""
	var march: Array = repo.commands.get("western", [])
	var town := repo.provinces[march[0]].capital_burg if not march.is_empty() else ""
	if town == "" or not ArmySeats.holds(repo, state, repo.resolve_realm("player_realm"), town) or state.people.council.get("marshal", "") == "" or TownWalls.works_of(repo, state, town) != "town":
		return ""
	return town


## How long the nearest of the king's regiments of `arm` would be on the road to the town of today's letter, 0 for
## none and on any other day.
static func horse_fair_days(repo: DataRepository, state: GameState, arm: String) -> int:
	var town := __horse_fair_town(repo, state)
	var code := StoryWorks.nearest(repo, state, arm) if town != "" else ""
	return 0 if code == "" else maxi(0, MarchForecast.arrival_days(repo, state, code,
		MapCoords.metres_to_pack(repo, MapManors.town_point_m(repo, town))))


static func __account(repo: DataRepository, state: GameState) -> Missive:
	var facts: Array[Missive.Fact] = [
		__line("own", {"gold": Msg.num(__brought(state, "lord_gold")), "goods_as_civil_carts": __brought(state, "lord_civil")}),
		__line("crown", {"gold": Msg.num(__brought(state, "treasury")), "goods_as_civil_carts": __brought(state, "grain")})]
	var spent := __ordered(state, "treasury") + __ordered(state, "lord_gold")
	if spent > 0:
		facts.append(__line("orders", {"gold": Msg.num(spent)}))
	var works := StoryWorks.site(repo, state)
	if works.stands:
		var bare := StateTx.trial(state)
		bare.land.pull_down(works.cell, works.building)
		facts.append(__line("works", {"manor": works.cell, "building": works.building,
			"goods_as_civil_carts": __goods_of(repo, state, works.cell),
			"without_as_civil_carts": __goods_of(repo, bare, works.cell)}))
	facts.append(__line("next", {}))
	return Missive.new(MissiveLog.FIRST_ACCOUNT, "truth", state.absolute_day(), MapManors.home_target(repo, state),
		Msg.make("letter.title.first_account"), facts)


## A sentence of the account.
static func __line(what: String, said: Dictionary) -> Missive.Fact:
	return Missive.Said.new(what, "", Msg.make("letter.first_account." + what, said))


## What the month itself brought the purse, the king's own orders apart.
static func __brought(state: GameState, purse: String) -> int:
	return roundi(state.realm.purse_month[purse].gained()) if state.realm.purse_month.has(purse) else 0


## The gold the king's own orders took from the purse, net.
static func __ordered(state: GameState, purse: String) -> int:
	if not state.realm.purse_month.has(purse):
		return 0
	return -roundi(state.realm.purse_month[purse].moved() - state.realm.purse_month[purse].gained())


static func __goods_of(repo: DataRepository, state: GameState, cell: int) -> int:
	return int(ManorEconomy.line_of(repo, state, cell, state.tick)["civil"])
