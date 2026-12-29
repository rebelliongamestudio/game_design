class_name HostDepots
extends RefCounted
## The depot at the camp of an invading host, beyond the border: what it sets out with comes from there. Its
## doctrine's `depot_days` (data/battle/ai_doctrines.csv) is the most it holds, in days of the whole host; its realm
## brings `host_depot_refill_days` more at each month's end. What it holds is HostMind.units. At the camp the
## host is fed by its realm and the depot is not touched. A doctrine with 0 days has no depot: a foray lives off what
## it carries and plunders, the rebels off their own land.
##
## A depot the crown burned (CampBurning) gets nothing for `host_depot_burnt_days`.
##
## Whole supply units. A garrison the host left in a town, and the guard it left at the camp (EnemyGarrison), count with
## the host and have no depot of their own.


static func has_one(repo: DataRepository, state: GameState, host: String) -> bool:
	var mind := HostMind.of(state, host)
	return mind != null and mind.parent == "" and HostMind.doctrine_of(repo, state, host).depot_days > 0


## A full depot for every host that should have one and has none on record: a host come to its camp, or one of an
## old save, in the field or not.
static func ensure(repo: DataRepository, state: GameState) -> void:
	for host: String in HostMind.host_codes(state):
		if state.ai_hosts[host].units < 0 and has_one(repo, state, host):
			HostMind.edit_of(state, host).put_depot(__most(repo, state, host))


## The units `host` and the garrisons it left eat in `days` days, where they stand now.
static func need_of(repo: DataRepository, state: GameState, host: String, days: int) -> int:
	return __need(__month_use(repo, state, host), days)


## How many days the depot would feed them; 0 with nobody left to feed.
static func days_left(repo: DataRepository, state: GameState, host: String) -> int:
	return __lasts(state, host, __month_use(repo, state, host))


## Whether the depot, for a host that has one, holds enough for it to set out.
static func is_ready(repo: DataRepository, state: GameState, host: String) -> bool:
	return not has_one(repo, state, host) or days_left(repo, state, host) >= int(repo.bal("host_set_out_days"))


## Whether the depot of `host` was burned so lately that nothing is brought there yet.
static func is_burnt(repo: DataRepository, state: GameState, host: String) -> bool:
	var day := HostMind.of(state, host).burnt_day
	return day >= 0 and state.absolute_day() < day + int(repo.bal("host_depot_burnt_days"))


## The crown burns the depot of `host`. The units that burned.
static func burn(state: GameState, host: String) -> int:
	var held := maxi(state.ai_hosts[host].units, 0)
	HostMind.edit_of(state, host).depot_burnt(state.absolute_day())
	return held


## The day `host` sets out, as far as is known today: HostMind.sets_out_on, or the month's end that first gives its
## depot enough when that is later; a reserve not before its main host.
static func sets_out_on(repo: DataRepository, state: GameState, host: String) -> int:
	var day := HostMind.sets_out_on(repo, state, host)
	if state.ai_hosts[host].mode != HostMind.MODE_ASSEMBLE:
		return day
	if HostMind.role_of(repo, state, host) == RaidHost.ROLE_RESERVE:
		for lead in HostMind.hosts_in(repo, state, RaidHost.ROLE_MAIN):
			if state.ai_hosts[lead].mode == HostMind.MODE_ASSEMBLE:
				day = maxi(day, __ready_on(repo, state, lead))
	return maxi(day, __ready_on(repo, state, host))


## The month's end: the realm brings its share. A depot that holds more than its host can fill any more, for the men
## it has lost, keeps it.
static func settle_month(repo: DataRepository, state: GameState) -> void:
	var days := int(repo.bal("host_depot_refill_days"))
	for host: String in HostMind.host_codes(state):
		var held: int = state.ai_hosts[host].units
		if held < 0 or not has_one(repo, state, host) or is_burnt(repo, state, host):
			continue
		var now := maxi(held, mini(held + need_of(repo, state, host, days), __most(repo, state, host)))
		if now != held:
			HostMind.edit_of(state, host).put_depot(now)


## `units` that `host` or the host that left it had in a town of its own go to its depot, over what that would hold; to
## nobody, where it has none or a burned one.
static func take_in(repo: DataRepository, state: GameState, host: String, units: int) -> void:
	var owner := HostMind.parent_of(state, host) if host != "" else ""
	if units > 0 and owner != "" and has_one(repo, state, owner) and not is_burnt(repo, state, owner):
		var mind := HostMind.edit_of(state, owner)
		mind.put_depot(maxi(mind.units, 0) + units)


## Takes up to `units` out of the depot of `host`; what was there of them.
static func draw(state: GameState, host: String, units: int) -> int:
	var got := clampi(units, 0, maxi(state.ai_hosts[host].units, 0))
	if got > 0:
		var mind := HostMind.edit_of(state, host)
		mind.put_depot(mind.units - got)
	return got


## Each of the host's columns is given what it lacks of the supplies it would start a campaign with, out of the
## depot; when that holds too little for all, each the same part of it.
static func stock_up(repo: DataRepository, state: GameState, host: String) -> void:
	var live := ArmySystem.live_regiments(repo, state, host)
	var lacks: Array = live.map(func(code: String) -> int:
		var full := ArmySystem.starting_state(repo, Units.row(repo, code, state), state)
		return maxi(0, full.supplies - state.foes[code].supplies))
	var wanted: int = lacks.reduce(func(sum: int, units: int) -> int: return sum + units, 0)
	var shares := MilitaryRoster.apportion(lacks, draw(state, host, wanted))
	for i in live.size():
		if int(shares[i]) > 0:
			Regiment.edit_of(state, live[i]).supplies += int(shares[i])


## The first day on which the depot of `host` holds enough for it to set out, its realm bringing its share meanwhile;
## 0 for one that does already, one that needs none, one nobody is left of, and one with no depot on record, which gets a
## full one (ensure).
static func __ready_on(repo: DataRepository, state: GameState, host: String) -> int:
	var use := __month_use(repo, state, host)
	var share := __need(use, int(repo.bal("host_depot_refill_days")))
	var set_out := int(repo.bal("host_set_out_days"))
	var mind := HostMind.of(state, host)
	if not has_one(repo, state, host) or __lasts(state, host, use) >= set_out or share <= 0 or mind.units < 0:
		return 0
	var from := mind.burnt_day + int(repo.bal("host_depot_burnt_days")) if is_burnt(repo, state, host) else state.absolute_day()
	var short := __need(use, set_out) - maxi(mind.units, 0)
	@warning_ignore("integer_division")  # whole months, rounded up
	var months := (maxi(short, 1) + share - 1) / share
	return Calendar.absolute_day(Calendar.tick_of_day(from) + months, 1)


static func __most(repo: DataRepository, state: GameState, host: String) -> int:
	return need_of(repo, state, host, HostMind.doctrine_of(repo, state, host).depot_days)


## What `use` a month comes to in `days` days.
static func __need(use: int, days: int) -> int:
	@warning_ignore("integer_division")  # whole units
	return use * days / Calendar.DAYS_PER_TICK


## How many days the depot of `host` lasts at `use` a month.
static func __lasts(state: GameState, host: String, use: int) -> int:
	@warning_ignore("integer_division")  # whole days
	return maxi(state.ai_hosts[host].units, 0) * Calendar.DAYS_PER_TICK / use if use > 0 else 0


static func __month_use(repo: DataRepository, state: GameState, host: String) -> int:
	var use := 0
	for code: String in HostMind.columns_of(state, host):
		if Units.can_fight(repo, state, code):
			use += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return use
