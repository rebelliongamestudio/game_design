class_name WarSupplyMarks
extends RefCounted
## The supply roads laid on the war room's sheet: the flowing ones and the
## broken (FRONT) ones, drawn dark dashed, read on a state change and laid from
## where the pieces stand. With them the enemy's roads and camps the crown knows
## of (EnemyFood.roads, known_camps), never the truth: a red line with bars across it, whole where his wagons
## roll and in dashes beyond a cut, as on the 3D map. WarRoomView makes one
## (`supply_marks`) over its SupplyFlow, SupplyBroken and EnemyRoad meshes.

## The view whose sheet and pieces these follow.
var host: WarRoomView
var flow: MeshInstance3D
var broken: MeshInstance3D
var enemy: MeshInstance3D
## The flowing supply roads on this sheet (WarSupplyFlow.routes).
var routes: Array = []
## The broken (FRONT) ones.
var broken_routes: Array = []
## The CUT ones, each to where its wagons stop.
var cut_routes: Array = []
## The enemy's camps on this sheet, the host each feeds -> its place, pack px, and the label of
## each of his roads, half way along what the sheet shows of it.
var enemy_camps: Dictionary[String, Vector2] = {}
var enemy_labels: Array[EnemySupplyPlate.RoadLabel] = []


func _init(view: WarRoomView, flow_mesh: MeshInstance3D, broken_mesh: MeshInstance3D,
		enemy_mesh: MeshInstance3D) -> void:
	host = view
	flow = flow_mesh
	broken = broken_mesh
	enemy = enemy_mesh


## Shown, or put away with the pieces while a sheet rolls.
func show(on: bool) -> void:
	for mesh: MeshInstance3D in [flow, broken, enemy]:
		mesh.visible = on


## The flowing supply roads on the laid sheet, found again (the state moved).
func read() -> void:
	routes = WarSupplyFlow.routes(host.st.repo, host.state(), host.st.rect) if host.st.sheet >= 0 else []
	broken_routes = WarSupplyFlow.routes(host.st.repo, host.state(), host.st.rect, SupplyLines.FRONT) if host.st.sheet >= 0 else []
	cut_routes = WarSupplyFlow.cut_routes(host.st.repo, host.state(), host.st.rect) if host.st.sheet >= 0 else []
	__read_enemy()
	lay()


## The enemy's roads and camps on the laid sheet, by the news the crown has of them. They follow no piece.
func __read_enemy() -> void:
	enemy_camps.clear()
	enemy_labels.clear()
	enemy.mesh = null
	if host.st.sheet < 0 or host.state() == null:
		return
	var lines: Array = []
	var starts: Array = []
	for road in EnemyFood.roads(host.st.repo, host.state()):
		var open := __on_sheet(road.open)
		var beyond := __on_sheet(road.beyond)
		for way in open:
			var pts := __on_table(way)
			lines.append(pts)
			starts.append(-1.0 - __length(pts))   # negative to its end: drawn whole
		for way in beyond:
			lines.append(__on_table(way))
			starts.append(0.0)
		var shown := beyond if open.is_empty() else open
		if not shown.is_empty():
			var way := shown[-1]
			@warning_ignore("integer_division")
			enemy_labels.append(EnemySupplyPlate.RoadLabel.new(way[way.size() / 2], road.age))
	enemy.mesh = WarSupplyFlow.ribbon(lines, starts)
	for camp in EnemyFood.known_camps(host.st.repo, host.state()):
		var at := EnemyFood.camp_px(host.st.repo, host.state(), camp)
		if host.st.rect.has_point(at):
			enemy_camps[camp] = at


## What of `ways` lies on the sheet, pack px.
func __on_sheet(ways: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for way in ways:
		for line: Dictionary in WarSupplyFlow.lines([{"code": "", "route": way}], {}, host.st.rect):
			out.append(line["poly"])
	return out


func __on_table(way: PackedVector2Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in way:
		out.append(host.table_point(p))
	return out


static func __length(pts: PackedVector3Array) -> float:
	var out := 0.0
	for i in range(1, pts.size()):
		out += pts[i].distance_to(pts[i - 1])
	return out


## The supply lines' gold ribbons, each ending where its piece stands NOW
## (mid-push included; one piece a unit), and the broken ones' dashes.
func lay() -> void:
	var at := host.piece_pack_positions()
	var ends := {}
	for r: Dictionary in routes + broken_routes:
		var code := String(r["code"])
		ends[code] = at[code] if at.has(code) else host.position_of(code)
	__lay_broken(ends)
	if routes.is_empty():
		flow.mesh = null
		return
	var lines: Array = []
	for l: Dictionary in WarSupplyFlow.lines(routes, ends, host.st.rect):
		var pts := PackedVector3Array()
		for p: Vector2 in l["poly"]:
			pts.append(host.table_point(p))
		lines.append(pts)
	flow.mesh = WarSupplyFlow.ribbon(lines)


## A broken (FRONT) line: dark dashes from its town along
## the road, stopping war_supply_broken_gap_mm of table short of its piece, a
## solid tick war_supply_broken_tick_mm each way across where it breaks. A CUT line is drawn the same,
## and its tick lies where the road is cut.
func __lay_broken(ends: Dictionary) -> void:
	if broken_routes.is_empty() and cut_routes.is_empty():
		broken.mesh = null
		return
	var px_per_m := host.st.rect.size.x / maxf(host.st.table_w, 0.0001)   # pack px a table metre
	var lines: Array = []
	var starts: Array = []
	var gap := host.st.repo.bal("war_supply_broken_gap_mm") / 1000.0 * px_per_m
	var tick := host.st.repo.bal("war_supply_broken_tick_mm") / 1000.0 * px_per_m
	for l: Dictionary in WarSupplyFlow.broken_lines(broken_routes, ends, host.st.rect, gap, tick) \
			+ WarSupplyFlow.broken_lines(cut_routes, {}, host.st.rect, 0.0, tick):
		var pts := PackedVector3Array()
		for p: Vector2 in (l["tick"] if l.has("tick") else l["poly"]):
			pts.append(host.table_point(p))
		lines.append(pts)
		starts.append(-1.0 if l.has("tick") else 0.0)   # the tick runs negative: drawn whole
	broken.mesh = WarSupplyFlow.ribbon(lines, starts)


## The broken supply lines' mesh now (tests read it).
func broken_mesh() -> ArrayMesh:
	return broken.mesh as ArrayMesh


## The broken lines' look (war_supply_broken.tres): the key slip draws its row from it.
func broken_look() -> ShaderMaterial:
	return broken.material_override as ShaderMaterial


## The supply lines' look (war_supply_flow.tres): the key slip draws its line from it.
func flow_look() -> ShaderMaterial:
	return flow.material_override as ShaderMaterial


## The supply lines' mesh now (tests read it).
func flow_mesh() -> ArrayMesh:
	return flow.mesh as ArrayMesh


## The enemy's roads' mesh now (tests read it).
func enemy_mesh_now() -> ArrayMesh:
	return enemy.mesh as ArrayMesh


## The enemy's roads' look (war_enemy_road.tres): the key slip draws its row from it.
func enemy_look() -> ShaderMaterial:
	return enemy.material_override as ShaderMaterial
