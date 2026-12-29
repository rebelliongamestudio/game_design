extends GutTest
## Every `static var` under scripts/ is listed here with the reason it may be
## process-wide (docs/architecture/KERNEL_INTERNALS.md §4, "Static state"). What
## depends on a campaign's state is never one: it lives on the state
## (StateCache), and a screen's state on the session or its screen. A new
## `static var` fails until it is added to the one list its reason fits; a
## listed one that is gone fails too, so the lists stay true.

const SourceCode := preload("res://tests/source_code.gd")
const StaticLambdas := preload("res://tests/static_lambdas.gd")

## Derived only from the repository or the map pack, and keyed by it (or by the
## repository's derived_generation): right for every state.
const DATA := [
	"common/art/game_art.gd:_tables",
	"common/art/house_arms.gd:_seats", "common/art/house_arms.gd:_textures",
	"common/art/house_arms.gd:_borrowed", "common/art/house_arms.gd:__generation",
	"common/art/manor_palette.gd:_edges", "common/art/manor_palette.gd:__generation",
	"common/words/words.gd:__stories",
	"common/art/map_palette.gd:_color_cache", "common/art/map_palette.gd:__generation",
	"common/art/terrain_paint.gd:_mesh_cache", "common/art/terrain_paint.gd:__generation",
	"kernel/base/data_csv.gd:_index_cache", "kernel/base/data_repository.gd:derived_generation",
	"map3d/ground/map3d_layer_trees.gd:_kept_key", "map3d/ground/map3d_layer_trees.gd:_kept",
	"map3d/base/map3d_preview.gd:_repos", "map3d/base/map3d_preview.gd:_worlds",
	"map3d/base/map3d_preview.gd:_authored_tex",
	"map3d/lines/map3d_supply_road.gd:_index",
	"map3d/base/map3d_world_loader.gd:_packed",
	"common/theme/ui_palette.gd:__look",
	"common/look/look_tables.gd:__all", "common/look/look_tables.gd:numbers", "map3d/base/map3d_tables.gd:__all",
	"war_room/war_bake.gd:_opened",
	"war_room/war_pictures.gd:_pictures", "war_room/war_pictures.gd:__generation",
]

## Loaded resources and memos of pure functions of constants: scenes, materials,
## textures, decoded animation plans, solved turns, the loaded world lent to
## the view, the files the boot asked for.
const ASSETS := [
	"map3d/base/map3d_asset_cache.gd:_scenes", "map3d/base/map3d_asset_cache.gd:_models",
	"map3d/base/map3d_asset_cache.gd:_houses_key", "map3d/base/map3d_asset_cache.gd:_houses_ground",
	"map3d/base/map3d_asset_cache.gd:_houses", "map3d/base/map3d_asset_cache.gd:_farms",
	"map3d/base/map3d_asset_cache.gd:_streets_key", "map3d/base/map3d_asset_cache.gd:_streets",
	"map3d/base/map3d_asset_cache.gd:_quays_key", "map3d/base/map3d_asset_cache.gd:_quays",
	"map3d/base/map3d_asset_cache.gd:_walls",
	"map3d/base/map3d_asset_cache.gd:_clear_ground", "map3d/base/map3d_asset_cache.gd:_clear_ground_of",
	"map3d/units/map3d_commander_figure.gd:_cloths", "map3d/units/map3d_commander_figure.gd:_dyed",
	"kernel/base/state_record.gd:__declarations",
	"kernel/base/state_record.gd:__plans",
	"common/draw/map3d_declutter.gd:_spirals", "common/draw/map3d_declutter.gd:_grids",
	"map3d/duel/map3d_duel.gd:_spacings",
	"map3d/figures/map3d_figure_front.gd:_fronts",
	"map3d/figures/map3d_foot_pivot.gd:_plans",
	"map3d/figures/map3d_locomotion_policy.gd:_cache",
	"map3d/town/map3d_national_flag.gd:_cloth_materials", "map3d/town/map3d_national_flag.gd:__plain",
	"map3d/figures/map3d_horse_pivot.gd:_plans",
	"map3d/units/map3d_unit_dress.gd:_dyed",
	"map3d/units/map3d_unit_turn.gd:solved",
	"map3d/base/map3d_world_cache.gd:_path", "map3d/base/map3d_world_cache.gd:_world",
	"map3d/base/map3d_world_cache.gd:_lent",
	"ui/audience_backdrop.gd:_vignette", "ui/audience_backdrop.gd:_glow",
	"app/boot_loads.gd:_lanes", "app/boot_loads.gd:_held", "app/boot_loads.gd:_world",
	"common/draw/manor_badges.gd:_textures",
	"common/draw/resource_icon_set.gd:_shared",
	"common/theme/ui_palette.gd:art_cache", "common/theme/ui_palette.gd:_art_lru",
	"common/theme/ui_palette.gd:_art_bytes", "common/theme/ui_palette.gd:_art_total",
]

## Process settings and test seams: how this run is configured, not a campaign (the sky's hour is
## a look, kept from one screen's map to the next).
const SWITCHES := [
	"kernel/base/dev_mode.gd:on",
	"kernel/kernel.gd:check_writes", "kernel/base/state_record.gd:on_shared_write",
	"kernel/month/tick_engine.gd:on_waiting_day",
	"kernel/base/news_bus.gd:on_fault", "kernel/base/news_bus.gd:__table",   # who hears of what: classes, the same for every reign
	"common/settings/map3d_quality.gd:forced",
	"map3d/map3d_view.gd:world_override", "map3d/weather/map3d_daylight.gd:_hour", "map3d/weather/map3d_daylight.gd:__lamps",
	"map3d/town/map3d_fire_shadows.gd:on", "map3d/weather/map3d_daylight.gd:mode", "map3d/weather/map3d_daylight.gd:__held",
	"common/settings/frame_cap.gd:forced",
	"ui/game_shell.gd:stepwise_overlays",
	"common/settings/game_settings.gd:path",
	"war_room/war_explode.gd:overrides",
]

## Counters and warn-once flags: read by tests, benches and the log, never by
## the simulation.
const INSTRUMENTS := [
	"common/draw/draw_text.gd:heard", "common/draw/draw_text.gd:listening", "common/draw/draw_text.gd:places",
	"kernel/base/map_coords.gd:_warned",
	"kernel/realm/realm_economy.gd:compute_count",
	"map3d/units/map3d_unit_turn.gd:spent",
	"map3d/base/map3d_world_loader.gd:_warned",
]

## The last error of a static loader, read right after the call that set it.
const ERRORS := [
	"kernel/month/campaign_factory.gd:last_error",
	"kernel/base/data_repository.gd:last_error",
	"kernel/base/save_load.gd:last_error",
]

## Scoped to one call that empties it at both ends: one Ledger.galaxy's memo.
const SCOPED := [
	"kernel/pages/ledger_resolvers.gd:_memo", "kernel/pages/ledger_resolvers.gd:_memo_on",
]

func test_every_static_var_is_listed_with_its_reason() -> void:
	var listed := _listed()
	var found := _found()
	var unlisted: Array = found.filter(func(k: String) -> bool: return not listed.has(k))
	assert_eq(unlisted, [], "a static var with no reason: state-derived data goes on the state "
		+ "(StateCache), a screen's on the session; else list it (KERNEL_INTERNALS.md §4)")
	var gone: Array = listed.keys().filter(func(k: String) -> bool: return not found.has(k))
	assert_eq(gone, [], "listed but no longer in the code: take it off the list")


func test_each_is_listed_once() -> void:
	var seen := {}
	var twice: Array = []
	for list: Array in [DATA, ASSETS, SWITCHES, INSTRUMENTS, ERRORS, SCOPED]:
		for k: String in list:
			if seen.has(k):
				twice.append(k)
			seen[k] = true
	assert_eq(twice, [])


## What tests/post_run.gd fails a run by: a lambda is found wherever a static keeps it, and a method is none.
func test_a_lambda_is_found_wherever_it_is_kept() -> void:
	var held := __Holder.new()
	held.plain = held.answer
	held.inner = [{"deep": __Holder.new()}]
	var out: Array[String] = []
	StaticLambdas.look(held, "it", {}, out)
	assert_eq(out, [] as Array[String], "a method of an object is no lambda")
	held.plain = held.more.bind(3)
	(held.inner[0]["deep"] as __Holder).plain = Callable(load("res://tests/static_lambdas.gd"), "is_lambda").bind(Callable())
	StaticLambdas.look(held, "it", {}, out)
	assert_eq(out, [] as Array[String], "nor with arguments bound to it, nor a script's own")
	(held.inner[0]["deep"] as __Holder).plain = func() -> int: return 1
	StaticLambdas.look(held, "it", {}, out)
	assert_eq(out, ["it.inner[0][deep].plain"] as Array[String])
	held.inner[0]["deep"].inner = [held]   # it holds what holds it
	out.clear()
	StaticLambdas.look(held, "it", {}, out)
	assert_eq(out.size(), 1)
	held.inner = [(func(by: int) -> int: return by).bind(2)]
	out.clear()
	StaticLambdas.look(held, "it", {}, out)
	assert_eq(out, ["it.inner[0]"] as Array[String], "a lambda with arguments bound to it is one")


class __Holder:
	var plain: Callable
	var inner: Array = []
	var count := 0
	func answer() -> int: return count
	func more(by: int) -> int: return count + by


func _listed() -> Dictionary:
	var out := {}
	for list: Array in [DATA, ASSETS, SWITCHES, INSTRUMENTS, ERRORS, SCOPED]:
		for k: String in list:
			out[k] = true
	return out


## "folder/file.gd:name" for every `static var` under scripts/.
func _found() -> Array:
	var out: Array = []
	var re := RegEx.create_from_string("(?m)^static var (\\w+)")
	for path in _scripts_under("res://scripts"):
		for m in re.search_all(SourceCode.of(path)):
			out.append("%s:%s" % [path.trim_prefix("res://scripts/"), m.get_string(1)])
	return out


static func _scripts_under(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		out.append_array(_scripts_under(dir + "/" + sub))
	return out
