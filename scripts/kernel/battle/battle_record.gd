class_name BattleRecord
extends StateRecord
## What a battle came to: the record GameState.battle_records keeps under its id once it is over
## (BattleReport.snapshot), never changed after. It is the kernel's truth; what a realm is told of
## it is a filtered copy (BattleReport.for_realm). The entries a battle under way keeps of its men
## and units (Battle.Book) are its parts too. A StateRecord.

const ALWAYS: Array[String] = ["battle_id", "start_day", "end_day", "rounds", "town", "personnel",
	"identities", "entries", "reinforcements", "prisoners", "place", "duration_days", "participants",
	"formations", "orders", "equipment", "supplies", "news", "choices", "family_changes"]
const SOMETIMES: Array[String] = ["place_x_m", "place_y_m", "custody", "hint", "outcome", "agreements", "quiet"]

var battle_id := -1
var start_day := 0
var end_day := 0
var rounds := 0
var town := ""
## Metres on the map, null in the record of a battle with no place.
var place_x_m: Variant = null
var place_y_m: Variant = null
var place: Variant = ""   ## its name, a message
var duration_days := 0
var personnel := Tally.new()
var identities: Dictionary[String, Tally] = {}   ## {"commoner", "noble": its count}
var entries: Dictionary[String, PersonnelEntry] = {}   ## by cohort
var participants: Array[Participant] = []
var reinforcements: Array[Battle.Arrival] = []
var prisoners: Array[Captive] = []
## Those captives and who held them, kept although empty (`keep`): an older record has none.
var custody: Array[Custody] = []
var formations: Dictionary[String, Battle.Formation] = {}   ## by side
var hint: Battle.Hint = null   ## the commander's word on one unit (Battle.Conduct)
var orders: Array[BattleOrder] = []
var equipment: Array[Gear] = []
var supplies: Array[Stores] = []
## Its news day by day, and the choices that came up in it. The save has both as `events`, the news first.
var news: Array[BattleNews] = []
var choices: Array[BattleEvent] = []
var family_changes: Array[Grief] = []
var outcome: Outcome = null   ## how it ended
## The parleys that bind after it (Battle.agreements): its own and those of the battles merged
## into it, each with its parties. An older record has none.
var agreements: Array[ParleyTerms] = []
## Its result does not open by itself: it began without stopping the clock, or the player left it to the commander.
var quiet := false


## How a battle ended.
class Outcome:
	extends StateRecord
	const ALWAYS: Array[String] = ["why", "winner", "town"]
	var why := ""
	var winner := ""
	var town := ""

	func _init(p_why := "", p_winner := "", p_town := "") -> void:
		why = p_why
		winner = p_winner
		town = p_town

	func _always() -> Array[String]:
		return ALWAYS


## One side's men, counted.
class Count:
	extends StateRecord
	const ALWAYS: Array[String] = ["participants", "fit", "wounded", "dead", "captured", "released"]
	var participants := 0
	var fit := 0
	## Of this battle and still lying at its end: who came to it wounded is among the `participants` alone.
	var wounded := 0
	var dead := 0
	var captured := 0
	var released := 0

	func _always() -> Array[String]:
		return ALWAYS


## Both sides' men.
class Tally:
	extends StateRecord
	const ALWAYS: Array[String] = ["att", "def"]
	var att := Count.new()
	var def := Count.new()

	## The count of `which`, "att" or "def".
	func side(which: String) -> Count:
		return att if which == "att" else def

	func _always() -> Array[String]:
		return ALWAYS


## A cohort as it entered a battle, and what became of it if its unit left.
class PersonnelEntry:
	extends StateRecord
	const ALWAYS: Array[String] = ["unit_code", "side", "counts", "identity", "person_id"]
	const SOMETIMES: Array[String] = ["exit_counts", "outside_delta", "away_survivors"]
	var unit_code := ""
	var side := ""
	var counts: Dictionary = {}   ## {personnel state: men} on entry; who came wounded and healed since is fit (healed)
	var identity := ""
	var person_id := ""
	var exit_counts: Dictionary = {}     ## as `counts`, when its unit left; {} while it fights
	var outside_delta: Dictionary = {}   ## what befell it between two visits, by state
	var away_survivors := 0

	func _always() -> Array[String]:
		return ALWAYS

	func _sometimes() -> Array[String]:
		return SOMETIMES

	## `men` of the cohort's wounded are back in the ranks while it fights: those who came wounded first.
	func healed(men: int) -> void:
		var came := mini(men, int(counts["wounded"]))
		counts["wounded"] = int(counts["wounded"]) - came
		counts["fit"] = int(counts["fit"]) + came


## A unit as it entered a battle.
class UnitEntry:
	extends StateRecord
	const ALWAYS: Array[String] = ["code", "side", "commander_id", "supplies", "day"]
	const SOMETIMES: Array[String] = ["label", "realm", "exit_supplies"]
	var code := ""
	var side := ""
	var label: Variant = ""   ## a unit's name; an older save lacks it and the realm
	var realm := ""
	var commander_id := ""
	var supplies := 0
	var day := 0
	var exit_supplies: Variant = null   ## what it carried when it left, null while it fights

	func _always() -> Array[String]:
		return ALWAYS

	func _sometimes() -> Array[String]:
		return SOMETIMES


## A unit as the record tells of it.
class Participant:
	extends UnitEntry
	var fled: Variant = null      ## the fit men who fled; an older record says nothing
	var commander: Variant = ""   ## its commander's name, a message
	var tactic := ""

	## Whether it was still on the field when the battle ended.
	func stayed() -> bool:
		return exit_supplies == null

	func _sometimes() -> Array[String]:
		return super() + (["fled", "commander", "tactic"] as Array[String])


## A named captive.
class Named:
	extends StateRecord
	const ALWAYS: Array[String] = ["id", "name"]
	var id := ""
	var name: Variant = ""

	func _always() -> Array[String]:
		return ALWAYS


## Captives taken in the battle, with their holder's name and theirs.
class Captive:
	extends PrisonerBatch
	var holder_label: Variant = ""
	var named: Array[Named] = []

	func _sometimes() -> Array[String]:
		return super() + (["holder_label", "named"] as Array[String])


## The arms a surrender gave up, of one unit.
class Gear:
	extends StateRecord
	const ALWAYS: Array[String] = ["unit_code", "equipment", "reason"]
	var unit_code := ""
	var equipment: Dictionary = {}
	var reason: Variant = ""

	func _always() -> Array[String]:
		return ALWAYS


## What a unit carried into the battle and out of it.
class Stores:
	extends StateRecord
	const ALWAYS: Array[String] = ["unit_code", "before", "after"]
	var unit_code := ""
	var before := 0
	var after := 0

	func _always() -> Array[String]:
		return ALWAYS


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


func _new_part(field: String) -> StateRecord:
	match field:
		"outcome":
			return Outcome.new()
		"hint":
			return Battle.Hint.new()
	return super._new_part(field)


## The side that kept the field (side_that_kept), "" for neither.
func kept_by() -> String:
	if outcome == null:
		return ""
	return side_that_kept(rounds, outcome.winner, outcome.why == "withdrawn", participants.filter(func(unit: Participant) -> bool:
		return unit.stayed()).map(func(unit: Participant) -> String: return unit.side))


## The side that kept the field of a battle, "" for neither. No field is lost where no round was fought,
## whoever its end names the winner. Else it is the winner's, or, where it ended `withdrawn`
## (BattleSystem's quiet end, which names no winner), the side's with a unit that did not draw off when
## every unit of the other did: `stood` has the side of each unit that stayed.
static func side_that_kept(rounds_fought: int, winner: String, withdrawn: bool, stood: Array) -> String:
	if rounds_fought == 0:
		return ""
	if winner != "" or not withdrawn:
		return winner
	var standing := Battle.SIDES.filter(func(side: String) -> bool: return side in stood)
	return String(standing[0]) if standing.size() == 1 else ""


## The sides with a unit that did not draw off, by the day's `end` line of a battle.
static func sides_that_stood(end: BattleNews.Over) -> Array:
	var gone: Array = end.left.map(func(one: BattleNews.Leaver) -> String: return one.code)
	return Battle.SIDES.filter(func(side: String) -> bool:
		return end.units_of(side).any(func(code: String) -> bool: return not code in gone))


## What the battle `id` came to, null while it is not over or when there is none.
static func find(state: GameState, id: int) -> BattleRecord:
	for record in state.battle_records:
		if record.battle_id == id:
			return record
	return null


## The save has the news and then the choices in one list, `events`; a choice alone says what was `selected`.
func to_dict() -> Dictionary:
	var row := super()
	row["events"] = row["news"] + row["choices"]
	row.erase("news")
	row.erase("choices")
	return row


func read(d: Dictionary) -> void:
	var row := d.duplicate()
	var rows: Array = d.get("events", [])
	row.erase("events")
	row["news"] = rows.filter(func(one: Dictionary) -> bool: return not one.has("selected"))
	row["choices"] = rows.filter(func(one: Dictionary) -> bool: return one.has("selected"))
	super(row)


static func from_dict(d: Dictionary) -> BattleRecord:
	var r := BattleRecord.new()
	r.read(d)
	return r


## What one of the crown's people thinks of it that their family lost men: a row of a battle's
## record (family_changes).
class Grief:
	extends StateRecord
	const ALWAYS: Array[String] = ["family", "person", "delta", "reason"]
	var family := ""
	var person := ""
	var delta := 0
	var reason: Variant = ""

	func _init(p_family := "", p_person := "", p_delta := 0, p_reason: Variant = "") -> void:
		family = p_family
		person = p_person
		delta = p_delta
		reason = p_reason

	func _always() -> Array[String]:
		return ALWAYS


## Captives as a battle's record tells of them: with the realms that held them until its fighting
## took them away.
class Custody:
	extends PrisonerBatch

	var previous_holder_realms: Array[String] = []


	func _always() -> Array[String]:
		return super() + (["previous_holder_realms"] as Array[String])
