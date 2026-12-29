# assets/imagegen: the 2D art pipeline

How a 2D picture of the game is made and installed. Two local models make them all, Z-Image and Qwen, through ComfyUI. Everything is rendered into `out/`, which is git-ignored; nothing reaches the game until an installer copies it into `assets/`.

| Section | Open it for |
|---|---|
| [Before a batch](#before-a-batch) | what to ask first, and which style and sheet a kind of picture uses |
| [Commands](#commands) | drawing, editing, cutting out |
| [Models and machines](#models-and-machines) | which preset, on which machine, and what is not allowed |
| [Files](#files) | what each file here is |
| [Install](#install) | from a render to a file of the game |
| [People](#people) | portraits, the reviewed layers, the talk poses |
| [Painted event art](#painted-event-art) | the pictures of events |
| [Arms](#arms) | the coats of arms |
| [Checks](#checks) | what to look at after a batch |

What a picture should look like is in `docs/design/ART_DIRECTION.md`. The words of each picture are in the prompt library, `docs/references/art_prompt_library.md`, and in the sheets here.

## Before a batch

- **No picture is queued unasked.** Two or three options are shown side by side and a choice is asked for. One seed is only the first try: a pick is made among several.
- **No prompt is typed by hand.** Each is a style core, the subject and a canvas fragment, joined by `generate.py`. `--dry-run` prints it and queues nothing.
- **The style goes with the kind of picture**, and a style core brings its own negative list where one of the same name exists (`--negative-file` overrides):

| Kind | Entries | Style core (`STYLE_CORE_<name>.txt`) |
|---|---|---|
| people | `K-` in the library | `commanders_fp2` |
| events | `event_painted_prompts.csv` | `event_painted…`, `event_history`, `event_rough…` ("Painted event art") |
| estates, armies, couriers; building, goods and learning icons | `B-`, `H-`, `G-`, `I-` in the library | none named: the colour-pencil `STYLE_CORE.txt` |
| later interface icons | `icons_round3_prompts.csv` | `ui_object`; `ui_object_weather` for the weather |
| the war table's leather, vellum and cloth | `ui_material_prompts.csv` | `ui_material` |
| arms | `arms_prompts.csv` | `arms_matte` |
| ground from the air; of a town, seen from four metres up | `terrain_aerial_prompts.csv`, `ground_v2_prompts.csv`; `town_ground_prompts.csv` | `aerial_ground`, `aerial_ground_v2`; `town_ground` |
| the game's icon; a thing lying on a table | `app_icon_prompts.csv`; `table_prop_prompts.csv` | `app_icon`; `table_prop` |
| tree crowns | `tree_crown_prompts.csv` | `aerial_tree` |
| the war room's glyphs and wooden pieces | `war_tool_prompts.csv`, `war_piece_prompts.csv` | `war_tool`, `war_piece` |
| the ledger's stars and links | `ledger_art_prompts.csv` | `ledger` |
| pictures to model from (houses, palaces, ships, rooms, riders) | the `*_ref_prompts.csv`, `room_*`, `cavalry_v2_`, `courier_*` sheets | in the script that reads the sheet, or `photoreal_building`, `room_concept`, `room_prop` |

## Commands

`generate.py --help` lists every option.

```bash
python3 assets/imagegen/generate.py --ids K-01,B-01 --dry-run                     # print the prompts
python3 assets/imagegen/generate.py --ids K-03 --canvas C-FIGURE --style-file STYLE_CORE_commanders_fp2.txt --variants 4
python3 assets/imagegen/generate.py --prompts-file arms_prompts.csv --style-file STYLE_CORE_arms_matte.txt --res 640
python3 assets/imagegen/generate.py --images a.png,b.png --instruction "the cloak of image 1 becomes the green of image 2"
python3 assets/imagegen/post.py --tier icon assets/imagegen/out/icons/I-40_*.png  # cut out
python3 assets/imagegen/install_map_art.py ui                                     # into the game
```

- The seed is `--seed` plus the number of the variant, so a rerun reproduces. Keep the seed when making variants of one expression.
- `E-` and `P-` rows of the library are pieces of a prompt (an expression, a pose), added with `--expression` and `--pose`; they are not pictures of their own.
- **Editing** changes a picture instead of drawing one: `--images` takes one to three PNGs, the first edited, the others references (a costume, a face, a material), and `--instruction` says what changes. With `--ids` the row's prompt follows the instruction and its canvas sets the size; without, the output keeps the first picture's aspect at about one megapixel and lands in `out/edits/`. It is used for a character's other views and poses, a local fix that keeps the pick, and variants of one picture.
- **Never pipe `generate.py`'s output** (`| head`, `| tail`): the broken pipe kills it before it downloads, and the exit code is lost. Write to a file and count: `python3 generate.py … > run.log 2>&1; grep -c saved run.log`.
- **`--build-csv` rebuilds `prompts.csv` from the library**, and writes nothing else.

## Models and machines

The presets, with their weights, steps and CFG, are `MODEL_PRESETS` in `generate.py`.

| `--model` | Where | For |
|---|---|---|
| `qwen2512desk4` (the default) | Windows desktop, 4 steps | drawing |
| `qwenedit_desk` (the default with `--images`) | Windows desktop, 4 steps | editing |
| `qwen2512deskfull`, `qwenedit_deskfull` | Windows desktop, full quality | the painted event art; a last render of a pick |
| `qwen2512desk` | Windows desktop, 2 steps | the fastest; pulls towards photographs and overlooks "no …" more often |
| `zimage` | Windows desktop, 8 steps | ground from the air, tree crowns, references of soldiers |
| `qwen2512fast`, `qwenedit_fast` | the Mac, 8 steps | when the desktop is off |
| `qwen2512`, `qwenedit` | the Mac, full quality | the same, for a pick |

- **Only the full-quality presets read the negative list.** At CFG 1 it has no effect, and Z-Image has none.
- **Every batch runs on the Windows desktop** (`ZIMAGE_URL`, with its default in `generate.py`); a desktop preset never falls back to the Mac. The Mac holds no Z-Image weights. `bash assets/imagegen/download_models.sh` fetches the Mac's Qwen files (its header gives the sizes and the parts); they are GGUF because ComfyUI on a Mac blows fp8 weights up to 16 bits.
- **`split_batch.py`** draws every id with both models and lays the results on one sheet. `--mac-share 0.2` gives the Mac a fifth of the batch, only when that is asked for; its header describes the output.
- **Memory.** On the Mac two models together do not fit, so a run on another model waits for the queue to drain and then unloads the first. Each run ends by unloading, unless it is given `--keep-loaded`; a script that calls `generate.py` many times passes that and ends with `generate.py --free`.
- The tools that post their own graphs choose the machine in the same way: `tools/map3d/gen_house_refs.py` and `tools/war_room/gen_room_refs.py` through `generate.use_model_server`, `tools/units3d/refs/gen_*.py` through `gen_cavalry_v2.host_of`.

**Not allowed**, for their licences: every Flux model, Ideogram 4 open weights, HunyuanImage, Qwen-Image-2.1, Krea 2 open weights and SD 3.5.

## Files

| File | Role |
|---|---|
| `prompts.csv` | the library's entries, as `generate.py` reads them. Never edited by hand: change the library and rebuild |
| `canvas.json` | the words of every canvas fragment, for the library's entries and the sheets alike, written by hand and only here. What each is for: §1.3 of the library |
| `*_prompts.csv` | sheets of entries outside the library, read with `--prompts-file` or by the tool that owns the sheet. `arms_prompts.csv` is generated ("Arms") |
| `STYLE_CORE*.txt`, `NEGATIVE*.txt` | the style cores and their negative lists |
| `*_template.json` | the ComfyUI graphs; `_slots` names what a script fills in |
| `*_art.csv`, `*_install.csv` | which picture becomes which file of the game, read by `install_map_art.py`; a `seed` cell `<model>_s<seed>` names the pick |
| `post.py` | cuts a picture out (BiRefNet, on the desktop) and scales it, one tier per use; `--tone` brings a render's paper to the one paper colour |
| `event_paint.py`, `event_repaint.py` | the steps of the painted event art that need no model |
| `export_ui_workflows.py`, `CC *.workflow.json` | the graphs as workflows to open in ComfyUI by hand |
| `ab_models.sh` | the same entries and seed on several presets, with the time of each |

The artist's locked workflows, `docs/art_team/kit/`, are built from these same files by `tools/art_kit/build_kit.py`; run it again after a change to a style core, a canvas, a template or a preset ([art_team](../../docs/art_team/README.md)).

## Install

`install_map_art.py <chapter>`:

| Chapter | From → to |
|---|---|
| `cast` | `K-` → `assets/2D/portraits/cast/` (the small picture) and its `full/` ("People") |
| `events` | `V-` by `data/story/event_art.csv` → `assets/2D/events/illustrations/<art_id>.png`, one file for each picture, cut to the band's shape at the row's `focus_y` height |
| `paintings`, `army_paintings`, `courier_paintings` | `B-` → `assets/2D/paintings/estates/`, `armies/`, `couriers/` |
| `buildings` | `H-` → `assets/2D/icons/buildings/bld_<code>.png` |
| `ui`, `learning` | `I-` → `assets/2D/icons/resources/`, `assets/2D/icons/learning/` |
| `goods`, `goods_icons` | `G-` → `assets/2D/goods/marks/` (grey, tinted by the game), `assets/2D/icons/goods/` (colour) |
| `compass` | I-73 → `assets/2D/ui/compass/compass.png` |
| `arms` | `A-` → `assets/2D/arms/<pack>/` (`ARMS_PACK=<id>`, by default the game's map) |
| `war_tools` | `W-`, U-61 → `assets/2D/war_room/tools/` |
| `missive` | `U-` by `missive_art_install.csv` → `assets/2D/ui/missive_board/` |
| `app_icon` | X-01 → `icon.png` |

- Icons, the compass and the war room's glyphs are cut out first with `post.py --tier icon`; the installer says so when a cut-out is missing.
- **Every file is sized by its use**: its size on the screen in design pixels × about 3, the largest window scale. The size a model draws at is only the drawing size.
- Other tools install the rest: `tools/art/ui_material_art.py` (the war table's materials), `tools/art/missive_board_art.py` (the board's wood and aged paper), `tools/ledger/ledger_art_prep.py` (the ledger).
- After a PNG under `assets/` is replaced, run `/Applications/Godot.app/Contents/MacOS/Godot --path . --headless --import`, or Godot keeps drawing the old one.

## People

- A person of the story has a row `K-` in the library, whose looks line (`**外貌**`) holds face and clothing alone, without props. `C-` rows are general types of person, not members of the cast.
- **`cast_art.csv` gives each person's entry, and `commander_portrait_reviews.json` the approved layers**: the exact source, seed and graph of the full figure and of the small picture. A row with `requires_review=1` is not installed while a layer has no approved record, and an approved layer is always cut again from its recorded source. An approved record is not yet an installed picture.
- The small picture is a head-and-shoulders crop of the approved full figure (`crop`, in the source's pixels), or an edited bust of its own where a small face or clipped hair needs one. Before it is installed it is compared at its real size, on black and on white, with those already approved.
- **The poses of the talk** (`data/screens/ui/talk_poses.csv`) are one whole picture per pose, cut out, and installed by `tools/art/install_talk_poses.py` as `assets/2D/portraits/cast/full/<id>__<pose>.png`, on a canvas framed like the person's own `<id>.png`; its header explains the heads that need measuring by eye.

## Painted event art

The event pictures are hand-painted illustrations (`docs/design/ART_DIRECTION.md`, "Event illustrations"), drawn from `event_painted_prompts.csv` on the desktop at full quality. A picture gets its row there when it is made; until then its first words are the library's `V-` row. Those of Act I (V-35 to V-57, V-82) are made in two passes, those of Acts II and III (from V-58) as the next heading says.

### Act I

1. **Draw**: `generate.py --prompts-file event_painted_prompts.csv --ids V-xx --model qwen2512deskfull --style-file STYLE_CORE_event_painted.txt` for a room or a group, `STYLE_CORE_event_painted_wide.txt` for a landscape or a street (it names no people, so the model does not fill the foreground with faces), `STYLE_CORE_event_painted_women.txt` for a scene with no man in it (the room core speaks of stubble). Open a subject with "exactly N people, nobody else" when the model adds figures.
   **A named person comes from their portrait, not from words**: edit the render with `--model qwenedit_deskfull --images <render>,<portrait>`, the second image being the approved one in `assets/2D/portraits/cast/full/`, and an instruction that the person becomes exactly the one in image 2 and that everything else stays. In the game the talk box covers the lowest tenth of the band, so what the scene is about must stand above that; look at it in the window (`snapshot_screen.tscn -- --screen root --event <id>`). Where face, hands and that thing do not all fit, the picture needs more width, not a tighter cut: put it at the left of a flat grey frame of the band's shape, have the same model continue wall and table over the grey, and join only that new side to the original, which stays as it was (V-82).
2. **Repaint**: `event_repaint.py pad` the render, edit it with `--model qwenedit_deskfull --images <padded> --instruction "$(cat event_repaint_instruction.txt)"` at the edit's own size (forcing `--canvas C-EVENT` on the edit turns the finish garish), then `event_repaint.py fit <padded> <repaint> out/events/V-xx_painted_final.png`. The edit zooms 3-7% into its input; the pad and the fit keep the framing.

`data/story/event_art.csv` picks these with the seed cell `painted_final`; install with `install_map_art.py events`. The game reads the same table to know which picture an event shows: events that share a picture name the same `art_id`, with the same `seed` and `focus_y`, and the picture is stored once.

### Acts II and III

The picture is drawn once and never repainted as a whole, because each whole-picture edit smooths the paint. Only parts are changed, and the brush marks come from a real painting. `event_paint.py` (numpy, OpenCV, SciPy) does the parts that need no model; its header gives the arguments.

1. **Draw** as in Act I's step 1, with `--style-file STYLE_CORE_event_history.txt` (it has no negative of its own, so `NEGATIVE.txt` applies). The subject says where the one light falls and what stays in the dark, gives each person a different thing to do or look at, and names each object by its form of about 1450 ("squat pewter beakers", not "cups"). Draw four and pick by the composition. A scene of ragged, dirty people is drawn with `--model zimage --style-file STYLE_CORE_event_rough.txt`: Qwen draws the same words smooth and clean. That style brings coats, buttons and caps of the nineteenth century with it, so the subject names each garment of 1450 and says what it has not (V-61).
   **When a composition is already chosen, it is painted anew instead of drawn again** (V-59, V-60, V-62): paint roughly out of the old sketch what must go, set it in a band of 1920 × 640 with its edges run on, and give it to `generate.py --model zimage --repaint <sketch> --denoise 0.55 --style-file STYLE_CORE_event_rough_room.txt` (the rough style without its words on the countryside). People, places and poses stay, the polish goes. Above about 0.6 it adds people and things.
2. **Change the parts**, one at a time: each named person's face, then any object that is wrong. `event_paint.py cut` a square of 176 to 256 px round it; edit the square with `--model qwenedit_deskfull --images <square>[,<portrait's head>]` and an instruction that names the one thing that changes and says that everything else stays; `event_paint.py join` it back. Two faces in one edit get mixed up. Where the edit changes nothing, set the portrait's head into the picture, darkened to its light, and paint the square anew with `--repaint` at 0.35 to 0.4: seconds instead of minutes, and it stays rough (the Queen in V-60).
3. **Lay on the paint**: `event_paint.py paint <picture> out/events/V-xx_painted_final.png <face> …`, each face as `X:Y:R`, so that it keeps more of its own detail. The brush marks are those of `event_paint_reference.jpg`, a part of Ilya Repin's *They Did Not Expect Him* (1884–1888, public domain, scan from Wikimedia Commons).

Where the faces and what the scene is about do not both stand in the band, make the picture wider: put it beside an empty strip that is filled with its own edge, mirrored and blurred, have the edit model finish that strip, and join only the strip. Scale a widened picture to 1920 px across before the paint goes on, or the band shows the brush marks too small (V-64).

Look at the result enlarged three times: faces, hands, the edges of each joined part.

## Arms

`arms_prompts.py [--pack ID]` turns each kingdom's and each house seat's Azgaar `coa` into plain words (tinctures, shield, division, charges with their number and place) and writes `arms_prompts.csv` and `arms_art.csv`. Azgaar's own charge drawings are never used: most are WappenWiki's, CC BY-NC-SA. `install_map_art.py arms` cuts each shield out by itself; `ARMS_SEEDS` there picks a re-rolled seed. A new map usually needs no new arms, because it borrows those of other packs (`tools/map_import/NEW_MAP.md`, section 3).

## Checks

- Look at a batch at the size it will have in the game, and next to what is already installed.
- Colour-pencil pictures: one paper colour, no hue outside the palette, the grain of the pencil intact, light from the upper left (library §10.5).
- `G-` marks: a pure white ground, one hue, no plate and no cast shadow under the thing, readable at 32 px.
