class_name KingReport
extends StateRecord
## A battle report as the king is given it and as he keeps it (LettersData.battle_reports):
## what MissiveWriter._king_report_payload saw that day, never changed after. A StateRecord.


var facts: Array[Missive.Fact] = []
var title: Variant = ""   ## a message
var settlements: Array[Settlement] = []
var custody: Array[CustodyReading] = []
var unit_readings: Dictionary[String, UnitReading] = {}   ## the realm's own units of the battle, by code
var battle_id := -1
var day := 0
var event_tokens: Array[String] = []
@export_group(_UNLESS_AT_REST)
var details: Told = null
var key := ""   ## its battle and day: one is filed once
var received_day := 0


## What a realm is told of a battle that is over: the copy of its record that leaves the kernel's
## truth (BattleReport.for_realm), with only what that realm may know.
class Told:
	extends StateRecord
	var battle_id := -1
	var start_day := 0
	var end_day := 0
	var duration_days := 0
	var rounds := 0
	var place: Variant = ""   ## a message
	var outcome := Outcome.new()
	var participants: Array[BattleRecord.Participant] = []   ## the realm's own units
	var personnel := Personnel.new()
	var identities: Dictionary[String, BattleRecord.Count] = {}   ## its own side's, {"commoner", "noble"}
	var formations: Dictionary[String, Battle.Formation] = {}   ## its side's, by side
	var reinforcements: Array[Battle.Arrival] = []
	var orders: Array[BattleOrder] = []
	var events: Array[Choice] = []
	var prisoners: Array[BattleRecord.Captive] = []
	var equipment: Array[BattleRecord.Gear] = []
	var supplies: Array[BattleRecord.Stores] = []
	var family_changes: Array[BattleRecord.Grief] = []
	@export_group(_UNLESS_AT_REST)
	var foe_tactics: Array[String] = []   ## the tactics the foe was seen to use, each once
	var hint: Hint = null   ## the commander's word, beside the truth
	var quiet := false   ## its result does not open by itself (BattleRecord.quiet)

	func _new_part(field: String) -> StateRecord:
		return Hint.new() if field == "hint" else super._new_part(field)

	## An older report listed the battle's end among its events; `outcome` says it.
	func read(d: Dictionary) -> void:
		var told := d
		if d.has("events"):
			told = d.duplicate()
			told["events"] = (d["events"] as Array).filter(func(row: Dictionary) -> bool: return row.get("kind", "") != "end")
		super(told)


## How it ended, to the realm told. Who won and why are missing from a report of no known end.
class Outcome:
	extends StateRecord
	var winner_label: Variant = ""    ## "our side", "their side" or neither, a message
	var town_label := ""
	@export_group(_UNLESS_AT_REST)
	var why := ""
	var winner := ""
	var town := ""
	var reason: Variant = ""          ## `why` in words, a message


## Both sides' men: the realm's own to the man, the foe's as its crown reckons them.
class Personnel:
	extends StateRecord
	var own := Own.new()
	var enemy := Foe.new()


class Own:
	extends BattleRecord.Count
	@export_group(_UNLESS_AT_REST)
	var fled: Variant = null   ## the fit men who fled; null where the record did not say


## The foe's numbers (KnownStrength.of_record).
class Foe:
	extends StateRecord
	var dead := Bounds.new()
	var wounded := Bounds.new()
	var captured := 0
	var brought := 0
	@export_group(_UNLESS_AT_REST)
	var fled: Variant = null


## A number known only to lie between two.
class Bounds:
	extends StateRecord
	var lo := 0
	var hi := 0

	func _init(p_lo := 0, p_hi := 0) -> void:
		lo = p_lo
		hi = p_hi


## A decision of the battle and what was answered.
class Choice:
	extends StateRecord
	var event_id := ""
	var title: Variant = ""
	var day := 0
	var selected := ""        ## "" while unanswered
	var choice: Variant = ""  ## the label of what was chosen, a message
	@export_group(_UNLESS_AT_REST)
	var receipt: BattleEvent.Receipt = null

	func _new_part(field: String) -> StateRecord:
		return BattleEvent.Receipt.new() if field == "receipt" else super._new_part(field)


## The commander's word before the battle, `tactic`, and what the foe's unit `did`.
class Hint:
	extends StateRecord
	var name: Variant = ""
	var tactic := ""
	var did := ""


## A unit of the realm as it stood the day the report set out.
class UnitReading:
	extends StateRecord
	var fit := 0
	var wounded := 0
	var morale := 0
	var supplies := 0
	var day := -1


## Captives as the crown last saw or heard of them (BattleReports.custody_observations).
class CustodyReading:
	extends StateRecord
	var id := ""
	var holder_code := ""
	var holder_label: Variant = ""
	var holder_realm := ""
	var holder_realm_label: Variant = ""
	var captor_code := ""
	var origin_realm := ""
	var origin_label: Variant = ""
	var count := 0
	var commoners := 0
	var nobles := 0
	var wounded_count := 0
	var named: Array[BattleRecord.Named] = []
	var battle_id := -1
	var historical_count := 0
	var released_count := 0
	var observed_day := 0
	var current_verified := false   ## seen as it is, its holder in a battle (BattleReports.local_unit), not only told
	var reason: Variant = ""


## What was settled after a battle: spoils, or captives sent home with their ransom.
class Settlement:
	extends StateRecord
	var battle_id := -1
	var kind := ""   ## "spoils", or a prisoner_terms kind
	var reason: Variant = ""
	@export_group(_UNLESS_AT_REST)
	var strategic := 0
	var released := 0
	var payments: Array[PrisonerProposal.Payment] = []

	## Whether it tells the same as `other`: a report may come twice.
	func same_as(other: Settlement) -> bool:
		return to_dict() == other.to_dict()


func _new_part(field: String) -> StateRecord:
	return Told.new() if field == "details" else super._new_part(field)


## The facts are of Missive.Fact's kinds, which each row tells apart.
func read(d: Dictionary) -> void:
	var plain := d.duplicate()
	plain.erase("facts")
	super(plain)
	facts = Missive.Fact.of_rows(d.get("facts", []))


static func from_dict(d: Dictionary) -> KingReport:
	var report := KingReport.new()
	report.read(d)
	return report
