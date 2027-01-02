extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## A supposed piece read in the WAR ROOM's slip: its men on this ground,
## worked by hand; works only in a town its side holds; with a crown regiment
## chosen both sides side by side, never an odds.

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)


## An open land point (no town) on the given terrain.
func _open(terrain: String) -> Vector2:
	var ids: Array = repo.cells.keys()
	ids.sort()
	for id: int in ids:
		var c: Dictionary = repo.cells[id]
		if MapTerrain.is_water(c):
			continue
		var at := MapCoords.cell_center(repo, c)
		if MapEconomy.cell_at(repo, at) == id and ArmyTerrain.terrain_at(repo, at) == terrain \
				and ArmyTerrain.town_at(repo, at) == "":
			return at
	return Vector2(-1, -1)


func _land_code() -> String:
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if not r.is_naval:
			return r.regiment_code
	return ""


## Hand figures (test_army_power.gd): 2,000 archers at the assumed training 10
## and morale 75 — plains 972 both ways; hills defend 1117 (x1150), attack
## 1020 (x1050). The slip's factor is the ratio of those whole powers:
## 1117*1000/972 = 1149, 1020*1000/972 = 1049; men 2000*1149/1000 = 2298,
## 2000*1049/1000 = 2098.
func test_men_on_this_ground_by_hand() -> void:
	var at := _open("hills")
	assert_ne(at, Vector2(-1, -1), "the pack has open hills")
	var r := WarGround._plan_reading(repo, state, "archers", 2000, WarPlans.UNKNOWN, at, "")
	var p := r.supposed
	assert_eq(p.defend_f, 1149)
	assert_eq(p.attack_f, 1049)
	assert_eq(p.defend, 2298)
	assert_eq(p.attack, 2098)
	assert_eq(r.terrain, "hills")


func test_the_slip_writes_men_and_factors() -> void:
	var at := _open("hills")
	var r := WarGround._plan_reading(repo, state, "archers", 2000, WarPlans.UNKNOWN, at, "")
	var texts: Array = WarGround._plan_lines(repo, r).map(func(l: SlipLine) -> String: return Words.text(NameAnswers._of(repo, state), l.text))
	assert_eq(texts[0], Words.text(NameAnswers._of(repo, state), Msg.make("war.plan.supposed", {"arm": "archers"})))
	assert_eq(texts[1], "Unknown")
	assert_true(texts.has("2,000 archers · assumed %s" % Words.text(NameAnswers.of_the_tables(repo), ArmySystem.training_grade(repo, int(repo.bal("war_plan_training")))).to_lower()))
	assert_true(texts.has("Defends as 2,298 (×1.15 hills)"), str(texts))
	assert_true(texts.has("Attacks as 2,098 (×1.05)"), str(texts))


## A town a foreign kingdom holds: its works count for that side only.
func test_works_only_in_a_town_its_side_holds() -> void:
	var mine := repo.resolve_realm("player_realm")
	var town := ""
	var holder := ""
	var codes: Array = repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		var b := repo.burgs[code]
		var h := state.land.realm_of(b.province_code)
		if h != "" and h != mine and ("walls" in b.features or "citadel" in b.features):
			town = code
			holder = h
			break
	assert_ne(town, "", "the pack has a walled foreign town")
	var at := repo.burgs[town].at
	var theirs := WarGround._plan_reading(repo, state, "infantry", 1000, holder, at, "")
	assert_ne(theirs.supposed.works, "")
	var other := WarGround._plan_reading(repo, state, "infantry", 1000, WarPlans.UNKNOWN, at, "")
	assert_eq(other.supposed.works, "", "Unknown never has works")
	assert_gt(theirs.supposed.defend, other.supposed.defend)
	assert_eq(theirs.supposed.attack, other.supposed.attack, "works never help the attacker")


func test_with_a_regiment_both_sides_side_by_side_and_no_odds() -> void:
	var code := _land_code()
	var at := _open("hills")
	var r := WarGround._plan_reading(repo, state, "archers", 2000, WarPlans.UNKNOWN, at, code)
	var g := r.against
	var reg := Units.row(repo, code)
	var delta := ArmyTerrain.elevation_of(repo, reg, state) - r.metres
	assert_eq(g.delta_m, delta)
	var fit := ArmySystem.headcount(repo, reg) - Units.record_or_start(repo, state, code).wounded
	@warning_ignore("integer_division")
	var ours_f := ArmyPower.power_on(repo, state, code, "attack", "hills", "") * 1000 / ArmyPower.power_on(repo, state, code, "attack", "plains", "")
	@warning_ignore("integer_division")
	assert_eq(g.ours, fit * ours_f / 1000 * ArmyTerrain.height_factor(repo, delta) / 1000)
	@warning_ignore("integer_division")
	assert_eq(g.theirs, 2298 * ArmyTerrain.height_factor(repo, -delta) / 1000)
	var texts: Array = WarGround._plan_lines(repo, r).map(func(l: SlipLine) -> String: return Words.text(NameAnswers._of(repo, state), l.text))
	assert_true(texts.has("Theirs %s · ours %s on this ground" % [Msg.num(g.theirs), Msg.num(g.ours)]), str(texts))
	for t: Variant in texts:
		assert_false(t is String and ("%" in t or "odds" in t.to_lower() or "win" in t.to_lower()), "no odds or verdict: " + str(t))


func test_the_reading_writes_nothing() -> void:
	var before := JSON.stringify(state.to_dict())
	WarGround._plan_reading(repo, state, "cavalry", 3000, WarPlans.UNKNOWN, _open("hills"), _land_code())
	assert_eq(JSON.stringify(state.to_dict()), before)
