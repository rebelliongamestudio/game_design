class_name Battle
extends StateRecord
## One field battle: a record of BattleData.battles (BattleSystem). What one side has is a `Side`,
## `att` and `def`. The rest of the row is flat: what belongs together is a flat part
## (StateRecord, FLAT PARTS) made with the battle: the ground, the conduct, the talk before blows,
## the flight, what happened and the book kept for the report. A field saved only sometimes is saved when it is not at rest; its
## value at rest is one that never occurs (-1 for a day or an axis, "" or empty), except
## `tactics`, where empty is real and null is none.

const SIDES := ["att", "def"]   # who came, and who stood

var id := 0
var att := Battle.Side.new()
var def := Battle.Side.new()
var start_day := 0
var rounds := 0
## The town it is fought at, "" in the open field.
var town := ""

@export_group(_UNLESS_AT_REST)
var last_resolved_day := -1
## The day since which nobody has struck, -1 while they fight.
var quiet_since := -1
## The battles merged into this one, by their id.
var sources: Dictionary[String, Absorbed] = {}
## The round drawn and priced but not yet written (BattleSystem), null between rounds.
var pending_round: PendingRound = null

@export_group(_FLAT_PARTS)
## Where it is fought, null for a battle with no place.
var spot: Spot = null
var ground := Ground.new()
var conduct := Conduct.new()
var talk := Talk.new()
var flight := Flight.new()
var happenings := Happenings.new()
var book := Book.new()


## The side `which`, "att" or "def".
func side(which: String) -> Battle.Side:
	return att if which == "att" else def


## The side that stands against `which`.
func opposite(which: String) -> Battle.Side:
	return def if which == "att" else att


## The point it is fought at, the origin for a battle with no place.
func at() -> Vector2i:
	return spot.at() if spot != null else Vector2i.ZERO


func _new_part(field: String) -> StateRecord:
	match field:
		"pending_round":
			return PendingRound.new()
		"spot":
			return Spot.new()
		"ground":
			return Ground.new()
		"conduct":
			return Conduct.new()
		"talk":
			return Talk.new()
		"flight":
			return Flight.new()
		"happenings":
			return Happenings.new()
		"book":
			return Book.new()
		"sources":
			return Absorbed.new()
	return super._new_part(field)


static func from_dict(d: Dictionary) -> Battle:
	var b := Battle.new()
	b.read(d)
	return b


## The battles being fought, in the order they began. To read; a writer takes edit_all.
static func all(state: GameState) -> Array[Battle]:
	return state.battle.battles


## The ids of the battles being fought, in the same order.
static func ids(state: GameState) -> Array[int]:
	var out: Array[int] = []
	for b: Battle in state.battle.battles:
		out.append(b.id)
	return out


## Every unit in a battle, code -> the battle's id.
static func fighters(state: GameState) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for b: Battle in state.battle.battles:
		for code: String in b.att.units + b.def.units:
			out[code] = b.id
	return out


## The units of the battles whose round is planned and not yet counted.
static func striking(state: GameState) -> Array[String]:
	var out: Array[String] = []
	for b: Battle in state.battle.battles:
		if b.pending_round != null:
			out.append_array(b.att.units + b.def.units)
	return out


## Whether the unit is free to march: in no battle, or withdrawing from one.
static func may_withdraw(state: GameState, code: String) -> bool:
	return of(state, code) == null or Regiment.of(state, code).tie.battle_retreat


## The battle `code` fights in, null when none.
static func of(state: GameState, code: String) -> Battle:
	for b: Battle in state.battle.battles:
		if code in b.att.units or code in b.def.units:
			return b
	return null


## The battle with this id (an alias resolves to its survivor), null when none.
static func by_id(state: GameState, id: int) -> Battle:
	var i := __index_of(state, id)
	return state.battle.battles[i] if i >= 0 else null


## The battle a caller is about to write, null when none. A writer takes it here or from edit_all;
## a reader takes of or by_id. Its change key has moved already.
static func edit_of(state: GameState, id: int) -> Battle:
	var i := __index_of(state, id)
	return state.battle.battle_at_to_write(i) if i >= 0 else null


## Every battle, in their order, for a caller that writes them.
static func edit_all(state: GameState) -> Array[Battle]:
	for i: int in state.battle.battles.size():
		state.battle.battle_at_to_write(i)
	return state.battle.battles


static func __index_of(state: GameState, id: int) -> int:
	id = canonical(state, id)
	for i: int in state.battle.battles.size():
		if state.battle.battles[i].id == id:
			return i
	return -1


## Takes the battles `ids` off the field: they are over, called off, or merged into another.
static func take_off(state: GameState, over: Array[int]) -> void:
	state.battle.take_off(over)


## The side `code` fights on, "att" or "def"; "" when it is not in `battle`.
static func side_of(battle: Battle, code: String) -> String:
	if battle == null:
		return ""
	for side: String in SIDES:
		if code in battle.side(side).units:
			return side
	return ""


## Every agreement the battle carries: its own, then each absorbed source's (in id order).
static func agreements(battle: Battle) -> Array[ParleyTerms]:
	var out: Array[ParleyTerms] = []
	if battle == null:
		return out
	if battle.talk.parley != null:
		out.append(battle.talk.parley)
	var ids: Array = (battle.sources as Dictionary).keys()
	ids.sort()
	for id: Variant in ids:
		var parley := battle.sources[id].talk.parley
		if parley != null:
			out.append(parley)
	return out


## True when an agreement that sets `clause` to `policy` binds one of `members`. With a `target` the target
## must be a party on the agreement's other side; without one the object cannot be confirmed, so it applies.
static func binds(battle: Battle, clause: String, policy: String, today: int, members: Array, target: String) -> bool:
	return binds_in(agreements(battle), clause, policy, today, members, target)


## `binds` over the agreements themselves, as a battle's record keeps them.
static func binds_in(parleys: Array[ParleyTerms], clause: String, policy: String, today: int, members: Array, target: String) -> bool:
	for parley in parleys:
		if __policy(parley, clause, today) != policy or parley.parties == null:
			continue
		for code: String in members:
			for side: String in SIDES:
				if not code in parley.parties.of(side):
					continue
				var other := "def" if side == "att" else "att"
				if target == "" or target in parley.parties.of(other):
					return true
	return false


static func __policy(parley: ParleyTerms, clause: String, today: int) -> String:
	var term: ParleyTerms.Term = parley.agreed.get(clause)
	if term == null or (term.until_day > 0 and today > term.until_day):
		return ""
	return term.policy


static func _members_of(battle: Battle) -> ParleyTerms.Parties:
	var parties := ParleyTerms.Parties.new()
	for side: String in SIDES:
		var codes: Array = battle.side(side).codes()
		codes.sort()
		parties.of(side).assign(codes)
	return parties


## The id a (possibly merged-away) battle id stands for (BattleMerge aliases, chains too).
static func canonical(state: GameState, id: int) -> int:
	var hops := 0
	while state.battle.battle_aliases.has(str(id)) and hops < 64:
		id = int(state.battle.battle_aliases[str(id)])
		hops += 1
	return id


## One side of a battle: its units, what it was told and who leads it.
class Side:
	extends StateRecord
	var units: Array[String] = []
	@export_group(_UNLESS_AT_REST)
	## What it was last told, null before any order.
	var order: Order = null
	## The character who leads it, "" for none.
	var commander := ""
	## The one the king named to lead it, and the number of that naming (BattleCommand).
	var nominee := ""
	var nominee_seq := 0
	## How it was last drawn up (BattleFormation), null before it was.
	var formation: Formation = null
	## The day from which it can be inspired again, and the day a reward's heart lasts to.
	var inspire_cooldown := 0
	var inspire_until := 0
	## The units that came to the battle on it, null while none is counted: a side that brought
	## nobody is real (BattleBreak).
	var brought: Variant = null

	## A plain copy of the units, for a row the save keeps: a typed list in such a row is not
	## what a save reads back.
	func codes() -> Array:
		var out: Array = []
		out.assign(units)
		return out

	## The units it is judged by: those it brought, or those it has while none is counted.
	func counted() -> Array:
		return brought if brought != null else codes()

	func _new_part(field: String) -> StateRecord:
		return Formation.new() if field == "formation" else Order.new()


## What a side was told: the order, why, and the warrant and the day of one of the king's.
class Order:
	extends StateRecord
	var kind := ""
	## A message (Msg).
	var reason: Variant = ""
	@export_group(_UNLESS_AT_REST)
	var order_id := ""
	var day := -1

	func _init(p_kind := "", p_reason: Variant = "", p_order_id := "", p_day := -1) -> void:
		kind = p_kind
		reason = p_reason
		order_id = p_order_id
		day = p_day


## A side's or a unit's deployment. No order changes one (BattleFormation._RETIRED): a save's
## stays as it is.
class Formation:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	var current := ""
	var previous := ""
	var target := ""
	var progress := 0
	var required_progress := 0
	var disorder_until := 0
	var last_progress_day := 0
	var reason: Variant = ""
	var order_id := 0

	## The one a side has before any other.
	static func first(p_current: String, p_reason: Variant) -> Formation:
		var formation := Formation.new()
		formation.current = p_current
		formation.previous = p_current
		formation.target = p_current
		formation.last_progress_day = -1
		formation.reason = p_reason
		formation.order_id = -1
		return formation


## What the crown's commander says of one of the foe's units (BattleTacticChoice).
class Hint:
	extends StateRecord
	var by := ""
	var unit := ""
	var sure := 0
	var tactic := ""


## The point of the field, metres on the map.
class Spot:
	extends StateRecord
	var place_x_m := 0
	var place_y_m := 0

	func _init(at := Vector2i.ZERO) -> void:
		place_x_m = at.x
		place_y_m = at.y

	func at() -> Vector2i:
		return Vector2i(place_x_m, place_y_m)


## How the two sides are drawn up (BattleDeployment).
class Ground:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	## {unit: its cell}.
	var cells: Dictionary[String, Cell] = {}
	var cells_version := 0
	## {unit: the day it formed}.
	var formed_day: Dictionary = {}
	## The day the lines joined, -1 before.
	var joined_day := -1
	var deployed_day := -1
	var standoff := false
	## Degrees, 0 to 359; -1 before the sides were drawn up.
	var deployment_axis_deg := -1
	## {unit: since when and why it is held back}.
	var reserves: Dictionary[String, Reserve] = {}


## A place in the lines: BattleCells.FRONT or SECOND, and which file of it.
class Cell:
	extends StateRecord
	var line := 0
	var file := 0

	func _init(p_line := 0, p_file := 0) -> void:
		line = p_line
		file = p_file

	func same_as(other: Cell) -> bool:
		return other != null and line == other.line and file == other.file


## Why a unit is held back, and since which day.
class Reserve:
	extends StateRecord
	var since_day := 0
	var reason: Variant = ""

	func _init(p_since_day := 0, p_reason: Variant = "") -> void:
		since_day = p_since_day
		reason = p_reason


## What units are told one by one, and what the crown's commander advises.
class Conduct:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	## {unit: tactic} once the choice was offered, {} included; null before. "": the crown's unit had none to take.
	var tactics: Variant = null
	## {unit: the one foe the king set it to face} (BattleTacticUse._aim); a unit he set to none faces the one opposite.
	var targets: Dictionary = {}
	## One a battle, not one a side: the word of the crown's commander on one unit.
	var hint: Hint = null
	var unit_formations: Dictionary[String, Formation] = {}
	## It began without stopping the clock (BattleStruggle.stops_the_clock).
	var quiet := false
	## The player leaves the rest of it to the crown's commander (BattleTacticChoice.LEAVE): its events are his.
	var left_to_commander := false

	## The tactics chosen so far; empty while none was offered.
	func chosen() -> Dictionary:
		return tactics if tactics != null else {}

	func _new_part(_field: String) -> StateRecord:
		return Hint.new()


## What was said before blows: the frozen terms (BattleRules) and the rites (BattleParley).
class Talk:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	var parley: ParleyTerms = null
	var rites: BattleRite = null

	func _new_part(field: String) -> StateRecord:
		return ParleyTerms.new() if field == "parley" else BattleRite.new()


## Who broke, who fled and what was left behind.
class Flight:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	## {unit: true}.
	var broken: Dictionary = {}
	var routed_side := ""
	var withdrawal_costs: Array[WithdrawalCost] = []
	var abandoned_supplies: Dictionary[String, Leftover] = {}


## What leaving cost a unit: points of morale and supplies, each below zero.
class WithdrawalCost:
	extends StateRecord
	var code := ""
	var morale := 0
	var supplies := 0
	var reason: Variant = ""


## Stores a unit left on the field as it withdrew, and where.
class Leftover:
	extends StateRecord
	var unit := ""
	var side := ""
	var x_m := 0
	var y_m := 0
	var amount := 0
	var reason: Variant = ""


## The battle's events: the checks drawn, the changes they made, those who came.
class Happenings:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	## {the day, as a string: what was checked that day}.
	var event_checks: Dictionary[String, Battle.Check] = {}
	var event_modifiers: Array[Battle.Modifier] = []
	var event_reinforcements: Array[String] = []
	var event_reinforcements_consumed: Array[String] = []
	var reinforcement_evidence: Array[Battle.Arrival] = []


## A day's check for an event (BattleEvents): `event_id` "" when none came.
class Check:
	extends StateRecord
	var token := ""
	var event_id := ""
	@export_group(_UNLESS_AT_REST)
	var draw := -1


## What an event's choice does to a unit's strength and exposure until a day.
class Modifier:
	extends StateRecord
	var token := ""
	var unit := ""
	var until_day := 0
	var permille := 1000
	var exposure_permille := 1000
	var reason: Variant = ""


## A unit that came to a battle under way.
class Arrival:
	extends StateRecord
	var unit := ""
	var side := ""
	var day := 0
	var reason: Variant = ""


## What the report is written from.
class Book:
	extends StateRecord
	@export_group(_UNLESS_AT_REST)
	var personnel_entries: Dictionary[String, BattleRecord.PersonnelEntry] = {}   ## by cohort
	var unit_entries: Dictionary[String, BattleRecord.UnitEntry] = {}             ## by unit
	var report_events: Array[BattleNews] = []
	var report_outcome: BattleRecord.Outcome = null   ## null while it is fought
	var family_changes: Array[BattleRecord.Grief] = []
	var family_loss_ids: Array[String] = []
	## The commanders chosen when two sides of a battle merged (BattleCommand).
	var command_unions: Array[CommandUnion] = []

	func _new_part(_field: String) -> StateRecord:
		return BattleRecord.Outcome.new()


## Who leads a side after two battles merged, of the two who led it.
class CommandUnion:
	extends StateRecord
	var side := ""
	var chosen := ""
	var from: Array[String] = []
	var reason: Variant = ""


## A battle merged into another: what its sides had (BattleMerge).
class Absorbed:
	extends StateRecord
	var att := Battle.Side.new()
	var def := Battle.Side.new()
	@export_group(_UNLESS_AT_REST)
	var start_day := 0
	@export_group(_FLAT_PARTS)
	var spot: Spot = null
	var talk := Talk.new()
	var flight := Flight.new()

	## The side `which`, "att" or "def".
	func side(which: String) -> Battle.Side:
		return att if which == "att" else def

	static func from_dict(d: Dictionary) -> Absorbed:
		var a := Absorbed.new()
		a.read(d)
		return a

	func _new_part(field: String) -> StateRecord:
		match field:
			"spot":
				return Spot.new()
			"talk":
				return Talk.new()
		return Flight.new()
