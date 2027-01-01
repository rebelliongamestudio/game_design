class_name ArmyStores
extends RefCounted
## A regiment's supplies and morale: what it uses a month, what it eats a day,
## the days its stores last and the load it carries, and how hunger and
## stores move its morale. Static and pure;
## the month's settlement is ArmySystem.settle_month.

## Supplies a regiment uses in a month: living personnel weighted by identity
## (noble_quality.csv) times the per-head use and height tier of the cell it
## stands on NOW (position_of; the pack's own quarters when `state` is null —
## a campaign's opening stores, a regiment with no state)
## (data/army/army_height_supply.csv) — a fleet is not scaled. ONE rounding,
## at the end: two per-mille divisions in a row lost heads a first regiment's
## worth of supply to truncation twice.
static func supply_use(repo: DataRepository, reg: Unit, state: GameState = null) -> int:
	var supply_milli := ArmySystem.personnel_capacity(repo, reg) * 1000 if state == null \
		else MilitaryQuality._supply_milli(repo, state, reg.regiment_code)
	if state != null:
		supply_milli += PrisonerBurden.supply_milli(repo, state, reg.regiment_code)
	var per_head := int(repo.bal("army_supply_per_head_permille"))
	var terrain := ArmyTerrain.height_tier(repo, reg, state).supply_permille
	if supply_milli <= 0 or per_head <= 0 or terrain <= 0:
		return 0
	# One final rounding, with one grain unit as the minimum positive ration:
	# living remnants cannot become exempt from hunger through truncation.
	@warning_ignore("integer_division")
	return maxi(1, supply_milli * per_head * terrain / 1_000_000_000)

## supply_use of the regiment of row `reg` for the parts of one day: `today` keeps it between them, on its own
## day and until its men move.
static func use_today(repo: DataRepository, state: GameState, reg: Unit, today: SupplyToday) -> int:
	var use := today.use_kept(state, reg.regiment_code)
	if use < 0:
		use = supply_use(repo, reg, state)
		today.keep_use(reg.regiment_code, use)
	return use

## The supplies a regiment eats on day `day` (1..DAYS_PER_TICK) of a month
## whose use is `use`: the month spread over its days in whole supplies, so
## the thirty days sum to exactly `use`.
static func day_bite(use: int, day: int) -> int:
	var n := Calendar.DAYS_PER_TICK
	var d := clampi(day, 1, n)
	@warning_ignore("integer_division")  # whole supplies, the month exact
	return use * d / n - use * (d - 1) / n


## One DAY of eating for every regiment of the player's realm, in code order
## (TickEngine, every day of the thirty, the tick's included): today's share of
## the month's use where it stands now.
static func eat_day(repo: DataRepository, state: GameState, today := SupplyToday.new()) -> void:
	ArmySystem.ensure(repo, state)
	var codes := state.force.regiments.keys()
	codes.sort()
	for c in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null:
			continue
		__eat(state, Regiment.edit_of(state, code), use_today(repo, state, reg, today))


## One regiment's meal of the day now running, written to its record `entry`, taken with
## Regiment.edit_of (a player's or a foe's — EnemyHostMarch feeds the hosts through this): today's
## share (day_bite) of the month's use where it stands now, or `permille` of it, never below 0.
static func eat_one(repo: DataRepository, state: GameState, reg: Unit, entry: Regiment, permille := 1000) -> void:
	__eat(state, entry, supply_use(repo, reg, state), permille)


static func __eat(state: GameState, entry: Regiment, use: int, permille := 1000) -> void:
	@warning_ignore("integer_division")  # whole units, rounded up
	var eaten := (day_bite(use, state.day) * permille + 999) / 1000
	take_supplies(entry, eaten)


## Moves the morale of `entry`, a regiment taken with Regiment.edit_of, by `by`, held 0 to 100. Gives what it moved.
static func move_morale(entry: Regiment, by: int) -> int:
	var before := entry.morale
	set_morale(entry, before + by)
	return entry.morale - before


## The morale of `entry` is `to`, held 0 to 100.
static func set_morale(entry: Regiment, to: int) -> void:
	entry.morale = clampi(to, 0, 100)


## `units` more supplies for `entry`. How much it may hold (max_units) is for who brings them to ask.
static func add_supplies(entry: Regiment, units: int) -> void:
	entry.supplies += units


## `entry` has `units` fewer supplies, never less than none.
static func take_supplies(entry: Regiment, units: int) -> void:
	entry.supplies = maxi(0, entry.supplies - units)


## `entry` has `units` supplies.
static func set_supplies(entry: Regiment, units: int) -> void:
	entry.supplies = units


## `entry` is to carry the supplies of `days` days, by the order `order_id`; an order with a lower number is void from now on.
static func set_load(entry: Regiment, days: int, order_id: int) -> void:
	entry.carry_days = days
	entry.carry_order_id = order_id


## The days in hand of a regiment with no one left to feed.
const NO_ONE_EATS := 999

## Whole days a regiment's `supplies` last at `use` a month: never saved,
## always read off the units.
static func days_in_hand(supplies: int, use: int) -> int:
	if use <= 0:
		return NO_ONE_EATS
	@warning_ignore("integer_division")  # whole days
	return maxi(supplies, 0) * Calendar.DAYS_PER_TICK / use

## The most units a regiment of `use` a month can carry: army_supply_max_days.
static func max_units(repo: DataRepository, use: int) -> int:
	@warning_ignore("integer_division")  # whole supplies
	return use * int(repo.bal("army_supply_max_days")) / Calendar.DAYS_PER_TICK

## A regiment's carried-load order, the default for no regiment.
static func carry_of(repo: DataRepository, entry: Regiment) -> int:
	return entry.carry_days if entry != null else int(repo.bal("army_carry_default_days"))

## The march's per-mille under a carried load (data/army/army_carry_loads.csv):
## the row with the most days not above `carry_days`; 1000 with no rows.
static func load_permille(repo: DataRepository, carry_days: int) -> int:
	var out := 1000
	for load in repo.army_carry_loads:
		if load.days <= carry_days:
			out = load.pace_permille
	return out

## The map's yellow bar: days in hand over the carried load, per mille,
## capped at 1000 — it falls a little every day the column eats.
static func _stores_permille(_repo: DataRepository, supplies: int, use_per_month: int, carry_days: int) -> int:
	if use_per_month <= 0:
		return 1000
	var full := maxi(1, carry_days)
	@warning_ignore("integer_division")  # whole per-mille
	return clampi(maxi(supplies, 0) * Calendar.DAYS_PER_TICK * 1000 / (use_per_month * full), 0, 1000)

## A day of hunger for every land regiment of the player's realm, in code
## order: under army_supply_low_days days in hand morale falls
## army_morale_hungry_day, at none army_morale_starving_day instead. One that was
## brought its whole ration (`today`) has eaten its fill, whatever it holds in reserve.
static func hunger_day(repo: DataRepository, state: GameState, today := SupplyToday.new()) -> void:
	var codes := state.force.regiments.keys()
	codes.sort()
	for c in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null or reg.is_naval:
			continue
		var use := use_today(repo, state, reg, today)
		if use <= 0:
			continue   # it eats nothing: it never starves
		if today.brought_ration(state, code):
			continue
		var loss := hunger_loss(repo, state.force.regiments[code].supplies, use)
		if loss > 0:
			move_morale(Regiment.edit_of(state, code), -loss)


## The morale a day costs a unit, the crown's or a foe's, that holds `supplies` and was not brought its ration:
## army_morale_starving_day with none, army_morale_hungry_day under army_supply_low_days days in hand.
static func hunger_loss(repo: DataRepository, supplies: int, use: int) -> int:
	if supplies <= 0:
		return int(repo.bal("army_morale_starving_day"))
	return int(repo.bal("army_morale_hungry_day")) if days_in_hand(supplies, use) < int(repo.bal("army_supply_low_days")) else 0


## Where a regiment's morale is heading: from army_morale_starving with no
## stores to army_morale_fed with full ones, higher in garrison.
static func morale_mark(repo: DataRepository, score: int, garrison: bool) -> int:
	var lo := int(repo.bal("army_morale_starving"))
	var hi := int(repo.bal("army_morale_fed"))
	@warning_ignore("integer_division")
	var mark := lo + (hi - lo) * clampi(score, 0, 1000) / 1000
	if garrison:
		mark += int(repo.bal("army_morale_garrison_bonus"))
	return clampi(mark, 0, 100)

## One month's drift of morale toward its mark, never overshooting.
static func _drift_morale(morale: int, mark: int, step: int) -> int:
	if morale < mark:
		return mini(morale + step, mark)
	return maxi(morale - step, mark)

## well_fed / short_rations / starving — the band a supply score falls in
## (data/army/army_morale_bands.csv, highest min_score first); a message
## names it as a `band` param, worded army.morale.<band>.
static func morale_band(repo: DataRepository, score: int) -> String:
	for one in repo.army_morale_bands:
		if score >= one.min_score:
			return one.band
	return ""


## Supplies as a score, per mille:
## full at army_supply_low_days days in hand or more, falling linearly to 0
## at none — only a hungry column is slowed and loses heart. A banner that
## uses nothing never runs short.
static func supply_score(repo: DataRepository, supplies: int, use_per_month: int) -> int:
	if use_per_month <= 0:
		return 1000
	var low := maxi(1, int(repo.bal("army_supply_low_days")))
	@warning_ignore("integer_division")  # whole per-mille
	return clampi(maxi(supplies, 0) * Calendar.DAYS_PER_TICK * 1000 / (use_per_month * low), 0, 1000)


## Any land regiment under army_supply_low_days days in hand (TriggerDsl
## host_hungry; the line hunger_day starts taking morale at).
static func any_hungry(repo: DataRepository, state: GameState) -> bool:
	var low := int(repo.bal("army_supply_low_days"))
	for code: String in state.force.regiments:
		var reg := Units.row(repo, code, state)
		if reg == null or reg.is_naval:
			continue
		if days_in_hand(state.force.regiments[code].supplies, supply_use(repo, reg, state)) < low:
			return true
	return false


## The hungriest live column of a host: its whole days in hand; -1 with none.
static func least_days(repo: DataRepository, state: GameState, host_code: String, after_meal := false) -> int:
	var least := -1
	for c: String in ArmySystem.live_regiments(repo, state, host_code):
		var use := supply_use(repo, Units.row(repo, c, state), state)
		var supplies: int = state.force.foes[c].supplies
		if after_meal:
			supplies = maxi(0, supplies - day_bite(use, state.day))
		var days := days_in_hand(supplies, use)
		least = days if least < 0 else mini(least, days)
	return least


## The mean morale of a host's live columns, whole points; 0 with none.
static func mean_morale(repo: DataRepository, state: GameState, host_code: String) -> int:
	var live := ArmySystem.live_regiments(repo, state, host_code)
	var sum := 0
	for c: String in live:
		sum += state.force.foes[c].morale
	@warning_ignore("integer_division")  # whole points
	return sum / maxi(1, live.size())
