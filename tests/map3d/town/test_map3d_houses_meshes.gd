extends SessionTest
## Every house type names a mesh that exists and loads, at the size its row
## claims. The same shape as the existing
## "every named texture exists" tests.

const MANIFEST := "res://assets/3D/buildings/houses.json"


## type -> its PackedScene (null when it does not load) and its first Mesh,
## loaded ONCE for the file: the palaces are 60k triangles each.
var _scenes: Dictionary = {}
var _meshes: Dictionary = {}


func before_all() -> void:
	session.run(&"start_campaign", [42])
	for type: String in __modelled():
		var path := GameArt.path(GameArt.HOUSE_MODELS, type)
		var scene: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
		_scenes[type] = scene
		_meshes[type] = null
		if scene != null:
			var node := scene.instantiate()
			_meshes[type] = _first_mesh(node)
			node.free()


## The types drawn from a model of their own.
func __modelled() -> Array:
	var rows := Map3DTables.all().houses
	return rows.keys().filter(func(t: String) -> bool: return rows[t].has_model())


func test_every_type_has_a_mesh_on_disk() -> void:
	for type: String in __modelled():
		var path := GameArt.path(GameArt.HOUSE_MODELS, type)
		assert_true(ResourceLoader.exists(path), type + " has a mesh at " + path)


func test_every_mesh_loads_and_carries_geometry() -> void:
	for type: String in __modelled():
		assert_not_null(_scenes[type], type + " loads as a PackedScene")
		if _scenes[type] == null:
			continue
		var mesh: Mesh = _meshes[type]
		assert_not_null(mesh, type + " holds a mesh")
		if mesh != null:
			assert_gt(mesh.get_surface_count(), 0, type + " has a surface")


## The smallest a house is ever drawn: the bake's rim scale less its
## jitter, times the lowest height_scale (map3d_bake.csv).
var MIN_DRAWN_SCALE: float:
	get:
		var b: Dictionary = Map3DTables.all().bake
		return b["farmstead_scale"] * (1.0 - b["house_scale_jitter"]) * b["house_height_min"]


func test_every_mesh_stands_on_its_origin_at_the_claimed_size() -> void:
	for type: String in __modelled():
		var row := Map3DTables.all().houses[type]
		var mesh: Mesh = _meshes[type]
		if mesh != null:
			var aabb := mesh.get_aabb()
			# the floor is the origin; below it only the stone footing under the
			# walls, deep enough for the bake's tallest fall
			# (map3d_bake.csv house_max_drop_m) at the smallest a house is drawn
			var footing := -aabb.position.y
			# by its seat (Map3DHouses.seat_of): a house on its highest ground needs
			# a footing down the steepest plot; a pier or a ship floats on the sea; a
			# small thing follows the ground and has no footing and no pad: it goes
			# into the ground no deeper than the bake lets the ground fall across it
			# (map3d_bake.csv ground_max_drop_m), and at least half of that, which
			# is how far its low side stands over the ground there
			match row.seat:
				"highest":
					assert_gt(footing * MIN_DRAWN_SCALE, Map3DTables.all().bake["house_max_drop_m"],
						type + "'s footing reaches the bottom of the steepest plot")
				"ground":
					var fall: float = Map3DTables.all().bake["ground_max_drop_m"]
					assert_lte(footing, fall, type + " follows the ground: it has no footing under it")
					assert_gte(footing, fall * 0.5, type + " goes far enough into the ground that its low side never floats")
			assert_almost_eq(aabb.end.y, row.height_m, 0.6,
				type + " is as tall as its row claims")
			assert_lt(maxf(aabb.size.x, aabb.size.z), row.footprint_m + 0.6,
				type + " fits the footprint its row claims")
			assert_gt(maxf(aabb.size.x, aabb.size.z), row.footprint_m - 0.6,
				type + " actually FILLS the footprint its row claims, not just narrower than it " +
				"(2026-09-21: join_and_normalise used to scale x/y and z independently by " +
				"min(fp/span, ht/tall) tied together, so the taller ratio always won and left " +
				"every mesh 12-25% narrower than its declared footprint — an upper-only bound " +
				"never caught that)")


func test_the_manifest_covers_every_type() -> void:
	assert_true(FileAccess.file_exists(MANIFEST), "houses.json exists")
	var raw := FileAccess.get_file_as_string(MANIFEST)
	var man: Dictionary = JSON.parse_string(raw)
	assert_not_null(man, "houses.json parses")
	for type: String in __modelled():
		assert_true(man.has(type), "houses.json knows " + type)


func test_the_manifests_tris_is_the_meshs_real_triangle_count() -> void:
	var raw := FileAccess.get_file_as_string(MANIFEST)
	var man: Dictionary = JSON.parse_string(raw)
	for type: String in __modelled():
		if not man.has(type):
			continue
		var mesh: Mesh = _meshes[type]
		if mesh != null:
			var claimed: int = int(man[type]["tris"])
			assert_eq(_mesh_tris(mesh), claimed,
				type + "'s houses.json tris must equal the mesh's real triangle count, not its face count")


## The largest hole a house mesh may carry, in metres across.
## Not zero: a game mesh is a SHELL, only its visible surface exists, and
## demanding a closed solid would fail nearly every shipped mesh for
## cracks nobody can see. What IS a defect is a hole big
## enough to look THROUGH at the size a house is drawn. At the closest zoom
## an 18 m building covers 24-50 px, so roughly 0.4 m to a pixel; 1.0 m is
## about two pixels. Measured over the shipped set
## (tools/map3d/census_house_meshes.py), every mesh's largest hole is
## 0.04-0.45 m — decimation cracks, comfortably under this — so the bar is a
## real guard with room, not a rubber stamp of what exists.
const HOLE_MAX_M := 1.0


func test_no_mesh_has_a_hole_you_could_see_through() -> void:
	## Two defects, one census. A FLIPPED FACE — a triangle that disagrees
	## with two or more of its own neighbours about which way is out —
	## renders as a hole you can see through whatever the mesh is made of,
	## and is refused absolutely. An open boundary is only a defect once the
	## hole it bounds is big enough to read: boundary edges are grouped into
	## the holes they actually form and each hole is measured across, rather
	## than counted.
	for type: String in __modelled():
		var mesh: Mesh = _meshes[type]
		if mesh != null:
			var result := _manifold_check(mesh)
			# a house of separate boards standing against its walls has open edges as
			# long as itself and no hole: there the question is asked by looking
			if float(result["biggest_hole_m"]) >= HOLE_MAX_M:
				result["biggest_hole_m"] = _inside_seen_m(mesh)
			assert_lt(float(result["biggest_hole_m"]), HOLE_MAX_M,
				"%s's biggest hole is %.2f m across — a shell is fine, a hole you can see through is not"
					% [type, float(result["biggest_hole_m"])])
			assert_eq(int(result["flipped_faces"]), 0,
				"%s has a flipped face — %d of its triangles disagree with two or more of their own neighbours"
					% [type, int(result["flipped_faces"])])


## The search itself, which sends one ray in three: a closed box shows none of its inside, and a window in its
## wall is found wherever it lies between the rays, from the width at which a hole is one.
func test_a_window_in_a_box_is_found_wherever_it_lies() -> void:
	assert_eq(_inside_seen_m(__box(Rect2())), 0.0, "a closed box")
	for shift in 6:   # a quarter of a ray's step apart, over a whole stride of three rays
		var at := Vector2(-1.0 + shift * RAY_STEP_M * 0.25, -0.8)
		assert_gte(_inside_seen_m(__box(Rect2(at, Vector2.ONE * (HOLE_MAX_M + RAY_STEP_M)))), HOLE_MAX_M, "at %s" % at)


## A box 8 m wide, 6 m high and 5 m deep, every face looking out, with `window` cut in its front.
static func __box(window: Rect2) -> ArrayMesh:
	var half := Vector3(4.0, 3.0, 2.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := func(middle: Vector3, right: Vector3, up: Vector3, part: Rect2) -> void:
		var corner := func(at: Vector2) -> Vector3: return middle + right * at.x + up * at.y
		var a: Vector3 = corner.call(part.position)
		var b: Vector3 = corner.call(Vector2(part.end.x, part.position.y))
		var c: Vector3 = corner.call(part.end)
		var d: Vector3 = corner.call(Vector2(part.position.x, part.end.y))
		for v: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(v)
	var wall := Rect2(-half.x, -half.y, half.x * 2.0, half.y * 2.0)
	var side := Rect2(-half.z, -half.y, half.z * 2.0, half.y * 2.0)
	var lid := Rect2(-half.x, -half.z, half.x * 2.0, half.z * 2.0)
	face.call(Vector3(0, 0, -half.z), Vector3.LEFT, Vector3.UP, wall)
	face.call(Vector3(half.x, 0, 0), Vector3.FORWARD, Vector3.UP, side)
	face.call(Vector3(-half.x, 0, 0), Vector3.BACK, Vector3.UP, side)
	face.call(Vector3(0, half.y, 0), Vector3.RIGHT, Vector3.FORWARD, lid)
	face.call(Vector3(0, -half.y, 0), Vector3.RIGHT, Vector3.BACK, lid)
	# the front, in the strips that a window leaves of it
	var front := Vector3(0, 0, half.z)
	var cut := window if window.has_area() else Rect2(wall.position, Vector2.ZERO)
	face.call(front, Vector3.RIGHT, Vector3.UP, Rect2(wall.position.x, wall.position.y, cut.position.x - wall.position.x, wall.size.y))
	face.call(front, Vector3.RIGHT, Vector3.UP, Rect2(cut.end.x, wall.position.y, wall.end.x - cut.end.x, wall.size.y))
	if window.has_area():
		face.call(front, Vector3.RIGHT, Vector3.UP, Rect2(cut.position.x, wall.position.y, cut.size.x, cut.position.y - wall.position.y))
		face.call(front, Vector3.RIGHT, Vector3.UP, Rect2(cut.position.x, cut.end.y, cut.size.x, wall.end.y - cut.end.y))
	return st.commit()


func _manifold_check(mesh: Mesh) -> Dictionary:
	# A directed-edge census over quantized vertex POSITIONS, not indices:
	# glTF re-export duplicates vertices per face, so position is the only
	# stable identity left. A properly closed, consistently outward-wound
	# solid has every edge walked exactly once forward and once backward
	# by its two triangles; an edge walked only once is a hole, and an
	# edge walked twice in the SAME direction is a local winding conflict.
	# A position is its millimetre grid point, numbered on first sight, and
	# an edge is its two numbers in one int (the same census over
	# formatted strings cost ~9 s across the three 60k-triangle palaces).
	var ids := {}                 # Vector3i (mm) -> vertex number
	var at_mm: Array[Vector3i] = []
	var edge_dir := {}            # (a << 32) | b -> times walked a -> b
	var edge_any := {}            # (lo << 32) | hi -> times walked either way
	var first_tri := {}           # undirected key -> the first triangle to walk it
	var second_tri := {}          # undirected key -> the second
	var tri_base := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var indexed := indices.size() > 0
		@warning_ignore("integer_division")
		var n := indices.size() / 3 if indexed else verts.size() / 3
		var v := PackedInt64Array([0, 0, 0])
		for tri in range(n):
			for k in range(3):
				var p: Vector3 = verts[indices[tri * 3 + k] if indexed else tri * 3 + k]
				var q := Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))
				var id: int = ids.get(q, -1)
				if id < 0:
					id = at_mm.size()
					ids[q] = id
					at_mm.append(q)
				v[k] = id
			var t := tri_base + tri
			for k in range(3):
				var a := v[k]
				var b := v[(k + 1) % 3]
				var d := (a << 32) | b
				edge_dir[d] = int(edge_dir.get(d, 0)) + 1
				var u := (mini(a, b) << 32) | maxi(a, b)
				var c := int(edge_any.get(u, 0))
				edge_any[u] = c + 1
				if c == 0:
					first_tri[u] = t
				elif c == 1:
					second_tri[u] = t
		tri_base += n
	var open_boundary := 0
	var winding_conflicts := 0
	var tri_bad := {}             # triangle -> how many of its edges conflict
	var border_adj := {}          # vertex number -> its boundary neighbours
	for u: int in edge_any:
		var count: int = edge_any[u]
		var lo := u >> 32
		var hi := u & 0xFFFFFFFF
		if count == 1:
			open_boundary += 1
			# remember the hole's own edges: a count of them says nothing
			# about whether anything can be seen through them, and the
			# boundary of a shell's open underside is as long as the
			# building is round
			for pair: Array in [[lo, hi], [hi, lo]]:
				var near: Array = border_adj.get(pair[0], [])
				near.append(pair[1])
				border_adj[pair[0]] = near
		elif count == 2:
			if int(edge_dir.get((lo << 32) | hi, 0)) != 1 or int(edge_dir.get((hi << 32) | lo, 0)) != 1:
				winding_conflicts += 1
				for tri: int in [first_tri[u], second_tri[u]]:
					tri_bad[tri] = int(tri_bad.get(tri, 0)) + 1
	# A FLIPPED face disagrees with every neighbour it has, so it shows up on
	# two or three of its own edges. A lone conflicting edge is the census's
	# own false positive: it keys an edge by its ROUNDED POSITION (a glTF
	# re-export duplicates vertices per face, so position is the only stable
	# identity left), and where the remesh leaves two coincident vertices,
	# two unrelated edges collide on one key and can look like a conflict.
	# Measured against Blender's own census over the welded
	# topology (tools/map3d/census_house_meshes.py — and it must WELD first,
	# or glTF's per-seam vertex split leaves nothing sharing an edge and the
	# census reports every mesh clean): every shipped mesh is 0 there, while
	# this one reported a single conflict in church's 26,507 triangles.
	# Counting per FACE rather than per edge tells the two apart without
	# loosening anything — a genuinely flipped face still fails.
	var flipped := 0
	for tri: int in tri_bad:
		if int(tri_bad[tri]) >= 2:
			flipped += 1
	return {"open_boundary_edges": open_boundary, "winding_conflicts": winding_conflicts,
		"flipped_faces": flipped, "biggest_hole_m": _biggest_hole_m(border_adj, at_mm)}


## The widest hole in a shell, in metres: boundary edges walked into the
## connected loops they form, each loop measured by its own bounding box's
## diagonal. One hole a metre across is a defect; a thousand cracks a
## centimetre wide are what a decimated mesh is made of.
func _biggest_hole_m(border_adj: Dictionary, at_mm: Array[Vector3i]) -> float:
	var seen := {}
	var biggest := 0.0
	for start: int in border_adj:
		if seen.has(start):
			continue
		var stack: Array[int] = [start]
		seen[start] = true
		var lo := Vector3i(2147483647, 2147483647, 2147483647)
		var hi := -lo
		while not stack.is_empty():
			var at: int = stack.pop_back()
			lo = lo.min(at_mm[at])
			hi = hi.max(at_mm[at])
			for next: int in border_adj[at]:
				if not seen.has(next):
					seen[next] = true
					stack.append(next)
		biggest = maxf(biggest, Vector3(hi - lo).length() / 1000.0)
	return biggest


## The rays _inside_seen_m sends stand this far apart, metres.
const RAY_STEP_M := 0.5
## So many of them in a row are HOLE_MAX_M wide, from the first to the last.
const RAYS_IN_A_HOLE := int(HOLE_MAX_M / RAY_STEP_M) + 1


## How wide the inside shows at the least, in metres: rows of rays from all round and above, and the longest
## run of them in a row that meet a face from behind first. A run of RAYS_IN_A_HOLE has a ray in one column of
## every so many: only those are sent, and one that sees the inside is followed to both ends of its run. So
## a hole of HOLE_MAX_M is always found and measured whole; a narrower one may read as 0.
func _inside_seen_m(mesh: Mesh) -> float:
	var solid := mesh.generate_triangle_mesh()
	var faces := solid.get_faces()
	var box := mesh.get_aabb()
	var reach := box.size.length() * 0.5
	var widest := 0
	for pitch: float in [0.0, 30.0, 60.0]:
		for turn in 12:
			var eye := Basis.from_euler(Vector3(deg_to_rad(-pitch), TAU * turn / 12.0, 0.0))
			# no ray meets the mesh further from the middle than its box as this eye sees it
			var half := Vector2.ZERO
			for corner in 8:
				var at := box.get_endpoint(corner) - box.get_center()
				half = half.max(Vector2(absf(at.dot(eye.x)), absf(at.dot(eye.y))))
			var columns := ceili(half.x / RAY_STEP_M) + 1
			var rows := ceili(half.y / RAY_STEP_M) + 1
			for row in range(-rows, rows + 1):
				var column := -columns
				while column <= columns:
					var last := column
					if __sees_inside(solid, faces, box.get_center(), eye, reach, column, row):
						var first := column
						while __sees_inside(solid, faces, box.get_center(), eye, reach, first - 1, row):
							first -= 1
						while __sees_inside(solid, faces, box.get_center(), eye, reach, last + 1, row):
							last += 1
						widest = maxi(widest, last - first + 1)
					column = last + RAYS_IN_A_HOLE
	return maxi(widest - 1, 0) * RAY_STEP_M


## Whether the ray of `eye` in this column and row meets a face of `solid` from behind first.
func __sees_inside(solid: TriangleMesh, faces: PackedVector3Array, middle: Vector3, eye: Basis, reach: float, column: int, row: int) -> bool:
	# a hair off the grid, or a ray runs along a seam
	var from := middle + eye * Vector3(column * RAY_STEP_M + 0.013, row * RAY_STEP_M + 0.017, reach + 1.0)
	var hit := solid.intersect_ray(from, -eye.z)
	if hit.is_empty():
		return false
	var f := int(hit["face_index"]) * 3   # the hit's own normal is turned to the ray, so by the winding
	return Plane(faces[f], faces[f + 1], faces[f + 2]).normal.dot(eye.z) < 0.0


func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for c in node.get_children():
		var m := _first_mesh(c)
		if m != null:
			return m
	return null


func _mesh_tris(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mesh.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indices != null and indices.size() > 0:
			@warning_ignore("integer_division")
			total += indices.size() / 3
		else:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			@warning_ignore("integer_division")
			total += verts.size() / 3
	return total
