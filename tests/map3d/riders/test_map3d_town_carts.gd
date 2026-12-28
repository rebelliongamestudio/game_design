extends GutTest
## The carts a town sends to a column that passes it (Map3DTownTrip, Map3DLayerTownCarts): one party a town
## a day, loaded out, empty home, and never more of them than the map can hold.

const SuiteData := preload("res://tests/suite_data.gd")

const LENGTH := 500.0


func _trip(carts := 2) -> Map3DTownTrip:
	var trip := Map3DTownTrip.new("t", "c", 1, carts)
	trip.lay(PackedVector2Array([Vector2.ZERO, Vector2(LENGTH + 100.0, 0.0)]), 0.0, 100.0, 60.0, 10.0)
	return trip


func test_a_cart_goes_out_loaded_and_comes_home_empty() -> void:
	var trip := _trip()
	assert_true(trip.goes())
	var out := trip.stand(0, Map3DTownTrip.MEETS * 0.5)
	assert_almost_eq(out.at.x, LENGTH * 0.5, 0.5, "half way there")
	assert_true(out.loaded and out.goes)
	assert_almost_eq(out.heading, Vector2.RIGHT, Vector2(0.001, 0.001))
	var there := trip.stand(0, Map3DTownTrip.MEETS)
	assert_almost_eq(there.at.x, LENGTH, 0.5, "it stops short of the column's place")
	assert_false(there.goes)
	var home := trip.stand(0, 0.8)
	assert_false(home.loaded)
	assert_almost_eq(home.heading, Vector2.LEFT, Vector2(0.001, 0.001))
	assert_lt(home.at.x, LENGTH)
	assert_eq(trip.stand(0, 1.0).alpha, 0.0, "in the town again as the day ends")


func test_no_cart_leaps() -> void:
	var trip := _trip(3)
	for nth in 3:
		var before := trip.stand(nth, 0.0)
		for i in range(1, 401):
			var now := trip.stand(nth, i / 400.0)
			if before.alpha > 0.0 and now.alpha > 0.0:
				assert_lt(now.at.distance_to(before.at), 6.0, "cart %d at %.3f" % [nth, i / 400.0])
			before = now


func test_they_keep_their_distance_and_pass_on_the_other_side() -> void:
	var trip := _trip()
	assert_almost_eq(trip.stand(0, 0.3).at.x - trip.stand(1, 0.3).at.x, 60.0, 0.5)
	assert_almost_eq(trip.stand(0, 0.3).at.y, -trip.stand(0, 0.8).at.y, 0.5, "home on the other side of the road")


func test_a_late_party_does_the_whole_way_in_what_is_left_of_the_day() -> void:
	var trip := Map3DTownTrip.new("t", "c", 1, 1)
	trip.lay(PackedVector2Array([Vector2.ZERO, Vector2(LENGTH, 0.0)]), 0.3, 0.0, 60.0, 10.0)
	assert_true(trip.goes())
	assert_almost_eq(trip.stand(0, 0.3).at.x, 0.0, 0.5, "it sets out as its road is found")
	assert_almost_eq(trip.stand(0, Map3DTownTrip.meets_at(0.3)).at.x, LENGTH, 0.5)
	assert_eq(trip.stand(0, 1.0).alpha, 0.0)
	trip.lay(trip.way, 0.6, 0.0, 60.0, 10.0)
	assert_false(trip.goes(), "too late to come home today")


func test_a_column_before_the_gate_needs_no_cart() -> void:
	var trip := Map3DTownTrip.new("t", "c", 1, 1)
	trip.lay(PackedVector2Array([Vector2.ZERO, Vector2(150.0, 0.0)]), 0.0, 100.0, 60.0, 10.0)
	assert_false(trip.goes())


func _layer(state: GameState) -> Map3DLayerTownCarts:
	var repo := SuiteData.repo()
	var ctx := Map3DContext.new(repo, {"m_per_px": 50.0, "pack_origin": [0.0, 0.0], "pack_px": [1500.0, 900.0], "sea_y": 0.0})
	ctx.game.state_fn = func() -> GameState: return state
	var layer := Map3DLayerTownCarts.new()
	add_child_autofree(layer)
	var units := Map3DLayerUnits.new()
	add_child_autofree(units)
	layer.bind(ctx, ctx.cam, ctx.game, units)
	return layer


func test_one_party_a_town_a_day_to_the_column_that_got_most() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 42)
	var towns := TownStores.realm_towns(repo, state)
	towns.sort()
	var layer := _layer(state)
	layer.show_day([
		{"type": TownsOnTheWay.FED, "regiment": "a", "town": towns[0], "units": 5},
		{"type": TownsOnTheWay.FED, "regiment": "b", "town": towns[0], "units": 90},
		{"type": "warn", "regiment": "c", "town": towns[1]},
	])
	assert_eq(layer.trips().size(), 1)
	var trip := layer.trips()[0]
	assert_eq([trip.town, trip.column, trip.day], [towns[0], "b", state.absolute_day()])
	assert_eq(trip.carts, 3, "by all the town sent")
	layer.show_day([])
	assert_eq(layer.trips().size(), 0, "yesterday's are home")


func test_the_map_holds_only_so_many_carts() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 42)
	var layer := _layer(state)
	layer.show_day(TownStores.realm_towns(repo, state).map(func(town: String) -> Dictionary:
		return {"type": TownsOnTheWay.FED, "regiment": "a", "town": town, "units": 400}))
	var carts := 0
	for trip in layer.trips():
		carts += trip.carts
	assert_eq(carts, layer.carts_max)


func test_the_cart_has_its_horse_its_load_and_its_wheels() -> void:
	var node := (load(GameArt.path(GameArt.COURIER_MODELS, Map3DLayerTownCarts.KIND)) as PackedScene).instantiate()
	autofree(node)
	for part: String in ["Horse", "Cart", "Wheels", "Load"]:
		assert_not_null(node.get_node_or_null(part), part)
	var anim := Map3DUnits.find_anim(node)
	for situation: String in [Map3DSituations.TOWN_CART_GOING, Map3DSituations.TOWN_CART_STANDING]:
		assert_ne(Map3DAnimator.clip_named(anim, Map3DAnimator.row_of(Map3DTables.all().animation, situation).action), "", situation)
