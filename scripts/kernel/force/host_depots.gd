class_name HostDepots
extends RefCounted
## The depot at the camp of an invading host, beyond the border: what it sets out with comes from there. Its
## doctrine's `depot_days` (data/battle/ai_doctrines.csv) is the most it holds, in days of the whole host; its realm
## brings `host_depot_refill_days` more at each month's end. What it holds is EnemyHost.units. At the camp the
## host is fed by its realm and the depot is not touched. A doctrine with 0 days has no depot: a foray lives off what
## it carries and plunders, the rebels off their own land.
##
## A depot the crown burned (CampBurning) gets nothing for `host_depot_burnt_days`. Who fills it and
## who sets out with it: EnemyMuster.
##
## Whole supply units. A garrison the host left in a town, and the guard it left at the camp (EnemyGarrison), count with
## the host and have no depot of their own.


static func has_one(repo: DataRepository, state: GameState, host: String) -> bool:
	var record := EnemyHost.of(state, host)
	return record != null and record.parent == "" and EnemyHost.doctrine_of(repo, state, host).depot_days > 0


## The units `host` and the garrisons it left eat in `days` days, where they stand now.
static func need_of(repo: DataRepository, state: GameState, host: String, days: int) -> int:
	return __need(__month_use(repo, state, host), days)


## How many days the depot would feed them; 0 with nobody left to feed.
static func days_left(repo: DataRepository, state: GameState, host: String) -> int:
	return __lasts(state, host, __month_use(repo, state, host))


## Whether the depot of `host` was burned so lately that nothing is brought there yet.
static func is_burnt(repo: DataRepository, state: GameState, host: String) -> bool:
	var day := EnemyHost.of(state, host).burnt_day
	return day >= 0 and state.absolute_day() < day + int(repo.bal("host_depot_burnt_days"))


## The crown burns the depot of `host`. The units that burned.
static func burn(state: GameState, host: String) -> int:
	var held := maxi(state.force.hosts[host].units, 0)
	state.force.host_to_write(host).depot_burnt(state.absolute_day())
	return held


## The day `host` sets out, as far as is known today: EnemyHost.sets_out_on, or the month's end that first gives its
## depot enough when that is later; a reserve not before its main host.
static func sets_out_on(repo: DataRepository, state: GameState, host: String) -> int:
	var day := EnemyHost.sets_out_on(repo, state, host)
	if state.force.hosts[host].mode != EnemyHost.MODE_ASSEMBLE:
		return day
	if EnemyHost.role_of(repo, state, host) == RaidHost.ROLE_RESERVE:
		for lead in EnemyHost.hosts_in(repo, state, RaidHost.ROLE_MAIN):
			if state.force.hosts[lead].mode == EnemyHost.MODE_ASSEMBLE:
				day = maxi(day, __ready_on(repo, state, lead))
	return maxi(day, __ready_on(repo, state, host))


## `units` that `host` or the host that left it had in a town of its own go to its depot, over what that would hold; to
## nobody, where it has none or a burned one.
static func take_in(repo: DataRepository, state: GameState, host: String, units: int) -> void:
	var owner := EnemyHost.parent_of(state, host) if host != "" else ""
	if units > 0 and owner != "" and has_one(repo, state, owner) and not is_burnt(repo, state, owner):
		state.force.host_to_write(owner).add_to_depot(units)


## The first day on which the depot of `host` holds enough for it to set out, its realm bringing its share meanwhile;
## 0 for one that does already, one that needs none, one nobody is left of, and one with no depot on record, which gets a
## full one (EnemyMuster._ensure_depots).
static func __ready_on(repo: DataRepository, state: GameState, host: String) -> int:
	var use := __month_use(repo, state, host)
	var share := __need(use, int(repo.bal("host_depot_refill_days")))
	var set_out := int(repo.bal("host_set_out_days"))
	var record := EnemyHost.of(state, host)
	if not has_one(repo, state, host) or __lasts(state, host, use) >= set_out or share <= 0 or record.units < 0:
		return 0
	var from := record.burnt_day + int(repo.bal("host_depot_burnt_days")) if is_burnt(repo, state, host) else state.absolute_day()
	var short := __need(use, set_out) - maxi(record.units, 0)
	@warning_ignore("integer_division")  # whole months, rounded up
	var months := (maxi(short, 1) + share - 1) / share
	return Calendar.absolute_day(Calendar.tick_of_day(from) + months, 1)


## The most the depot of `host` holds.
static func most(repo: DataRepository, state: GameState, host: String) -> int:
	return need_of(repo, state, host, EnemyHost.doctrine_of(repo, state, host).depot_days)


## What `use` a month comes to in `days` days.
static func __need(use: int, days: int) -> int:
	@warning_ignore("integer_division")  # whole units
	return use * days / Calendar.DAYS_PER_TICK


## How many days the depot of `host` lasts at `use` a month.
static func __lasts(state: GameState, host: String, use: int) -> int:
	@warning_ignore("integer_division")  # whole days
	return maxi(state.force.hosts[host].units, 0) * Calendar.DAYS_PER_TICK / use if use > 0 else 0


static func __month_use(repo: DataRepository, state: GameState, host: String) -> int:
	var use := 0
	for code: String in EnemyHost.columns_of(state, host):
		if Units.can_fight(repo, state, code):
			use += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return use
