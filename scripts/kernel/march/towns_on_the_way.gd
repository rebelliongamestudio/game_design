class_name TownsOnTheWay
extends RefCounted
## A column of the crown on the march through its own realm tops up its load from the realm's towns it
## passes, with no order given (docs/design/GAME_RULES.md, "Supply, hunger and conduct"). Every number is a
## balance key (`way_feed_*`). `day_step` runs the day; `Ahead` reckons a march that is only planned.

const FED := "fed_on_way"  ## the day's event {type, regiment, town, units}: the map shows it, no letter tells it


## The day's draws (SupplyLines.day_step, after the towns have fed their own garrisons), as FED events in the
## order of the towns: each column that has room for `way_feed_room_days` and more asks the nearest town within
## reach of it, then the next. Where several ask one town for more than it can spare, each gets its share of
## what it asked for.
static func day_step(repo: DataRepository, state: GameState, today: SupplyToday) -> Array:
	var events: Array = []
	var wants: Dictionary[String, int] = {}
	for code: String in state.regiments:
		var need := __need(repo, state, code)
		if need > 0:
			wants[code] = need
	if wants.is_empty():
		return events
	var towns := TownStores.realm_towns(repo, state)
	var foes := SupplyLines.Foes.of(repo, state)
	var near: Dictionary[String, Array] = {}
	var most := 0
	for code in wants:
		var at := Units.position_of(repo, state, Units.row(repo, code, state))
		near[code] = in_reach(repo, towns, at).filter(func(town: String) -> bool: return gives(repo, state, foes, town, at))
		most = maxi(most, near[code].size())
	var kept := kept_of(repo, state)
	for nth in most:
		var asked: Dictionary[String, Dictionary] = {}
		for code in wants:
			if wants[code] > 0 and nth < near[code].size():
				(asked.get_or_add(near[code][nth], {}) as Dictionary)[code] = wants[code]
		var asked_towns := asked.keys()
		asked_towns.sort()
		for town: String in asked_towns:
			var of: Dictionary = asked[town]
			var all: int = of.values().reduce(func(sum: int, units: int) -> int: return sum + units, 0)
			var shares := TownStores.apportion(mini(all, spare(state, town, kept)), of)
			for code: String in shares:
				var got := __draw(repo, state, town, code, shares[code], today)
				if got > 0:
					wants[code] -= got
					events.append({"type": FED, "regiment": code, "town": town, "units": got})
	return events


## What `code` would take up today: what its load lacks, once that is `way_feed_room_days` of its food. 0 for
## one that is not on the march, stands in a battle or is on land that is not the crown's.
static func __need(repo: DataRepository, state: GameState, code: String) -> int:
	var entry := state.regiments[code]
	if entry.order != ArmySystem.ORDER_MARCH or entry.tie.captured or Battle.of(state, code) != null:
		return 0
	var reg := Units.row(repo, code, state)
	if reg == null or reg.is_naval:
		return 0
	var need := Forage.need_of(repo, state, code)
	if not is_room(repo, need, ArmyStores.supply_use(repo, reg, state)) \
			or not on_home_land(repo, state, Units.position_of(repo, state, reg)):
		return 0
	return need


## Whether a load that lacks `need` units is worth a town's carts, for a unit that uses `use` a month.
static func is_room(repo: DataRepository, need: int, use: int) -> bool:
	return need > 0 and need * Calendar.DAYS_PER_TICK >= use * int(repo.bal("way_feed_room_days"))


static func on_home_land(repo: DataRepository, state: GameState, at: Vector2) -> bool:
	var cell := MapEconomy.cell_at(repo, at)
	return cell >= 0 and Forage.land_kind(repo, state, MapManors.province_of(repo, cell, state)) == Forage.HOME


## Those of `towns` within `way_feed_reach_km` of `at` (pack px, straight line), the nearest first, a tie by code.
static func in_reach(repo: DataRepository, towns: Array, at: Vector2) -> Array[String]:
	var reach := repo.bal("way_feed_reach_km") * 1000.0 / float(MapCoords.metres_per_pack_px(repo))
	var far: Dictionary[String, float] = {}
	for town: String in towns:
		var d := at.distance_to(repo.burgs[town].at)
		if d <= reach:
			far[town] = d
	var out: Array[String] = far.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return far[a] < far[b] or (far[a] == far[b] and a < b))
	return out


## Whether the realm's town `town` can send its carts to `at`: nobody besieges it, and no enemy stands by the way.
static func gives(repo: DataRepository, state: GameState, foes: SupplyLines.Foes, town: String, at: Vector2) -> bool:
	return not SiegeGround.besieged(repo, state, town) \
		and SupplyLines.cut_point(repo, state, PackedVector2Array([repo.burgs[town].at, at]), foes).is_empty()


## town -> the units it keeps back: `way_feed_kept_days` of what the regiments that camp by it and the supply
## lines that draw on it use.
static func kept_of(repo: DataRepository, state: GameState) -> Dictionary[String, int]:
	var month: Dictionary[String, int] = {}
	for code: String in state.regiments:
		var home := SupplyLines.home_town(repo, state, code)
		if home != "":
			month[home] = month.get(home, 0) + ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	for code: String in state.supply_lines:
		var ln := SupplyLines.line(state, code)
		var reg := Units.row(repo, code, state)
		if reg != null:
			@warning_ignore("integer_division")  # whole units
			month[ln.town] = month.get(ln.town, 0) + ArmyStores.supply_use(repo, reg, state) * ln.rate / 1000
	var days := int(repo.bal("way_feed_kept_days"))
	for town in month:
		@warning_ignore("integer_division")  # whole units
		month[town] = month[town] * days / Calendar.DAYS_PER_TICK
	return month


## The units `town` can spare for those who pass, `kept` as kept_of has it.
static func spare(state: GameState, town: String, kept: Dictionary[String, int]) -> int:
	return maxi(0, TownStores.stock_of(state, town).total() - kept.get(town, 0))


## `code` takes up to `units` at `town`, from the pools and at the price of a unit that camps by it.
static func __draw(repo: DataRepository, state: GameState, town: String, code: String, units: int, today: SupplyToday) -> int:
	if units <= 0:
		return 0
	var entry := Regiment.edit_of(state, code)
	var d := SupplyLines.draw_from_town(repo, state, town, units, entry.provisions)
	var got := int(d["got"])
	entry.supplies += got
	SupplyLines.count_buy(repo, state, entry.provisions.month, town, d)
	if got > 0 and got >= ArmyStores.day_bite(ArmyStores.use_today(repo, state, Units.row(repo, code, state), today), state.day):
		today.fed[code] = true
	return got


## What the towns would give a column on a march that is only planned, read only: as they and the enemy stand now.
class Ahead:
	extends RefCounted
	## The days it would go with nothing to eat, and the towns that would feed it, in the order it passes them.
	var short := 0
	var towns: Array[String] = []

	## `way`: where each day of the march ends (whole metres). `units`: what it sets out with; `load`: what its
	## train holds; `use`: what it uses a month, of the `together` that march with it and share each town.
	static func of(repo: DataRepository, state: GameState, way: Array[Vector2i], units: int, load: int, use: int, together: int) -> Ahead:
		var out := Ahead.new()
		var realm := TownStores.realm_towns(repo, state)
		var foes := SupplyLines.Foes.of(repo, state)
		var kept := TownsOnTheWay.kept_of(repo, state)
		var left: Dictionary[String, int] = {}  # what each town asked so far still has for it
		var parts := units * Calendar.DAYS_PER_TICK  # thirtieths of a unit: a day's food is `use` of them
		for stop in way:
			var at := MapCoords.metres_to_pack(repo, stop)
			@warning_ignore("integer_division")  # whole units
			var need := load - parts / Calendar.DAYS_PER_TICK
			if TownsOnTheWay.is_room(repo, need, use) and TownsOnTheWay.on_home_land(repo, state, at):
				for town in TownsOnTheWay.in_reach(repo, realm, at):
					if not left.has(town):
						@warning_ignore("integer_division")  # whole units
						left[town] = TownsOnTheWay.spare(state, town, kept) * use / maxi(together, use) \
							if TownsOnTheWay.gives(repo, state, foes, town, at) else 0
					var got := mini(need, left[town])
					if got <= 0:
						continue
					left[town] -= got
					need -= got
					parts += got * Calendar.DAYS_PER_TICK
					if not town in out.towns:
						out.towns.append(town)
			if parts < use:
				out.short += 1
			parts = maxi(0, parts - use)
		return out
