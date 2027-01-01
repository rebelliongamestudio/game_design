class_name EnemyHost
extends StateRecord
## A host at war with the crown, as anybody may find it: what it is about, where it is bound and what it has.
## `state.force.hosts[host code]`, a garrison's too (EnemyGarrison). What it thinks and remembers is its HostMind; the two
## come and go together (EnemyRoll.raise, EnemyRoll.dismiss).
## A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read its fields, write it only
## through its methods, on the record ForceData.host_to_write hands out.
##
## `mode` (MODE_*), which ForceData.turn_host alone writes; its target (`target_kind`, `target_id`, "" for
## none) and `think_day`, the day it last chose, or since when it gathers; `plunder`, whole gold; `parent`, the host a
## garrison came from; `kept_home`, why it never set out; `deployment`, its columns coming up
## before a town; `parley_after_day`, no talks before it.
## `units`: the supply units in the depot at its camp, -1 for a host that has none on record (HostDepots); `hunger`: how
## short of food it is (HUNGER). `burnt_day`: the day the crown last burned that depot (CampBurning), -1 until it has.

## The modes.
const MODE_ASSEMBLE := "ASSEMBLE"
const MODE_ADVANCE := "ADVANCE"
const MODE_DEPLOYING := "DEPLOYING"
const MODE_SIEGE := "SIEGE"
const MODE_RAID := "RAID"
const MODE_HOLD := "HOLD"
const MODE_RETREAT := "RETREAT"
const MODE_WITHDRAW := "WITHDRAW"
## A host that granted the crown a truce (BattleEnvoys): it camps where it stands and keeps its
## target, until the days its columns were let go for are out (`let_go_until`).
const MODE_TRUCE := "TRUCE"
## The modes in which a host's target is its own: another host counts it as
## taken (the overlap), and a host in one of them can be turned to RETREAT.
const TARGETING := [MODE_ADVANCE, MODE_DEPLOYING, MODE_SIEGE, MODE_RAID, MODE_HOLD]
## The modes of a host going home: it chooses nothing more.
const HOMEWARD := [MODE_RETREAT, MODE_WITHDRAW]

## How short of food a host is, from not at all to nothing left (HostHunger): it forages, it is on half rations.
const HUNGER: Array[String] = ["", "forage", "half", "none"]

## What a target is.
const KIND_TOWN := "town"
const KIND_MANOR := "manor"
## A town of the host's own realm that the crown besieges (EnemyRelief); its id is the town's.
const KIND_RELIEF := "relief"
## The kinds whose id is a town's.
const AT_TOWNS: Array[String] = [KIND_TOWN, KIND_RELIEF]

## The day of a host that never talks with the crown again (`parley_after_day`).
const FOR_GOOD := 1 << 30


var mode := ""
var target_kind := ""
var target_id := ""
var think_day := 0
var plunder := 0
@export_group(_UNLESS_AT_REST)
var parent := ""
var kept_home := ""
var deployment: Deployment = null
var parley_after_day := -1
var units := -1
var burnt_day := -1
var hunger := ""


## A host's columns coming up before `town`: complete once one of them stands there.
class Deployment:
	extends StateRecord
	var town := ""
	var started_day := 0
	var complete := false
	@export_group(_UNLESS_AT_REST)
	var completed_day := -1


func _new_part(_field: String) -> StateRecord:
	return Deployment.new()


static func make(in_mode: String, kind := "", id := "", day := 0, of_host := "") -> EnemyHost:
	var out := EnemyHost.new()
	out.mode = in_mode
	out.target_kind = kind
	out.target_id = id
	out.think_day = day
	out.parent = of_host
	return out


static func from_dict(d: Dictionary) -> EnemyHost:
	var out := EnemyHost.new()
	out.read(d)
	return out


## `host`, null for none. Read only.
static func of(state: GameState, host: String) -> EnemyHost:
	return state.force.hosts.get(host)


# --- The hosts and their rows ---------------------------------------------------


## Every host's code, in dictionary order.
static func host_codes(state: GameState) -> Array:
	var codes: Array = state.force.hosts.keys()
	codes.sort()
	return codes


## The regiment codes of a host's foes, in code order; [] for an unknown host.
static func regiments_of(state: GameState, host_code: String) -> Array:
	var out: Array = []
	for c: Variant in state.force.foes:
		if state.force.foes[c].host == host_code:
			out.append(String(c))
	out.sort()
	return out


## The regiment codes of a host and of the garrisons it left, in code order.
static func columns_of(state: GameState, host_code: String) -> Array[String]:
	var out: Array[String] = []
	for c: String in state.force.foes:
		if state.force.foes[c].host != "" and parent_of(state, state.force.foes[c].host) == host_code:
			out.append(c)
	out.sort()
	return out


## Whether another host left `host` behind. An entry without `parent` is a host of the pack's raid_hosts.csv, or the rebels'.
static func is_garrison(state: GameState, host: String) -> bool:
	var record := of(state, host)
	return record != null and record.parent != ""


## Whether `host` is the guard another left at its camp (EnemyGarrison._leave_guard): it stands there and goes nowhere.
static func guards_camp(state: GameState, host: String) -> bool:
	var record := of(state, host)
	return record != null and record.parent != "" and record.mode == MODE_ASSEMBLE


## The host a garrison came from; any other host is its own.
static func parent_of(state: GameState, host: String) -> String:
	var record := of(state, host)
	return record.parent if record != null and record.parent != "" else host


## Whether `host` is the rebels' (RealmData.revolt), or a garrison it left.
static func is_rebels(state: GameState, host: String) -> bool:
	return state.realm.revolt != null and parent_of(state, host) == state.realm.revolt.host


## The line `key` as it is told of `host`: one that names the raider realm has a second wording for the
## rebels' host, `<key>_rebels`.
static func told_of(state: GameState, host: String, key: String) -> String:
	return key + "_rebels" if is_rebels(state, host) else key


## The host's row of repo.raid_hosts, the rebels' by RealmData.revolt, a garrison's its parent's
## (EnemyGarrison); null for none.
static func row_of(repo: DataRepository, state: GameState, host_code: String) -> RaidHost:
	var parent := parent_of(state, host_code)
	for row in repo.raid_hosts:
		if row.host_code == parent:
			return row
	return __rebel_row(repo, state.realm.revolt) if state.realm.revolt != null and state.realm.revolt.host == parent else null


## The rebels' host: its camp is the town they muster at, where it gathers from the day they rose, as
## its doctrine's `muster_days` say.
static func __rebel_row(repo: DataRepository, revolt: Revolt) -> RaidHost:
	var out := RaidHost.new()
	out.host_code = revolt.host
	out.camp_day = revolt.day
	out.appear_day = revolt.day
	out.role = RaidHost.ROLE_REBEL
	if repo.burgs.has(revolt.seat):
		out.start_px = repo.burgs[revolt.seat].at
	return out


## The host's role (RaidHost.ROLE_*), "" for none.
static func role_of(repo: DataRepository, state: GameState, host_code: String) -> String:
	var row := row_of(repo, state, host_code)
	return row.role if row != null else ""


## The host's doctrine: its role's row of data/battle/ai_doctrines.csv; a blank one, which wants
## nothing, for a host with no role.
static func doctrine_of(repo: DataRepository, state: GameState, host_code: String) -> AiDoctrine:
	var known: AiDoctrine = repo.ai_doctrines.get(role_of(repo, state, host_code))
	return known if known != null else AiDoctrine.new()


## Where the host goes home to: its start point (raid_hosts.csv start_x /
## start_y, PACK px), in whole metres.
static func home_m(repo: DataRepository, state: GameState, host_code: String) -> Vector2i:
	var row := row_of(repo, state, host_code)
	return MapCoords.pack_to_metres(repo, row.start_px if row != null else Vector2.ZERO)


## The day `host` sets out, as far as is known today: its row's, or the end of its muster at the camp when
## that is later (EnemyMuster); a reserve not before its main host.
static func sets_out_on(repo: DataRepository, state: GameState, host: String) -> int:
	var day := row_of(repo, state, host).appear_day
	if state.force.hosts[host].mode != MODE_ASSEMBLE:
		return day
	if role_of(repo, state, host) == RaidHost.ROLE_RESERVE:
		for lead in hosts_in(repo, state, RaidHost.ROLE_MAIN):
			day = maxi(day, sets_out_on(repo, state, lead))
	var since: int = state.force.hosts[host].think_day
	var muster := doctrine_of(repo, state, host).muster_days
	return maxi(day, since + muster) if muster > 0 and since > 0 else day


## The day until which `host` gathers at its camp: from the day it began, as long as its doctrine says.
static func gathers_until(repo: DataRepository, state: GameState, host: String) -> int:
	return of(state, host).think_day + doctrine_of(repo, state, host).muster_days


## `host`, at its camp, gathers until `day`, whenever it began.
static func gather_until(repo: DataRepository, state: GameState, host: String, day: int) -> void:
	state.force.host_to_write(host).think_on(day - doctrine_of(repo, state, host).muster_days)


## The hosts whose role is one of `roles` ("main", or several: "main|reserve"), in code order. The guard at a camp has no
## part in the war its host makes, and is none of them.
static func hosts_in(repo: DataRepository, state: GameState, roles: String) -> Array[String]:
	var wanted := roles.split("|")
	var out: Array[String] = []
	for h: String in host_codes(state):
		if role_of(repo, state, h) in wanted and not guards_camp(state, h):
			out.append(h)
	return out


## The first main host (code order) out of ASSEMBLE, the one a reserve
## follows; "" when none.
static func main_host(repo: DataRepository, state: GameState) -> String:
	for h: String in host_codes(state):
		if role_of(repo, state, h) == RaidHost.ROLE_MAIN and state.force.hosts[h].mode != MODE_ASSEMBLE:
			return h
	return ""


## Whether `code` is a column of a host that goes home. That intent makes a real retreat, never
## immunity from contact.
static func homeward(state: GameState, code: String) -> bool:
	var foe: Regiment = state.force.foes.get(code)
	var host := foe.host if foe != null else ""
	return host != "" and state.force.hosts.has(host) \
		and state.force.hosts[host].mode in HOMEWARD


# --- Its target ------------------------------------------------------------------


func aim(kind: String, id: String) -> void:
	touch()
	target_kind = kind
	target_id = id


func think_on(day: int) -> void:
	touch()
	think_day = day


## The target is dropped and the next choice is due at once.
func choose_again() -> void:
	touch()
	target_kind = ""
	target_id = ""
	think_day = 0


## It began to gather `days` sooner than it did.
func gathered_sooner(days: int) -> void:
	think_on(think_day - days)


func keep_home(why: String) -> void:
	touch()
	kept_home = why


# --- Its stores and purse --------------------------------------------------------


## Whether it is too short of food to attack: it stands where it is and only defends itself.
func is_weak() -> bool:
	return HUNGER.find(hunger) >= HUNGER.find("half")


## The day ends with the host as short of food as `rung` says (HUNGER).
func go_hungry(rung: String) -> void:
	touch()
	hunger = rung


## The depot at its camp holds `held` supply units from now on.
func put_depot(held: int) -> void:
	touch()
	units = held


## `more` supply units come into the depot.
func add_to_depot(more: int) -> void:
	put_depot(maxi(units, 0) + more)


## Takes up to `wanted` supply units out of the depot; what was there of them.
func take_from_depot(wanted: int) -> int:
	var got := clampi(wanted, 0, maxi(units, 0))
	if got > 0:
		put_depot(units - got)
	return got


## The crown burned the depot at its camp on `day`: nothing is left in it.
func depot_burnt(day: int) -> void:
	put_depot(0)
	burnt_day = day


## `gold` more in the plunder, or less of it.
func add_plunder(gold: int) -> void:
	touch()
	plunder += gold


## `host` pays `gold` out of its plunder. False, and nothing paid, when it has less, or is no host.
static func pay(state: GameState, host: String, gold: int) -> bool:
	var record := of(state, host)
	if record == null or record.plunder < gold:
		return false
	state.force.host_to_write(host).add_plunder(-gold)
	return true


# --- Before a town ---------------------------------------------------------------


func start_deployment(day: int) -> void:
	touch()
	deployment = Deployment.new()
	deployment.town = target_id
	deployment.started_day = day


func complete_deployment(day: int) -> void:
	touch()
	deployment.touch()
	deployment.complete = true
	deployment.completed_day = day


# --- Parleys ---------------------------------------------------------------------


## `host` has talked with the crown today, and does not again for a while.
static func talked(repo: DataRepository, state: GameState, host: String) -> void:
	state.force.host_to_write(host).hold_talks_until(state.absolute_day() + int(repo.bal("parley_cooldown_days")))


## A later day the host already keeps stands (FOR_GOOD: it never talks again).
func hold_talks_until(day: int) -> void:
	touch()
	parley_after_day = maxi(parley_after_day, day)


## It is home and gathers again from `day`. There its realm feeds it.
func gather_again(day: int) -> void:
	aim("", "")
	go_hungry("")
	think_on(day)
