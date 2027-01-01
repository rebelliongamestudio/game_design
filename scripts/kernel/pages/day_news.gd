class_name DayNews
extends RefCounted
## The news bar's lines (messages) for the events of a day that is over, in the order they are said: works
## completed, the columns that arrived, the attacks that ended, the couriers, the supply lines, buildings
## newly idle, the month's hazards, the raids, the sieges. How far a work has come is ShellDay's to
## say (WorkAdvanced).

const __CAPITAL_HEADLINES: Array[StringName] = [&"town_besieged", &"town_lost"]
const __TOWNS: Dictionary[StringName, String] = {&"town_besieged": "begin", &"storm_repulsed": "repulsed",
	&"siege_lifted": "lifted", &"town_lost": "fallen", &"town_freed": "liberated",
	&"town_taken": "taken", &"town_passed": "passed"}


static func _lines(data: DataRepository, state: GameState, events: Array[KernelEvent]) -> Array:
	var said: Array = []
	for event in events:
		if event is KernelEvent.WorkFinished:
			said.append(Msg.make("news.manor.built", {"building": event.building, "manor": event.cell}))
	for event in events:
		if event is KernelEvent.ColumnArrived and not __stopped_by_our_own(data, state, event.regiment):
			var arrived: Variant = ArmyMarch.arrival_headline(data, state, event.regiment)
			if not Msg.is_blank(arrived):
				said.append(arrived)
	for event in events:
		if event is KernelEvent.AttackEnded:
			said.append(event.said)
	var couriers: Array[CourierRide] = []
	for event in events:
		if event is KernelEvent.OfCourier:
			couriers.append((event as KernelEvent.OfCourier).ride)
	said.append_array(CourierNews.news(data, couriers))
	# a supply line broken because its town now lies ahead of the column,
	# and flowing again (checked daily): said once each
	for event in events:
		if event is KernelEvent.SupplyBarred:
			said.append(Msg.make("order.supply.front_news.hint", {"regiment": event.regiment, "town": event.town, "days": 0}))
		elif event is KernelEvent.SupplyOpenAgain:
			said.append(Msg.make("order.supply.front_cleared_news.hint", {"regiment": event.regiment, "town": event.town, "days": 0}))
	# A building that first stands idle for want of inputs, once.
	for event in events:
		if event is KernelEvent.BuildingIdle:
			said.append(Msg.make("news.manor.stands_idle", {"building": event.building, "manor": event.cell,
				"how": IndustrySystem.idle_words(event.missing)}))
	# a plague's toll, a flood's end
	for event in events:
		if event is KernelEvent.HazardNews:
			said.append(event.said)
	# A raid begun or a beaten raider's spoils: the letter
	# carries the whole story, the bar its one line.
	for event in events:
		if event is KernelEvent.RaidBegan:
			said.append(Msg.make("news.raid.begin", {"place": event.place}))
		elif event is KernelEvent.RaidSpoils:
			said.append(Msg.make("news.raid.spoils", {"place": event.place, "spoils_as_strategic_carts": event.spoils}))
	return said + __of_towns(data, state, events)


## A town of the crown's besieged, a storm thrown back, a siege lifted, a town fallen, a town free again; one the crown
## has taken or won back, one that its own realm has won back, one that has changed realm for good: in the events' order, those of the capital last, for the bar shows the last one said first.
static func __of_towns(data: DataRepository, state: GameState, events: Array[KernelEvent]) -> Array:
	var capital := data.capital_of(data.resolve_realm("player_realm"))
	var out: Array = []
	var of_the_capital: Array = []
	for event in events:
		if not __TOWNS.has(event.kind):
			continue
		var turn: KernelEvent.OfTown = event
		var here: bool = capital != null and turn.town == capital.code
		var key := "news.siege." + __TOWNS[turn.kind] + ("_capital" if here and turn.kind in __CAPITAL_HEADLINES else "")
		var said := Msg.make(EnemyHost.told_of(state, turn.host, key), {"town": turn.town})
		if turn is KernelEvent.TownLost and (turn as KernelEvent.TownLost).won_back_by != "":
			said = Msg.make("news.siege.lost_again", {"town": turn.town, "kingdom": (turn as KernelEvent.TownLost).won_back_by})
		elif turn is KernelEvent.TownTaken and (turn as KernelEvent.TownTaken).won_back:
			said = Msg.make("news.siege.won_back", {"town": turn.town})
		elif turn is KernelEvent.TownPassed:
			said = __passed(data, turn as KernelEvent.TownPassed)
		(of_the_capital if here else out).append(said)
	return out + of_the_capital


static func __passed(data: DataRepository, turn: KernelEvent.TownPassed) -> Dictionary:
	if turn.to == data.resolve_realm("player_realm"):
		return Msg.make("news.siege.passed_ours", {"town": turn.town})
	return Msg.make("news.siege.passed_theirs", {"town": turn.town, "kingdom": turn.to})


## A column that came to rest only because another of the crown's stands in its way: our own
## regiments making way for each other is no news to the king.
static func __stopped_by_our_own(data: DataRepository, state: GameState, code: String) -> bool:
	var own := Regiment.of(state, code)
	if own == null:
		return false
	var by := own.march.road_blocked_by if own.march.road_blocked_by != "" else own.march.halted_by
	var blocker := Units.row(data, by, state) if by != "" else null
	return blocker != null and blocker.kingdom_code == data.resolve_realm("player_realm")
