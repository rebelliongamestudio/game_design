extends GutTest
## What the suites of the horse's rides share: a battle on the morning its lines close, the crown's last unit horse with a
## tactic, drawn by the units' layer, and a day of the clock run over it.

const SuiteData := preload("res://tests/suite_data.gd")
const Fixture := preload("res://tests/map3d/piece_fixture.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")
const FLAGS := "res://assets/3D/units/realm_flags.tres"
const SEED := 9471
const FRAMES := 120  ## a day of the clock, as this suite steps it

var __share := 0.0


func after_each() -> void:
	DevMode.on = false


## A battle on the morning its lines close, the crown's last unit horse with `tactic`, and the layer that
## draws it; each unit came a thousand strong, and the foe's first has `foes` men left.
func _field(tactic: String, att := ["cavalry"], def := ["infantry"], foes := 1000, horse := 1000) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, att, def, 1000)
	f.horse = f.att[-1]
	for i in def.size():
		if def[i] != "cavalry":  # drawn as what they are, for their own clips
			f.state.force.unit_to_write(f.def[i]).organization_arm = def[i]
	f.battle.conduct.tactics = {f.horse: tactic}
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		_settle(f)
	if horse < 1000:
		assert_true(Personnel.move(f.repo, f.state, f.horse, "fit", "dead", ArmySystem.fit_count(f.repo, f.state, f.horse) - horse).is_ok())
	if foes < 1000:
		assert_true(Personnel.move(f.repo, f.state, f.def[0], "fit", "dead", ArmySystem.fit_count(f.repo, f.state, f.def[0]) - foes).is_ok())
	var ctx := Map3DContext.new(f.repo, {"pack_origin": [0, 0], "m_per_px": 50.0})
	ctx.game = Fixture.FieldView.new(f.repo, f.state, Drawn.PLACE)
	ctx.game.clock_fn = func() -> int: return 1
	ctx.game.day_fn = func() -> float: return __share
	DevMode.on = true
	ctx.cam.view_size = Vector2(1920, 1080)
	ctx.cam.camera = Camera3D.new()
	add_child_autofree(ctx.cam.camera)
	f.layer = Map3DLayerUnits.new()
	f.layer.realm_flags = load(FLAGS)
	add_child_autofree(f.layer)
	f.layer.bind(ctx, ctx.cam, ctx.game)
	f.layer.shown = true
	__share = 0.0
	f.layer.refresh()
	for code: String in f.att + f.def:  # they have walked into their blocks
		var piece: Map3DPiece = f.layer._build.pieces[code]
		for group in piece.battle.groups:
			group.figure.figure.walk = null
			group.figure.figure.at = null
	f.layer.refresh()
	return f


func _settle(f: Dictionary) -> void:
	BattleDay._settle_day(f.repo, f.state)
	f.state.day += 1


## Where each man of `code` is drawn, across his own unit's front (+ its right) and ahead of its place.
func _men(f: Dictionary, code: String) -> Array[Vector2]:
	var horse: Map3DPiece = f.layer._build.pieces[f.horse]
	var face := MapCoords.facing_vector(horse.battle.lay_deg)
	var out: Array[Vector2] = []
	for group in (f.layer._build.pieces[code] as Map3DPiece).battle.groups:
		var off := group.figure.figure.at.xz - horse.battle.centre
		out.append(Vector2(off.dot(Vector2(-face.y, face.x)), off.dot(face)))
	return out


## Runs the day from its morning and calls `each` after every frame.
func _day(f: Dictionary, each: Callable) -> void:
	var day_s: float = LookTables.number("time_day_seconds")
	for i in FRAMES:
		__share = float(i + 1) / FRAMES * 0.999
		f.layer.step(day_s / FRAMES)
		each.call()


func _nearest(a: Array[Vector2], b: Array[Vector2]) -> float:
	var least := INF
	for p in a:
		for q in b:
			least = minf(least, p.distance_to(q))
	return least
