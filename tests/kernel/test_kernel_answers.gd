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
	"ActionSystem": "check_offers",
	"ActionValidators": "fee_for",
	"AgentMemory": "describe_for",
	"ArmyAbreast": "places",
	"ArmyGroup": "find",
	"ArmyGroups": "eligible group_of",
	"ArmyMarch": "arrival_headline day_walk_of",
	"ArmyRoute": "day_march_m destination_of facing_of heading_of order_of piece_heading route_px waypoints_of",
	"ArmySeats": "holds",
	"ArmySieges": "can_besiege order_for unknown_refusal",
	"ArmySystem": "fit_count ordered personnel_by_arm realm_of roster",
	"ArmyTasks": "preview",
	"ArmyTraining": "quality",
	"Battle": "by_id of",
	"BattleDeployment": "facing",
	"BattleEngagement": "leaving pairs",
	"BattleEnvoysView": "result",
	"BattleLines": "is_shooter",
	"BattlePresentation": "decision is_fighting map_snapshot retreat_text snapshot task_quote task_view unit_phase",
	"BattleRanged": "fires",
	"BattleRiteView": "result",
	"BattleStruggle": "name_of",
	"BattleSystem": "stance_of",
	"BattleTacticUse": "riding_out",
	"CampBurning": "terms",
	"CampCards": "card",
	"CampOrders": "drill_price",
	"CampSystem": "is_quartered",
	"ChapterCards": "due",
	"Chronicle": "stories",
	"Companies": "hire_refusal of_unit",
	"ConcernScanner": "speaker today worries",
	"CouncilDebates": "offers standing",
	"CouncilPhase": "begins_to_remind of",
	"CouncilSeats": "offers on_view open_rows spoken_of to_fill",
	"CourierArrivals": "ride_ahead",
	"CourierCard": "card",
	"CourierSystem": "eta_days eta_days_to riding_march setting_out spy_eta_days",
	"CourtSpeech": "addressed_absent listeners speaker_for",
	"DevTruth": "armies_of_others of_person",
	"DevelopmentSystem": "months_to points_by_law score",
	"EnemyFood": "camp_px known_camps roads",
	"FactionCards": "card shown_of",
	"FactionCourse": "crown_is_lost",
	"FactionSystem": "at_kings_court leader_of",
	"Forage": "stripped_bare",
	"Hazards": "active_ids is_active opening_news shown",
	"HostMind": "home_m",
	"Inquiries": "begun",
	"Intel": "estimate fact level",
	"KnowledgeBase": "describe_for",
	"KnownStrength": "awaits_report known_unit men_drawn of",
	"LawAhead": "of",
	"LawDecree": "id_of",
	"LawDecrees": "delivery preview untold",
	"LawJudgement": "objection",
	"LawSystem": "decreed",
	"Learning": "mastered",
	"Learnings": "chosen refusal waiting",
	"Ledger": "actions_for galaxy hint_of line_of",
	"LedgerCards": "carded entry place_of thread_entry",
	"LedgerResolvers": "label_of",
	"LocationSystem": "occupants reachable",
	"ManorBars": "row_of rows",
	"ManorBuildings": "buildings_of days_to_build",
	"ManorFocus": "focus_of",
	"ManorPrice": "value_of_line",
	"MapCards": "burg_card house_card manor_card province_card",
	"MapManors": "controlled_provinces crown field_label home_province manors_of_province owner_of place_label province_at province_house province_of",
	"MapObjects": "kingdom_card landmark_lines",
	"MapOwnership": "label_anchor largest_piece owner_of provinces_of",
	"MapRegiments": "army_card",
	"MapTargets": "label on_map realm_in",
	"MarchForecast": "arrival_days march_days_between",
	"MarchGround": "of",
	"MarchLoad": "of",
	"MilitaryIndex": "is_dead",
	"MilitaryRoster": "fit living",
	"MissiveLog": "column find first_unread newest_first newest_with unseen",
	"MonthAhead": "has_lived_a_month is_short",
	"ProvinceRoads": "gain_of price_of sites",
	"Punishments": "is_proven kin_of legitimacy_of",
	"RealmBorders": "now of",
	"RealmCards": "card",
	"RealmEconomy": "is_warm lines_table province realm realm_signature",
	"RealmFigures": "has now",
	"RealmOrders": "drill",
	"RecruitmentProject": "find",
	"RecruitmentSystem": "available_commanders quote",
	"Regiment": "of",
	"RelationshipGraph": "ties_for",
	"Remarks": "of",
	"RoadCut": "roads",
	"RoadLoss": "of",
	"ScorchedLand": "terms",
	"SiegeOrders": "commander of town_on_card",
	"SiegePage": "buys lift_quote of plan_quote storm_quote terms_quote",
	"SiegeSystem": "headlines",
	"Sight": "abandoned_camps ghosts men_of model_unit scout_shape seen_foes",
	"SmallForceMarch": "warning",
	"StateTx": "trial",
	"StoryWorks": "words",
	"SuggestionGenerator": "holds today",
	"SupplyLines": "day_fee_milli drawn_broken eligibility line march_eligibility mark_ahead month_sent news rear_order road_px state_of town_of",
	"SupplyRoad": "route_px",
	"TownLand": "province_of realm_of",
	"TownStores": "days_of_stock",
	"TownWalls": "has_walls standing works_of",
	"UnitRoster": "commander_of",
	"Units": "at_m is_foe is_naval label_of position_of realm_of record record_or_start regiments_of row",
	"WarDraft": "of",
	"WarDrafts": "any",
	"WarFolio": "arms_of brief figures sections",
	"WarGround": "plan_reading reading side_at sides",
	"WarPieceSlip": "reading",
	"WarPreparation": "of",
	"WarRoom": "believed_position hint_of intel_hints on_sheet partition pennant_of pieces tag_text",
	"Weather": "of",
	"WorldFigures": "value_of",
	"WorldLedger": "belongs_to_player prompt_catalog",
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
