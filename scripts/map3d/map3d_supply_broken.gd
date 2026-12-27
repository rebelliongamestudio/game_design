class_name Map3DSupplyBroken
extends RefCounted
## A BROKEN supply line on the 3D map: a FRONT line — its
## town lies ahead of the column (SupplyLines.front_of) — is drawn as a DARK
## DASHED road from its town along the road toward the column, stopping
## `map3d_supply_broken_gap_m` short of the piece where it is drawn, with a
## solid tick across the road where it breaks (`map3d_supply_broken_tick_m`
## each way), so the player sees where the supply fails; a pale halo dashed
## in step under the dashes keeps them read on dark ground. A CUT line is dashed
## red, from its town to where its wagons stop (RoadCut.roads), a longer tick
## (`map3d_supply_cut_tick_m`) on that place; it shows far out too, where the
## regiments are symbols. Never the gold flowing line. Looks:
## lines/supply_broken.tres (the dashes), lines/supply_break.tres (the tick),
## lines/supply_broken_halo.tres (the halo); of a cut one lines/supply_cut*.tres. Driven by Map3DSupplyLines (its
## step and redraw). Never the session.

var ctx: Map3DContext
## The game this part draws (Map3DGameView), given at bind.
var game: Map3DGameView
## The graphics tier the dashed roads are resampled at (Map3DQualityView).
var qual: Map3DQualityView
var lines: Map3DLayerLines
var units: Map3DLayerUnits
## code -> hash(day, its line record): its road below was searched for it.
var _sigs: Dictionary = {}
## code -> the broken line's road in world XZ (town first), searched once a day.
var _roads: Dictionary = {}
## The CUT lines' roads, searched once a day or when one of them moves; `_cut_sig` says for which. The search
## waits for a share of a frame, and the roads known before stand until it is done.
var _cut_roads: Dictionary = {}
var _cut_sig := 0
var __cut_search := FrameWork.new(FrameWork.For.DAY, __cut_step)
var _since := 0.0
var _laid_sig := 0
var _shown_on := true
var _cut_shown_on := true
## Whether the map shows the regiments at all; null for a layer that stands alone.
var _mode: Map3DDisplayMode = null


func bind(p_ctx: Map3DContext, p_game: Map3DGameView, p_lines: Map3DLayerLines, p_units: Map3DLayerUnits,
		p_qual: Map3DQualityView = null, p_mode: Map3DDisplayMode = null) -> void:
	_mode = p_mode
	qual = p_qual if p_qual != null else Map3DQualityView.new(p_ctx.repo)
	ctx = p_ctx
	game = p_game
	lines = p_lines
	units = p_units
	_sigs.clear()
	_roads.clear()
	_cut_roads.clear()
	_cut_sig = 0


## The marks of one broken road (world XZ, town first): the road stopped
## where it last comes within `gap` of its end (where the column is drawn;
## MapGeometry.stop_outside) and the tick across it
## there, `tick` each way — [dashes, tick], either empty when too short.
static func marks(road: PackedVector2Array, gap: float, tick: float) -> Array:
	var dashes := MapGeometry.stop_outside(road, road[road.size() - 1], gap) if road.size() >= 2 else PackedVector2Array()
	return [dashes, MapGeometry.tick_across(dashes, tick)]


## The roads again, every one searched anew, and laid.
func redraw() -> void:
	if ctx == null or lines == null:
		return
	_sigs.clear()
	_roads.clear()
	_cut_sig = 0
	var st := game.state()
	if st != null:
		_refresh(st)
		_cut_sig = _cut_sig_of(st)
		_search_cut(st)
	_lay()
	_lay_cut()


## Per frame: a road searched once a day (or when its record moves), the
## marks laid at once; a piece moving re-lays them at most every
## map3d_supply_follow_s; hiding or showing the regiments, at once.
func step(delta: float) -> void:
	var st := game.state() if ctx != null else null
	if st == null or lines == null:
		return
	_since += delta
	var fresh := _refresh(st)
	var on := units == null or units.shown
	var cut_on := _mode == null or _mode.military
	if cut_on != _cut_shown_on:
		_cut_shown_on = cut_on
		_lay_cut()
	var cut_sig := _cut_sig_of(st)
	if cut_sig != _cut_sig:
		_cut_sig = cut_sig
		FrameShare.soon(ctx.share, __cut_search)
	if fresh or on != _shown_on or (_sig() != _laid_sig and _since >= ctx.repo.bal("map3d_supply_follow_s")):
		_shown_on = on
		_lay()


func _refresh(st: GameState) -> bool:
	var day := st.absolute_day()
	var live := {}
	var changed := false
	for code: String in SupplyLines.drawn_broken(st):
		live[code] = true
		var sig := hash([day, st.supply_lines[code].fingerprint()])
		if _sigs.get(code, 0) == sig:
			continue
		_sigs[code] = sig
		changed = true
		var road := Map3DSupplyLines.road_of(ctx, st, code, qual.line_step())
		if road.size() >= 2:
			_roads[code] = road
		else:
			_roads.erase(code)
	for code: String in _sigs.keys():
		if not live.has(code):
			_sigs.erase(code)
			_roads.erase(code)
			changed = true
	return changed


## What the CUT lines' roads are searched for: the day and each line's record; 0 with none cut.
static func _cut_sig_of(st: GameState) -> int:
	var sig := 0
	for code: String in st.supply_lines:
		if SupplyLines.state_of(st, code) == SupplyLines.CUT:
			sig = hash([sig, st.absolute_day(), code, st.supply_lines[code].fingerprint()])
	return sig


func _search_cut(st: GameState) -> void:
	_cut_roads.clear()
	if _cut_sig == 0:
		return
	var cut := RoadCut.roads(ctx.repo, st)
	for code: String in cut:
		_cut_roads[code] = Map3DSupplyLines.world(ctx, cut[code], qual.line_step()) if cut[code].size() >= 2 else PackedVector2Array()


## The search's one step. While the kernel is part-way through a day nothing is read: the frame after it asks again.
func __cut_step() -> bool:
	var st := game.state()
	if st == null or game.settling():
		_cut_sig = -1
		return true
	_search_cut(st)
	_lay_cut()
	return true


func _lay() -> void:
	_since = 0.0
	var shown: Dictionary = units.shown_positions() if units != null else {}
	var marked: Array = []
	if units == null or units.shown:
		var codes: Array = _roads.keys()
		codes.sort()
		for code: String in codes:
			var road: PackedVector2Array = Map3DSupplyLines.to_piece(ctx, game, code, _roads[code], shown)
			marked.append(marks(road, ctx.repo.bal("map3d_supply_broken_gap_m"), ctx.repo.bal("map3d_supply_broken_tick_m")))
	_laid_sig = _sig()
	var dashes := __pieces(marked, 0)
	lines.set_lines("SupplyBrokenHalo", dashes, Map3DLayerLines.SUPPLY_BROKEN_HALO, Map3DPriority.SUPPLY_LINES)
	lines.set_lines("SupplyBroken", dashes, Map3DLayerLines.SUPPLY_BROKEN, Map3DPriority.SUPPLY_BROKEN)
	lines.set_lines("SupplyBreak", __pieces(marked, 1), Map3DLayerLines.SUPPLY_BREAK, Map3DPriority.SUPPLY_BROKEN)


func _lay_cut() -> void:
	var marked: Array = []
	if _mode == null or _mode.military:
		for road: PackedVector2Array in _cut_roads.values():
			var cut := marks(road, 0.0, ctx.repo.bal("map3d_supply_cut_tick_m"))
			# the dashes are counted in screen px from a line's first point and stretch far from it: from the cut
			var from_cut: PackedVector2Array = cut[0].duplicate()
			from_cut.reverse()
			marked.append([from_cut, cut[1]])
	var dashes := __pieces(marked, 0)
	lines.set_lines("SupplyCutHalo", dashes, Map3DLayerLines.SUPPLY_CUT_HALO, Map3DPriority.SUPPLY_LINES)
	lines.set_lines("SupplyCut", dashes, Map3DLayerLines.SUPPLY_CUT, Map3DPriority.SUPPLY_BROKEN)
	lines.set_lines("SupplyCutTick", __pieces(marked, 1), Map3DLayerLines.SUPPLY_CUT_TICK, Map3DPriority.SUPPLY_BROKEN)


## The dashes (`which` 0) or the ticks (1) of `marked`, without the empty ones.
static func __pieces(marked: Array, which: int) -> Array:
	return marked.map(func(m: Array) -> PackedVector2Array: return m[which]).filter(
		func(line: PackedVector2Array) -> bool: return line.size() >= 2)


## Where the pieces with a broken line are drawn.
func _sig() -> int:
	var shown: Dictionary = units.shown_positions() if units != null else {}
	var at: Array = []
	for code: String in _roads:
		at.append(shown.get(code, Vector2.ZERO))
	return hash(at)
