class_name ManorPalette
extends RefCounted
## The colours the MANORS theme paints each manor on the 3D map
## (Map3DLayerThemes). Pure: every colour comes from the repository and the
## land it is given. Every value is balance.csv map_manor_* /
## political_palette.csv manor_*.

## The unique cell edges per repository (geometry, gathered once).
static var _edges: Dictionary = {}

## Drop the per-repo edges (DataRepository.derived_generation).
static func forget() -> void:
	_edges.clear()

## The DataRepository.derived_generation these caches were filled under.
static var __generation: int = -1

## Drop the caches when a repository forgot what was derived from it since they were
## filled (the kernel bumps a counter and names no class out here).
static func __sync() -> void:
	if __generation != DataRepository.derived_generation:
		__generation = DataRepository.derived_generation
		forget()


## The MANORS view's wash over every land cell, {cell id: Color}; clear for
## land no house holds, and no entry for water. A house's manors in one
## province look alike, so each such colour is worked out once.
static func colors_of(repo: DataRepository, land: LandAnswers) -> Dictionary:
	var out: Dictionary = {}
	for held in land.holdings():
		var color := house_color(repo, land, held.house, held.province)
		for cell in held.cells:
			out[cell] = color
	return out


## A house's colour in a province: the crown's is its
## realm's, deepened map_manor_crown_deep toward manor_rich; another house
## wears its own hue. Paled map_manor_foreign_pale outside the crown's realm;
## clear for no house.
static func house_color(repo: DataRepository, land: LandAnswers, family: String, province: String) -> Color:
	if family == "":
		return Color(0, 0, 0, 0)
	var mine := repo.resolve_realm("player_realm")
	var c: Color
	if family == land.crown():
		c = MapPalette.color_of(repo, mine).lerp(MapPalette.named("manor_rich"),
			LookTables.number("map_manor_crown_deep"))
	else:
		c = MapPalette.house_color(repo, family)
	if province == "" or land.realm_of(province) != mine:
		c = c.lerp(MapPalette.named("manor_pale"), LookTables.number("map_manor_foreign_pale"))
	c = _shaded(repo, province, c)
	# Heraldic, not pastel (pink, lemon and cyan clash with the
	# photographic ground): every house's hue kept, its
	# saturation scaled by map_manor_saturation and its value by
	# map_manor_value (a tincture is deeper than a pastel).
	if LookTables.numbers.has("map_manor_saturation"):
		c.s = clampf(c.s * LookTables.number("map_manor_saturation"), 0.0, 1.0)
	if LookTables.numbers.has("map_manor_value"):
		c.v = clampf(c.v * LookTables.number("map_manor_value"), 0.0, 1.0)
	c.a = LookTables.number("map_manor_alpha")
	return c


## Neighbouring provinces told apart: the manor's colour
## shifted by its province's shade level (MapManors.province_shades), so
## two provinces of one house or one realm that touch never look alike.
static func _shaded(repo: DataRepository, province: String, color: Color) -> Color:
	var levels := int(LookTables.number("map_manor_shade_levels"))
	if levels <= 1:
		return color
	var level := int(MapManors.province_shades(repo, levels).get(province, 0))
	return shade(color, level, LookTables.number("map_manor_shade_step"))


## Every edge of every land cell, once, as segment pairs in native
## coordinates. Geometry — gathered once per repository and kept.
static func edges(repo: DataRepository) -> PackedVector2Array:
	__sync()
	var key := repo.get_instance_id()
	if _edges.has(key):
		return _edges[key]
	var out := PackedVector2Array()
	var seen: Dictionary = {}
	var ids: Array = repo.cells.keys()
	ids.sort()
	for id: int in ids:
		var cell: Dictionary = repo.cells[id]
		if MapTerrain.is_water(cell):
			continue
		var ring: PackedInt32Array = cell["vertex_ids"]
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var k := Vector2i(mini(a, b), maxi(a, b))
			if seen.has(k):
				continue
			seen[k] = true
			out.append(repo.vertices[a] as Vector2)
			out.append(repo.vertices[b] as Vector2)
	_edges[key] = out
	return out


## A colour taken to a shade level: 0 as it is, then lighter and darker
## by turns, each step `step` further from the colour toward white or
## black — so 1 is a touch lighter, 2 a touch darker, 3 lighter still.
static func shade(color: Color, level: int, step: float) -> Color:
	if level <= 0:
		return color
	@warning_ignore("integer_division")  # 1 and 2 share a step, 3 and 4 the next
	var amount := step * float((level + 1) / 2)
	var toward := Color(1, 1, 1, color.a) if level % 2 == 1 else Color(0, 0, 0, color.a)
	return color.lerp(toward, clampf(amount, 0.0, 0.9))
