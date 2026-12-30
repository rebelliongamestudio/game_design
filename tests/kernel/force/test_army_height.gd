extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## Height in war:
## the higher side of a fight gains, the lower loses by as much; a regiment
## uses supplies by its cell's height tier.

var repo: DataRepository

func before_all() -> void:
	repo = SuiteData.repo()

func _at_cell(id: int, naval := false) -> Unit:
	var c := MapTerrain.cell_center(repo, repo.cells[id])
	return Unit.from_row({"regiment_code": "t", "kingdom_code": "t", "x": c.x, "y": c.y,
		"is_naval": naval, "infantry": 1000})

func _land_cell(pred: Callable) -> int:
	var ids := repo.cells.keys()
	ids.sort()
	for id: int in ids:
		var cell: Dictionary = repo.cells[id]
		if MapTerrain.is_water(cell) or (cell["vertex_ids"] as PackedInt32Array).size() < 3:
			continue
		if pred.call(cell):
			return id
	return -1

func test_height_factor() -> void:
	assert_eq(ArmyTerrain.height_factor(repo, 0), 1000)
	assert_eq(ArmyTerrain.height_factor(repo, 500), 1200, "40 per 100 m")
	assert_eq(ArmyTerrain.height_factor(repo, -500), 800)
	assert_eq(ArmyTerrain.height_factor(repo, 1000), 1300, "capped")
	assert_eq(ArmyTerrain.height_factor(repo, -1000), 700, "capped")

func test_elevation_of_reads_the_cell_and_a_fleet_is_at_zero() -> void:
	var id := _land_cell(func(c: Dictionary) -> bool: return float(c["height"]) >= 50.0)
	assert_gte(id, 0)
	assert_eq(ArmyTerrain.elevation_of(repo, _at_cell(id)), Elevation.metres_of_cell(repo, id))
	assert_eq(ArmyTerrain.elevation_of(repo, _at_cell(id, true)), 0)

func test_supply_use_goes_up_by_tier() -> void:
	var low := _land_cell(func(c: Dictionary) -> bool: return float(c["height"]) < 45.0)
	var high := _land_cell(func(c: Dictionary) -> bool: return float(c["height"]) >= 62.0 and float(c["height"]) < 72.0)
	assert_gte(low, 0)
	assert_gte(high, 0, "the pack has mountains")
	@warning_ignore("integer_division")  # the formula's own whole per-mille
	var base := ArmySystem.headcount(repo, _at_cell(low)) * 100 / 1000
	assert_eq(ArmyStores.supply_use(repo, _at_cell(low)), base)
	@warning_ignore("integer_division")  # the formula's own whole per-mille
	assert_eq(ArmyStores.supply_use(repo, _at_cell(high)), base * 1700 / 1000)
	assert_eq(ArmyStores.supply_use(repo, _at_cell(high, true)), base, "a fleet is not scaled")

func test_terrain_follows_the_tier_lines() -> void:
	var h := _land_cell(func(c: Dictionary) -> bool: return float(c["height"]) >= 45.0 and float(c["height"]) < 52.0)
	assert_gte(h, 0, "the pack has ground between the old and new hill lines")
	assert_eq(ArmyTerrain.terrain_of(repo, _at_cell(h)), "hills")
	var p := _land_cell(func(c: Dictionary) -> bool: return float(c["height"]) >= 72.0)
	if p >= 0:
		assert_eq(ArmyTerrain.terrain_of(repo, _at_cell(p)), "mountains", "a peak fights as a mountain")
