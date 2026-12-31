extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The hungry year (docs/design/PROLOGUE_ACTS.md §3.4): the Dearth hazard laid
## by the `hazard:` op over the realm's food land, the yield it takes there and
## the realm's toll a month while it lasts.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func _good_of(s: GameState, cell: int) -> String:
	var focus: FocusRule = repo.manor_focus.get(ManorFocus.focus_of(repo, s, cell))
	return focus.good_code if focus != null else ""


## A crown-realm manor whose chief good is `good`, or -1.
func _manor_of(s: GameState, good: String) -> int:
	var provinces: Array = Array(s.land.provinces_of(repo.resolve_realm("player_realm")))
	provinces.sort()
	for p: String in provinces:
		for cell: int in s.land.manors_of(p):
			if _good_of(s, cell) == good and int(ManorEconomy.focus_units(repo, s, cell,
					MapManors.people_of(repo, s, cell), s.tick)["units"]) > 0:
				return cell
	return -1


## What the hazards took of a manor's goods is told in its line and, by province, in the realm's month.
func test_the_month_says_what_the_lean_year_took() -> void:
	var s := __before_it()
	s.tick = 1
	var field := _manor_of(s, "grain")
	var province := s.land.province_of(field)
	var full := ManorEconomy.line_of(repo, s, field, s.tick)
	assert_eq([full["lost_civil"], full["lost_strategic"]], [0, 0])
	assert_eq(RealmEconomy.realm_province(repo, s, province).lost_civil, 0)
	var harvest := __harvest(s, field)
	EventEffects.apply("hazard:Dearth", s, repo)
	var lean := ManorEconomy.line_of(repo, s, field, s.tick)
	assert_eq(lean["lost_civil"], repo.goods_economy_of("grain").worth_of(harvest - __harvest(s, field)))
	assert_eq(lean["lost_strategic"], 0)
	var told := 0
	for cell: int in s.land.manors_of(province):
		told += int(ManorEconomy.line_of(repo, s, cell, s.tick)["lost_civil"])
	assert_eq(RealmEconomy.realm_province(repo, s, province).lost_of("civil"), told)
	assert_eq(RealmEconomy.realm_province(repo, s, province).lost_of("strategic"), 0)


## A campaign the lean year has not been laid over.
func __before_it() -> GameState:
	var s := SuiteData.campaign(repo, 44)
	SuiteData.no_hazard(s, "dearth")
	return s


func test_the_op_lays_the_lean_year_over_the_realms_food_land_for_its_months() -> void:
	var s := __before_it()
	s.tick = 1
	var out := EventEffects.apply("hazard:Dearth", s, repo)
	assert_eq(StateRecord.save_list(out), [{"kind": "hazard", "about": "dearth"}])
	var h := s.country.hazards["dearth"]
	var k := HazardKind.find(repo, "Dearth")
	assert_eq(h.start, 1)
	assert_eq(h.end, 1 + k.months, "it ends with the harvest")
	assert_eq(h.label, Msg.make("hazard.label.dearth"))
	var realm: Array = Array(s.land.provinces_of(repo.resolve_realm("player_realm")))
	assert_gt(h.cells.size(), 0)
	for cell in h.cells:
		assert_has(k.goods, _good_of(s, cell), "only food land")
		assert_has(realm, s.land.province_of(cell), "only the realm's")
	assert_eq(EventEffects.apply("hazard:Dearth", s, repo), [], "laid once")


func test_the_lean_year_takes_the_yield_of_food_land_and_gives_it_back() -> void:
	var s := __before_it()
	s.tick = 1
	var field := _manor_of(s, "grain")
	var wood := _manor_of(s, "wood")
	assert_ne(field, -1, "the realm grows grain")
	var full := int(ManorEconomy.focus_units(repo, s, field, MapManors.people_of(repo, s, field), s.tick)["units"])
	var timber := int(ManorEconomy.focus_units(repo, s, wood, MapManors.people_of(repo, s, wood), s.tick)["units"])
	var before := RealmEconomy.realm(repo, s).whole.civil
	EventEffects.apply("hazard:Dearth", s, repo)
	var lean := int(ManorEconomy.focus_units(repo, s, field, MapManors.people_of(repo, s, field), s.tick)["units"])
	var permille := HazardKind.find(repo, "Dearth").yield_permille
	assert_eq(lean, int(roundf(float(full) * float(permille) / 1000.0)), "the field gives its share")
	if wood != -1:
		assert_eq(int(ManorEconomy.focus_units(repo, s, wood, MapManors.people_of(repo, s, wood), s.tick)["units"]),
			timber, "timber is not food")
	assert_lt(RealmEconomy.realm(repo, s).whole.civil, before,
		"the realm's month sees it at once, in the same tick")
	assert_eq(Hazards.yield_permille(repo, s, field, "grain"), permille)
	s.tick = s.country.hazards["dearth"].end
	assert_eq(Hazards.yield_permille(repo, s, field, "grain"), 1000, "the harvest ends it")


## A granary keeps half of a common harvest, on whosever land it stands, and changes no common year.
func test_a_granary_saves_half_the_harvest_of_its_manor() -> void:
	var s := __before_it()
	s.tick = 1
	var kept := repo.manor_buildings["granary"].yields.lean
	assert_gt(kept, HazardKind.find(repo, "Dearth").yield_permille)
	var crowns := ManorBuildings.grain_manors(repo, s)[0] as int
	var others := -1
	for cell: int in MapManors.manors_of_house(repo, s, HouseContract.houses(repo, s)[0], repo.resolve_realm("player_realm")):
		if _good_of(s, cell) == "grain":
			others = cell
	var full := {}
	for cell: int in [crowns, others]:
		assert_ne(cell, -1)
		ManorBuildings.build(repo, s, cell, "granary", "test")
		full[cell] = __harvest(s, cell)
	EventEffects.apply("hazard:Dearth", s, repo)
	for cell: int in [crowns, others]:
		assert_almost_eq(float(__harvest(s, cell)), full[cell] * kept / 1000.0, 1.0, "manor %d" % cell)
		SuiteData.stand(s, cell, [])
		assert_eq(Hazards.yield_permille(repo, s, cell, "grain"), HazardKind.find(repo, "Dearth").yield_permille, "without it, as before")
	assert_eq(Hazards.yield_permille(repo, s, crowns, "wood"), 1000, "what no hazard cuts is not raised")


## The realm's month sees a granary finished in the lean year in the same tick.
func test_a_granary_finished_in_the_lean_year_counts_at_once() -> void:
	var s := SuiteData.campaign(repo, 44)
	var before := RealmEconomy.purses(repo, s).lord.civil
	ManorBuildings.build(repo, s, ManorBuildings.grain_manors(repo, s)[0], "granary", "test")
	assert_gt(RealmEconomy.purses(repo, s).lord.civil, before + 40)


func __harvest(s: GameState, cell: int) -> int:
	return ManorEconomy.focus_units(repo, s, cell, MapManors.people_of(repo, s, cell), s.tick)["units"]


func test_while_it_lasts_the_realm_pays_its_toll_each_month_with_its_reason() -> void:
	var s := __before_it()
	var engine := TickEngine.new(repo)
	engine.advance(s)
	EventEffects.apply("hazard:Dearth", s, repo)
	var k := HazardKind.find(repo, "Dearth")
	var r := engine.advance(s)
	var why := Msg.make("world.month.hazard", {"hazard": Msg.make("hazard.label.dearth")})
	var seen := {}
	for d in r.metric_deltas:
		if d.reason == why:
			seen[d.metric] = d.delta
	assert_eq(seen, {"unrest": k.unrest, "peasant_contentment": k.contentment})
	s.tick = s.country.hazards["dearth"].end
	assert_eq(Hazards.realm_toll(repo, s), [], "no toll after the harvest")


## The reign begins under it, whether or not the council is ever heard.
func test_the_reign_begins_under_the_lean_year() -> void:
	var s := CampaignFactory.new_campaign(repo, 44)
	var h := s.country.hazards["dearth"]
	assert_eq([h.start, h.end], [0, HazardKind.find(repo, "Dearth").months])
	var why := Msg.make("world.month.hazard", {"hazard": Msg.make("hazard.label.dearth")})
	var r := TickEngine.new(repo).advance(s)
	assert_true(r.metric_deltas.any(func(d: Change.OfMetric) -> bool: return d.reason == why),
		"its toll is paid with the first matter unanswered")
	for c in repo.chapter_event_choices:
		assert_false(c.effects.contains("hazard:Dearth"), "%s/%s" % [c.event_id, c.choice_id])
