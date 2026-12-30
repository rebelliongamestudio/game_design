class_name PendingRound
extends StateRecord
## The round of a battle that is drawn and priced but not yet written: BattleSystem plans it,
## keeps it on the battle until its losses are applied, and applies the same one on a retry.
## The save calls `number` "round". A StateRecord.


var day := 0
var number := 0
var att: Array[String] = []   ## the units that fight it, by side
var def: Array[String] = []
var tier: Toll = null
var att_power := 0
var def_power := 0
var odds := 0
var roll := 0
var eff := 0
var contexts: Dictionary[String, Context] = {}      ## by side
var costs: Array[Cost] = []
var reason: Variant = ""                            ## what the personnel ledger writes of it
@export_group(UNLESS_AT_REST)
var pairs: Array[LinePair] = []
var charged: Array[String] = []
var unit_actions: Dictionary[String, UnitAction] = {}   ## by unit; empty only in an older save's round


## What a round takes from the units (BattleRounds.apply_round), and the tier its verdict falls
## in. A planned round names each unit's share and morale; a side may also be named whole
## (`attacker_…`, `defender_…`).
class Toll:
	extends StateRecord
	@export_group(UNLESS_AT_REST)
	var tier := ""
	var wounded_share_permille := 0
	var unit_loss_permille: Dictionary = {}     ## {unit: permille of its men}, over its side's
	var unit_morale: Dictionary = {}            ## {unit: morale points}, over its side's
	var unit_morale_permille: Dictionary = {}   ## {unit: a share of its side's morale}
	var attacker_loss_permille := 0
	var defender_loss_permille := 0
	var attacker_morale := 0
	var defender_morale := 0

	static func from_dict(d: Dictionary) -> Toll:
		var t := Toll.new()
		t.read(d)
		return t


## How one side fares in it: the phase and the share of the losses it takes.
class Context:
	extends StateRecord
	var kind := ""
	var loss_permille := 0
	var reason: Variant = ""


## The supplies an attack costs a unit.
class Cost:
	extends StateRecord
	var code := ""
	var supplies := 0
	var reason: Variant = ""


func _new_part(_field: String) -> StateRecord:
	return Toll.new()


static func from_dict(d: Dictionary) -> PendingRound:
	var r := PendingRound.new()
	r.read(d)
	return r


func to_dict() -> Dictionary:
	var d := super()
	d["round"] = d["number"]
	d.erase("number")
	return d


func read(d: Dictionary) -> void:
	var row := d.duplicate()
	if row.has("round"):
		row["number"] = row["round"]
		row.erase("round")
	super(row)
