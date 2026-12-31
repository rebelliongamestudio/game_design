class_name Map3DTables
extends RefCounted
## The tables the 3D map alone draws by. As LookTables: read once, on first use, the same for every
## campaign and never written in play. A test that changes a value calls `forget` after it.

## By burg group: the marker of its settlements (Map3DView).
var settlements: Dictionary[String, SettlementDot] = {}
## By kind (dirt, brick).
var aprons: Dictionary[String, HouseApron] = {}
## By building type, and `default` (Map3DTownFires).
var fire_room: Dictionary[String, FireRoom] = {}
## By terrain texture id.
var ground_kinds: Dictionary[int, GroundKind] = {}
## Nearest first.
var sward: Array[SwardLevel] = []
## By type (house_kind).
var houses: Dictionary[String, HouseKind] = {}
## situation -> Array[FigureClip] (Map3DAnimator.pick).
var animation: Dictionary[String, Array] = {}
## How the men of a unit on guard stand in its ranks (guard_place).
var guard_ranks: Array[GuardPlace] = []
## By arm (Map3DLocomotionPolicy).
var arm_gaits: Dictionary[String, ArmGait] = {}
## In the table's order (Map3DLayerTrees).
var tree_species: Array[TreeSpecies] = []
## data/screens/map3d/map3d_bake.csv as key -> number: the 3D build's own tuning (its colours are
## the bake's alone). The bake
## (tools/map3d/bake_world.py) reads this file; the runtime reads
## it too for the settlements' house clusters, so the two can never disagree
## about where a cluster ends.
var bake: Dictionary[String, float] = {}

static var __all: Map3DTables = null


## Read whole before anybody is handed them. The first to ask reads and keeps them, with no lock, so that is
## the main thread: before it sends out a background thread (FrameLabour) that asks for them, it asks itself.
static func all() -> Map3DTables:
	if __all == null:
		assert(OS.get_thread_caller_id() == OS.get_main_thread_id(), "the tables are first asked for on another thread")
		var made := Map3DTables.new()
		var whole := made.__read()
		assert(whole, DataRepository.last_error)
		__all = made
	return __all


## Reads them again on the next use.
static func forget() -> void:
	__all = null


## A type of building, a blank one for a type the table lacks.
func house_kind(type: String) -> HouseKind:
	var kind: HouseKind = houses.get(type)
	return kind if kind != null else HouseKind.new()


## How the man at the `side` end of `rank` stands on guard; one behind the last rank of the table as those in it.
func guard_place(rank: int, side: String) -> GuardPlace:
	var out := GuardPlace.new()
	for place in guard_ranks:
		if place.side == side and place.rank <= rank and place.rank >= out.rank:
			out = place
	return out


## The ranks a unit needs to stand on guard: those the table has.
func guard_deep() -> int:
	return guard_ranks.reduce(func(most: int, place: GuardPlace) -> int: return maxi(most, place.rank + 1), 0)


func __read() -> bool:
	return __lines("map3d_settlements", func(line: CsvLine) -> void:
			var dot := SettlementDot.of(line)
			settlements[dot.group] = dot) \
		and __lines("map3d_aprons", func(line: CsvLine) -> void:
			var apron := HouseApron.of(line)
			aprons[apron.kind] = apron) \
		and __lines("map3d_fire_room", func(line: CsvLine) -> void:
			var room := FireRoom.of(line)
			fire_room[room.type] = room) \
		and __lines("map3d_ground_kinds", func(line: CsvLine) -> void:
			var ground := GroundKind.of(line)
			ground_kinds[ground.id] = ground) \
		and __lines("map3d_sward", func(line: CsvLine) -> void:
			sward.append(SwardLevel.of(line))) \
		and __lines("map3d_houses", func(line: CsvLine) -> void:
			var house := HouseKind.of(line)
			houses[house.type] = house) \
		and __lines("map3d_animation", func(line: CsvLine) -> void:
			var clip := FigureClip.of(line)
			var of_situation: Array[FigureClip] = []
			(animation.get_or_add(clip.situation, of_situation) as Array).append(clip)) \
		and __lines("guard_ranks", func(line: CsvLine) -> void:
			guard_ranks.append(GuardPlace.of(line))) \
		and __lines("unit_locomotion", func(line: CsvLine) -> void:
			var gait := ArmGait.of(line)
			arm_gaits[gait.arm] = gait) \
		and __lines("map3d_tree_species", func(line: CsvLine) -> void:
			tree_species.append(TreeSpecies.of(line))) \
		and __lines("map3d_bake", func(line: CsvLine) -> void:
			if line.text("value").is_valid_float():
				bake[line.text("key")] = line.number("value"))


static func __lines(table: String, build: Callable) -> bool:
	return DataCsv.read_lines(DataCsv.table_path("res://data", table), build)
