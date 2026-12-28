extends GutTest
## Map3DRiteShow: the king's rite before a field battle (docs/design/BATTLE_PARLEY.md §5.3, §6), played
## from the battle snapshot's `rite_shows`: the commander of the crown's side rides out before his line, does
## his part and rides back, a click or the row's going ending it. It reads no battle state.

const SuiteData := preload("res://tests/suite_data.gd")
const Field := preload("res://tests/fixtures/drawn_field.gd")
const Rows := preload("res://tests/view_rows.gd")
const STEP := 0.05

var f: Dictionary
var layer: Map3DLayerUnits
var show: Map3DRiteShow
var lead: Node3D   ## the commander's figure as the show rides it


func before_each() -> void:
	f = Field.stand(self)
	layer = f["layer"]
	show = layer.rite_show
	show.set_process(false)  # stepped by hand


func _begin(kind: String, man_code := "") -> void:
	layer.apply_battle_snapshot(Rows.fill(BattleMapView.new(), {"rite_shows": [Rows.fill(BattleMapView.RiteShow.new(),
		{"key": "rite:" + kind, "kind": kind, "lead_code": f["own"], "man_code": man_code,
		"realm": (f["repo"] as DataRepository).resolve_realm("player_realm"), "line_codes": [f["own"]] as Array[String]})]}))
	_frame()
	assert_true(show.playing(), kind + ": it plays")
	lead = show.lead()


func _frame() -> void:
	show._process(STEP)


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _face() -> Vector2:
	return MapCoords.facing_vector(layer.built_piece(f["own"]).battle.facing_deg)


func _front() -> float:
	return Map3DDuelShow.front(f["ctx"], layer.built_piece(f["own"])).dot(_face())


## The way the commander looks, along his line's facing: 1 at the enemy, -1 at his men.
func _looks() -> float:
	return -Vector2(lead.global_basis.z.x, lead.global_basis.z.z).normalized().dot(_face())


## The figure that stands with the commander's own block.
func _own() -> Map3DCommanderRider:
	return Map3DCommanderRider.of_piece(layer.built_piece(f["own"]))


## Plays the whole show, `look` called each frame; the seconds it took.
func _play_out(look: Callable) -> float:
	var frames := 0
	while show.playing() and frames < 1000:
		_frame()
		if show.playing():
			look.call()
		frames += 1
	return frames * STEP


func _lead_plays() -> String:
	return String(Map3DUnits.find_anim(lead).current_animation).get_file()


func _cheering() -> int:
	return layer.built_piece(f["own"]).build.anims.filter(func(anim: AnimationPlayer) -> bool:
		return String(anim.current_animation).get_file() == "CHEER").size()


func test_the_commander_rides_round_his_line_does_his_part_and_rides_back() -> void:
	for kind: String in ["pray", "strike", "banner"]:
		var block := layer.built_piece(f["own"])
		_begin(kind)
		var home := _xz(lead)
		assert_lt(home.dot(_face()), _front(), kind + ": he sets out from behind his line")
		assert_true(_own().away, kind + ": and is not drawn there meanwhile")
		var seen := {"clips": {}, "ahead": false, "looks": 0.0, "nearest": INF, "step": 0.0, "at": home, "cheered": 0}
		var took := _play_out(func() -> void:
			seen["clips"][_lead_plays()] = true
			seen["step"] = maxf(seen["step"], _xz(lead).distance_to(seen["at"]))
			seen["at"] = _xz(lead)
			seen["cheered"] = maxi(seen["cheered"], _cheering())
			for group: Map3DPiece.Group in block.battle.groups:
				seen["nearest"] = minf(seen["nearest"], _xz(group.figure.build.node).distance_to(_xz(lead)))
			if _lead_plays() != "MARCH" and _xz(lead).dot(_face()) > _front():
				seen["ahead"] = true
				seen["looks"] = _looks())
		gut.p("%s: %.1f s, clips %s, nearest %.1f m, longest step %.2f m" % [kind, took, seen["clips"].keys(), seen["nearest"], seen["step"]])
		assert_true(seen["ahead"], kind + ": he halts before his men")
		assert_almost_eq(float(seen["looks"]), 1.0 if kind == "strike" else -1.0, 0.05, kind + ": facing whom he speaks to")
		assert_true(seen["clips"].has({"pray": "STANDBY", "strike": "COMMAND", "banner": "COMMAND"}[kind]), kind + ": his part")
		assert_lt(took, (f["repo"] as DataRepository).bal("map3d_rite_show_s"), kind + ": it ends by itself")
		assert_lt(float(seen["step"]), home.distance_to(Map3DDuelShow.front(f["ctx"], block)), kind + ": he never jumps")
		if kind != "banner":
			assert_eq(seen["cheered"], 0, kind + ": nobody cheers")
		assert_almost_eq(Vector2(seen["at"]), home, Vector2.ONE * 0.5, kind + ": home behind his line")
		assert_false(_own().away, kind + ": and stands with his men again")
		assert_null(show.lead())
		assert_eq(show.riders(), [], kind + ": nobody else is left")


func test_the_banneret_rides_to_the_commander_and_salutes() -> void:
	_begin("raise", f["own"])
	assert_eq(show.riders().size(), 1)
	var posed := lead.transform
	lead.transform = Transform3D.IDENTITY  # the extent is measured on a figure not yet stood anywhere
	var half := Map3DUnits.stand_extent(lead) * posed.basis.get_scale().y
	lead.transform = posed
	var seen := {"near": INF, "saluted": -1, "answered": -1, "frame": 0, "apart": 0.0}
	_play_out(func() -> void:
		seen["frame"] += 1
		if show.riders().is_empty():
			return
		var apart := _xz(show.riders()[0]).distance_to(_xz(lead))
		seen["near"] = minf(seen["near"], apart)
		if seen["saluted"] < 0 and String(Map3DUnits.find_anim(show.riders()[0]).current_animation).get_file() == "SALUTE":
			seen["saluted"] = seen["frame"]
			seen["apart"] = apart
		if seen["answered"] < 0 and _lead_plays() == "COMMAND":
			seen["answered"] = seen["frame"])
	assert_gt(int(seen["saluted"]), 0, "he salutes")
	assert_gt(int(seen["answered"]), int(seen["saluted"]), "and the commander answers")
	assert_gt(float(seen["apart"]), 2.0 * half.y, "their horses stand clear of each other, head to head")
	assert_lt(float(seen["apart"]), 4.0 * half.y, "and he has come up to him")
	assert_gt(float(seen["near"]), 2.0 * half.x, "and never ride through each other")


func test_a_click_ends_it_and_it_never_plays_twice() -> void:
	_begin("banner")
	assert_eq(show.riders().size(), 1, "the banner's bearer")
	for i in 20:
		_frame()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(show.take_click(click))
	assert_false(show.playing())
	assert_false(show.take_click(click), "the next click is the map's")
	assert_false(_own().away, "the commander stands with his men")
	layer.apply_battle_snapshot(Rows.fill(BattleMapView.new(), {"rite_shows": [Rows.fill(BattleMapView.RiteShow.new(),
		{"key": "rite:banner", "kind": "banner", "lead_code": f["own"], "line_codes": [] as Array[String]})]}))
	_frame()
	assert_false(show.playing())


func test_the_lines_closing_sends_him_back() -> void:
	_begin("pray")
	for i in 20:
		_frame()
	layer.apply_battle_snapshot(BattleMapView.new())
	var took := _play_out(func() -> void: pass)
	assert_gt(took, 0.0, "he rides back, he does not vanish")
	assert_lt(took, (f["repo"] as DataRepository).bal("map3d_rite_pray_s"), "and says no prayer first")
