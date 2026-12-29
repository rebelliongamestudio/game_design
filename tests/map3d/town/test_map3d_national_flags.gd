extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

func test_every_bound_realm_has_a_flag() -> void:
	var repo := SuiteData.repo()
	var table := load("res://assets/2D/flags/realms/national_flags.tres") as ArtTable
	assert_not_null(table)
	if table == null: return
	assert_eq(table.art.size(), 8)
	for slot: String in repo.realm_bindings:
		assert_not_null(Map3DNationalFlag.texture_for(repo, table, repo.resolve_realm(slot)), slot)
	assert_null(Map3DNationalFlag.texture_for(repo, table, "unbound"))

func test_the_rebels_fly_a_painted_flag_of_their_own() -> void:
	var repo := SuiteData.repo()
	var table := load("res://assets/2D/flags/realms/national_flags.tres") as ArtTable
	var flag := table.of("rebel_realm") as Texture2D
	assert_not_null(flag)
	assert_same(Map3DNationalFlag.texture_for(repo, table, repo.resolve_realm("rebel_realm")), flag)

func test_a_realm_with_no_painted_flag_flies_plain_cloth_in_its_colour() -> void:
	var repo := SuiteData.repo()
	var painted := load("res://assets/2D/flags/realms/national_flags.tres") as ArtTable
	var table := ArtTable.new()
	table.art = painted.art.duplicate()
	table.art.erase("rebel_realm")
	var rebels := repo.resolve_realm("rebel_realm")
	var cloth := Map3DNationalFlag.texture_for(repo, table, rebels)
	assert_not_null(cloth)
	if cloth == null: return
	var want := Map3DUnitDress.tint_of(repo, rebels)
	var dyed := cloth.get_image().get_pixel(0, 0)
	for channel in 3:
		assert_almost_eq(dyed[channel], want[channel], 1.0 / 255.0, "the colour their soldiers wear")
	assert_same(Map3DNationalFlag.texture_for(repo, table, rebels), cloth, "one cloth, so one material, for all of them")

func test_a_town_the_rebels_take_changes_its_flag_for_theirs() -> void:
	var repo := SuiteData.repo()
	var state := GameState.new()
	var context := Map3DContext.new(repo, {})
	context.game.state_fn = func() -> GameState: return state
	var houses := Map3DLayerHouses.new()
	add_child_autofree(houses)
	houses.bind(context, context.cam, context.game)
	var flags := Map3DCityFlags.new()
	add_child_autofree(flags)
	flags.flag_scene = load("res://scenes/models/flags/national_standard.tscn")
	flags.realm_flags = load("res://assets/2D/flags/realms/national_flags.tres")
	flags.bind(context, context.cam, context.game, houses)
	var crown := repo.resolve_realm("player_realm")
	var rebels := repo.resolve_realm("rebel_realm")
	var town := ""
	for code: String in repo.burgs:
		if LandAnswers.new(repo, func() -> GameState: return state).realm_of_town(code) == crown:
			town = code
			break
	var h := Map3DHouse.new("cottage_a")
	h.seat = Vector2.ZERO
	flags.sync([town], {town: [h]})
	var flown := func() -> Texture2D:
		return ((flags._flags[town] as Map3DNationalFlag).cloth.material_override as ShaderMaterial).get_shader_parameter("flag_texture")
	assert_same(flown.call(), Map3DNationalFlag.texture_for(repo, flags.realm_flags, crown))
	state.province_owner[repo.province_of_burg(town)] = rebels
	flags._process(0.0)
	assert_true((flags._flags[town] as Node3D).visible, "it still flies a flag")
	assert_same(flown.call(), Map3DNationalFlag.texture_for(repo, flags.realm_flags, rebels))

## A state, and `flags` standing over `town`'s one house: [flags, a call that returns the cloth it flies now].
func _flags_over(repo: DataRepository, town: String, state_fn: Callable) -> Array:
	var context := Map3DContext.new(repo, {})
	context.game.state_fn = state_fn
	var houses := Map3DLayerHouses.new()
	add_child_autofree(houses)
	houses.bind(context, context.cam, context.game)
	var flags := Map3DCityFlags.new()
	add_child_autofree(flags)
	flags.flag_scene = load("res://scenes/models/flags/national_standard.tscn")
	flags.realm_flags = load("res://assets/2D/flags/realms/national_flags.tres")
	flags.bind(context, context.cam, context.game, houses)
	var h := Map3DHouse.new("cottage_a")
	h.seat = Vector2.ZERO
	flags.sync([town], {town: [h]})
	var flown := func() -> Texture2D:
		flags._process(0.0)
		return ((flags._flags[town] as Map3DNationalFlag).cloth.material_override as ShaderMaterial).get_shader_parameter("flag_texture")
	return [flags, flown]

func _cloth_of(flags: Map3DCityFlags, slot: String) -> Texture2D:
	var repo := SuiteData.repo()
	return Map3DNationalFlag.texture_for(repo, flags.realm_flags, repo.resolve_realm(slot))

func _town_of(repo: DataRepository, state: GameState, slot: String) -> String:
	for code: String in repo.burgs:
		if MapOwnership.town_holder(repo, state, code) == repo.resolve_realm(slot):
			return code
	return ""

func _rise(repo: DataRepository, state: GameState) -> void:
	state.metrics["peasant_contentment"] = 30.0
	FactionSystem.found(repo, state, "half_brother", "conspiracy", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts.open(repo, state, "half_brother"))

func test_a_fallen_town_flies_its_occupiers_flag_until_it_is_won_back() -> void:
	var repo := SuiteData.repo()
	for pair: Array in [["player_realm", "raider_realm"], ["player_realm", "rebel_realm"],
			["raider_realm", "player_realm"]]:
		var state := SuiteData.campaign(repo, 7)
		if pair[1] == "rebel_realm":
			_rise(repo, state)  # the rebels have a house to hold manors only once they are up
		var town := _town_of(repo, state, pair[0])
		var made := _flags_over(repo, town, func() -> GameState: return state)
		var flags: Map3DCityFlags = made[0]
		var flown: Callable = made[1]
		assert_same(flown.call(), _cloth_of(flags, pair[0]), "%s's own" % pair[0])
		var owner := repo.resolve_realm(pair[0])
		var taker := repo.resolve_realm(pair[1])
		SiegeSystem._occupy(repo, state, town, taker, owner, Msg.make("x"), "")
		assert_same(flown.call(), _cloth_of(flags, pair[1]), "%s took it from %s" % [pair[1], pair[0]])
		assert_eq(TownLand.realm_of(repo, state, town), owner, "the land has not changed hands")

		var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
		var again := _flags_over(repo, town, func() -> GameState: return loaded)
		assert_same((again[1] as Callable).call(), _cloth_of(flags, pair[1]), "a loaded save flies it too")

		SiegeSystem._occupy(repo, state, town, owner, taker, Msg.make("x"), "")
		assert_same(flown.call(), _cloth_of(flags, pair[0]), "won back")

func test_city_flag_follows_current_province_owner() -> void:
	var repo := SuiteData.repo()
	var state := GameState.new()
	var burg: String = repo.burgs.keys()[0]
	var province := repo.province_of_burg(burg)
	var owner := LandAnswers.new(repo, func() -> GameState: return state).realm_of_town(burg)
	var next := repo.resolve_realm("player_realm")
	if next == owner: next = repo.resolve_realm("raider_realm")
	state.province_owner[province] = next
	assert_eq(LandAnswers.new(repo, func() -> GameState: return state).realm_of_town(burg), next)
	assert_eq(LandAnswers.new(repo, func() -> GameState: return null).realm_of_town(burg), owner)

func test_roof_mount_is_a_real_mesh_vertex() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(4, 8, 6)
	var top := Map3DCityFlags.roof_top(box)
	assert_eq(top.y, 4.0)
	assert_eq(absf(top.x), 2.0)
	assert_eq(absf(top.z), 3.0)

func test_distant_conquest_does_not_hide_city_flag_after_zooming_back() -> void:
	var repo := SuiteData.repo()
	var context := Map3DContext.new(repo, {})
	context.cam.distance = repo.bal("map3d_lod_houses_m") * 2.0
	var houses := Map3DLayerHouses.new()
	add_child_autofree(houses)
	houses.bind(context, context.cam, context.game)
	var flags := Map3DCityFlags.new()
	add_child_autofree(flags)
	flags.flag_scene = load("res://scenes/models/flags/national_standard.tscn")
	flags.realm_flags = load("res://assets/2D/flags/realms/national_flags.tres")
	flags.bind(context, context.cam, context.game, houses)
	var code: String = repo.burgs.keys()[0]
	var h := Map3DHouse.new("cottage_a")
	h.seat = Vector2.ZERO
	flags.sync([code], {code: [h]})
	flags._process(0.0)
	assert_false(flags.visible)
	context.cam.distance = 1000.0
	flags._process(0.0)
	assert_true(flags.visible)
	assert_true((flags._flags[code] as Node3D).visible, "admitted flag returns without panning")

func test_same_realm_flags_share_the_cloth_material() -> void:
	var scene := load("res://scenes/models/flags/national_standard.tscn") as PackedScene
	var flags := load("res://assets/2D/flags/realms/national_flags.tres") as ArtTable
	var first := scene.instantiate() as Map3DNationalFlag
	var second := scene.instantiate() as Map3DNationalFlag
	add_child_autofree(first); add_child_autofree(second)
	first.set_texture(flags.of("player_realm"))
	second.set_texture(flags.of("player_realm"))
	assert_same(first.cloth.material_override, second.cloth.material_override)
