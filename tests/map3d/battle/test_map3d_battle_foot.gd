extends GutTest
## Foot against foot on the map (Map3DBattleFoot): the film each pair of tactics plays is the staging that was approved,
## the infantry go through each other by it and stand where they began, and no other arm changes.

const SuiteData := preload("res://tests/suite_data.gd")
const Fixture := preload("res://tests/map3d/piece_fixture.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const SEED := 9471
const STEP_S := 1.0 / 15.0  ## of the clock, as this suite steps it
## foot_check.gd's hashes of the four pairs Samuel has approved (tools/units3d/infantry_arp/README.md).
const APPROVED: Dictionary[String, Array] = {
	"advance|advance": ["a5974fbd", "dabdd877"], "advance|guard_flanks": ["f22c6497", "4c862ac9"],
	"advance|turtle": ["d6b35174", "25f6b26c"], "guard_flanks|turtle": ["b363863", "5bbb7f35"]}

var __share := 0.0


func after_each() -> void:
	DevMode.on = false


func test_the_films_of_the_approved_pairs_are_the_approved_clashes() -> void:
	for pair: String in APPROVED:
		var film := load("res://" + LookTables.all().foot_films["infantry|" + pair]) as Map3DFootFilm
		assert_eq([film.roads_hash, film.events_hash], APPROVED[pair], pair)


func test_every_two_tactics_of_foot_have_a_film_of_whole_roads() -> void:
	var tactics := ["advance", "guard_flanks", "turtle"]
	for a in tactics.size():
		for b in range(a, tactics.size()):
			var path: String = LookTables.all().foot_films.get("infantry|%s|%s" % [tactics[a], tactics[b]], "")
			assert_ne(path, "", "%s against %s" % [tactics[a], tactics[b]])
			if path == "":
				continue
			var film := load("res://" + path) as Map3DFootFilm
			assert_eq(film.pos.size(), film.frames * Map3DFootFilm.MEN, path)
			var taken := {}
			for road in Map3DFootFilm.MEN:
				taken[film.next[road]] = true
				assert_eq(film.next[road] / Map3DFootFilm.SIDE, road / Map3DFootFilm.SIDE, path + ": on his own side")
				assert_lt(film.place(road, film.frames - 1).distance_to(film.place(film.next[road], 0)), 0.1,
					"%s: road %d ends where another begins" % [path, road])
			assert_eq(taken.size(), Map3DFootFilm.MEN, path + ": each road is taken by one man the next time")


## A battle on the morning its lines close, one unit of `arm` a side with a tactic, drawn by the units' layer.
func _field(arm: String, own: String, theirs: String) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, [arm], [arm], 1200)
	for code: String in [f.att[0], f.def[0]]:
		if not f.state.force.regiments.has(code):
			continue
		f.state.force.unit_to_write(code).organization_arm = arm
	f.state.force.unit_to_write(f.def[0]).organization_arm = arm
	f.battle.conduct.tactics = {f.att[0]: own, f.def[0]: theirs}
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		BattleDay._settle_day(f.repo, f.state)
		f.state.day += 1
	var ctx := Map3DContext.new(f.repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game = Fixture.FieldView.new(f.repo, f.state, Drawn.PLACE)
	ctx.game.clock_fn = func() -> int: return 1
	ctx.game.day_fn = func() -> float: return __share
	DevMode.on = true
	ctx.cam.view_size = Vector2(1920, 1080)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	f.layer = Map3DLayerUnits.new()
	add_child_autofree(f.layer)
	f.layer.bind(ctx, ctx.cam, ctx.game)
	f.layer.shown = true
	__share = 0.0
	f.layer.refresh()
	return f


func _piece(f: Dictionary, code: String) -> Map3DPiece:
	return f.layer._build.pieces[code]


func _men(f: Dictionary, code: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for group in _piece(f, code).battle.groups:
		out.append(group.figure.figure.at.xz)
	return out


## Runs the clock `seconds` and calls `each` after every step.
func _run(f: Dictionary, seconds: float, each: Callable) -> void:
	var day_s: float = LookTables.number("time_day_seconds")
	for i in ceili(seconds / STEP_S):
		__share += STEP_S / day_s
		if __share >= 1.0:  # the next day: the state turns with the map's
			__share -= 1.0
			f.state.day += 1
		f.layer.step(STEP_S)
		each.call()


## Runs until both units are in their clash; false when they never are.
func _until_they_clash(f: Dictionary) -> bool:
	for i in 300:
		_run(f, STEP_S, func() -> void: pass)
		if [f.att[0], f.def[0]].all(func(code: String) -> bool:
				return _piece(f, code).battle.ride != null and _piece(f, code).battle.ride.foot != null):
			return true
	return false


func test_two_units_of_infantry_go_through_each_other_and_stand_where_they_began() -> void:
	var f := _field("infantry", "advance", "advance")
	var day: int = f.state.day
	var frozen := SaveLoad.state_hash(f.state)
	assert_true(_until_they_clash(f), "they form up and go at each other")
	if _piece(f, f.att[0]).battle.ride == null:
		return
	var play := _piece(f, f.att[0]).battle.ride.foot
	var film := play.meet.film
	var ahead := play.meet.fwd * (1.0 if play.meet.side == 0 else -1.0)
	var home := _men(f, f.att[0])
	var foes := _men(f, f.def[0])
	var along := func(p: Vector2) -> float: return (p - play.meet.origin).dot(ahead)
	var foe_front: float = foes.map(along).min()
	var seen := {"far": -INF, "jump": 0.0, "was": home}
	_run(f, film.frames / 30.0, func() -> void:
		var men := _men(f, f.att[0])
		for i in men.size():
			seen.jump = maxf(seen.jump, men[i].distance_to(seen.was[i]))
		seen.was = men
		seen.far = maxf(seen.far, men.map(along).max()))
	assert_gt(seen.far, foe_front, "they come through to where the foe stood")
	assert_lt(seen.jump, play.meet.k * 0.5, "nobody is set down elsewhere: half a model metre in a step at most")
	var end := _men(f, f.att[0])
	for p in end:
		assert_lt(home.map(func(q: Vector2) -> float: return p.distance_to(q)).min(), 3.0, "he is back on a place of his block")
	f.state.day = day
	assert_eq(SaveLoad.state_hash(f.state), frozen, "the clash is the map's alone")


func test_the_clash_goes_on_again_after_a_rest() -> void:
	var f := _field("infantry", "guard_flanks", "turtle")
	assert_true(_until_they_clash(f))
	var piece := _piece(f, f.att[0])
	if piece.battle.ride == null:
		return
	var film := piece.battle.ride.foot.meet.film
	var home := _men(f, f.att[0])
	_run(f, Map3DBattleFoot.cycle_s(film) + 6.0, func() -> void: pass)
	assert_eq(piece.battle.ride.foot.clashes, 1, "the second clash")
	assert_gt(_men(f, f.att[0])[0].distance_to(home[0]) + _men(f, f.att[0])[5].distance_to(home[5]), 5.0, "they are on their way again")


func test_other_arms_stand_as_they_did() -> void:
	for arm: String in ["militia", "spearman", "heavy_infantry"]:
		var f := _field(arm, "advance", "advance")
		_run(f, 2.0, func() -> void: pass)
		assert_null(_piece(f, f.att[0]).battle.foot, arm)
		assert_null(_piece(f, f.att[0]).battle.ride, arm)


func test_a_man_lost_in_the_clash_leaves_it() -> void:
	var f := _field("infantry", "advance", "turtle")
	assert_true(_until_they_clash(f))
	var piece := _piece(f, f.att[0])
	if piece.battle.ride == null:
		return
	_run(f, 8.0, func() -> void: pass)
	var sampled := Map3DBattleGroups.sample(f.layer.ctx, f.layer.game, f.att[0])
	sampled.groups.resize(sampled.groups.size() - 2)
	Map3DBattleGroups.sync(f.repo, f.layer.game.regiments()[0], piece, sampled)
	_run(f, 1.0, func() -> void: pass)
	assert_eq(piece.battle.ride.riders.size(), piece.battle.groups.size())
