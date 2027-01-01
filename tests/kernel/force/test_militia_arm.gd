extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The militia: townsmen under arms, cheap and quick to raise,
## weaker than the infantry in the open and worth its rows on their own walls. Hand sums from its
## rows.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_militia_base_is_its_matchup_mean() -> void:
	# vs infantry (800+800)/2, archers (800+900)/2, cavalry (900+1000)/2, artillery (1000+800)/2,
	# axemen (800+700)/2, heavy infantry (700+800)/2, militia (1000+1000)/2, spearman (800+800)/2, halberdier (800+800)/2,
	# scale infantry (700+800)/2:
	# (800 + 850 + 950 + 900 + 750 + 750 + 1000 + 800 + 800 + 750) / 10 = 8350 / 10 = 835
	assert_eq(ArmyPower.arm_base(repo, "", "militia", 0), 835)


func test_every_other_arm_counts_its_militia_row() -> void:
	# Each arm's row against the militia joins its mean (ArmyPower.arm_base).
	# infantry: (1000 + 950 + 1050 + 1000 + 900 + 900 + (1200+1100)/2 + 1000 + 1000 + 950) / 10 = 9900 / 10 = 990
	assert_eq(ArmyPower.arm_base(repo, "", "infantry", 0), 990)
	# archers: (1000 + 1000 + 750 + 950 + 1000 + 850 + (1300+900)/2 + 850 + 850 + 900) / 10 = 9250 / 10 = 925
	assert_eq(ArmyPower.arm_base(repo, "", "archers", 0), 925)
	# cavalry: (950 + 1250 + 1000 + 1200 + 1150 + 800 + (1300+1100)/2 + 700 + 850 + 950) / 10 = 10050 / 10 = 1005
	assert_eq(ArmyPower.arm_base(repo, "", "cavalry", 0), 1005)
	# artillery: (900 + 850 + 700 + 1000 + 900 + 950 + (1100+700)/2 + 1000 + 1000 + 950) / 10 = 9150 / 10 = 915
	assert_eq(ArmyPower.arm_base(repo, "", "artillery", 0), 915)
	# axemen: (1150 + 1000 + 800 + 1050 + 1000 + 1000 + (1300+1100)/2 + 1200 + 1200 + 950) / 10 = 10550 / 10 = 1055
	assert_eq(ArmyPower.arm_base(repo, "", "axemen", 0), 1055)
	# heavy infantry: (1150 + 1100 + 1200 + 950 + 1050 + 1000 + (1300+1300)/2 + 1150 + 850 + 1050) / 10 = 10800 / 10 = 1080
	assert_eq(ArmyPower.arm_base(repo, "", "heavy_infantry", 0), 1080)

func test_militia_is_weaker_than_infantry_in_the_open() -> void:
	# 1000 men, training 50 (factor 1000), morale 50 (750), no terrain:
	# militia 1,000,000 x 835 / 1000 x 750 / 1000 = 626,250 -> ceil 627;
	# infantry 1,000,000 x 990 / 1000 x 750 / 1000 = 742,500 -> ceil 743.
	assert_eq(ArmyPower.power_of_arms(repo, {"militia": 1000}, 1000, 50, 50, "defend", "", ""), 627)
	assert_eq(ArmyPower.power_of_arms(repo, {"infantry": 1000}, 1000, 50, 50, "defend", "", ""), 743)


func test_militia_has_no_terrain_row_and_holds_works_as_the_infantry() -> void:
	for terrain: String in ["plains", "forest", "jungle", "marsh", "hills"]:
		assert_false(repo.army_terrain.has("%s|militia" % terrain), terrain + ": no militia row")
	assert_eq(ArmyTerrain.terrain_factor(repo, "plains", "militia", "attack", ""), 1000)
	# the works help only the side that holds them
	assert_eq(ArmyTerrain.terrain_factor(repo, "plains", "militia", "attack", "walls"), 1000)
	for works: String in ["town", "walls", "citadel"]:
		assert_eq(repo.army_town_defence["%s|militia" % works].defend,
			repo.army_town_defence["%s|infantry" % works].defend, works)


func test_militia_marches_and_scouts_as_the_infantry() -> void:
	# A regiment marches at its SLOWEST arm (army_speed.csv: militia 20, heavy infantry 16).
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"militia": 500})), 20)
	assert_eq(ArmyRoute.base_pace_km(repo, Unit.from_row({"militia": 500, "heavy_infantry": 100})), 16)
	assert_eq(repo.arm_rules["militia"].scout_km, 15)
	assert_eq(repo.arm_rules["militia"].arc_deg, 120)


func test_militia_is_cheap_and_quick_to_raise() -> void:
	var hire := repo.arm_rules["militia"].hire
	assert_eq(hire.build_days, 3)
	assert_lt(hire.build_days, repo.arm_rules["infantry"].hire.build_days)
	for column: String in ["commoner_gold", "noble_gold", "commander_gold", "equipment_gold", "requires_port"]:
		assert_eq(hire.get(column), repo.arm_rules["infantry"].hire.get(column), column + " as the infantry's")


func test_militia_has_every_land_arm_row() -> void:
	var arm := "militia"
	assert_true(repo.arms.has(arm), "unit_types")
	assert_eq(repo.arm_rules[arm].clear_m, repo.arm_rules["infantry"].clear_m, "army_clearance")
	assert_true(LookTables.all().army_art.has(arm), "army_art")
	assert_not_null(repo.arm_rules[arm].split, "army_split")
	assert_eq(String(TranslationServer.translate("army.arm." + arm)), "militia")
	assert_eq(KitPiece.kit_of(arm).size(), 4, "helmet, quilted coat, round shield, short sword")


func test_the_pack_carries_a_militia_column() -> void:
	# A whole number in every row; the opening regiments that fill it
	# (data/army/game_arm_starts.csv, checked in test_army_starts.gd).
	var repo := SuiteData.repo()
	assert_gt(repo.opening_regiments.size(), 0, "regiments")
	assert_gt(repo.kingdoms.size(), 0, "kingdoms")
	for code: String in repo.kingdoms:
		assert_true(repo.kingdoms[code].men.has("militia"), code)


func test_militia_draws_the_militiaman_and_borrows_the_rest() -> void:
	# The arm's piece is the installed figure a raised town militia also wears (TownMilitia._FIGURE).
	assert_eq(GameArt.path(GameArt.ARMY_MODELS, "militia"), "res://scenes/models/units/militia.tscn")
	assert_eq(Units.piece_of(repo, Unit.from_row({"organization_arm": "militia", "is_royal": false, "is_naval": false})), "militia")
	for table: String in [GameArt.ARMY_PAINTINGS, GameArt.WAR_PIECES, GameArt.UNIT_SOUNDS, GameArt.UNIT_SETTLE_SOUNDS]:
		assert_ne(GameArt.path(table, "infantry"), "", table + " has infantry")
		assert_eq(GameArt.path(table, "militia"), GameArt.path(table, "infantry"), table)


func test_the_militia_has_a_locomotion_policy_row() -> void:
	# The militiaman has his pivot pair and policy row (unit_locomotion.csv), which the 3D map's
	# Map3DLocomotionPolicy reads like every other land arm's.
	assert_not_null(Map3DTables.all().arm_gaits.get("militia"))
