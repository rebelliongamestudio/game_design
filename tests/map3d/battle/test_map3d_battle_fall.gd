extends "res://tests/map3d/battle/ride_field.gd"
## The foot that horse ride down, as the map draws them (Map3DBattleFall): each falls out of the guard he was struck in,
## lies until the horse are by, gets up and walks home, and nothing slides or jumps on the way.

const LIE := [["back", "standby", "back"], ["back", "defend", "back"], ["back", "brace", "knee"],
	["side", "standby", "side"], ["side", "defend", "side"], ["side", "brace", "side"]]


## Runs the day and gives, for each man of the block struck, what he was seen to do on every frame of it.
func _fallen(f: Dictionary) -> Dictionary:
	var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
	var seen := {}
	for group in foe.battle.groups:
		seen[group.slot] = []
	_day(f, func() -> void:
		var riders: Array[Vector2] = []
		var t := -1.0
		for code: String in f.att:
			var ride := (f.layer._build.pieces[code] as Map3DPiece).battle.ride
			if ride != null:
				t = ride.t
				for rider in ride.riders:
					riders.append(rider.man.figure.at.xz)
		for group in foe.battle.groups:
			var fig := group.figure.figure
			var anim: AnimationPlayer = group.figure.build.anims[0]
			seen[group.slot].append({"t": t, "clip": String(anim.assigned_animation), "at": fig.at.xz, "yaw": fig.at.yaw, "thrown": fig.thrown,
				"meta": anim.has_meta("duel"), "near": _nearest([fig.at.xz] as Array[Vector2], riders)}))
	return seen


func test_each_falls_out_of_the_guard_he_was_struck_in_and_gets_up_into_it() -> void:
	for against: String in ["charge infantry STANDBY", "strike_flank spearman STANDBY", "strike_flank archers DEFEND"]:
		var words := against.split(" ")
		var f := _field(words[0], ["cavalry"], [words[1]])
		var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
		var homes := {}
		for group in foe.battle.groups:
			homes[group.slot] = group.figure.figure.at.xz
		var seen := _fallen(f)
		var fell := 0
		for slot: int in seen:
			var clips: Array[String] = []
			for now: Dictionary in seen[slot]:
				if now.thrown != null and (clips.is_empty() or clips[-1] != now.clip):
					clips.append(now.clip)
			if clips.is_empty():
				continue
			fell += 1
			assert_eq(clips.size(), 3, "%s: down, up and home: %s" % [against, clips])
			assert_true(clips[0].begins_with(words[2] + "_FALL_"), "%s: %s" % [against, clips])
			assert_eq(clips[1], clips[0].replace("_FALL_", "_RISE_"), against)
			var last: Dictionary = seen[slot][-1]
			assert_null(last.thrown, against + ": he is his block's again before the day is over")
			assert_false(last.meta, against + ": and free for his next fight")
			assert_lt((last.at as Vector2).distance_to(homes[slot]), 1.0, against + ": in his place")
		assert_gt(fell, 5, against)


func test_nobody_slides_or_jumps_and_nobody_gets_up_under_a_horse() -> void:
	for tactic: String in ["charge", "strike_flank", "wave_charge"]:
		var f := _field(tactic)
		var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
		var man := foe.battle.groups[0].figure.build.node.global_basis.get_scale().x
		var seen := _fallen(f)
		for slot: int in seen:
			var was := {}
			for now: Dictionary in seen[slot]:
				if not was.is_empty() and now.thrown != null and was.thrown != null:
					var throw: Map3DPiece.Throw = now.thrown
					var moved := (now.at as Vector2).distance_to(was.at)
					var told := "%s, slot %d at %.2f" % [tactic, slot, now.t]
					if was.t > throw.at_s + throw.fall.air_s / throw.fall.pace and now.t < throw.fall.afoot_s:
						assert_almost_eq(moved, 0.0, 0.001, told + ": on the ground he stays where he is")
					elif was.t > throw.fall.afoot_s:
						assert_lt(moved / man, 4.0 * (now.t - was.t), told + ": he walks")
						assert_lt(absf(angle_difference(was.yaw, now.yaw)), 9.0 * (now.t - was.t), told + ": and turns no faster than a man")
					if was.t > throw.fall.up_s:
						assert_gt(now.near, 12.0, told + ": no horse where he gets up")
				if not was.is_empty() and was.thrown != null and now.thrown == null:
					assert_lt((now.at as Vector2).distance_to(was.at), man * 0.3, tactic + ": let go where he stands")
				was = now


func test_two_side_by_side_neither_fall_alike_nor_rise_together() -> void:
	var f := _field("charge")
	var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
	var seen := _fallen(f)
	var of := {}
	for group in foe.battle.groups:
		for now: Dictionary in seen[group.slot]:
			if now.thrown != null:
				of[Vector2i(group.place.file, group.place.rank)] = now.thrown.fall
	var pairs := 0
	for place: Vector2i in of:
		var beside: Map3DPiece.Fall = of.get(place + Vector2i.RIGHT)
		if beside == null:
			continue
		pairs += 1
		var fall: Map3DPiece.Fall = of[place]
		assert_ne(fall.falls, beside.falls, "one on his back, one on his face")
		assert_gt(absf(fall.up_s - beside.up_s), 0.05, "one gets up before the other")
	assert_gt(pairs, 3)
	var again := {}
	var g := _field("charge")
	var second := _fallen(g)
	for slot: int in second:
		for now: Dictionary in second[slot]:
			if now.thrown != null:
				again[slot] = now.thrown.fall.up_s
	for group in foe.battle.groups:
		assert_almost_eq(float(again[group.slot]), float((of[Vector2i(group.place.file, group.place.rank)] as Map3DPiece.Fall).up_s), 0.001, "the same day, the same men")


func test_the_way_he_falls_is_where_the_horse_strikes_him() -> void:
	var north := Vector2(0, -1)
	assert_eq(Map3DBattleFall.way_of(north, Vector2(0, 1), false), "back", "from before him")
	assert_eq(Map3DBattleFall.way_of(north, Vector2(0, 1), true), "side", "from before him, the man beside")
	for other: bool in [false, true]:
		assert_eq(Map3DBattleFall.way_of(north, Vector2(0, -1), other), "side", "from behind he goes on his face")
		assert_eq(Map3DBattleFall.way_of(north, Vector2(-1, 0), other), "back", "from his right")
	assert_eq(Map3DBattleFall.way_of(north, Vector2(1, 0), false), "side", "from his left")


## He lies until the horse are by, however long; and on a short day he hurries and is home by its end.
func test_he_waits_for_the_horse_and_is_home_in_time() -> void:
	var fall := Map3DPiece.Fall.new()
	Map3DBattleFall.plan(fall, 1.0, 3.0, 9.0, 0.87, 1.77, 0.0, 1.5, 0.0)
	assert_almost_eq(fall.down_s, 1.87, 0.001)
	assert_almost_eq(fall.up_s, 3.0, 0.001, "not before the last horse is by")
	assert_eq(fall.hurry, 1.0)
	assert_almost_eq(fall.home_s, 6.27, 0.001)
	Map3DBattleFall.plan(fall, 1.0, -INF, 9.0, 0.87, 1.77, 0.0, 1.5, 0.0)
	assert_almost_eq(fall.up_s, 1.87 + LookTables.number("map3d_down_lies_s"), 0.001, "he lies a moment all the same")
	for late: float in [0.0, 1.0]:
		Map3DBattleFall.plan(fall, 4.0, 5.5, 7.5, 0.87, 1.2, 0.83, 1.5, late)
		assert_gt(fall.hurry, 1.0)
		assert_almost_eq(fall.home_s, 7.5, 0.001, "home by the end")


## A block down behind its spears for one unit's charge is ridden down by another from elsewhere: they fall from the knee.
func test_out_of_the_shield_wall_he_falls_with_his_guard_up() -> void:
	var f := _field("charge")
	var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
	__share = 0.03
	f.layer.step(0.05)
	var ride: Map3DPiece.Ride = f.layer._build.pieces[f.horse].battle.ride
	var anim: AnimationPlayer = foe.battle.groups[0].figure.build.anims[0]
	foe.clip.action = "DEFEND"
	Map3DAnimator.act([anim], "DEFEND", 0.0)
	var throw := ride.throws[foe.battle.groups[0].slot]
	throw.at_s = ride.t + 0.1
	Map3DBattleThrow.step(f.layer.ctx, f.layer.cam, foe, ride, [ride], 1)
	assert_eq(String(anim.assigned_animation), "DEFEND", "he needs no other guard")
	throw.at_s = ride.t - 0.01
	Map3DBattleThrow.step(f.layer.ctx, f.layer.cam, foe, ride, [ride], 1)
	assert_true(String(anim.assigned_animation).begins_with("DEFEND_FALL_"), anim.assigned_animation)
	assert_eq(throw.fall.stands, "", "he gets up on his feet")


func test_he_falls_from_the_knee_and_gets_off_it_to_walk_home() -> void:
	var f := _field("strike_flank", ["cavalry"], ["spearman"])
	var foe: Map3DPiece = f.layer._build.pieces[f.def[0]]
	__share = 0.03
	f.layer.step(0.05)
	var ride: Map3DPiece.Ride = f.layer._build.pieces[f.horse].battle.ride
	var group := foe.battle.groups[0]
	Map3DBattleBrace.step(foe, true, 1)
	assert_eq(Map3DBattleFall.guard_of(foe, group.figure), "brace")
	var throw := ride.throws[group.slot]
	throw.at_s = ride.t - 0.01
	Map3DBattleThrow.step(f.layer.ctx, f.layer.cam, foe, ride, [ride], 1)
	assert_true(throw.fall.falls.begins_with("fall_brace_"), throw.fall.falls)
	assert_eq(throw.fall.stands, Map3DSituations.BRACE_UP, "off his knee before he walks")
	assert_gt(throw.fall.afoot_s, throw.fall.risen_s)
	assert_eq(group.figure.figure.brace, "", "he braces no more")
	Map3DBattleBrace.step(foe, true, 1)
	assert_true(String(group.figure.build.anims[0].assigned_animation).begins_with("BRACE_FALL_"), "and is left lying")


## A block stirs as horse come at it: its men are struck in the guard they stand in all the same.
func test_a_block_that_stirs_keeps_its_guard() -> void:
	var foe: Map3DPiece = _field("charge", ["cavalry"], ["archers"]).layer._build.pieces.values().filter(
		func(piece: Map3DPiece) -> bool: return piece.build.model == "archers")[0]
	for action: String in ["GARRISON", "MARCH"]:
		foe.clip.action = action
		assert_eq(Map3DBattleFall.guard_of(foe, foe.battle.groups[0].figure), "defend", action + ": an archer holds his aim")


func test_gunners_land_on_their_feet_as_before() -> void:
	var piece := Map3DPiece.new()
	piece.build = Map3DPieceBuild.new()
	for arm: String in ["artillery", "infantry", "archers"]:
		piece.build.model = arm
		var root := (load("res://scenes/models/units/%s.tscn" % arm) as PackedScene).instantiate() as Node3D
		add_child_autofree(root)
		var child := Map3DPiece.new()
		child.build = Map3DPieceBuild.new()
		child.build.anims = [Map3DUnits.find_anim(root)]
		child.figure = Map3DPiece.Figure.new()
		assert_eq(Map3DBattleFall.can(piece, child), arm != "artillery", arm)


## What the throw takes off the way for the clip's own is what the clips carry the body: else he slides or comes down elsewhere.
func test_the_lying_places_are_the_clips_own() -> void:
	for arm: String in ["infantry", "heavy_infantry", "militia", "axemen", "spearman", "halberdier", "scale_infantry", "archers"]:
		var root := (load("res://scenes/models/units/%s.tscn" % arm) as PackedScene).instantiate() as Node3D
		add_child_autofree(root)
		var anim := Map3DUnits.find_anim(root)
		var bones := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for lie: Array in LIE:
			var clip := Map3DAnimator.clip_named(anim, Map3DAnimator.row_of(Map3DTables.all().animation, Map3DSituations.fall(lie[1], lie[0]), arm).action)
			if clip == "":
				assert_true(arm == "archers" and lie[1] == "brace", "%s has %s" % [arm, lie])
				continue
			anim.play(clip)
			anim.seek(anim.get_animation(clip).length, true)
			var at := root.global_transform.affine_inverse() * bones.global_transform * bones.get_bone_global_pose(bones.find_bone("root.x")).origin
			var gone := at.z if lie[0] == "back" else at.x
			assert_almost_eq(gone, LookTables.number("map3d_down_lies_%s_m" % lie[2]), 0.22, "%s %s" % [arm, clip])
