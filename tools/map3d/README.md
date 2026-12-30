# The 3D map's pipeline

How the campaign map's ground, woods, towns and buildings are built from a map pack, and how the result is measured. The map is Terrain3D (`addons/terrain_3d/`, committed) at 50 m of world per pixel of the pack; the build is committed, so a pull runs the game. What the game draws from it, and how those parts reach each other, is in `docs/architecture/MAP3D.md`; how it should look, in `docs/design/ART_DIRECTION.md`.

| Section | Open it for |
|---|---|
| [Rebuild a pack](#rebuild-a-pack) | the one command, its steps, when it is needed |
| [Where things live](#where-things-live) | what each file of the build is, and which are committed |
| [How a country is laid out](#how-a-country-is-laid-out) | land, water, fields, streets, castles, quays, farms, mills, things |
| [Woods and ground pictures](#woods-and-ground-pictures) | trees, sky occlusion, the ground's textures |
| [House meshes](#house-meshes) | which script builds a building; adding or replacing one |
| [The manifest](#the-manifest) | how the game tells a good build from a stale one |
| [Baked layers](#baked-layers) | rivers, roads, trails and bridges |
| [Known traps](#known-traps) | Terrain3D and Godot |
| [Measuring](#measuring) | the bench, and shots of the built world |

## Rebuild a pack

```bash
tools/map3d/build_pack.sh [--map ID]
```

Without `--map` it is the pack whose `is_default` is 1 in `data/world/maps.csv`; every tool here has the same default. It stops at the first failure. The Python stages need the packages of `tools/requirements-tests.txt`.

| Step | Does |
|---|---|
| `export_manor_land.gd` | each manor's first chief good, as the game's own `ManorFocus` decides it, for the fields; without it every manor grows kitchen gardens |
| `bake_world.py` | heights, water, fields, and everything that stands on the ground ("How a country is laid out"). It lays towns in `--jobs` processes, as many as there are cores; the result is byte for byte the same for any number |
| `bake_march_grid.py` | how steep the ground is where a column would walk: `geography/march_grid.png` of the pack, which the kernel reads |
| `bake_trees.py` | the woods |
| `bake_relief_ao.py` | how much of the sky each patch of ground sees |
| `build_world.gd` | the Terrain3D scene and its data, without the editor; ends with the manifest |
| `bake_layers.gd` | the meshes of rivers, roads, trails and bridges |
| `tools/map_import/routes_ashore.gd --settled` | no road or trail lies over the sea or along in a river as this bake draws it. A course it had to move changes `routes.csv`, an input of the bake, so the command fails and is run again; one that cannot be led round fails it too, and is named |

- **Only one machine bakes the world**, the one that made the committed bake (an Apple processor). Another processor ends some of the sums in other last digits, and that lays about one settlement in five anew (measured in #1220).
- **When.** Each stage records what it was made from in `bake/inputs.json`. `python3 tools/map3d/bake_inputs.py`, which CI runs, names every stage whose inputs have changed since; comments, docstrings and `notes` do not count.
- **The numbers** are `data/screens/map3d/map3d_bake.csv` (each row says what it does) and the other `map3d_*.csv` there. The ridges, the mix of biomes and the far colours are still constants in `bake_world.py`; the ground's material and its tiles are `SHADER_PARAMS` and `TEXTURES` in `build_terrain.gd`.
- **Only the ground's material changed?** `build_world.gd -- --material-only` lays it and the tiles on the committed scene again, without the raw inputs. A save from script mode drops the `uid=` lines of `terrain_assets.tres`: restore them from git.
- **From nothing.** The packed ground textures are committed and shared by every pack. To make them again, "Woods and ground pictures".

## Where things live

| Path | What | In git |
|---|---|---|
| `assets/3D/terrain/<map>/bake/` | what the Python stages write: heights, fields, woods, houses, streets, walls, quays, previews | yes, but for `height.r32`, `control.r32` and `color.rgba8`, which `build_world.gd` reads once |
| `assets/3D/terrain/<map>/` | `terrain/` and `terrain_assets.tres` (Terrain3D's regions and tiles), `rivers.json`, `layers/`, `manifest.json` | yes |
| `scenes/map3d/worlds/<map>.tscn` | the world scene: ground only. Sun, sky and sea belong to `scenes/map3d/world_map_3d.tscn` | yes |
| `assets/3D/terrain/textures/`, `textures_preview/` | the packed ground textures; small copies for the editor (`make_previews.gd`) | yes |
| `assets/3D/buildings/` | one folder a building, and `houses.json` with each one's measured size | yes |
| `assets/3D/model_wip/sources/terrain/` | the sources: Poly Haven and ambientCG sets (CC0), and `aerial/`, the pictures of the ground from the air | only `aerial/` |

- A pack may keep its data elsewhere: `map3d_dir` in `data/world/maps.csv`, empty for the path above. The game asks `DataRepository.map3d_dir`, the Godot tools `DataRepository.map3d_dir_of`, the Python tools `packs.map3d_dir`. The world scene and the shared textures do not move with it.
- In `bake/`, `houses.csv` has one row for each building, wall and ship: its place in world metres, its yaw, its settlement and its tints. `town_walls.csv` has the wall each open settlement would have, in the same columns: the map draws it when the crown walls the town. `streets.csv` and `quays.csv` hold each place's streets and stone quays. `fields.png`, `field_edges.png` and `field_marks.png` hold the fields' colour and strips, how far the edge is, and which field it is.
- `houses.csv` holds the lone farms and mills too, under codes of their own (`manor_<cell>`, `mill_…`). `Map3DContext.houses()` gives the settlements and `farms()` the others; a tool or test that reads the file by settlement skips those (`Map3DHouses.is_lone`).

## How a country is laid out

`bake_world.py` calls the modules below, in this order but for the mills. Each module's docstring gives its rules, and each has a test beside it (`test_*.py`). All of it is look only: the kernel's heights stay the cells'.

**One rule holds for all: what stands where is asked of one map**, `taken_ground.py`, which holds the roads and trails as they are drawn, the rivers and every building, at exact distances and never read off the terrain's 20 m vertices. A new thing that the bake stands on the ground asks it too.

1. **The land** (`landform.py`, and `terrace` in `bake_world.py`). Heights come from the pack's `cells.csv`, not from `world_relief.png`, which only gives the open sea. The low ground keeps a share of its height, so plains are gentle; each river lays a valley whose sides steepen until they meet the hill; running water carves the hills; high ground is folded into terraces. Low ground stands over the water beside it.
2. **The water's edge** (`shore_heights`) is where the ground's triangles cross the water's plane, so it is smooth only where the ground leaves the water gently on both sides. Whatever fills ground near water keeps that strand, or the edge shows the grid in saw teeth.
3. **Settlements** (`bake_streets.py`, with `bake_houses.py` for types, terraces, walls and harbours). The ground is eased into a shelf. Then, in order: the drawn roads that pass become the main streets, and where none does, one street runs along the slope; the market lies beside them, with the church on its far side and the halls where the town has the people for them; a capital's palace takes high ground near the edge; side streets and back lanes make the blocks; the houses stand along them from the middle outward; the wall is drawn round them; a few houses line the roads outside the gates. A street too steep bends along the slope, or ends. Which type stands where is `map3d_quarters.csv`; how many follows the kind of place and its people.
4. **Castles and belfries** (`bake_castles.py`). A settlement with `citadel` in `burgs.csv` has a keep on the highest free ground at its edge, a barracks and a stable across a court, and a wall of its own where the place has none. A port on a cliff has castle and harbour in one. A city has a belfry by its market.
5. **The minster** stands in place of the church in the capital of the player's realm and in the greatest city that is no capital (`bake_streets.minsters`).
6. **Quays** (`bake_quays.py`). A town's bank becomes a quay wherever a building stands behind it with no town wall between. Only a laid town tells where that is, so the towns are laid once, the ground behind their quays is brought to the walk's height, and those towns are laid again on it. The ground behind a walk may lie lower than the walk, never on it. Where the water stands higher than the bank there is no quay, and the bake says so.
7. **Works that stand by themselves** (`bake_works.py`): the ports' cranes and the watermills, laid with the settlements, so that the fields keep off them; and the windmills, laid after the farmsteads and the fields they stand by.
8. **Fields** (`sow_patchwork`): strips round every settlement, as far as its chief good reaches, laid manor by manor, by the crops of `map3d_fields.csv`; and a slight shade for every manor.
9. **Farmsteads** (`bake_farmsteads.py`): one on each manor that has no settlement.
10. **What furnishes a place** (`bake_things.py`), last of all, each place by a seed of its own so that nothing laid before it moves: crosses, wells, stalls and goods, smithies, walled gardens, a province's manor house, stables, a shipyard, haystacks, carts and woodpiles. The small ones follow the ground and stand only where it is nearly level.
11. **The wall an open settlement would have** (`bake_walls.py`), planned round what stands and moving nothing.

`bake_farmsteads.py` and `bake_works.py` can be run by themselves on the committed bake: they say how many found a place, and write the rows only where `--to` asks. A type with no row in `map3d_houses.csv` is not placed.

## Woods and ground pictures

- **Woods** (`bake_trees.py`). Clumps of trees stand on a seeded blue-noise set, kept by how wooded their biome is (`map3d_trees.csv`), gathered into woods with an edge and opened by glades; never in water, on a field, a road, a river bank, a settlement or a cliff, nor above the tree line. A clump's species follows the ground under it (`map3d_tree_species.csv`), and what it draws at random comes from its own place, so a clump lost in one spot changes no other. It reads `height_war.r16`, which is committed, so it plants the same wood on any checkout. It writes `trees.bin` and `woods.png`; the ground's own canopy tint carries the wood where the trees are hidden.
- **Crowns** (`build_tree_atlas.py`) are cut from pictures of single trees (`map3d_tree_crowns.csv`) into the atlas the photo cards wear.
- **Sky occlusion** (`bake_relief_ao.py`) darkens valley floors and the feet of terraces. It has no direction, so it never contradicts the turning sun. `ground_look.tres`, `relief_ao`, sets how strongly.
- **Ground textures** are pairs, `<key>_alb_ht.png` (colour and height) and `<key>_nrm_rgh.png` (normal and roughness), all of one size and one import format, because Terrain3D puts them in one array: a new layer's `.import` copies the others' `[params]`.
  - Pictures of the ground from the air: `pack_aerial.py` makes one seamless and writes the pair with its `.import`. The sources, their prompts and the command for each are in `assets/3D/model_wip/sources/terrain/aerial/README.md`.
  - Poly Haven sets, and the stone of roads and bridges: `Blender -b --factory-startup --python tools/map3d/pack_textures.py [-- <key>]`, from `SETS` there. A set's maps may be EXR, PNG or JPEG, laid out as Poly Haven's `.blend` download leaves them.
  - Stones and clods on bare earth: `make_ground_lumps.py`.

## House meshes

One `.glb` for each type in `data/screens/map3d/map3d_houses.csv`. They are not part of `build_pack.sh`, but the bake places houses by their measured size, so a new size needs a new bake.

### How the shipped meshes are made

By hand, each by a script, with one mason: `palaces/build_palaces.py` and what the others share of it, `palaces/hand_house.py`. No Blender. Each script's docstring describes its building. How a building is judged, and what may come from Tripo instead, is in `docs/art_team/建筑模型验收标准.md`; the reference pictures are drawn by `gen_house_refs.py` from `assets/imagegen/house_ref_prompts.csv`.

| Script | Builds |
| --- | --- |
| `palaces/build_palaces.py` | the palaces |
| `churches/build_churches.py`, `build_minster.py` | the churches; the minster, of their pieces |
| `castle/` | the two keeps, the barracks, the belfry |
| `town_hall/`, `market_hall/`, `manor_house/`, `cottages/`, `shop/`, `row_house/`, `galleried_inn/`, `merchant_d/`, `stable/` | what their names say; the cottages' script makes the byre too |
| `harbour_crane/`, `watermill/`, `windmill/` | the crane and the mills |
| `street/` | smithy, fountain, walled garden, well, stalls, market cross, barrels, sacks, crates, handcart |
| `farm_things/` | haystack, hay cart, woodpile |
| `ships/`, `piers/`, `shipyard/` | the ships, the piers with the rock under two of them, the shipwright's yard |
| `build_town_houses.py` | the other town and farm buildings, from Tommy's own models (the archives are not in the repo) |
| `tripo_houses/` | the dovecote, inside Blender ([its README](tripo_houses/README.md)) |

- **Levels of detail.** A file holds its building four times, as surfaces of one mesh, so Blender shows all four at once; `house_lods_import.gd` folds them together when Godot imports it. The palaces alone have one level, and Godot makes the others.
- **Surfaces** are named for what they do: `roof`, `wall`, `window`, `dressed` and `trim` (dressed stone, or a part with a material of its own), `wheel` (it turns), `cloth` (a sail). `house_lods_import.gd` lists them.
- **After replacing a `.glb`**, run `Godot --headless --path . --import`, or the game keeps drawing the old one. Its scene keeps its materials as long as the surfaces keep their order.
- **A new type** needs its row in `map3d_houses.csv`, and in `map3d_quarters.csv` where a plot may take it; its `.glb.import` with `meshes/force_disable_compression=true` (each surface is otherwise rounded against its own box, and a seam between two opens) and the import script; a scene in `scenes/models/buildings/` that inherits the `.glb`, a `house_surface` material a surface; and an entry in `house_models.tres`. `test_map3d_house_scenes.gd` fails until it has them.
- **Tools.** `check_house_models.py` measures a model against the acceptance standard, by hand and not in CI. `census_house_meshes.py` reports holes and flipped faces. `scale_houses.py` scales a built mesh to the table's `footprint_m` and writes the measured sizes back.

## The manifest

`build_world.gd` writes `manifest.json` once the scene has saved: the format's version, the root's metadata and the time. `Map3DWorldLoader.status` reads it before the view loads anything, and the view says why there is no map and what to run:

| State | When | The view |
|---|---|---|
| `ok` | the version is the game's, and the metadata matches the scene's root | loads |
| `legacy` | no manifest, as in every test fixture | loads, and warns once |
| `missing` | no world scene | "has not been built", and the command |
| `stale` | another version, or metadata that is not the scene's | "built by an older pipeline", and the command |
| `bad` | a manifest that is no JSON object, a root without `map3d_world`, a scene that will not open | "damaged", and the command |

An input the map can do without (rivers, fields, trees, a texture of the roads) warns once when it is missing, and the map draws without it.

## Baked layers

Rivers, roads, trails and bridges never move, so `bake_layers.gd` saves their meshes, one set for each distinct pair of `road_step_mul` and `river_step_mul` in `data/screens/ui/graphics_quality.csv`.

- `layers/manifest.json` keeps the key each set was baked under: the balance rows the shapes depend on (`Map3DLayerBake.KEYS`), `rivers.json`, the pack's `routes.csv` and the world's manifest. After a change to any of them run `bake_layers.gd` again, or the whole `build_pack.sh`.
- The view uses a set only when it is whole and its key matches. Otherwise it warns once and builds the layers as it loads, so a stale bake is never drawn, only slower to open.
- **The key cannot see code.** A change to a script listed at `Map3DLayerBake.FORMAT` that can move a vertex raises `FORMAT`, and the layers are baked again.
- Materials are not baked: colours, widths and the shaders' numbers are read at load.

## Known traps

- `Terrain3DData` exists only inside the tree ("Data not initialized").
- `import_images` cuts from the corner of a region: pad to whole regions.
- `world_background` FLAT or NOISE repeats the map to the horizon: use NONE.
- A new `Terrain3DMaterial` saves empty shader parameters, and the ground is then flat grey: `build_terrain.gd` sets every one.
- Terrain3D's `mipmap_bias` multiplies the derivatives: 1.0 is neutral, less is sharper.
- Without a window, a MultiMesh is saved without its transforms: what stands in numbers is placed at run time, not saved in the scene.
- The editor's camera needs `editors/3d/default_z_far` of about 400000 at this scale.
- A shader that names `ALPHA_SCISSOR_THRESHOLD` anywhere puts the whole material into that pipeline: a shadow-only variant stands in a file of its own (`cloud_shadow.gdshader`).

## Measuring

- **The bench** drives the real game and prints the frame time at each zoom; it fails when a row is over its tier's `bench_budget_ms`. Every option, and what it does and does not measure, is in the header of `bench.gd`.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . res://scenes/tools/map3d/bench.tscn -- --size 3024x1964 --quality high
```

- **Which run to choose.** `--pan` for what is paid when the camera moves, `--zoom` for hitches between levels of detail, `--speeds 1,4,4,1` for play at each speed, `--days N` for the stops of play, `--load S` for what the game takes of the processor, `--switch <layer>` for the price of one layer. Compare a change with `main` on the same machine, one right after the other.
- **On a Mac** the GPU's columns read 0, and the window sometimes opens smaller than asked: read the bench's `window` line first.
- `--out` goes under `tools/map3d/baselines/` or to a scratch path. Godot takes a CSV anywhere else in the project for a translation and litters the folder.
- **Not yet measured**: any PC with an integrated GPU, which the `low` tier is for. One run there is needed before the game ships.
- **A shot of the built ground alone**: `Godot --path . -s tools/map3d/shoot.gd -- --camera CameraMid --out /tmp/x.png`. A shot of the map as the player sees it: `scenes/tools/snapshot_screen.tscn` with `--screen root --zoom3d <m>`.
