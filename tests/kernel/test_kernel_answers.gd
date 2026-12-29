extends GutTest
## Code outside the kernel asks the kernel and is answered (docs/architecture/KERNEL_INTERFACE.md §6); it does
## not hand the whole state to one of the kernel's static functions and work the answer out itself.
##
## Ratchet: KNOWN lists the static functions with a GameState among their parameters that scripts outside
## scripts/kernel/ still name, by class. The test fails on one that is not in KNOWN and on an entry that
## nobody names any more. Nothing joins KNOWN (#2040).

const SourceCode := preload("res://tests/source_code.gd")
const KERNEL := "res://scripts/kernel/"

## Class -> its functions, both sorted.
const KNOWN := {
	"ArmyMarch": "arrival_headline",
	"BattleTacticUse": "riding_out",
	"CampCards": "card",
	"Chronicle": "stories",
	"Companies": "hire_refusal of_unit",
	"CourierCard": "card",
	"DevTruth": "of_person",
	"FactionCards": "card shown_of",
	"LawAhead": "of",
	"LawJudgement": "objection",
	"Ledger": "actions_for galaxy hint_of line_of",
	"LedgerCards": "carded entry place_of thread_entry",
	"LedgerResolvers": "label_of",
	"MapCards": "burg_card house_card manor_card province_card",
	"MapObjects": "kingdom_card landmark_lines",
	"MapRegiments": "army_card",
	"MonthAhead": "has_lived_a_month is_short",
	"RealmCards": "card",
	"Regiment": "of",
	"RoadCut": "roads",
	"SiegePage": "buys lift_quote of plan_quote storm_quote terms_quote",
	"SiegeSystem": "headlines",
	"StateTx": "trial",
	"SupplyLines": "news state_of",
	"SupplyRoad": "route_px",
	"Units": "label_of regiments_of row",
	"WarFolio": "arms_of brief sections",
	"WarGround": "plan_reading reading side_at sides",
	"WarPieceSlip": "reading",
}


func test_nothing_outside_the_kernel_works_an_answer_out_of_the_state() -> void:
	var asked := __asked()
	var functions := __taking_a_state()
	assert_gt(functions.size(), 100, "the scan reads the kernel's functions")
	var found: Array[String] = []
	for function in asked:
		if functions.has(function):
			found.append(function)
	var known: Array[String] = []
	for owner: String in KNOWN:
		for function: String in (KNOWN[owner] as String).split(" "):
			known.append("%s.%s" % [owner, function])
	found.sort()
	known.sort()
	assert_eq(found.filter(func(f: String) -> bool: return f not in known), [] as Array[String],
		"ask the kernel instead: KERNEL_INTERFACE.md §6 (#2040)")
	assert_eq(known.filter(func(f: String) -> bool: return f not in found), [] as Array[String],
		"nobody outside the kernel names these any more: delete them from KNOWN")


## The kernel's static functions that take a GameState, as "Class.function".
func __taking_a_state() -> Dictionary[String, bool]:
	var named := RegEx.create_from_string("(?m)^class_name (\\w+)")
	var function := RegEx.create_from_string("(?ms)^static func (\\w+)\\((.*?)\\)(?: ->[^:]*)?:")
	var out: Dictionary[String, bool] = {}
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			continue
		var text := SourceCode.of(path)
		var owner := named.search(text)
		if owner == null:
			continue
		for one in function.search_all(text):
			if ": GameState" in one.get_string(2):
				out["%s.%s" % [owner.get_string(1), one.get_string(1)]] = true
	return out


## What scripts outside the kernel name as "Class.function".
func __asked() -> Array[String]:
	var call := RegEx.create_from_string("\\b([A-Z]\\w+)\\.([a-z_]\\w*)")
	var out: Dictionary[String, bool] = {}
	for path: String in SourceCode.scripts():
		if not path.begins_with(KERNEL):
			for one in call.search_all(SourceCode.of(path)):
				out[one.get_string()] = true
	return out.keys()
