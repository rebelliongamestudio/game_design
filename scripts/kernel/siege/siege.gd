class_name Siege
extends StateRecord
## One besieged town's record (SiegeData).
## A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read its fields, write it only
## through its methods, on the record SiegeData.siege_to_write hands out.
##
## The sides: `town`, `attacker` and `defender` (kingdom codes; the defender is the town's
## holder when it opened, MapOwnership.town_holder: the occupier for an occupied town), `hosts`
## (the AI hosts in it, code order), `units` (a crown besieger's unit codes, code order; empty
## for the AI) and `task_id` ("" for the AI). The figures: `days`, `integrity` (0..1000, set
## at the opening: 1000 for walls or a citadel, else 0), `assault` (the
## next day's battles may storm), `assault_due` (an assault owed), `starved` (the hunger was
## told). The defence it raised: `militia` (TownMilitia.raise) and `woken` (TownMilitia.wake).
## The men's plan and its cuts: `alloc` (tactic code -> men), `plan_order` (the king's, SiegeOrders)
## and `history` (SiegeTactics).
## The bombardment: `engines_built`, `engine_work`, `engine_wear`, `breach`
## (SiegeTactics._bombard). The storm: `ladders` (the man-days of work in them,
## SiegeTactics._make_ladders) and `quiet_days` (days of siege since it opened or was last
## stormed). The blockade: `entries` and `stores` (SiegeBlockade). The besieger's last offer to the
## town and its answer: `terms` (SiegeTerms). The mine: `mine` (the man-days of work in it) and `tunnel`
## (what the danger in it has come to) (SiegeMine).
##
## The flags are saved as true or false. A host that has left is in `untold` until the siege's end has been told
## of it (drop).

## Two groups of a town's entries (Entry.group) that no convoy uses: the open country and the sea.
const COUNTRYSIDE := "countryside"
const SEA := "searoutes"

## Two kinds of a line of its history (Line.kind): the crown's guns are served before the town, or gone from it.
const GUNS_HERE := "guns_here"
const GUNS_LEFT := "guns_left"

var town := ""
var attacker := ""
var defender := ""
var hosts: Array[String] = []
var units: Array[String] = []
var task_id := ""
var opened_day := 0
var days := 0
var integrity := 0
var assault := false
var assault_due := false
var starved := false
var militia: Array[String] = []
var woken: Array[String] = []
@export_group(_UNLESS_AT_REST)
## Tactic code -> the men put to it (SiegeTactics); empty for no plan received.
var alloc: Dictionary = {}
var untold: Array[String] = []  ## the hosts that have left and whose siege's end is still to be told
var history: Array[Line] = []
var engines_built := 0
var engine_work := 0
var engine_wear := 0
var breach := false
var ladders := 0
var quiet_days := 0
## The courier who brought the king's plan (`alloc`): one sent before him changes it no more.
var plan_order := 0
## Entry id (a pack route's code, or COUNTRYSIDE) -> its entry.
var entries: Dictionary[String, Entry] = {}
## A town with no TownStores: its food left, supply units; a crown town keeps 0.
var stores := 0
## Null while the besieger has offered none.
var terms: SiegeOffer = null
var mine := 0
## Null until the mine is first looked at.
var tunnel: SiegeTunnel = null


## A way into the town (SiegeBlockade._entries_of): its route's group, its point in whole metres,
## its share of the town's inflow (per mille, the town's entries sum to 1000), and the
## besieging unit holding it shut ("" while open).
class Entry:
	extends StateRecord
	var group := ""
	var x_m := 0
	var y_m := 0
	var inflow_share := 0
	var closed_by := ""

	static func make(group_code: String, at: Vector2i, share: int) -> Entry:
		var e := Entry.new()
		e.group = group_code
		e.x_m = at.x
		e.y_m = at.y
		e.inflow_share = share
		return e

	func clone() -> Entry:
		return super() as Entry


## A reasoned line of the siege's history (SiegeTactics), of one `kind`: a cut of the men's
## plan (`alloc_cut`: `tactic`, `from` and `to` men), an engine built or worn (`engine_built`,
## `engine_worn`: `engines`, how many stand after it), the breach (`breach`: `integrity`), the
## ladders ready or lost in a storm thrown back (`ladders_ready`, `ladders_lost`), the crown's guns come or
## gone (GUNS_HERE, GUNS_LEFT), the answer to a mine's danger and what came of it (`tunnel_…`, SiegeMine.__LINES).
## A line saves only the fields its kind has.
class Line:
	extends StateRecord
	var day := 0
	var kind := ""
	@export_group(_UNLESS_AT_REST)
	var tactic := ""
	var from := 0
	var to := 0
	var engines := 0
	var integrity := 0
	var reason: Variant = ""

	static func cut(today: int, tactic_code: String, had: int, has: int, why: Variant) -> Line:
		var l := __line(today, "alloc_cut", why)
		l.tactic = tactic_code
		l.from = had
		l.to = has
		for f: String in ["tactic", "from", "to"]:
			l._hold(f)
		return l

	## An engine built or worn: `engine_built` or `engine_worn`, with the engines standing after.
	static func of_engines(today: int, what: String, standing: int, why: Variant) -> Line:
		var l := __line(today, what, why)
		l.engines = standing
		l._hold("engines")
		return l

	static func breached(today: int, left: int, why: Variant) -> Line:
		var l := __line(today, "breach", why)
		l.integrity = left
		l._hold("integrity")
		return l

	## The ladders ready or lost: `ladders_ready` or `ladders_lost`.
	static func of_ladders(today: int, what: String, why: Variant) -> Line:
		return __line(today, what, why)

	static func of_tunnel(today: int, what: String, why: Variant) -> Line:
		return __line(today, what, why)

	## The crown's guns come or gone: GUNS_HERE or GUNS_LEFT.
	static func of_guns(today: int, what: String, why: Variant) -> Line:
		return __line(today, what, why)

	static func __line(today: int, what: String, why: Variant) -> Line:
		var l := Line.new()
		l.day = today
		l.kind = what
		l.reason = why
		return l

	func clone() -> Line:
		return super() as Line


func _new_part(field: String) -> StateRecord:
	match field:
		"terms": return SiegeOffer.new()
		"tunnel": return SiegeTunnel.new()
	return super._new_part(field)


static func from_dict(d: Dictionary) -> Siege:
	var s := Siege.new()
	s.read(d)
	return s


func clone() -> Siege:
	return super() as Siege


## A record as it stands when the siege opens: it saves its plan and its bombardment from the first day.
static func _opened(town_code: String, by: String, held_by: String, today: int, has_walls: bool) -> Siege:
	var rec := Siege.new()
	rec.town = town_code
	rec.attacker = by
	rec.defender = held_by
	rec.opened_day = today
	rec.integrity = 1000 if has_walls else 0
	for f: String in ["alloc", "history", "engines_built", "engine_work", "engine_wear", "breach", "ladders", "quiet_days"]:
		rec._hold(f)
	return rec


# --- The sieges there are ----------------------------------------------------------
# What is handed out is to be read; only the sieges' own files write a record.


## The ids of the records, in the order the sieges began.
static func ids(state: GameState) -> Array[String]:
	return state.siege.sieges.keys()


## The record `id`, null for none.
static func by_id(state: GameState, id: String) -> Siege:
	return state.siege.sieges.get(id)


## The id of `town_code`'s record, "" for none.
static func of_town(state: GameState, town_code: String) -> String:
	for id in state.siege.sieges:
		if state.siege.sieges[id].town == town_code:
			return id
	return ""


## The record of `town_code`, null for none.
static func at_town(state: GameState, town_code: String) -> Siege:
	for id in state.siege.sieges:
		if state.siege.sieges[id].town == town_code:
			return state.siege.sieges[id]
	return null


## The record `host` is in, or has left and is still to be told the end of; null for none.
static func of_host(state: GameState, host: String) -> Siege:
	for id in state.siege.sieges:
		var rec := state.siege.sieges[id]
		if host in rec.hosts or host in rec.untold:
			return rec
	return null


## The towns that have a record.
static func towns(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for rec: Siege in state.siege.sieges.values():
		out.append(rec.town)
	return out


## The militia units raised for a siege, code -> true.
static func militia_units(state: GameState) -> Dictionary:
	return __listed(state, "militia")


## The garrison units woken by a siege, code -> true.
static func woken_units(state: GameState) -> Dictionary:
	return __listed(state, "woken")


static func __listed(state: GameState, field: String) -> Dictionary:
	var out := {}
	for rec: Siege in state.siege.sieges.values():
		for code: String in rec.get(field):
			out[code] = true
	return out


# --- What others bring about -------------------------------------------------------


## The host leaves its town's record, which has its end still to tell (drop); the figures reset once no host is left.
static func leave(state: GameState, host: String) -> void:
	for id in ids(state):
		if not host in by_id(state, id).hosts:
			continue
		var rec := state.siege.siege_to_write(id)
		rec._remove_host(host)
		if rec.hosts.is_empty():
			WallDamage.leave(state, rec.town, rec.integrity, rec.breach)
			rec._reset_figures()


## The end has been told of `host`; the record goes once no host is in it and no other is still to be told of.
static func drop(state: GameState, host: String) -> void:
	for id in ids(state):
		if not host in by_id(state, id).untold:
			continue
		var rec := state.siege.siege_to_write(id)
		rec._told_of(host)
		if rec.hosts.is_empty() and not rec.untold.any(func(other: String) -> bool: return state.force.hosts.has(other)):
			state.siege.end(id)


## Of the crown's units besieging in record `id` only those of `codes` stay.
static func keep_units(state: GameState, id: String, codes: Array) -> void:
	state.siege.siege_to_write(id)._stay(codes)


# --- Reading ---------------------------------------------------------------------


## The per-mille share of the open entries (1000 with no entries).
func open_share() -> int:
	if entries.is_empty():
		return 1000
	var share := 0
	for e: String in entries:
		if entries[e].closed_by == "":
			share += entries[e].inflow_share
	return share


## How many of the town's ways are shut.
func closed_ways() -> int:
	return entries.values().filter(func(e: Entry) -> bool: return e.closed_by != "").size()


## Whether the blockade's entries and stores are set.
func has_blockade() -> bool:
	return holds("entries")


## Whether the town has agreed to open its gates and nobody fights for it meanwhile.
func has_agreed() -> bool:
	return terms != null and terms.stands()


## The works as an earlier siege left them (WallDamage): they are not whole when this one opens.
func _meet(damage: WallDamage) -> void:
	touch()
	integrity = damage.integrity
	breach = damage.breach


## The walls as a battle sees them: 0 once breached.
func standing_integrity() -> int:
	return 0 if breach else integrity


# --- Writing ---------------------------------------------------------------------


func _add_host(host: String) -> void:
	if host in hosts:
		return
	touch()
	untold.erase(host)
	hosts.append(host)
	hosts.sort()


## `host` leaves, and the end is still to be told of it.
func _remove_host(host: String) -> void:
	touch()
	hosts.erase(host)
	_owe_the_end(host)


func _owe_the_end(host: String) -> void:
	touch()
	if not host in untold:
		untold.append(host)


func _told_of(host: String) -> void:
	touch()
	untold.erase(host)


## Adds the crown's besieging units, code order.
func _add_units(codes: Array) -> void:
	touch()
	for c: String in codes:
		if not c in units:
			units.append(c)
	units.sort()


## Of the crown's besieging units those of `codes` stay.
func _stay(codes: Array) -> void:
	touch()
	units.assign(units.filter(func(c: String) -> bool: return c in codes))


func _set_task(task: String) -> void:
	touch()
	task_id = task


## The figures at rest: the last host left.
func _reset_figures() -> void:
	touch()
	days = 0
	assault = false
	assault_due = false
	starved = false
	engines_built = 0
	engine_work = 0
	engine_wear = 0
	ladders = 0
	quiet_days = 0
	mine = 0
	tunnel = null
	for f: String in ["engines_built", "engine_work", "engine_wear", "ladders", "quiet_days"]:
		_hold(f)


## One more day of the siege, and one more since its last storm.
func _count_day() -> void:
	touch()
	days += 1
	quiet_days += 1
	_hold("quiet_days")


## The town was stormed today.
func _note_storm() -> void:
	touch()
	quiet_days = 0
	_hold("quiet_days")


## The work in the ladders, man-days: 0 when a storm thrown back has lost them.
func _set_ladders(work: int) -> void:
	touch()
	ladders = work
	_hold("ladders")


## The work in the mine, man-days.
func _set_mine(work: int) -> void:
	touch()
	mine = work


## What the danger in the mine has come to, to write.
func _write_tunnel() -> SiegeTunnel:
	touch()
	if tunnel == null:
		tunnel = SiegeTunnel.new()
	return tunnel


func _owe_assault(owed: bool) -> void:
	touch()
	assault_due = owed


func _arm_assault(armed: bool) -> void:
	touch()
	assault = armed


## The hunger has been told.
func _mark_starved() -> void:
	touch()
	starved = true


## The men's plan for the day (SiegeTactics): tactic code -> men.
func _set_plan(plan: Dictionary) -> void:
	touch()
	alloc = plan.duplicate()
	_hold("alloc")


## The king's plan came with courier `courier`.
func _set_plan_order(courier: int) -> void:
	touch()
	plan_order = courier
	_hold("plan_order")


func _add_lines(lines: Array[Line]) -> void:
	touch()
	history.append_array(lines)
	_hold("history")


## The bombardment's day (SiegeTactics._bombard): the engines standing, the work towards the
## next, the wear on them, the walls; `breached` sets the breach for good.
func _bombarded(built: int, work: int, wear: int, walls: int, breached: bool) -> void:
	touch()
	engines_built = built
	engine_work = work
	engine_wear = wear
	integrity = walls
	breach = breach or breached
	for f: String in ["engines_built", "engine_work", "engine_wear", "breach"]:
		_hold(f)


## The blockade's opening (SiegeBlockade._ensure): the town's entries, all open, and its food.
func _set_blockade(ways: Dictionary[String, Entry], food: int) -> void:
	touch()
	entries = ways
	stores = food
	_hold("entries")
	_hold("stores")


## The besiegers holding each entry shut today: entry id -> unit code ("" for open).
func _close_entries(by: Dictionary) -> void:
	touch()
	for e: String in entries:
		entries[e].touch()
		entries[e].closed_by = String(by.get(e, ""))


func _set_stores(food: int) -> void:
	touch()
	stores = food
	_hold("stores")


## `offer` reaches the town today; `starving`: it has nothing left to eat.
func _put_terms(offer: SiegeOffer, today: int, starving: bool) -> void:
	touch()
	terms = offer.clone()
	terms._reach(today, starving)


## The terms, to write what came of them.
func _write_terms() -> SiegeOffer:
	touch()
	return terms


func _add_woken(codes: Array) -> void:
	touch()
	woken.append_array(codes)


func _add_militia(code: String) -> void:
	touch()
	militia.append(code)
