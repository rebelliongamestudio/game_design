extends SceneTree
## Do the feet slide? The charge into the closed formation (foot_clash.gd) gone through frame by frame without the map:
## for every man, how far a foot that is down goes over the ground, by what he is in. Prints the worst of it and the
## closest men; opens no window.
##
##   [MAN=r11 AT=290] Godot --headless --path . -s tools/map3d/foot_check.gd
##
## With MAN (r or c for the runners and the closed formation, his rank, his file) it also prints where his feet are on the
## 26 frames from AT.

const FootMan := preload("res://tools/map3d/foot_man.gd")
const FootClash := preload("res://tools/map3d/foot_clash.gd")
const Road := preload("res://tools/map3d/foot_road.gd")
const LOWEST := 0.02   ## metres the ball of a foot that is down is over the ground (its bone)
const DOWN := 0.02     ## metres over the lowest a foot comes to within which it is down
const SLIP := 0.012    ## metres a frame from which it is said to slide; a man walks at 0.044

var __one := OS.get_environment("MAN")
var __from := int(OS.get_environment("AT"))


func _init() -> void:
	__go.call_deferred()


func __go() -> void:
	var men: Array[FootMan] = []
	var scene := load(GameArt.path(GameArt.ARMY_MODELS, "infantry")) as PackedScene
	for i in 24:
		var man := FootMan.new()
		@warning_ignore("integer_division")
		var rank := i % 12 / 4
		man.takes_part("charge" if i < 12 else "turtle", 1.0 if i < 12 else -1.0, rank, i % 4)
		man.fig = scene.instantiate() as Node3D
		root.add_child(man.fig)
		man.anim = man.fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
		men.append(man)
	FootClash.new(men).run()
	var by: Dictionary[String, Array] = {}  # what he is in -> [frames a foot is down, frames it slides, the worst, who, when, metres in all]
	for man in men:
		__look(man, by)
	for clip: String in by:
		var row: Array = by[clip]
		print("%-24s down %5d  slides %4d  worst %.3f (%s, frame %d)  in all %.2f m" % [clip, row[0], row[1], row[2], row[3], row[4], row[5]])
	quit()


func __look(man: FootMan, by: Dictionary[String, Array]) -> void:
	var skeleton := Map3DLocomotionPolicy.skeleton(man.anim)
	var was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for f in man.road.now():
		man.road.show(f)
		var now: Array[Vector3] = [man.fig.transform * Road.toe(man.fig, skeleton, 0), man.fig.transform * Road.toe(man.fig, skeleton, 1)]
		var clip: String = man.road.shown[f][0]
		var into: bool = f - man.road.begins[f] < int(man.road.shown[f][2])
		var key := clip + (" (from %s)" % man.road.shown[maxi(man.road.begins[f] - 1, 0)][0] if into else "")
		if f > 0 and not clip.contains("_FALL_") and not clip.contains("_RISE_"):
			if not by.has(key):
				by[key] = [0, 0, 0.0, "", 0, 0.0]
			var row := by[key]
			for s in 2:
				if maxf(now[s].y, was[s].y) > LOWEST + DOWN:
					continue
				var slip := Vector2(now[s].x - was[s].x, now[s].z - was[s].z).length()
				row[0] += 1
				if slip > SLIP:
					row[1] += 1
					row[5] += slip
				if slip > row[2]:
					row[2] = slip
					row[3] = "%s %d%d" % ["runner" if man.side > 0.0 else "closed", man.rank, man.file]
					row[4] = f
		if __one == "%s%d%d" % ["r" if man.side > 0.0 else "c", man.rank, man.file] and f >= __from and f < __from + 26:
			print("%d %s %s L %.2f %.3f %.2f R %.2f %.3f %.2f fix %s" % [f, clip, man.road.shown[f][1], now[0].x, now[0].y, now[0].z, now[1].x, now[1].y, now[1].z, man.road.feet.has(f)])
		was = now
