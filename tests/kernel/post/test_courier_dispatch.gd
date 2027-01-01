extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## Dispatch: from the capital, along the
## road network, to the regiment where it stands.

var repo: DataRepository
var _own_roads := false


## The pack's road graph is cached by map id and every test's repository
## carries the same routes and road speeds, so it is built once per script
## (and forgotten around it, so no other script's graph is read).
func before_each() -> void:
	repo = SuiteData.repo()


## A test that sets its own road speeds may have built the graph with them.
func after_each() -> void:
	if _own_roads:
		_own_roads = false


func _skies(kind: String) -> void:
	for key in repo.weather_odds:
		var w: Dictionary = {}
		for k: String in repo.weather_kinds:
			w[k] = 1 if k == kind else 0
		repo.weather_odds[key] = w


func _marcher() -> String:
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if ArmyRoute.base_pace_km(repo, r) > 0 and not r.is_naval:
			return r.regiment_code
	return ""


func _capital_px() -> Vector2:
	var b := repo.burgs[repo.kingdoms[repo.resolve_realm("player_realm")].capital_burg]
	return b.at


func test_a_courier_rides_from_the_capital_to_the_regiment() -> void:
	var s := SuiteData.campaign(repo, 7)
	var code := _marcher()
	var c := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, code, CourierOrder.new("ARMY_GARRISON"))
	var home := MapCoords.pack_to_metres(repo, _capital_px())
	assert_eq(c.at(), home, "he sets out from the capital")
	var at := MapCoords.pack_to_metres(repo, Units.position_of(repo, s, Units.row(repo, code)))
	var last: Array = c.path.back()
	assert_eq(Vector2i(int(last[0]), int(last[1])), at, "his road ends at the column")
	assert_eq(c.id, 1)
	assert_eq(s.post.next_courier_id, 1)
	assert_eq(s.post.couriers.size(), 1)
	assert_eq(c.days, 0)
	assert_eq(c.target, code)


func test_most_of_the_way_is_on_the_roads() -> void:
	var s := SuiteData.campaign(repo, 7)
	var c := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, _marcher(), CourierOrder.new("ARMY_GARRISON"))
	var kinds: Dictionary = {}
	for p: Array in c.path:
		kinds[String(p[2])] = true
	for k: String in kinds:
		assert_true(k in ["road", "trail", "offroad", "river", "sea"], k)


func test_with_the_capital_lost_a_courier_sets_out_from_the_realms_rear() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	var cap_code := repo.kingdoms[realm].capital_burg
	var prov := repo.burgs[cap_code].province_code
	var other := ""
	var ks := repo.kingdoms.keys()
	ks.sort()
	for k: String in ks:
		if k != realm:
			other = k
			break
	MapOwnership.set_owner(repo, s, prov, other, "test: the capital falls")
	var from := RealmRear.of(repo, s)
	assert_ne(from, _capital_px(), "the capital is the foe's")
	var there := repo.burgs.values().filter(func(b: Burg) -> bool: return b.at == from)
	assert_eq(there.size(), 1, "a town")
	assert_eq(s.land.realm_of((there[0] as Burg).province_code), realm, "of the realm's own")
	var rider := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, _marcher(), CourierOrder.new("ARMY_GARRISON"))
	assert_eq(rider.at(), MapCoords.pack_to_metres(repo, from))


func test_need_along_a_path_by_hand() -> void:
	var s := SuiteData.campaign(repo, 7)
	_skies("clear")
	_own_roads = true
	repo.road_speed = {"road": 1000, "trail": 800, "offroad": 500, "sea": 625,
		"tier_plains": 1000, "tier_hills": 1000, "tier_mountains": 1000, "tier_peak": 1000}
	# 100 km of road + 100 km across country at 500‰ = 100,000 + 200,000.
	var path := [[100000, 0, "road"], [200000, 0, "offroad"]]
	assert_eq(CourierSystem._need_along(repo, s, Vector2i(0, 0), path, 10), 300000)
	# 160 km a day at 1000‰: 300,000 / 160,000 -> 2 days, rounded up.
	assert_eq(CourierSystem._days_for(repo, CourierKind.ORDINARY, 300000), 2)
	assert_eq(CourierSystem._days_for(repo, CourierKind.ORDINARY, 0), 1, "never less than a day")
	assert_eq(CourierSystem._days_for(repo, CourierKind._SECRET, 300000), 3, "750‰: 120 km a day")


func test_the_estimate_is_the_dispatched_couriers() -> void:
	var s := SuiteData.campaign(repo, 7)
	var code := _marcher()
	var eta := CourierSystem.eta_days(repo, s, CourierKind.ORDINARY, code)
	var c := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, code, CourierOrder.new("ARMY_GARRISON"))
	assert_eq(CourierSystem.days_left(repo, s, c), eta)
	assert_gt(eta, 0)


func test_a_fleet_takes_no_courier() -> void:
	assert_false(CourierSystem.carries_orders(Unit.from_row({"is_naval": "1"})))
	assert_true(CourierSystem.carries_orders(Unit.from_row({"is_naval": "0"})))


## The capital is itself a road node, so his road must not begin with a
## zero-length "offroad" leg back to where he stands: his card would read
## "Across country" while he sits in the capital.
func test_his_road_does_not_begin_where_he_stands() -> void:
	var s := SuiteData.campaign(repo, 7)
	var c := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, _marcher(), CourierOrder.new("ARMY_GARRISON"))
	var first: Array = c.path[0]
	assert_ne(Vector2i(int(first[0]), int(first[1])), c.at(),
		"no zero-length first leg")
	assert_ne(Words.text(NameAnswers._of(repo, s), CourierCard._card(repo, s, c.id).fact("ground").text), "Across country",
		"a courier in the capital is on the road")


## A pack point off the land grid farther than courier_offroad_max_km from
## every road node — the open sea, found by a coarse scan of the pack.
func _open_sea_px() -> Vector2:
	var g := RoadGraph.courier_of_pack(repo)
	var reach := float(repo.bal("courier_offroad_max_km")) * 1000.0
	var w := int(float(repo.map_info.get("width", "0")))
	var h := int(float(repo.map_info.get("height", "0")))
	for y in range(10, h, 50):
		for x in range(10, w, 50):
			var p := Vector2(x, y)
			if MapEconomy.cell_at(repo, p) >= 0:
				continue
			var m := MapCoords.pack_to_metres(repo, p)
			if Vector2(m).distance_to(Vector2(g.nodes[g.nearest(m)])) > reach:
				return p
	return Vector2(-1, -1)


## A leg that leaves the land grid is a sea crossing — the sea's
## per mille, no height tier (1000), clear weather at sea.
func test_a_leg_off_the_land_is_a_sea_crossing_by_hand() -> void:
	var s := SuiteData.campaign(repo, 7)
	_skies("clear")
	_own_roads = true
	repo.road_speed = {"road": 1000, "trail": 800, "offroad": 500, "sea": 625,
		"tier_plains": 300, "tier_hills": 300, "tier_mountains": 300, "tier_peak": 300}
	var sea := _open_sea_px()
	assert_ne(sea, Vector2(-1, -1), "the pack has open sea far from the roads")
	var cap := MapCoords.pack_to_metres(repo, _capital_px())
	var out := MapCoords.pack_to_metres(repo, sea)
	assert_eq(RoadGraph._leg_kind(repo, cap, out), "sea", "a leg ending off the land grid")
	assert_eq(RoadGraph._leg_kind(repo, out, cap), "sea", "and one starting there")
	# the tier is 1000 at sea, even from a point on the land (every tier forced to 300‰)
	assert_eq(CourierSystem._stretch_factor(repo, "sea", cap, "clear"), 625 * 1000 * 1000)
	assert_eq(CourierSystem._stretch_factor(repo, "offroad", cap, "clear"), 500 * 300 * 1000,
		"across country the tier counts")
	# need: length x 10^9 / (625 x 1000 x 1000) = length x 1000 / 625, rounded up.
	var length := int(round(Vector2(out).distance_to(Vector2(cap))))
	@warning_ignore("integer_division")
	var by_hand := (length * 1000 + 624) / 625
	assert_eq(CourierSystem._need_along(repo, s, out, [[cap.x, cap.y, "sea"]], 10), by_hand)


## Farther than courier_offroad_max_km from every road node: no network, one
## off-road leg planned on the open grid -- from the open sea its first
## stretch is a crossing, and every stretch is across country or water.
func test_far_from_the_network_he_rides_off_road_to_the_capital() -> void:
	var sea := _open_sea_px()
	var path := RoadGraph.ride_between(repo, sea, _capital_px())
	var cap := MapCoords.pack_to_metres(repo, _capital_px())
	assert_eq(Vector2i(int(path.back()[0]), int(path.back()[1])), cap, "ends on the capital")
	assert_eq(String(path[0][2]), "sea", "the first stretch is the crossing")
	for p: Array in path:
		assert_true(RoadGraph.ACROSS.has(String(p[2])), "off the network: " + String(p[2]))


## An order to a unit in a battle is there at once; one to any other unit, and a foe's news, rides.
func test_only_a_unit_in_a_battle_needs_no_courier() -> void:
	var s := SuiteData.campaign(repo, 7)
	var land := Play.land_regiments(repo, 400)
	var foe: String = s.force.foes.keys()[0]
	assert_false(CourierSystem.needs_none(s, land[0]))
	Play.in_battle(s, [land[0]])
	assert_true(CourierSystem.needs_none(s, land[0]))
	assert_false(BattleReports.awaits_report(repo, s, land[0]))
	assert_false(CourierSystem.needs_none(s, land[1]), "another unit is not in it")
	assert_false(BattleReports.local_unit(s, foe), "a foe is seen no better for it")


## The land as it is, with its hills and its weather: the need of a road is what its stretches ask one by one, on the first
## asking and when the points of the network are known, from the capital and from a place on the way.
func test_the_need_of_a_road_is_the_sum_of_its_stretches() -> void:
	var land := SuiteData.repo()
	var s := SuiteData.campaign(land, 7)
	var weathers := {}
	for province: String in s.land.provinces_of(land.resolve_realm("player_realm")).slice(0, 8):
		var from := MapCoords.pack_to_metres(land, RealmRear.of(land, s))
		var way := RoadGraph.ride_between(land, RealmRear.of(land, s), MapManors.province_px(land, s, province))
		for day: int in [1, 40, 200]:
			for skipped: int in [0, 0, floori(way.size() * 0.5)]:
				var here := from if skipped == 0 else Vector2i(way[skipped - 1][0], way[skipped - 1][1]) + Vector2i(700, -400)
				var start := here
				var by_hand := 0
				for leg: Array in way.slice(skipped):
					var to := Vector2i(leg[0], leg[1])
					var weather := Weather.at(land, s, MapCoords.metres_to_pack(land, here), day)
					weathers[weather] = true
					by_hand += RoadGraph.stretch_need(int(round(Vector2(here).distance_to(Vector2(to)))),
						CourierSystem._stretch_factor(land, String(leg[2]), here, weather))
					here = to
				assert_eq(CourierSystem._need_along(land, s, start, way.slice(skipped), day), by_hand, "%s, day %d" % [province, day])
	assert_gt(weathers.size(), 1, "it was not all under one sky")
