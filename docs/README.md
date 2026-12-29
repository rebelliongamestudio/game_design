# The project's documents

Find the row that matches your task and open that document alone. The invariants, the layers and the rules every change follows are in `CLAUDE.md` at the root.

Some documents are long. Search one for its heading rather than reading it through.

## The game: how it plays

| Open this | When you need |
|---|---|
| [how_to_play.md](design/how_to_play.md) | what is on the screen and which key or click does what |
| [GAME_RULES.md](design/GAME_RULES.md) | a rule of time, couriers, laws, regiments, supply, battles, prisoners, the enemy, sieges, intelligence, development or a screen |
| [BATTLE_PARLEY.md](design/BATTLE_PARLEY.md) | what happens between two armies before they fight: envoys, champions, the king's rite |
| [MANOR_SYSTEM.md](design/MANOR_SYSTEM.md) | the land: manors, who holds one and who controls a province, its goods and price, roads, buildings |
| [ECONOMY_SYSTEM.md](design/ECONOMY_SYSTEM.md) | the king's two purses, the houses' purses and dues, their men and pay, loans, foreign realms, an empty treasury, goods and trade |
| [COUNCIL_SYSTEM.md](design/COUNCIL_SYSTEM.md) | what the council raises and why, opinion, debates, ties, factions, the revolt, arrest and exile |
| [REFERENCE_BOOK.md](design/REFERENCE_BOOK.md) | how an entry of THE BOOKS, the game's own reference, is written |

## What the game should be

| Open this | When you need |
|---|---|
| [intent/](design/intent/README.md) *([中文](design/intent/zh/README.md))* | what a part of the game is meant to be, before you build or judge it: a folder per module, with what is wanted and what is still to be decided |
| [GUIDE.md](design/intent/GUIDE.md) *([中文](design/intent/zh/GUIDE.md))* | how to write down what you want, finely enough to be built |

## The story and its people

| Open this | When you need |
|---|---|
| [PROLOGUE_ACTS.md](design/PROLOGUE_ACTS.md) | the three acts: calendar, beats, arcs, endings, and the event operations they use |
| [CHAPTER_0.md](design/CHAPTER_0.md) *(Chinese)* | Act I: its story, the four figures, its endings, what each beat teaches |
| [REALM_HISTORY.md](design/REALM_HISTORY.md) | what happened before the reign, and who knows it |
| [role_player.md](design/role_player.md) | who is at court, what each of them knows, and what the model is told |
| [role_voices.md](design/role_voices.md) | how a character with a trait, an attribute or a skill speaks, and which rules read it |
| `game_story/` | the authored prose itself; the game loads these files |

## Scope and status

| Open this | When you need |
|---|---|
| [PRD.md](design/PRD.md) | what the first release holds, the build order, and what is missing (§6) |
| [the issues](https://github.com/rebelliongamestudio/game_design/issues) | who is working on what now |

## The code

| Open this | When you need |
|---|---|
| [KERNEL_INTERFACE.md](architecture/KERNEL_INTERFACE.md) | to call the simulation, send it an order or read its state |
| [KERNEL_INTERNALS.md](architecture/KERNEL_INTERNALS.md) | to change the simulation |
| [UI.md](architecture/UI.md) | to change a screen or a panel, or what may wait for a later frame |
| [MAP3D.md](architecture/MAP3D.md) | to change what the 3D map draws |
| [DATA_ARCHITECTURE.md](design/DATA_ARCHITECTURE.md) *(Chinese)* | where a value comes from and what a change to it reaches |
| [I18N.md](design/I18N.md), [GLOSSARY_ZH.md](design/GLOSSARY_ZH.md) | to add or translate words the player reads |

## Working here

| Open this | When you need |
|---|---|
| [CICD_PROCEDURE.md](architecture/CICD_PROCEDURE.md) | issues, branches, pull requests, which tests to run |
| [CI.md](architecture/CI.md) | to change the workflow, the test selector or the runner |

## Art

| Open this | When you need |
|---|---|
| [ART_DIRECTION.md](design/ART_DIRECTION.md) | what looks right in this game, and why |
| [art_team/](art_team/README.md) *(Chinese)* | the artist's kit, and the acceptance standards for soldiers and buildings |
| `assets/imagegen/README.md` | to make or install a 2D picture |
| [art_prompt_library.md](references/art_prompt_library.md) | the prompt of one picture: search for its id, never read it through |
| `tools/art_pipeline/README.md` | to turn a picture into a 3D model |
| `tools/map3d/README.md`, `tools/units3d/README.md` | to rebuild the map, a building or a soldier |
| `tools/map_import/NEW_MAP.md` | to bring in a new map |
