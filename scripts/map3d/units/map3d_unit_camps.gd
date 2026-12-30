class_name Map3DUnitCamps
extends RefCounted
## The camps on the map, those a regiment lives in and those left standing, from the camps' snapshot. Where a
## camp may stand is the kernel's rule (CampSystem), so every one it tells of is shown. A regiment in its camp IS
## the camp: its men are not drawn, a few small ones live there instead (Map3DCamp), and a click on the camp is a
## click on them. One that besieges a town has tents behind its ranks instead (Map3DSiegeTents). In a battle they are its block again, and the empty camp stands behind their line.
##
## A camp is known by its site, the kernel's place of it in whole metres: it goes on standing on its spot when its
## regiment marches out. The kernel gives it the place of a regiment that comes to live in it, but the camp stays
## where it was pitched (`__spots`). It takes the open ground nearest the site (Map3DUnitStands), as
## wide as its size asks, so that no two camps overlap and none stands on a house or a road.

const SMALL := "small"
const MEDIUM := "medium"
const LARGE := "large"

var camps: Dictionary[Vector2i, Map3DCamp] = {}  ## by site
var __snapshot := Map3DSnapshot.new()
var __wanted: Dictionary[Vector2i, Want] = {}  ## the camps that ought to stand, by site
var __spots: Dictionary[Vector2i, Vector2i] = {}  ## the site a camp was pitched for, by the one it has now
var __homes: Dictionary[String, Vector2i] = {}  ## regiment -> the site it is drawn at
var __behind: Dictionary[Vector2i, bool] = {}  ## the camps that stand behind their regiment's line in a battle
var __besiege: Array[String] = []  ## the regiments before a besieged town: their tents are not a camp (Map3DSiegeTents)
var __sorted := false  ## `__wanted` is the snapshot's
var __drawn := 0  ## how many of the snapshot's regiments had a piece when it was
var __moved := false  ## a camp stands or is gone since `take_moved` was asked


## A camp that ought to stand.
class Want:
	var code := ""  ## who lives in it; "" nobody
	var phase := CampSystem.CAMPED
	var size := MEDIUM
	var cloth := Color.TRANSPARENT


func apply_snapshot(snapshot: Map3DSnapshot) -> void:
	__snapshot = snapshot
	__sorted = false


func apply_rings(rings: Array[BattleMapView.Ring]) -> void:
	var now: Array[String] = []
	for ring in rings:
		now.append_array(ring.besiegers)
	if now != __besiege:
		__besiege = now
		__sorted = false


func snapshot() -> Map3DSnapshot: return __snapshot


## The share of the camp that stands at the day's `share`: it goes up, and comes down, from the day's start on,
## a whole one in `work_days`; one that was told to only today begins tomorrow.
static func progress(camp: Map3DSnapshot.Camp, day: int, share: float, work_days: float) -> float:
	var stands := clampf(float(camp.stands.build_progress) / CampSystem.WHOLE, 0.0, 1.0)
	var worked := share / maxf(work_days, 0.001) if camp.stands.last_updated_day < day else 0.0
	match camp.stands.phase:
		CampSystem.CAMPED:
			return 1.0
		CampSystem.BUILDING:
			return minf(1.0, stands + (0.0 if camp.under_attack else worked))
		CampSystem.PACKING:
			return maxf(0.0, stands - worked)
	return 0.0


## The size of the camp of `men` fit men.
static func size_for(repo: DataRepository, men: int) -> String:
	if men <= int(LookTables.number("map3d_camp_small_men")):
		return SMALL
	return MEDIUM if men <= int(LookTables.number("map3d_camp_medium_men")) else LARGE


## The world metres one metre of a camp's model takes: a camp has the measure of the figures it stands among.
static func scale_of(ctx: Map3DContext, cam: Map3DCameraView) -> float:
	var repo := ctx.repo
	var ref_m := Map3DGeometry.distance_for_bar(repo, ctx.meta, LookTables.number("map3d_zoom_start_scale"), cam.view_size.y)
	return Map3DUnits.scale_for(repo, LookTables.number("map3d_fov_deg"), cam.view_size.y, ref_m, LookTables.number("map3d_camp_figure_m"),
		LookTables.number("map3d_piece_size"))


## The camp `code`'s men are in, drawn in their place; null for one that is drawn itself.
func home_of(code: String) -> Map3DCamp:
	return camps.get(__homes[code]) if __homes.has(code) else null


## One frame, after the pieces have walked: the camps the snapshot tells of, one more built a call. `k` is the
## world metres one metre of a camp's model takes (`scale_of`).
func step(layer: Node3D, ctx: Map3DContext, game: Map3DGameView, walk: Map3DUnitWalk, pieces: Dictionary, k: float, delta: float) -> void:
	var drawn := 0
	for code: String in __snapshot.camps:
		drawn += int(pieces.has(code))
	if not __sorted or drawn != __drawn:
		__drawn = drawn
		__sort(ctx, game, pieces)
	for site: Vector2i in camps.keys():
		if not __wanted.has(site) and not __hand_on(ctx.repo, site):
			__drop(walk, site)
	if k > 0.0 and walk.knows_ground():
		__build_next(layer, ctx, walk, k)
	var share := 1.0 if __snapshot.day_committed else maxf(game.share_of(__snapshot.absolute_day), 0.0)
	var now: Dictionary[String, Vector2i] = {}
	for site in camps:
		var camp := camps[site]
		var want := __wanted[site]
		var piece: Map3DPiece = pieces.get(want.code)
		var fights := piece != null and piece.in_battle()
		if want.code != "":
			camp.stand(progress(__snapshot.camps[want.code], __snapshot.absolute_day, share, ctx.repo.bal("army_camp_work_days")))
			if piece != null and not fights and (camp.standing() > 0.0 or want.phase == CampSystem.BUILDING):
				now[want.code] = site
		else:
			camp.stand(1.0)
		camp.settle(want.cloth, now.has(want.code))
		camp.mark(want.phase if now.has(want.code) else "")
		__keep_behind(ctx, walk, site, camp, piece if fights else null)
		if camp.is_visible_in_tree():
			camp.step(delta)
	__homes = now


## The camps that ought to stand: the abandoned ones, and those of the regiments drawn.
func __sort(ctx: Map3DContext, game: Map3DGameView, pieces: Dictionary) -> void:
	__sorted = true
	var was := __wanted
	__wanted = {}
	for site in __snapshot.abandoned_camps:
		var want := Want.new()
		if was.has(site):  # it stays what it was when they lived in it
			want.size = was[site].size
		__wanted[site] = want
	for code: String in __snapshot.camps:
		var held := __snapshot.camps[code].stands
		if not pieces.has(code) or __besiege.has(code) or held.site == null or held.phase == CampSystem.NONE:
			continue
		var seen := game.units.sign_of(code)
		if seen == null or __wanted.has(held.site.at()) and __wanted[held.site.at()].code != "":
			continue  # another lives on that very metre: it is drawn itself
		var want := Want.new()
		want.code = code
		want.phase = held.phase
		want.size = size_for(ctx.repo, game.sight.men_drawn(code))
		want.cloth = Map3DUnitDress.cloth_of(ctx.repo, seen)
		__wanted[held.site.at()] = want


## The camp of `site`, which is wanted no more, is that of the regiment who has come to live in it; false when none has.
func __hand_on(repo: DataRepository, site: Vector2i) -> bool:
	if __behind.has(site):
		return false
	var reach := int(repo.bal("army_camp_move_in_m"))
	for heir in __wanted:
		if __wanted[heir].code == "" or camps.has(heir) or not MapCoords.within_m(site, heir, reach):
			continue
		camps[heir] = camps[site]
		__spots[heir] = __spots[site]
		camps.erase(site)
		__spots.erase(site)
		return true
	return false


## Builds the first camp that is not there, or not of its size: one a frame, for its figures take their time.
func __build_next(layer: Node3D, ctx: Map3DContext, walk: Map3DUnitWalk, k: float) -> void:
	for site in __wanted:
		var want := __wanted[site]
		var old: Map3DCamp = camps.get(site)
		if old != null and old.size == want.size:
			if not is_equal_approx(old.scale_k(), k):  # the window has another height
				__lay(ctx, walk, site, old, k)
			continue
		var spot: Vector2i = __spots.get(site, site)
		if old != null:
			__drop(walk, site)
		var camp := Map3DCamp.of(want.size)
		if camp == null:
			return
		camp.name = "Camp_%d_%d" % [site.x, site.y]
		layer.add_child(camp)  # no owner: never saved into the authored scene
		if want.code != "":
			walk.leave_stand(want.code)
		__spots[site] = spot
		__lay(ctx, walk, site, camp, k)
		camps[site] = camp
		return


## Stands the camp on the open ground nearest the site it was pitched for.
func __lay(ctx: Map3DContext, walk: Map3DUnitWalk, site: Vector2i, camp: Map3DCamp, k: float) -> void:
	var spot := __spots[site]
	walk.leave_stand(__key(spot))
	var place := ctx.to_world(MapCoords.metres_to_pack(ctx.repo, spot))
	camp.lay(walk.camp_stand(ctx, __key(spot), place, camp.ring_m * k), k, ctx.height_at)
	__behind.erase(site)
	__moved = true


func __drop(walk: Map3DUnitWalk, site: Vector2i) -> void:
	camps[site].queue_free()
	camps.erase(site)
	__behind.erase(site)
	walk.leave_stand(__key(__spots[site]))
	__spots.erase(site)
	__moved = true


static func __key(site: Vector2i) -> String: return "camp:%d:%d" % [site.x, site.y]


## While its regiment `fighting` (null: it does not) stands in its block, the camp stands clear behind its line,
## and goes back again when the line falls back into it; afterwards it is on its own ground.
func __keep_behind(ctx: Map3DContext, walk: Map3DUnitWalk, site: Vector2i, camp: Map3DCamp, fighting: Map3DPiece) -> void:
	if fighting == null:
		if __behind.has(site):
			__lay(ctx, walk, site, camp, camp.scale_k())
		return
	var places := places_of(ctx, fighting)
	if places.is_empty() or __behind.has(site) and not places.any(
			func(place: Vector2) -> bool: return place.distance_to(camp.at()) < camp.reach()):
		return
	__behind[site] = true
	var man := fighting.battle.groups[0].figure
	camp.lay(behind_line(places, fighting.battle.lay_deg, man.build.extent.length() * man.build.node.scale.x + camp.reach()),
		camp.scale_k(), ctx.height_at)
	__moved = true


## Where the figures of the block of `piece` belong, world XZ: not where they are on the way there.
static func places_of(ctx: Map3DContext, piece: Map3DPiece) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for group: Map3DPiece.Group in piece.battle.groups:
		if group.figure == null or group.figure.build.node == null:
			return [] as Array[Vector2]  # the block is not built yet
		out.append(ctx.to_world(MapCoords.metres_to_pack(ctx.repo, Vector2i(group.x_m, group.y_m))))
	return out


## `clear` metres behind the rearmost of `places`, a line that lies towards `lay_deg`.
static func behind_line(places: Array[Vector2], lay_deg: int, clear: float) -> Vector2:
	var back := -MapCoords.facing_vector(lay_deg)
	var middle := Vector2.ZERO
	var rear := -INF
	for place in places:
		middle += place / places.size()
		rear = maxf(rear, place.dot(back))
	return middle + back * (rear - middle.dot(back) + clear)


# --- What the rest of the map asks -------------------------------------------------------

## The ground the camps have cleared of trees, each one's ragged edge `pad_share` of its height.
func clearings(pad_share: float) -> Array[Map3DUnitGround.Box]:
	var out: Array[Map3DUnitGround.Box] = []
	for camp: Map3DCamp in camps.values():
		out.append(Map3DUnitGround.Box.new(camp.at(), Vector2.ONE * camp.reach() * 0.85, 0.0, camp.high() * pad_share, camp.ground().y))
	return out


## The camps' trodden ground, as the grass takes it (Map3DSwardBare): spots of (x, z, half width).
func trodden() -> PackedVector3Array:
	var out := PackedVector3Array()
	for camp: Map3DCamp in camps.values():
		out.append_array(disc(camp.at(), camp.reach()))
	return out


## A disc of `reach` metres round `at` as such spots.
static func disc(at: Vector2, reach: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(ceili(reach / Map3DSwardBare.M_PER_PX), 1)
	var half := reach / n
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var off := Vector2(x, z) * half
			if off.length() <= reach:
				out.append(Vector3(at.x + off.x, at.y + off.y, half * 0.5 + 0.5))
	return out


## Whether a camp stands, is gone or was moved since this was last asked.
func take_moved() -> bool:
	var was := __moved
	__moved = false
	return was
