extends SceneTree
## Bakes the films of foot against foot the map plays (Map3DFootFilm, data/screens/map3d/foot_films.csv) from the
## staging (foot_clash.gd): for each row, the roads of its 24 men, the events, and which road each man takes the next
## time. Each film is read back and set beside the roads it came from. Prints foot_check.gd's hashes, which the film
## keeps. Opens no window; some twenty seconds a film.
##
##   Godot --headless --path . -s tools/map3d/foot_bake.gd [-- --pair advance-turtle]

const FootMan := preload("res://tools/map3d/foot_man.gd")
const FootClash := preload("res://tools/map3d/foot_clash.gd")
const Road := preload("res://tools/map3d/foot_road.gd")
const STAGE: Dictionary[String, String] = {"advance": "charge", "guard_flanks": "flanks", "turtle": "turtle"}


func _init() -> void:
	__go.call_deferred()


func __go() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[args.find("--pair") + 1] if "--pair" in args else ""
	var bad := 0
	for key: String in LookTables.all().foot_films:
		var parts := key.split("|")
		if only != "" and only != parts[1] + "-" + parts[2]:
			continue
		bad += __bake(parts[0], STAGE[parts[1]], STAGE[parts[2]], LookTables.all().foot_films[key])
	quit(1 if bad > 0 else 0)


func __bake(arm: String, ours: String, theirs: String, path: String) -> int:
	var men: Array[FootMan] = []
	var scene := load(GameArt.path(GameArt.ARMY_MODELS, arm)) as PackedScene
	for i in Map3DFootFilm.MEN:
		var man := FootMan.new()
		@warning_ignore("integer_division")
		var rank := i % Map3DFootFilm.SIDE / Map3DFootFilm.FILES
		@warning_ignore("integer_division")
		var side := i / Map3DFootFilm.SIDE
		man.takes_part(ours if side == 0 else theirs, 1.0 if side == 0 else -1.0, rank, i % Map3DFootFilm.FILES)
		man.fig = scene.instantiate() as Node3D
		root.add_child(man.fig)
		man.anim = man.fig.find_child("AnimationPlayer", true, false) as AnimationPlayer
		men.append(man)
	var clash := FootClash.new(men)
	clash.run()
	var film := Map3DFootFilm.new()
	var roads := men.map(func(man: FootMan) -> Array: return [man.road.track, man.road.looks, man.road.shown])
	film.roads_hash = "%x" % hash(var_to_str(roads))
	film.events_hash = "%x" % hash(var_to_str(clash.events))
	film.frames = men[0].road.now()
	for i in men.size():
		var road: Road = men[i].road
		assert(road.now() == film.frames, "every road is as long as the others")
		for f in film.frames:
			var what: Array = road.shown[f]
			var clip: String = what[0]
			if not film.clips.has(clip):
				film.clips.append(clip)
			film.pos.append(road.track[f])
			film.yaw.append(road.looks[f])
			film.clip.append(film.clips.find(clip))
			film.at.append(what[1])
			film.blend.append(int(what[2]))
			film.udeg.append(int(what[3]) if what.size() == 4 else Map3DFootFilm.PLAIN)
			film.begins.append(road.begins[f])
			var held: Array = road.feet.get(f, [])
			for s in held.size():
				if held[s] != null:
					men[i].fig.position = Vector3(road.track[f].x, 0.0, road.track[f].y)
					men[i].fig.rotation.y = deg_to_rad(road.looks[f])
					var own: Transform3D = men[i].fig.transform.affine_inverse() * (held[s] as Transform3D)
					film.feet.append((i * film.frames + f) * 2 + s)
					for v: Vector3 in [own.basis.x, own.basis.y, own.basis.z, own.origin]:
						film.feet_at.append_array(PackedFloat32Array([v.x, v.y, v.z]))
	film.next = __next(men, film.frames)
	for event in clash.events:
		film.event_frame.append(event[0])
		film.event_at.append(event[1])
		film.event_burst.append(event[2])
		film.event_size.append(event[3])
		film.event_sound.append(event[4])
	ResourceSaver.save(film, "res://" + path, ResourceSaver.FLAG_COMPRESS)
	var far := __compare("res://" + path, men)
	print("%s-%s: roads %s, events %s; %d frames (%.1f s), %d feet held, %d events; read back within %.4f m" % [ours, theirs,
		film.roads_hash, film.events_hash, film.frames, film.frames / Map3DFootFrame.FPS, film.feet.size(), film.event_frame.size(), far])
	for man in men:
		man.fig.queue_free()
	return 0 if far < 0.001 else 1


## For each road, the road of its side that begins where it ends: who played it takes that one the next time.
func __next(men: Array[FootMan], frames: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(men.size())
	for side in 2:
		var free := range(side * Map3DFootFilm.SIDE, (side + 1) * Map3DFootFilm.SIDE)
		for i in range(side * Map3DFootFilm.SIDE, (side + 1) * Map3DFootFilm.SIDE):
			var end: Vector2 = men[i].road.track[frames - 1]
			var best := -1
			for j: int in free:
				if best < 0 or end.distance_to(men[j].road.track[0]) < end.distance_to(men[best].road.track[0]):
					best = j
			free.erase(best)
			out[i] = best
			assert(end.distance_to(men[best].road.track[0]) < 0.1, "a side ends where it began")
	return out


## The farthest any man's place, way or foot in the film at `path`, read from disk, is from the staging's.
func __compare(path: String, men: Array[FootMan]) -> float:
	var back := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Map3DFootFilm
	var far := 0.0
	for i in men.size():
		var road: Road = men[i].road
		for f in back.frames:
			far = maxf(far, back.place(i, f).distance_to(road.track[f]))
			far = maxf(far, deg_to_rad(absf(wrapf(back.looks(i, f) - road.looks[f], -180.0, 180.0))))
			var what := back.what(i, f)
			if what[0] != road.shown[f][0] or what.size() != road.shown[f].size() or absf(float(what[1]) - float(road.shown[f][1])) > 0.001 \
					or back.begun(i, f) != road.begins[f]:
				return INF
			var held: Array = road.feet.get(f, [])
			for s in held.size():
				var had: Variant = back.foot(i, f, s)
				if (had == null) != (held[s] == null):
					return INF
				if had != null:
					men[i].fig.position = Vector3(road.track[f].x, 0.0, road.track[f].y)
					men[i].fig.rotation.y = deg_to_rad(road.looks[f])
					far = maxf(far, (men[i].fig.transform * (had as Transform3D)).origin.distance_to((held[s] as Transform3D).origin))
	return far
