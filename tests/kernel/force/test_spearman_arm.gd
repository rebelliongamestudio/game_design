extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The spearmen: the answer to horse, a long spear and a tall pavise. Hand sums from its rows.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_spearman_base_is_its_matchup_mean() -> void:
	# vs infantry (900+1100)/2, archers (900+1200)/2, cavalry (1300+1400)/2, artillery (1000+800)/2,
	# axemen (900+800)/2, heavy infantry (800+900)/2, militia (1200+1200)/2, spearman (1000+1000)/2,
	# halberdier (1000+1100)/2, scale infantry (1100+1000)/2:
	# (1000 + 1050 + 1350 + 900 + 850 + 850 + 1200 + 1000 + 1050 + 1050) / 10 = 10300 / 10 = 1030
	assert_eq(ArmyPower.arm_base(repo, "", "spearman", 0), 1030)


func test_spearmen_beat_horse_as_no_other_arm_does() -> void:
	var against := FightFactor.of_arm(repo, "spearman")["cavalry"]
	assert_eq([against.attack, against.defend], [1300, 1400])
	var horse := FightFactor.of_arm(repo, "cavalry")["spearman"]
	assert_eq([horse.attack, horse.defend], [700, 700])
	for arm: String in repo.arms:
		if arm == "spearman" or repo.arms[arm].type == "naval":
			continue
		var vs := FightFactor.of_arm(repo, arm)["cavalry"]
		assert_lt(vs.defend, 1400, arm + " holds horse less well")


func test_the_infantry_is_the_plain_line_against_horse() -> void:
	var line := FightFactor.of_arm(repo, "infantry")["cavalry"]
	assert_eq([line.attack, line.defend], [1000, 1100])
	var horse := FightFactor.of_arm(repo, "cavalry")["infantry"]
	assert_eq([horse.attack, horse.defend], [1000, 900])


func test_spearmen_are_poor_among_trees_and_hold_works_as_the_infantry() -> void:
	assert_eq(ArmyTerrain.terrain_factor(repo, "forest", "spearman", "attack", ""), 850)
	assert_eq(ArmyTerrain.terrain_factor(repo, "jungle", "spearman", "defend", ""), 750)
	assert_eq(ArmyTerrain.terrain_factor(repo, "plains", "spearman", "defend", ""), 1000)
	for works: String in ["town", "walls", "citadel"]:
		var theirs := repo.army_town_defence["%s|spearman" % works]
		var foot := repo.army_town_defence["%s|infantry" % works]
		assert_eq([theirs.defend, theirs.attack], [foot.defend, foot.attack], works)


func test_spearmen_march_slower_than_the_infantry_and_scout_as_it_does() -> void:
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"spearman": 500})), 18)
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"spearman": 500, "infantry": 500})), 18)
	assert_eq(repo.arm_rules["spearman"].scout_km, 15)
	assert_eq(repo.arm_rules["spearman"].arc_deg, 120)


func test_spearmen_cost_two_gold_of_gear_and_six_days() -> void:
	var hire := repo.arm_rules["spearman"].hire
	assert_eq(hire.equipment_gold, 2)
	assert_eq(hire.build_days, 6)
	for column: String in ["commoner_gold", "noble_gold", "commander_gold", "requires_port"]:
		assert_eq(hire.get(column), repo.arm_rules["infantry"].hire.get(column), column + " as the infantry's")


func test_chivalry_does_not_strengthen_them() -> void:
	for effect in repo.development_tier_effects:
		assert_ne(effect.target, "spearman", "no tier effect names them")


func test_spearman_has_every_land_arm_row() -> void:
	assert_true(repo.arms.has("spearman"), "unit_types")
	assert_eq(repo.arm_rules["spearman"].clear_m, repo.arm_rules["infantry"].clear_m, "army_clearance")
	assert_true(LookTables.all().army_art.has("spearman"), "army_art")
	assert_true(Map3DTables.all().arm_gaits.has("spearman"), "unit_locomotion")
	assert_not_null(repo.arm_rules["spearman"].split, "army_split")
	assert_eq(String(TranslationServer.translate("army.arm.spearman")), "spears")
	assert_eq(KitPiece.kit_of("spearman").map(func(p: KitPiece) -> String: return p.part),
		["helmet", "cuirass", "mail", "spear", "shield"])
	assert_has(KitPiece.kit_of("infantry").map(func(p: KitPiece) -> String: return p.part), "sword")


func test_no_realm_opens_with_spearmen() -> void:
	for code: String in repo.kingdoms:
		assert_true(repo.kingdoms[code].men.has("spearman"), code)
		assert_eq(repo.kingdoms[code].men["spearman"], 0, code)


func test_spearman_wears_his_figure_and_borrows_the_rest() -> void:
	assert_eq(GameArt.path(GameArt.ARMY_MODELS, "spearman"), "res://scenes/models/units/spearman.tscn")
	assert_eq(Units.piece_of(repo, Unit.from_row({"organization_arm": "spearman", "is_royal": false, "is_naval": false})), "spearman")
	for table: String in [GameArt.ARMY_PAINTINGS, GameArt.WAR_PIECES]:
		assert_eq(GameArt.path(table, "spearman"), GameArt.path(table, "infantry"), table)
	for table: String in [GameArt.UNIT_SOUNDS, GameArt.UNIT_SETTLE_SOUNDS]:
		assert_ne(GameArt.path(table, "spearman"), "", table)
