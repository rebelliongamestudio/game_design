class_name RaidSystem
extends RefCounted
## Raiding and spoils. A host in mode __RAID (EnemyAi sets it on arrival at an open manor —
## an empty town is besieged instead, its militia raised; SiegeSystem when a garrison
## marches off) that stands at its target lives off it, a day at a time:
##
##   cap   = month x raid_plunder_permille / 1000      (the manor's share)
##   take  = min(cap, month x raid_plunder_permille x n / (1000 x 30)) - taken
##
## `month` is the manor's MONTH in whole gold — its tax and its goods' worth,
## ManorBars._worth_of(ManorEconomy.line_of(...)), read, never rounded again
## (invariant 11) — `n` the host's raid days on the manor, `taken` what it has
## had of it: whole gold every day, the remainders carried on the running sum,
## and never more than the share of the month from one manor (summed over every
## host). Of the take, raid_supply_permille is FOOD: units at a supply unit's
## gold (army_supply_gold_permille), loaded into the host's live columns by
## their free room (never past army_supply_max_days); the rest — and what they
## cannot carry — is the host's `plunder`. The crown's books lose it as a ledger
## line WITH a reason (WorldLedger.apply, source "raid"): the lord's purse the
## whole take when the crown's house holds the manor, else the treasury its
## crown_share_permille of it (on the running sum) and the house that holds the
## manor the rest, as far as its purse goes. The first take from a manor marks
## it `Raided` (Hazards, public, id raided_<cell>). A host that has stripped its
## manor bare — or whose target is no longer the crown's — sets out again
## (__ADVANCE, no target, thinks at once) and never chooses that manor again
## (EnemyTargets._candidates skips it).
##
## A host __BEATEN by the crown (a column routed, retreating or broken in a
## battle, UnitLeft) hands battle_spoils_permille of its plunder to
## the crown's strategic stores, with its reason; its plunder is gone, so it
## pays once. Whole numbers, host code order, no random number.
##
## Saved: EnemyHost.plunder (gold), HostMind.raided
## (manor cell as a string -> HostMind._Raid: days, taken).

const __RAID := "RAID"
const __ADVANCE := "ADVANCE"
const __KIND := "Raided"
## How a column leaves a battle beaten (BattleRetreat._exit_why).
const __BEATEN := ["rout", "retreat", "broken"]


## The share of a manor's month a raid can take: month x permille / 1000.
static func _cap_of(month: int, permille: int) -> int:
	@warning_ignore("integer_division")  # whole gold
	return maxi(0, month) * maxi(0, permille) / 1000


## One day's take from a manor of `month` gold on the host's day `days_done` + 1
## there, `taken` already had: the running sum's share of the cap, rounded down
## once, less what was taken; never below 0.
static func _take_on(month: int, permille: int, days_done: int, taken: int) -> int:
	@warning_ignore("integer_division")  # whole gold, the remainder carried
	var due := maxi(0, month) * maxi(0, permille) * (days_done + 1) / (1000 * Calendar.DAYS_PER_TICK)
	return maxi(0, mini(_cap_of(month, permille), due) - taken)


## The food a take of `take` gold makes: supply_permille of it, in units at
## `gold_permille` (a unit's gold, per mille).
static func _food_units(take: int, supply_permille: int, gold_permille: int) -> int:
	@warning_ignore("integer_division")  # whole units
	return maxi(0, take) * maxi(0, supply_permille) / maxi(1, gold_permille)


## The whole gold `units` of food cost the plunder (a part of a gold is a whole one).
static func _food_gold(units: int, gold_permille: int) -> int:
	@warning_ignore("integer_division")  # rounded up
	return (maxi(0, units) * maxi(0, gold_permille) + 999) / 1000


## What every host has taken of manor `cell`.
static func _taken_of(state: GameState, cell: int) -> int:
	var key := str(cell)
	var total := 0
	for h: Variant in state.force.hosts:
		var rec: HostMind._Raid = state.enemy.minds[h].raided.get(key)
		total += rec.taken if rec != null else 0
	return total


## True when a host has raided manor `cell` and nothing of its share is left.
static func _stripped(repo: DataRepository, state: GameState, cell: int) -> bool:
	var key := str(cell)
	var raided := false
	for h: Variant in state.force.hosts:
		raided = raided or state.enemy.minds[h].raided.has(key)
	if not raided:
		return false
	return _taken_of(state, cell) >= _cap_of(ManorBars.month_of(repo, state, cell), int(repo.bal("raid_plunder_permille")))


## The Raided hazard's id for manor `cell`.
static func _hazard_id(cell: int) -> String:
	return "raided_%d" % cell


## Today's take of a host in __RAID at its target (0 for anything else), with
## all that goes with it: the food loaded, the plunder, the crown's ledger
## line, the Raided hazard on the first take.
static func _day_take(repo: DataRepository, state: GameState, host_code: String) -> int:
	var haul := __take(repo, state, host_code)
	return haul.take if haul != null else 0


## The crown beat `host_code` at `place`: battle_spoils_permille of its plunder
## into the crown's strategic stores (WorldLedger, reason "spoils: <host>
## routed at <place>"), its plunder gone. 0 for a winner that is not the
## player's realm, or a host with no plunder; once (nothing is left after).
static func _spoils(repo: DataRepository, state: GameState, host_code: String, winner: String,
		place: Variant = "") -> int:
	if not state.force.hosts.has(host_code) or winner != repo.resolve_realm("player_realm"):
		return 0
	var plunder: int = state.force.hosts[host_code].plunder
	if plunder <= 0:
		return 0
	@warning_ignore("integer_division")  # whole gold
	var got := plunder * int(repo.bal("battle_spoils_permille")) / 1000
	state.force.host_to_write(host_code).add_plunder(-plunder)
	if got > 0:
		WorldLedger.apply(repo, state, "metrics.strategic", float(got),
			Msg.make("world.reason.spoils", {"host": SiegeSystem.host_label(repo, state, host_code), "place": place}), "spoils")
	return got


## What a host took of a manor in a day.
class Taking:
	extends RefCounted
	var host := ""
	var cell := -1
	var worth := 0     ## in gold, of all it took
	var food := 0      ## units its columns loaded
	var plunder := 0   ## what it carries by now
	var debit := 0     ## gold that `purse` lost
	var purse := ""


## The raids' day, run once a day right after SiegesDay.settle_day. Host code order:
##  1. a host beaten by the crown today pays its spoils, which is told (SpoilsPaid);
##  2. a host in __RAID takes its day; its first at a manor is told (RaidBegun);
##  3. a host in __RAID whose manor is stripped bare or no longer the crown's
##     sets out again: __ADVANCE, target dropped, think_day 0 (HostIntent,
##     which tells it).
## Returns what each took.
static func settle_day(repo: DataRepository, state: GameState) -> Array[Taking]:
	var takings: Array[Taking] = []
	var left := EnemyListener._units_left(state)   # taken even when there is no host: the inbox is a day's
	if state.force.hosts.is_empty():
		return takings
	var beaten := __beaten(repo, state, left)
	var today := state.absolute_day()
	for h: String in EnemyHost.host_codes(state):
		var record := state.force.host_to_write(h)
		if beaten.has(h):
			var b := beaten[h]
			var plunder := record.plunder
			var place: Variant = MapManors.field_label(repo, state, b.town, Vector2i(b.place_x_m, b.place_y_m))
			# men who only harried him never came to his baggage
			var got := 0 if SmallForce.harried(repo, state, b.battle_id) \
				else _spoils(repo, state, h, repo.resolve_realm("player_realm"), place)
			if got > 0:
				NewsBus.post(repo, state, SpoilsPaid._of(h, b.battle_id, got, plunder, place, Vector2i(b.place_x_m, b.place_y_m)))
		if record.mode != __RAID:
			continue
		var r := __take(repo, state, h)
		if r != null:
			var at := MapManors.target_point_m(repo, record.target_kind, record.target_id)
			if r.begun:
				NewsBus.post(repo, state, RaidBegun._of(h, r.cell, MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, at)), at))
			var taken := Taking.new()
			taken.host = h
			taken.cell = r.cell
			taken.worth = r.take
			taken.food = r.food
			taken.plunder = record.plunder
			taken.debit = r.debit
			taken.purse = r.purse
			takings.append(taken)
		var why := __done_why(repo, state, h)
		if why != "":
			record.choose_again()
			HostIntent.turn(repo, state, h, __ADVANCE, why)
	return takings


## --- inside ------------------------------------------------------------------

## The host's target manor cell (a town's own manor), -1 for none.
static func __cell_of(repo: DataRepository, state: GameState, record: EnemyHost) -> int:
	if record.target_id == "":
		return -1
	return MapManors.target_cell(repo, record.target_kind, record.target_id)


## Why a RAIDing host leaves its target, "" while it stays: the target no
## longer the crown's, or its manor stripped bare.
static func __done_why(repo: DataRepository, state: GameState, h: String) -> String:
	var record := EnemyHost.of(state, h)
	var cell := __cell_of(repo, state, record)
	if cell < 0 or not SiegeSystem.target_held(repo, state, record.target_kind, record.target_id):
		return "the target is no longer the enemy's"
	if _stripped(repo, state, cell):
		return "the manor is stripped bare"
	return ""


## True while a host can raid its target today: a live column stands at it
## (within battle_contact_km of its point, or a town's reach), none of its
## columns is in a battle or falling back beaten.
static func __at_target(repo: DataRepository, state: GameState, h: String, record: EnemyHost) -> bool:
	var live := ArmySystem.live_regiments(repo, state, h)
	if live.is_empty():
		return false
	for c: String in EnemyHost.regiments_of(state, h):
		if state.force.foes[c].tie.disengaging == 1 \
				or Battle.of(state, c) != null:
			return false
	var kind := record.target_kind
	var id := record.target_id
	var at := MapManors.target_point_m(repo, kind, id)
	var reach := int(round(repo.bal("battle_contact_km") * 1000.0))
	for c: String in live:
		if kind == EnemyHost.KIND_TOWN and SiegeGround.at_town(repo, state, c, id):
			return true
		var e: Regiment = state.force.foes[c]
		var dx := e.x_m - at.x
		var dy := e.y_m - at.y
		if dx * dx + dy * dy <= reach * reach:
			return true
	return false


## What a host took in a day at its target.
class __Haul:
	extends RefCounted
	var cell := -1
	var take := 0         ## gold, of all it took
	var begun := false    ## its first day there
	var food := 0         ## units its columns loaded, and their gold
	var food_gold := 0
	var debit := 0        ## the crown's share of the loss, and the purse it left
	var purse := ""


## A host's day at its target: null when it takes nothing today (not raiding,
## not there, the target lost).
static func __take(repo: DataRepository, state: GameState, h: String) -> __Haul:
	if not state.force.hosts.has(h):
		return null
	var record := EnemyHost.of(state, h)
	if record.mode != __RAID:
		return null
	var cell := __cell_of(repo, state, record)
	if cell < 0 or not SiegeSystem.target_held(repo, state, record.target_kind, record.target_id) \
			or not __at_target(repo, state, h, record):
		return null
	var permille := int(repo.bal("raid_plunder_permille"))
	var month := ManorBars.month_of(repo, state, cell)
	var key := str(cell)
	var rec: HostMind._Raid = state.enemy.mind_of(h).raided.get(key)
	var days := rec.days if rec != null else 0
	var before := rec.taken if rec != null else 0
	var take := _take_on(month, permille, days, before)
	take = mini(take, maxi(0, _cap_of(month, permille) - _taken_of(state, cell)))
	var begun := days == 0
	state.enemy.mind_to_write(h)._note_raid(key, take)
	__mark(repo, state, cell, h)
	var haul := __Haul.new()
	haul.cell = cell
	haul.take = take
	haul.begun = begun
	__feed(repo, state, h, haul)
	state.force.host_to_write(h).add_plunder(take - haul.food_gold)
	__debit(repo, state, h, before, haul)
	return haul


## Loads the take's food into the host's live columns by their free room (never
## past army_supply_max_days, MilitaryRoster.apportion). Land that foragers stripped
## (Province.stripped) has so much the less food to take.
static func __feed(repo: DataRepository, state: GameState, h: String, haul: __Haul) -> void:
	var gp := int(repo.bal("army_supply_gold_permille"))
	var stripped := Forage.stripped(state, state.land.province_of(haul.cell))
	@warning_ignore("integer_division")  # whole units
	var units := _food_units(haul.take, int(repo.bal("raid_supply_permille")), gp) * (1000 - stripped) / 1000
	var live := ArmySystem.live_regiments(repo, state, h)
	var rooms: Array = []
	var room := 0
	for c: String in live:
		var e: Regiment = state.force.foes[c]
		var use := ArmyStores.supply_use(repo, Units.row(repo, c, state), state)
		var free := maxi(0, ArmyStores.max_units(repo, use) - e.supplies)
		rooms.append(free)
		room += free
	var carried := mini(units, room)
	var shares := MilitaryRoster.apportion(rooms, carried)
	for i in live.size():
		ArmyStores.add_supplies(Regiment.edit_of(state, live[i]), int(shares[i]))
	haul.food = carried
	haul.food_gold = mini(haul.take, _food_gold(carried, gp))


## The crown's ledger line for the take: the lord's purse the whole take when
## the crown's house holds the manor, else the treasury its
## crown_share_permille of it, on the host's running sum there; the rest comes
## out of the purse of the house that holds the manor.
static func __debit(repo: DataRepository, state: GameState, h: String, before: int, haul: __Haul) -> void:
	var cell := haul.cell
	var take := haul.take
	var path := "metrics.lord_gold"
	var gold := take
	var crowns := MapManors.is_crowns(repo, state, cell)
	if not crowns:
		path = "metrics.treasury"
		var share := int(repo.bal("crown_share_permille"))
		@warning_ignore("integer_division")  # whole gold on the running sum
		gold = (before + take) * share / 1000 - before * share / 1000
	if gold > 0:
		WorldLedger.apply(repo, state, path, -float(gold),
			Msg.make("world.reason.raided", {"host": SiegeSystem.host_label(repo, state, h), "manor": cell}), "raid")
	if not crowns:
		HouseContract.pay_out(repo, state, MapManors.owner_of(repo, state, cell), take - gold)
	haul.debit = gold
	haul.purse = path.trim_prefix("metrics.")


## The manor's Raided hazard, once (the kind's months from this tick).
static func __mark(repo: DataRepository, state: GameState, cell: int, h: String) -> void:
	var id := _hazard_id(cell)
	if state.country.hazards.has(id):
		return
	Hazards.add(state, id, __KIND, Msg.make("hazard.label.raid", {"manor": cell}), [cell], state.tick,
		HazardKind.find(repo, __KIND).end_from(state.tick), "raid:" + h)


## The hosts the crown beat in today's battles: a column of theirs left a
## battle beaten (rout, retreat, broken), with enough of its men in it (EnemyAnswer._beaten_by)
## — host -> news of that battle (its number, its place).
static func __beaten(repo: DataRepository, state: GameState, left: Array[UnitLeft]) -> Dictionary[String, UnitLeft]:
	var out: Dictionary[String, UnitLeft] = {}
	var battles := UnitLeft.by_battle(left)
	for id in battles:
		var lost := {}   # host -> its columns that left so
		for gone: UnitLeft in battles[id]:
			var foe: Regiment = state.force.foes.get(gone.code)
			if gone.why in __BEATEN and foe != null and foe.host != "":
				lost.get_or_add(foe.host, []).append(gone.code)
		for h: String in lost:
			if not out.has(h) and EnemyAnswer._beaten_by(repo, state, h, id, lost[h]):
				out[h] = battles[id][0]
	return out
