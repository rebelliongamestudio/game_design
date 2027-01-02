extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The scale infantry: the answer to edges, a coat of steel scales with short sword and round shield. Hand sums from their rows.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_scale_infantry_base_is_its_matchup_mean() -> void:
	# vs infantry (1100+1100)/2, archers (1000+1100)/2, cavalry (1000+1100)/2, artillery (1100+800)/2,
	# axemen (1100+1100)/2, heavy infantry (900+1000)/2, militia (1300+1200)/2, spearman (900+900)/2,
	# halberdier (900+900)/2, scale infantry (1000+1000)/2:
	# (1100 + 1050 + 1050 + 950 + 1100 + 950 + 1250 + 900 + 900 + 1000) / 10 = 10250 / 10 = 1025
	assert_eq(ArmyPower.arm_base(repo, "", "scale_infantry", 0), 1025)


func test_they_stand_between_the_infantry_and_plate() -> void:
	var base := func(arm: String) -> int: return ArmyPower.arm_base(repo, "", arm, 0)
	assert_between(base.call("scale_infantry"), base.call("infantry") + 1, base.call("heavy_infantry") - 1)
	for works: String in ["town", "walls", "citadel"]:
		var held := func(arm: String) -> int: return repo.army_town_defence["%s|%s" % [works, arm]].defend
		assert_between(held.call("scale_infantry"), held.call("infantry") + 1, held.call("heavy_infantry") - 1, works)


func test_no_other_foot_stands_up_to_axes_as_they_do() -> void:
	var scales := FightFactor.of_arm(repo, "scale_infantry")["axemen"]
	assert_eq([scales.attack, scales.defend], [1100, 1100])
	for arm: String in ["infantry", "heavy_infantry", "militia", "spearman", "halberdier"]:
		var vs := FightFactor.of_arm(repo, arm)["axemen"]
		assert_lt(vs.attack + vs.defend, scales.attack + scales.defend, arm)


func test_points_go_in_under_the_scales() -> void:
	for arm: String in ["spearman", "halberdier"]:
		var scales := FightFactor.of_arm(repo, "scale_infantry")[arm]
		var point := FightFactor.of_arm(repo, arm)["scale_infantry"]
		assert_gt(point.attack + point.defend, scales.attack + scales.defend, arm)


func test_they_march_and_cost_between_the_infantry_and_plate() -> void:
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"scale_infantry": 500})), 17)
	var hire := repo.arm_rules["scale_infantry"].hire
	assert_eq(hire.equipment_gold, 2)
	assert_eq(hire.build_days, 7)
	for column: String in ["commoner_gold", "noble_gold", "commander_gold", "requires_port"]:
		assert_eq(hire.get(column), repo.arm_rules["infantry"].hire.get(column), column + " as the infantry's")


func test_scale_infantry_has_every_land_arm_row() -> void:
	assert_true(repo.arms.has("scale_infantry"), "unit_types")
	assert_eq(repo.arm_rules["scale_infantry"].clear_m, repo.arm_rules["infantry"].clear_m, "army_clearance")
	assert_eq([repo.arm_rules["scale_infantry"].scout_km, repo.arm_rules["scale_infantry"].arc_deg], [15, 120], "army_scouting")
	assert_true(LookTables.all().army_art.has("scale_infantry"), "army_art")
	assert_true(Map3DTables.all().arm_gaits.has("scale_infantry"), "unit_locomotion")
	assert_not_null(repo.arm_rules["scale_infantry"].split, "army_split")
	assert_eq(String(TranslationServer.translate("army.arm.scale_infantry")), "scale foot")
	assert_eq(KitPiece.kit_of("scale_infantry").map(func(p: KitPiece) -> String: return p.part),
		["helmet", "scales", "clothes", "shield", "sword"])


func test_no_realm_opens_with_scale_infantry() -> void:
	for code: String in repo.kingdoms:
		assert_true(repo.kingdoms[code].men.has("scale_infantry"), code)
		assert_eq(repo.kingdoms[code].men["scale_infantry"], 0, code)


func test_scale_infantry_wears_its_figure_and_borrows_the_rest() -> void:
	assert_eq(GameArt.path(GameArt.ARMY_MODELS, "scale_infantry"), "res://scenes/models/units/scale_infantry.tscn")
	assert_eq(Units.piece_of(repo, Unit.from_row({"organization_arm": "scale_infantry", "is_royal": false, "is_naval": false})), "scale_infantry")
	for table: String in [GameArt.ARMY_PAINTINGS, GameArt.WAR_PIECES, GameArt.UNIT_SOUNDS, GameArt.UNIT_SETTLE_SOUNDS]:
		assert_eq(GameArt.path(table, "scale_infantry"), GameArt.path(table, "heavy_infantry"), table)
