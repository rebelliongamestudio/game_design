extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The halberdiers: the answer to plate, a halberd and a tall pavise. Hand sums from their rows.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_halberdier_base_is_its_matchup_mean() -> void:
	# vs infantry (1000+1000)/2, archers (900+1200)/2, cavalry (1100+1200)/2, artillery (1000+800)/2,
	# axemen (900+800)/2, heavy infantry (1300+1100)/2, militia (1200+1200)/2, spearman (900+1000)/2,
	# halberdier (1000+1000)/2, scale infantry (1100+1000)/2:
	# (1000 + 1050 + 1150 + 900 + 850 + 1200 + 1200 + 950 + 1000 + 1050) / 10 = 10350 / 10 = 1035
	assert_eq(ArmyPower.arm_base(repo, "", "halberdier", 0), 1035)


func test_halberdiers_beat_plate_as_no_other_arm_does() -> void:
	var against := FightFactor.of_arm(repo, "halberdier")["heavy_infantry"]
	assert_eq([against.attack, against.defend], [1300, 1100])
	var plate := FightFactor.of_arm(repo, "heavy_infantry")["halberdier"]
	assert_eq([plate.attack, plate.defend], [900, 800])
	for arm: String in repo.arms:
		if arm == "halberdier" or repo.arms[arm].type == "naval":
			continue
		var vs := FightFactor.of_arm(repo, arm)["heavy_infantry"]
		assert_lt(vs.attack + vs.defend, 2400, arm + " does less well against plate")


func test_they_hold_horse_but_the_spearmen_hold_it_better() -> void:
	var halberd := FightFactor.of_arm(repo, "halberdier")["cavalry"]
	assert_eq([halberd.attack, halberd.defend], [1100, 1200])
	var spear := FightFactor.of_arm(repo, "spearman")["cavalry"]
	assert_gt(spear.attack, halberd.attack)
	assert_gt(spear.defend, halberd.defend)


func test_axemen_break_their_wall() -> void:
	var halberd := FightFactor.of_arm(repo, "halberdier")["axemen"]
	assert_eq([halberd.attack, halberd.defend], [900, 800])
	var axe := FightFactor.of_arm(repo, "axemen")["halberdier"]
	assert_eq([axe.attack, axe.defend], [1300, 1100])


func test_halberdiers_among_trees_and_behind_works() -> void:
	assert_eq(ArmyTerrain.terrain_factor(repo, "forest", "halberdier", "attack", ""), 900)
	assert_eq(ArmyTerrain.terrain_factor(repo, "jungle", "halberdier", "defend", ""), 750)
	assert_eq(ArmyTerrain.terrain_factor(repo, "plains", "halberdier", "defend", ""), 1000)
	for works: String in ["town", "walls", "citadel"]:
		var theirs := repo.army_town_defence["%s|halberdier" % works]
		var foot := repo.army_town_defence["%s|infantry" % works]
		assert_eq([theirs.defend, theirs.attack], [foot.defend, foot.attack], works)


func test_halberdiers_march_at_the_spearmens_pace_and_scout_as_the_infantry() -> void:
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"halberdier": 500})), 18)
	assert_eq(repo.arm_rules["halberdier"].scout_km, 15)
	assert_eq(repo.arm_rules["halberdier"].arc_deg, 120)


func test_halberdiers_cost_three_gold_of_gear_and_seven_days() -> void:
	var hire := repo.arm_rules["halberdier"].hire
	assert_eq(hire.equipment_gold, 3)
	assert_eq(hire.build_days, 7)
	for column: String in ["commoner_gold", "noble_gold", "commander_gold", "requires_port"]:
		assert_eq(hire.get(column), repo.arm_rules["infantry"].hire.get(column), column + " as the infantry's")


func test_halberdier_has_every_land_arm_row() -> void:
	assert_true(repo.arms.has("halberdier"), "unit_types")
	assert_eq(repo.arm_rules["halberdier"].clear_m, repo.arm_rules["infantry"].clear_m, "army_clearance")
	assert_true(LookTables.all().army_art.has("halberdier"), "army_art")
	assert_true(Map3DTables.all().arm_gaits.has("halberdier"), "unit_locomotion")
	assert_not_null(repo.arm_rules["halberdier"].split, "army_split")
	assert_eq(String(TranslationServer.translate("army.arm.halberdier")), "halberds")
	assert_eq(KitPiece.kit_of("halberdier").map(func(p: KitPiece) -> String: return p.part),
		["helmet", "cuirass", "mail", "halberd", "shield"])


func test_no_realm_opens_with_halberdiers() -> void:
	for code: String in repo.kingdoms:
		assert_true(repo.kingdoms[code].men.has("halberdier"), code)
		assert_eq(repo.kingdoms[code].men["halberdier"], 0, code)


func test_halberdier_wears_his_figure_and_borrows_the_rest() -> void:
	assert_eq(GameArt.path(GameArt.ARMY_MODELS, "halberdier"), "res://scenes/models/units/halberdier.tscn")
	assert_eq(Units.piece_of(repo, Unit.from_row({"organization_arm": "halberdier", "is_royal": false, "is_naval": false})), "halberdier")
	for table: String in [GameArt.ARMY_PAINTINGS, GameArt.WAR_PIECES]:
		assert_eq(GameArt.path(table, "halberdier"), GameArt.path(table, "infantry"), table)
	for table: String in [GameArt.UNIT_SOUNDS, GameArt.UNIT_SETTLE_SOUNDS]:
		assert_eq(GameArt.path(table, "halberdier"), GameArt.path(table, "spearman"), table)
