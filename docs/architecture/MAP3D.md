# The 3D map's structure

How the parts of the 3D map (`scripts/map3d/`) reach each other, who owns what they show, and what is drawn when.

| Section | Open it for |
|---|---|
| The rule | how a part may read, change and tell another |
| Who owns what | the owner of a piece of display state, and who may change it |
| What is drawn, and when | shadows, batches, work spread over frames, limits of the renderer |
| The map's time | what makes the map move, and how it stands while the clock does |
| Inside the units layer and the duels | which part moves, plays, poses or pairs the figures |
| A unit piece | what a piece holds, and the files that may write each part of it |
| What a part is given | the context and the tier, game and camera views |
| The two map views | what the 3D map and the WAR ROOM share |
| What the view offers | the signals and commands of `Map3DView` |
| Tests and tools | what they may reach, the ground's shader, the timed frame |

`scripts/map3d/` is one display module in layer 2 (CLAUDE.md, "Layers"). `Map3DView` is its only entry, as `Kernel` is the kernel's. Everything under it is a part with one job: a layer that draws, a HUD piece, the picker, the input, or an owner of display state. The parts stand in folders by what they draw or do: `base` (what every part stands on), `control` (pointer, camera, selection), `units`, `figures` (clips and poses), `riders` (couriers and the towns' carts), `battle`, `duel`, `ground` (the woods and the water with it), `lines` (roads, borders, supply), `weather`, `town` and `hud`; `tests/map3d/` has the same. `tests/map3d/test_map3d_structure.gd` checks what a source scan can: no part names `Map3DView`, no script reaches the view's parts or calls a map view by a member's name in a string, no part reads the tier, the game or the camera through the context, and each part of a unit piece is written by its writers only. `tests/test_layers.gd` checks which layers the map's scripts may name.

## The rule

1. **Each piece of display state has one owner.** Only the owner changes it, and it emits a signal when it does.
2. **Every other part reads the owner or listens to it.** A part gets the owners it reads when the view wires it at load (its `bind` arguments). It never gets them through the view, and it never holds the view.
3. **Owners work the drawing parts through those parts' drawing commands.** Examples: the selection lights pieces (`Map3DSelection.light`), shows a ring (`Map3DLayerSettlements.show_selected`) or lays lines (`Map3DLayerLines.set_lines`). A drawing part does not change an owner's state; it reports through a signal.
4. **Game facts come from the kernel**, through its answers in `Map3DGameView` (`KERNEL_INTERFACE.md` §6). Exception: what the fog of war filters stays filtered on the screen's side and is handed in (`apply_battle_snapshot`, `apply_snapshot`).
5. **What is drawn where on screen belongs to the drawing parts.** That covers projection, ground height, animation, pose, and which clip follows which (#739's situation table). Each part answers its own screen footprint when asked, and nobody keeps a copy:
   - the regiments: `Map3DLayerUnits.screen_rects`, `drawn_positions`;
   - the couriers: `Map3DLayerCouriers.screen_rects`;
   - the HUD's counters, badges, landmarks, enemy camps, battles, sieges and route ends: `Map3DHud.armies()`, `badges()`, `landmarks()`, `enemy_camps()`, `battles()`, `sieges()`.

   Each footprint is a typed record, so a reader does not have to guess its keys:
   - `ArmyMark`: a counter (`ArmyCounter`), a far symbol (`Map3DSymbolMarker`) or a route end;
   - `ManorBadge`;
   - `Map3DLandmarkMark`;
   - `Map3DBattleMark`;
   - `Map3DCourierBox`.

   What a click or the hover picks, and what is selected, is a `MapTarget`, the kernel's class for one thing on the map; `null` is nothing. The same class is what a card shows and what a letter is about, so a pick, a selection and a letter's subject go straight to one another.
6. **The view wires and steps.** It loads the world, wires the parts, steps them each frame in a fixed order (`Map3DView._process`), relays the picks as its signals and takes the screens' commands. It hands out no part.

The decisions about what to show stay pure functions where a test can call them without a scene: `Map3DUnits.symbol_mode`, `Map3DSituations`, and others like them.

## Who owns what

| State | Owner | Changed by |
|---|---|---|
| The selection (`target`, one `MapTarget`; `armies()` for the regiments in it), the drag box, what glows | `Map3DSelection` | its click methods (`select_at`, `right_click`, `toggle_at`, `select_box`), called by `Map3DInput`; the view's `select_object`, `select_armies`, `clear_selection` |
| The order being aimed and the supply pick | `Map3DAim`, one per map view (`Map3DOrderView.aim`) | the order menus; `Map3DRouteEdit` bends the waypoints |
| Whether the regiments show, symbols or figures, the ground's theme | `Map3DDisplayMode` | the view, from `set_military`, `set_manor_theme` and the camera's distance |
| The sky's hour (a look with its own pace; no rule reads it) | `Map3DDaylight`, one for every view | its `step` in the view's frame, by the date or on its own (`mode`, the player's choice); the title sets it. The light (`Map3DSun`), the sky (`Map3DSky`) and the shader globals `daylight` and `night_lamps` take it from there |
| The time the map moves by, and whether it stands | `Map3DMotion`, the game view's `motion` | the view, first in its frame |
| DEV MODE | `DevMode.on`, which `Map3DGameView.dev` reads | the settings, through `GameRoot`; the view is told by `dev_mode_switched` (it changes which regiments the map reads) |
| The camps' snapshot | `Map3DUnitCamps` | the view's `apply_snapshot`, with a `Map3DSnapshot` (`CampMapBridge` makes it) |

- **The enemy's supply roads and camps are what the kernel says the crown knows** (`SightAnswers.enemy_roads`, `enemy_camps`). `Map3DEnemyRoads` asks for them once a day, in a share of a frame, lays the lines and tells `Map3DHudEnemyCamps` where its plates and the news's age go. In the WAR ROOM `WarSupplyMarks` asks the same and `WarHud` draws the plates. Both views draw them by `EnemySupplyPlate` (`scripts/common/draw/`), whose look is one resource. None of them reads a host's state.
- **A unit's strength in a battle is what the crown knows of it** (`KnownStrength.of`, inside the kernel). The block's figures (`Map3DBattleGroups`, by `BattleAnswers.stand_of`) and the bar over it (`Map3DHudStrength`, by `SightAnswers.strengths`) both draw from it, and nothing else on the map reads a fighting unit's men.
- **The battles the crown knows are the `fields` of `BattleAnswers.map_view`** (a `BattleMapView`, made for each call, so it is handed on and not copied). The screen hands the snapshot to `apply_battle_snapshot`; `Map3DHudBattles` draws a mark for each far out, and `look_at_battle(id)` frames one. The slips over the map (`BattleStrip`, a screen's) read the same sites, so mark and slip always name the same battles. Its `sieges` go the same way to the HUD piece `Sieges` (`Map3DHudSieges`). They go to the units layer as well: `Map3DSiegeEngines` sets the besiegers' engines before the town by them.

The HUD's pieces read their owners through `Map3DHudSources`, handed to `Map3DHud.bind`.

## What is drawn, and when

- **A small thing throws a shadow while it is high enough on the screen**, `balance.csv` `map3d_shadow_min_px` pixels of the 3D view, not by a height of the camera: `Map3DCameraView.shadow_reach_m` says how far off that is. The settlements' houses and small things, the farms and the flags are judged a batch at a time by `Map3DShadowCasters`, by the highest thing in the batch and its nearest side; the woods (`Map3DLayerTrees`) a square at a time, by a tree of middle height. The houses have the outer limits `map3d_house_shadow_m` and `map3d_house_shadow_view_m` besides, the farms the second.
- **Each settlement has batches of its own, a house type each, up to `map3d_house_shadow_view_m`; farther out all share one batch a type.** Nearer, one batch over many settlements saves draw calls and still costs the graphics card more than it saves.
- **A wall the crown pays for is drawn from the state, in the stages of its work** (`Map3DTownWall.STAGES`): `Map3DLayerWalls` follows `GameState.town_walls` once a revision and builds a further stage in the background, along the line that `tools/map3d/bake_walls.py` found for that open town (`bake/town_walls.csv`, `Map3DContext.wall_line`). Once a wall stands on that line, `Map3DLayerTrees` takes out the trees that stand in it, and `Map3DLayerFires` finds the town's open fires again inside it. The houses and the fields stay as they were baked.
- **The masonry of the baked walls is kept between maps** (`Map3DAssetCache.wall`): the last 24 settlements' plain and the last 2 carved, for the houses and the ground kept there. The mesh is shared and only read, so it wears no material: each view lays its own on its node. A wall the crown builds is not kept, nor one on a test's own ground (`Map3DContext.height_fn`).
- **What a new place needs is made over several frames**, through `FrameShare` (`UI.md`, "What can wait"). `Map3DLayerHouses` makes the settlements it is to draw ready as what the player waits for, the nearest to the camera first and that one whole in the frame that finds it, and draws each as soon as it is, those that share batches together with the last. While it does (`is_busy()`) the layers fed with the same settlements, the streets, the walls and the fires, put their own making off. The fires (`Map3DLayerFires`) are then found a settlement a step, and drawn together once the last is; until then those known before burn. The farms (`Map3DLayerFarms`) come after the settlements; those shown before stand until the new ones are drawn, and only the batches whose farms are others are filled again. A map's load makes the first settlements at once, and what the fires need once (`finish()`).
- **The frame of a leap draws the new place and little else.** The grass lays at once only what the camera shows (`Map3DLayerSward.in_view`: the tiles in its view and within their level's distances); the rest round the eye follows from the next frame on, `TILES_A_FRAME` a frame. The other settlements, the farms, the fires and the left column's card of the place begin in the frame after (`FrameWork.from_next`).
- **What follows the standing men is worked out when one of them moves**, not once a frame. `Map3DLayerUnits.stands()` goes up whenever a piece or its commander may stand elsewhere, or comes into sight or goes out of it; whoever moves one says so (`stir()`). The woods' clearing (`Map3DLayerTrees`) and the scouting fans keep what they have while that, the camera and the realm are the same. The duels, the arrows, the rides and the battle signals are stepped only while there is a battle or something of one is left on the field, and the march's sound only while somebody is afoot or still heard.
- **What a zoom in will show is made ahead, hidden**, while the camera rests or comes nearer: each settlement's own batches, and the farms'. The houses no view has asked for yet are seated ahead as well, but only in frames in which the camera rests. A settlement's batches hang under one node, so that crossing the line shows one node each; its apron and its flag are left alone while it stays in view.
- **New pieces are made one a step, and what is drawn changes for all of them in one frame** (`Map3DUnitBuild.ready_next`, then the cut): the day a battle begins or ends, a unit stands as it stood until every new piece is there, hidden, so nobody sees half a side formed up.
- **The regiments' figures are made ready while the symbols still show**: once the camera is nearer than `map3d_unit_ready_ahead` times the distance at which they appear (`soon`, which the view sets), they follow the state as the shown ones do, but as work made ahead. Where no frame's time is shared out (`FrameShare.shares`: the tests, a tool) they are not, since it would all be done at once.
- **A new day comes to the map in pieces**, through `FrameShare` (`UI.md`, "What can wait"). `Map3DLayerUnits` first cuts who is drawn, with the battles' blocks, then gives one regiment a step its day and its place, the nearest to the camera first; until its turn a piece walks out the day it has (`Map3DUnitWalk.owe`, `Map3DGameView.share_of`), and stands in the clip it had when a turn on the spot ends meanwhile (`Map3DUnitAction.resume`); the camps go on as they were until their snapshot is made (`ShellDay`). When the weather's spell turns, `Map3DLayerWeather` fills the maps the ground, the houses and the woods already wear, one a frame, and the next spell's field is a background job. Land laid waste is one more of its maps (`Map3DWeatherField.scorch`), asked of the kernel (`LandAnswers.burnt_cells`), worn by the ground and the grass under the weather and filled again as the land heals. The cut supply roads are searched in one step (`Map3DSupplyBroken`); yesterday's stand until then.
- **A map is bound to a material once.** Setting a texture on a material makes the renderer take up again every instance that wears it, all the houses and woods; a map that changes is filled in place (`ImageTexture.update`).
- **A figure takes no per-instance shader value.** The renderer has 4096 places for them (`rendering/limits/global_shader_variables/buffer_size`, 16 values a place), all kinds together. A mesh that wears an `instance uniform`, or was once given a value, keeps its place until it is freed, hidden or bare as it may be; one that is refused goes without until it is freed too, and is drawn black where the value was its colour. DEV MODE draws the units of every realm at once. So what is the same for a whole realm or unit is a material they share (`Map3DUnitDress.dyed`: one for each model and colour), and an `instance uniform` is for what there are few of: a tile of the grass, a column's dust, a fire, a scouting fan, a glow, a piece in the WAR ROOM.
- **A name that grows with the ground is lettered in one of a few sizes** (`MapLettering.cut_px`) and drawn that much smaller, because the engine cuts a font's letters anew for each size. `Map3DNameCuts` has them cut from the map's first frame on, under the title, one name a frame through `FrameShare` (`FrameWork.uploads`: they are cut in the drawing).
- **What lies all over the land is cut into squares** (the woods, the farms, the bridges), a batch or a mesh for each, so that what is off the screen and out of the sun's shadow is not drawn.
- **A town's carts are `Map3DLayerTownCarts`.** The screen hands on the supply events of a day that has ended (`Map3DView.show_supply`); the layer keeps those that say which town fed which column on its way (`TownsOnTheWay.FED`) and draws them through the next day, from the road, the day's share and where the units layer will have the column (`Map3DTownTrip` is the maths). Nothing of it is state: a loaded game starts with none on the road.

## The map's time

Everything that moves on the map keeps one time, `Map3DMotion`, and stands while it is `still`: while the clock stands, unless a scene plays in held time (`Map3DLayerUnits.acts`: the shows before a battle, a block walking to its places). What it looks like is in `ART_DIRECTION.md`, "The world is one picture". A new thing that moves takes its time in one of three ways, never the engine's own:

- **Moved by a script**: it is stepped with, or counts, `motion.of(delta)`, which is 0 while the map is still. The view steps the units, the couriers, the clouds and the sky with it; the wind and the fires take it themselves. What follows the camera, eases a drawing or waits for its turn to be refreshed keeps the frame's delta.
- **Moved by a shader**: it reads `MAP_TIME` (`base/map_time.gdshaderinc`), never `TIME`. It is the shader global `map_time`, which the shown view hands on; where none is shown (the editor, the WAR ROOM) it is the engine's time. `tests/map3d/base/test_map3d_motion.gd` scans for `TIME`.
- **Moved by the engine** (a clip that nobody advances, particles, a sound in the world): its node stands under one of `Map3DWorld.SELF_MOVING`, whose processing `hold_still` switches off. A node there that must follow the camera meanwhile is stepped by its layer.

While the map is still `Map3DGameView.clock_speed` is the speed it was last drawn at, so nothing changes its clip because the clock stopped; `running_speed` is the clock's own. A new map moves for `map3d_still_after_s` before it may stand. Rain hangs where it is and is laid anew where the camera comes to rest (`Map3DLayerPrecip`).

`Map3DPauseCompass`, under the HUD, shows the player's own pause: `running_speed` 0 and nobody holding the clock (`Map3DGameView.held`).

## Inside the units layer and the duels

The rule holds inside a part that has several jobs, too.

- **The units layer** (`Map3DLayerUnits`) coordinates; it owns the screen boxes. Its parts:
  - `Map3DUnitBuild` owns the pieces, the drawn set and the men leaving a battlefield. It says `piece_ready` and `dropped`.
  - `Map3DUnitWalk` owns where each piece is drawn, its track, its yaws and its day's march, which ends in the middle of the day where a foe is met (`UnitAnswers.day_walk_of`). Its `Map3DUnitStands` finds the open ground a unit that marches nowhere is drawn on, by its place in the kernel.
  - `Map3DMarchMen` walks the men of a marching unit. `Map3DUnitWalk` moves the piece along its road and wheels it no faster than its men can follow; each man, and the commander, walks to his place in it only the way he faces, his clip as fast as the ground he covers. So the figures of a marching piece stand at places in the world: whoever seats the piece anew has them laid again (`Map3DUnitRig.seat` does).
  - `Map3DUnitAction` picks and plays the clips, and owns the halts held to the next footfall.
  - `Map3DPoses` poses the figures: it advances the players of the pieces, of their commanders and of the men in the camps, last in the units' frame, as often as their height on the screen asks (`balance.csv` `map3d_pose_*`): near ones in every frame, smaller ones a number of times a second, those off the view not at all. A clip keeps its pace whatever the rate. A figure that leaves its piece (the fallen, the men leaving a field) is handed back to the engine (`Map3DAnimator.by_hand`), which also poses the champions, the envoys and the couriers.
  - `Map3DUnitFires` hangs the torches in the fists (the bone `army_art.csv` `torch` names) and lays the campfires, by night only. The Fires layer casts their light, out of the tier's `fire_lights`, and `Map3DFireShadows` picks the few that throw shadows.
  - `Map3DUnitCamps` says which camps stand, where, how much of each and whose; `Map3DCamp` draws one (`scenes/models/buildings/camp_<size>.tscn`). Where a camp may stand is the kernel's rule (`CampSystem`; `GAME_RULES.md`, "Camps"), so the map shows every one it is told of; what it looks like is in `ART_DIRECTION.md`, "The pieces". A camp stays on its spot when its regiment leaves it or another comes. While a regiment lives in it, its piece is hidden and stands where the camp does (`Seat.home`), and the camp's box on the screen is the piece's; in a battle the block is drawn and the empty camp stands behind it. The model is one mesh: its second UV names the spot of the ground that lifts each point, and `camp.gdshader` reads there a small picture of the heights, made when the camp is laid, so the mesh itself never changes. The trees give way through `clearings`, which `Map3DUnitGround.boxes` hands to `Map3DLayerTrees` with the ground of the men, and the grass through `Map3DLayerUnits.camps_stood`.
  - `Map3DSiegePosts`, which `Map3DUnitWalk` holds, says where the regiments that besiege a town are drawn (`BattleMapView.Ring`, `besiegers`): the only pieces outside a battle that do not stand by their place in the kernel, which goes on ruling every distance. A regiment walks to its post in the day it is told of the siege, falls into ranks on the way (`Map3DMarchMen.fall_in`), and is drawn itself although it may have a camp in the kernel (`Map3DUnitCamps`).
  - `Map3DSiegeTents` sets the tents behind each post, and `Map3DSiegeEngines` says which siege engines stand beside them. `Map3DSiegeTent` and `Map3DSiegeEngine` draw one (`scenes/models/buildings/tent_<kind>.tscn`, `trebuchet.tscn`); `Map3DSiegeSign` is what they share. The trestle with the ladders (`ladders_begun.tscn`, `ladders_ready.tscn`) is set as an engine is. `Map3DLaidGround` lays the one mesh of a camp, a tent or an engine on the land.
  - `Map3DSiegeWays` chooses the side a town's wall is breached or stormed on, and the units layer says so (`assaulted`). `Map3DLayerWalls.assault` takes it: it builds the wall anew with its breach (`Map3DWallBreach`, found on the main thread and built with the rest of the masonry on a worker) and sets the ladders on it (`Map3DWallLadders`). The walls layer says where the rubble lies and the ladders stand (`ground_worn`), and no grass grows there. The side stays while the breach does, after the siege too (`BattleMapView.breached`). A breached wall is not kept between maps.
  - `Map3DDuelShow` plays the champions' duel before a field battle, from the battle snapshot's `duel_shows`. It owns its two champions, each a `Map3DDuelRider`: a `Map3DPiece` of its own that is no unit's, with the stops and the clips the show lays out for him when the duel begins. `Map3DInput` asks it first whether a left click is its (`take_click`).
  - `Map3DEnvoyShow` rides the two envoys out between the lines and back, from the battle snapshot's `envoy_shows`: a show is there while the king has the envoys' choice.
  - `Map3DRiteShow` plays the king's rite, from the battle snapshot's `rite_shows`. It owns its riders: the commander who performs the rite, the banner's bearer and the banneret (a `Map3DDuelRider`). While it plays, the figure that stands with the commander's block is not drawn (`Map3DCommanderRider.away`). `Map3DInput` asks it for a left click after the duel. `Map3DLineCheer` raises a line's weapons for this show and the duel's.
  - A part changes another's state only through that part's methods, such as `Map3DUnitWalk.put`.
- **The duel driver** (`Map3DDuelDriver`) owns the pairs: which front men trade blows. It moves nobody: `Map3DBlock` says where a man of a block stands, a weapon's length from the foe opposite, and `Map3DBattleGroups` puts him there. Its parts:
  - `Map3DDuelPairing` says who fights whom each frame: a man pairs only with a foe that a blow of one of them reaches from where they stand.
  - `Map3DDuelPace` claims a figure from its unit's clip, plays its answer and hands it back.
  - `Map3DDuelBout` handles a pair's turns.
  - `Map3DDuelFalls` owns the bodies. A body is the figure of the man who fell, taken out of his block (`Map3DFall.step_up`): it lies until its battle is over, is not animated once it lies, and is never saved.
  - Pairing, pace and bout are static: they work on what the driver hands them and keep nothing.
  - What they hand each other is typed: `Map3DDuellist` (made afresh each frame), `Map3DDuelPairing.Fight`, `Map3DDuelBout.Pair` with its running `Turn`, `Map3DDuelBout.Blow`, `Map3DDuel.Choice` and `Timing`, `Map3DFall.Body`. The comment of each says what it is.
  - What they are tuned by is typed, read from `balance.csv` once for a repo: `Map3DDuelTune` for the duels and the falls, `Map3DVolleyTune` for the arrow rain. Both hold a `Map3DClipTune`, which says which clip a situation plays and makes a figure's chain of clips (`Map3DClipChain`).
  - `Map3DVolleys` looses the archers' arrows. A `Map3DArrow` flies, lands, and stands in the ground or in the man it struck, whose bone then carries it (`Map3DArrow.Pin`).

### A unit piece

A unit piece is a `Map3DPiece` (`scripts/map3d/units/map3d_piece.gd`). Its build, a `Map3DPieceBuild`, is made once and not written after: by `Map3DFormation` for a piece outside a battle (a loose crowd, `Map3DFormation.crowd`; how many figures and how large: `ART_DIRECTION.md`, "The pieces"), each figure of a battle block and each champion of a duel, by `Map3DBattleGroups` for a battle block. Everything that changes after the build sits in a typed part, and each part has one writer. Another file reads a part's fields, and asks its owner when it needs a change.

| Part | Holds | Written by | Others ask |
|---|---|---|---|
| `seat` | the stand it was seated at, the camera's scale, its ground and lift, the camp drawn in its place | `Map3DUnitWalk` (key, scale, home), `Map3DUnitRig` (ground, lift) | `Map3DUnitWalk.size_seat`, `Map3DUnitRig.planted` |
| `clip` | the action its figures play, the row's blend, a halt held to its next footfall | `Map3DUnitAction`, with its `Map3DUnitSettle` (the halt) | `Map3DUnitAction.set_action` |
| `lag` | the pace last set, whether its players run; its men on their feet on the march | `Map3DUnitRig` (pace, players), `Map3DMarchMen` (men) | `Map3DUnitRig.drop_pace`, `Map3DUnitRig.run` |
| `turn` | a stepped turn under way | `Map3DUnitTurn` | |
| `rally` | its men walking back to their places | `Map3DRally` | |
| `battle` | a battle block's figures, its shape (`Map3DBlock.Shape`), its clock, its drawn bounds | `Map3DBattleGroups`, with `Map3DFall` | `Map3DBattleGroups.stand_on` |
| `figure` | a block figure's walk and stand, whether he steps up into a fallen man's place; his `rider` as he sets out on a ride | `Map3DBattleGroups`, with `Map3DFall` | `Map3DBattleGroups.halt`, `ride_off` |
| `battle.ride`, `yields`, `hurried`, `aside`; `figure.rider`, `look` | the horse's ride of the day and each rider's way; how a block makes way for horse who come at it | `Map3DBattleRides` | |
| `figure.thrown`; `ride.throws`, `met` | the men horse have run into, out of their places until they have walked home; a throw's `fall` is how one falls and gets up | `Map3DBattleThrow`, laid out with the ride (`fall`: `Map3DBattleFall`, as he is struck); `Map3DDuelDriver` drains `met` for its bursts and sounds | |
| `battle.braced`; `figure.brace` | the men of a block of spears down behind them for horse that charge | `Map3DBattleBrace` | `Map3DBattleBrace.step` |
| `figure` turn and duel cache (`ease`, `pivot`, `posed`; `duels`, `duels_for`) | its stepped turn in place; whether it can duel | `Map3DUnitTurn`; `Map3DDuelDriver` | |
| `looks` | what its glow, dress and signals were last drawn with | each of `Map3DUnitGlow`, `Map3DUnitBuild`, `Map3DUnitDress`, `Map3DBattleSignals`, its own fields | |

A figure's walk is a `Map3DPiece.Walk` between two `Stand`s. `Map3DBattleGroups` starts it; the falls hold back the men stepping up by moving its start (`Map3DFall`). In a block on the march nobody is held: they are taken along and stand when it stands. A piece that enters a battle becomes its block at once: each man walks to his place in it from where he stood in the crowd; the blocks forming up for the same battle at one refresh step off together at the slowest one's pace (`Map3DBattleGroups.set_off_together`), so that none walks through another. Within a block the pairing of starts and places does the same (`Map3DBattleWalk.lanes`). A unit on its way out of a battle is drawn as any other (`GAME_RULES.md`, "What the map shows of a battle") though the battle still lists it: whether a unit is drawn in its battle is `Map3DBattleGroups.sample`'s answer, read off the piece (`Map3DPiece.in_battle`), not the battle's lists.

The horse's ride on their tactic is a function of the day's share: `Map3DBattleRides` asks the kernel while the day runs who rides in the round it ends with (`BattleAnswers.riding_out`), lays out each rider's way once, one unit of a battle a frame (`Map3DBattleRide`, geometry only), and `Map3DBattleGroups.ride_on` stands him on it. They ride at one pace from their place to their place (`time_through`) and pull up only at set spears (`time`); which of the three clips of a charge a rider plays, and from where in it, `Map3DBattleCharge.at` reckons back from the second he arrives, so nothing about it is kept from frame to frame. The men they run into are thrown the same way: `Map3DBattleThrow` works out with the ride when a horse is on each of them and where he comes down, and stands him by it while he is off his place. How a man falls, lies, gets up and walks home is `Map3DBattleFall`'s, laid out as he is struck (`plan`), for only then is his guard known, and again a function of the ride's second; the ride lasts until the last of them is home. His clips begin and end on the place he stands, so what a fall carries his body is taken off the throw, and nothing else moves him while he is on the ground. An arm without the clips lands on its feet and is let go when the horse are by. What they sound like, `Map3DChargeSound` reads from the same ride: the horn before the first of them moves, and the hoofs' loudness, a function of its second. `Map3DLayerDust` raises each rider's dust from where he stands on it. That runs on every frame of a ride, so it does less for him than `place` does for a man of a block; what the block they come at does is worked out when it changes, and its men turn with no pivot solved. The state turns a little before the day is over on the map, so a ride belongs to its day and is ridden out on the next one's state. A block that stands is not placed each frame: whoever gives its men a new place or facing calls `Map3DBattleGroups.rouse`.

Tests build pieces with `tests/map3d/piece_fixture.gd`.

## What a part is given

A part gets the narrow views it reads, never the whole map. They are four:

- **The graphics tier is `Map3DQualityView`.** It carries the row and the line, road and river steps. Only a part whose look or cost follows the tier gets it at `bind` or `build`. When none is given, the part takes high's. A static helper that needs a step takes the step itself, as a number: `Map3DSupplyLines.world`, `Map3DLayerRivers.arrays_for`, `Map3DLayerRoads.plan_for`.
- **The game is `Map3DGameView`.** It holds the kernel's answers for the state the map is fed (`units`, `land`, `rides`, `sight`, `supply`, `battles`), that state, the clock's speed, the day's share, how often the state has changed (`Map3DView.moves`), whether somebody holds the clock (`held`) and whether the kernel is part-way through a day (`settling`: the units and the couriers end the day on the roads they know, and `Map3DView` steps no other part that draws the state until it is done), all from the screen's feed (`Map3DFeed`), plus DEV MODE and what the map may see of the regiments (`regiments`, `fogged`, `ghosts`, `couriers`). Only a part that draws the game gets it at `bind` or `build`. A HUD piece gets it through `Map3DHudSources.game`. A helper that reads the game takes it as an argument right after the context: `Map3DBattleGroups.sample`, `Map3DRouteEdit.control_points`, `Map3DSupplyLines.roads_world` / `lines_world` / `to_piece`, the units layer's parts, `Map3DVolleys`; one that needs no ground takes it first (`Map3DDuelDriver.gather`).
- **The camera is `Map3DCameraView`.** It holds the Camera3D and the SubViewport, the view's size, the rig's pose (`Map3DCameraRig` writes it and emits `camera_moved`), the pixel scales, and what the camera makes of the ground and the settlements on screen (`project`, `ground_at`, `metres_per_pixel`, `shown_settlements`, `settlement_rects`, `pick_reach_px`). It reads the ground and the tier. The rig's height follows the wide ground (`Map3DWideGround`, the bake's heights averaged over about the camera's distance), not each hill, so the target is only near the middle of the screen: ask `project` or `ground_at` where a place shows. Only a part that projects or follows the camera gets it at `bind` or `build`. A HUD piece gets it through `Map3DHudSources.cam` (its `cam`). A helper that needs it takes it right after the context.
- **The ground is `Map3DContext`.** It holds the map pack (`repo`, `meta`, `bounds`), the built world and its terrain, the heights and the coordinates (`height_at`, `to_world`, `to_pack`, `ground_of_pack`, `pack_ground`, `cell_ground`, `burg_ground`), the marked settlements, the baked houses, and the water's ripples. It also assembles the three views (`qual`, `game`, `cam`): the view, the feed and the preview fill them through it. A part takes the context for the ground. It never reads the views through the context; it is given the ones it reads. Only an editor preview that builds itself (`preview_build`, `set_preview`) takes them from its context.

## The two map views

`Map3DOrderView` is the base of `Map3DView` and the WAR ROOM's `WarRoomView`. It carries their shared signals (`army_menu_requested`, `ground_clicked`, `route_clicked`, `route_bent`, `ground_menu_requested`), their `aim`, and the methods the order menus call (`screen_pos_of_px`, `selected_army`, `selected_armies`, `clear_selection`, `believed_position`, `close_stack`, `confirm_opened`). `ArmyOrderMenu` and `SpyOrderMenu` hold a `Map3DOrderView` and call it typed. No script calls a view by a member's name in a string.

## What the view offers

- The signals: the five above, plus `object_selected` (a `MapTarget`, `null` when nothing is selected any more), `country_hovered`, `foe_clicked` (a unit ringed by `aim_foes` was clicked; that click does nothing else).
- Creating and feeding: `create`, `scene_path_for`, `has_scene`, `feed`, `context`.
- Life: `activate`, `deactivate`, `load_step`, `is_loaded`, `release_world`.
- Commands: `set_quality` / `quality_tier`, `dev_mode_switched`, `set_manor_theme`, `set_military`, `refresh_borders`, `look_at_pack`, `look_from`, `weigh_tactics`, `aim_foes`, `look_at_battle`, `look_at_home`, `is_showing_untold`, `look_at_show`, `look_back` (the duel's and the rite's outcome waits until the map has shown it: `ShellBattles`), `select_object`, `select_armies`, `pick_at`, `opens_stack`, `show_supply`, `apply_snapshot`, `apply_battle_snapshot`.
- `unit_pack_positions`, read by the WAR ROOM.
- `layer_names` / `set_layer_visible`, used by the bench.
- The `Map3DOrderView` methods.

A new need from a screen becomes a command here, never a forwarder to a part.

## Tests and tools

Tests and tools may name anything (CLAUDE.md, "Layers"). They reach a part as the view's member (`view._units`, `view._hud.armies()`), and they test an owner or a decision on its own where they can. Scripts never reach the view's parts.

The ground is Terrain3D's shader with ours spliced in (`Map3DGroundTint.patch`), and most of the screen, so each read in it is paid by nearly every pixel. A pixel reads the pictures of the two grounds that weigh most in it, once each (`Map3DGroundPictures`); a new stage asks for a picture once a pixel, not once a vertex. The maps that several stages ask for (the fields, the woods, the weather, the scorched land) are read once, at the head of `Map3DGroundTint.TINTED_ALBEDO`; a stage takes them from there, and works out its noise only where it shows.

A change to how the map is drawn is merged after a timed frame (`tools/map3d/bench.gd`; the budget is the graphics tier's `bench_budget_ms`), not after a count of draw calls, triangles or instructions.
