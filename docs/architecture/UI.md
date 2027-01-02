# The UI's structure

The game's UI is layer 4, the flow (`scripts/app/`), and layer 3, the game UI (`scripts/ui/`), over the three display modules of layer 2: the 3D map (`scripts/map3d/`, its structure in `MAP3D.md`), the war room (`scripts/war_room/`) and the LEDGER (`scripts/ledger3d/`). The layers and what each may name are in CLAUDE.md, "Layers". This document is how the UI's parts reach each other.

## The rule

1. **The UI reads the kernel through a session and writes it only by orders.** A node finds its `Session` in the scene tree (`Session.of`, in `_enter_tree`). It reads the kernel's state and asks through the session (`ask`, `run`). A change is a command on the kernel's queue (`send`, `run`; an order is an `ActionRequest`). How the queues work is in `KERNEL_INTERFACE.md` §3. A UI node holds no game fact of its own: it reads the state, and reads it again when the session says the kernel moved (`session.on(&"revision", …)`). A copy made only to show something (the camps `CampMapBridge` copies for the map) is never written back.
2. **Views draw and signal; screens decide.** A display module reads no session and names no screen. Its screen hands it what to draw:
   - the 3D map: `Map3DView.feed`, wired by `MapScreen`;
   - the war room: `WarRoomView.bind`, by `WarRoomScreen`;
   - the LEDGER: `LedgerView3D.bind` and `show_snapshot`, by `LedgerScreen`.

   A click comes back as the view's signal. The screen decides what opens, and the order goes to the session.
3. **Screens signal up; the shell decides what comes next.** A screen does not switch screens or open another screen's panel. It emits a signal (`audience_requested`, `finished`, `start_requested`), and the shell or the flow connects it and acts.
4. **Classes reach each other through their types** (CLAUDE.md, "How classes call each other"). The shell holds a screen as `Control` and asks `reign_screen() -> ReignScreen` for the parts every reign screen has. It tests `is CourtScreen` for what only the court has. What the engine tells every node (a language change) each class answers in its own `_notification`.
5. **Words come from the table, never from code.** A screen words a kernel message or code through `Words`, `CourtWords` and `CampaignMessages`. A scene's own texts are lines of the table (`SceneWords`). How the language works and changes is in `docs/design/I18N.md`.
6. **The look lives in the editor.** A screen's or panel's layout is its scene's (`scenes/screens/`, `scenes/panels/`, `scenes/hud/`), and the game draws what the editor shows. The theme is `game_theme.tres` (`UiPalette.THEME_PATH`). Colours, fonts and the `ui_*` sizes are the look's tables (`LookTables`). Code places only what depends on the window or the game: the columns' widths (`ScreenLayout`), a slot opening, what is shown. The theme's scrollbars take no width, so a scroll that hides its end says so with a `ScrollFade` beside it, set in the scene (the map card, the missive desk).

## The flow, the shell and the screens

| Part | Class | Its job |
|---|---|---|
| The flow | `GameRoot` (`scripts/app/game_root.gd`), extending `GameShell` | The launch (`BootLoads` reads the heavy art on worker threads; no other code starts a threaded load or calls `load()` until it is done), the title, entering and leaving a reign (new, continue, load, restart; a reign that is not saved, `Kernel.unsaved`, is dropped only by a second press on Restart, Quit to Desktop or the window's close, or by a yes in the list of saves), the play clock's frame (`_process` steps the session's `PlayClock`), the pause menu, the settings (`GameSettings`) and the music. It provides the game's `Session`. |
| The shell | `GameShell` (`scripts/ui/game_shell.gd`) | Everything a reign's screens stand in. It switches the one screen (`_switch_to`; `State` is `MENU`, `CONVERSATION` or `COURT`), makes the overlays and keeps their stacking, routes the bottom bar, holds the map view switches (height, manors, armies) and opens audiences. |
| The shell's parts | `ShellTools`, `ShellBattles`, `ShellDay`, `ShellReports`, `ShellCards` (the shell's `tools`, `battles`, `day`, `reports`, `cards`) | The tools over the map, one at a time (LEDGER, WAR ROOM, MISSIVE, LAWS, LEARNING, ECONOMY, BOOKS); the battles' encounter, parley, choice of tactics (`BattleTacticsPanel`), questions (`BattlePanel`), orders at the map's right edge (`BattleOrderPanel`), prisoners and result, and the slips over the map (`BattleStrip`) with the review of a deployment; whether time may run, each finished day's news, and the main story's event, which it opens by itself (`bring_story`); the letters waiting to open, a spy's report or the end of a battle that was fought; the chapter's full-screen cards (`ChapterCard`), each as the court is laid. Each is made by the shell and reaches it through `host`. |
| A reign screen | `ReignScreen`, the abstract base of `CourtScreen` and `ConversationScene` | The map in the middle, the FACTS column on the left and the council on the right (invariant 10; the frame is `ScreenLayout`). It holds the map view and its theme and the military panel, and declares what the shell needs from either screen. |
| The court | `CourtScreen` (`scenes/screens/court.tscn`) | Numbers and orders: the realm's facts, the bright map, and the council column (the record, the order box, the suggestions) behind the ENTER THE COUNCIL handle. |
| The conversation stage | `ConversationScene` (`scenes/screens/conversation.tscn`) | The talk: a beat queue (`ConversationBeats`) played in the audience window, the speakers' figures, replies and their costs, events, free text through `CourtVoice`. A council debate's two pages are played by its part `TalkDebate`. The words lie on `TalkPage`: the sheet grows with a scene up to `event_sheet_height`, and what is longer shows whole lines only, over a mark that turns to the rest. |
| The title | `MainMenu` (`scenes/screens/main_menu.tscn`) | Start, Load, the settings rows and Quit, over the live map. `TableLanding` carries the title's map down onto the table as the reign begins. |

**The overlays** live above whichever screen shows. Most are made once at launch, one per frame (`GameShell.overlay_steps`), others when they are first opened (the recruitment window, the Graphics page; and, where the overlays are made all at once, as in the tests, the WAR ROOM, LAWS, ECONOMY and THE BOOKS), and all are kept across screen swaps. The accessor of one made late makes it (`GameShell.laws_screen`), so what only asks whether it is open asks that (`war_room_is_open`, `books_are_open`, `pages_made`):

- the LEDGER, the WAR ROOM, the MISSIVE board, and the pages of LAWS, LEARNING, ECONOMY and THE BOOKS (what THE BOOKS say: `docs/design/REFERENCE_BOOK.md`), each laid over the map panel. A name on any screen asks for its entry by `Session.book_requested`, marked by `BookTerm`, and `ShellTools.open_book` lays THE BOOKS over what is open. LAWS, LEARNING, ECONOMY and THE BOOKS are each a `MapPage` (`LawsScreen`, `LearningScreen`, `EconomyScreen`, `BooksScreen`): opening, shutting, Esc and reading the state again are there. A page does not open another tool itself: it signals what is wanted and the shell acts (`EconomyScreen.laws_wanted` to `ShellTools.open_law`, `manors_wanted` to `ShellTools.open_manors`, which puts the manors' list out and turns the map to the province, as the list cannot be narrowed to one). `ShellTools.open_economy` opens the prices at a province, and the shell answers `Session.economy_requested` with it: the price of bread in the top bar asks for the realm's (`BreadPrice`), a province's card for its own. The LEDGER covers the screen's left column too, so its cards stand in a column of its own (`LedgerScreen.card`);
- the report popup and the info screen (`InfoScreen`: the tables of FAMILIES and RELIGION, and the CHRONICLE, a `ChronicleStory` for each story that has opened);
- the bottom bar, the news ticker, and the line that says over an open page who, or which battle's question, waits behind it (`WaitingLine`);
- the pause menu, and the Graphics page (`GraphicsPage`) that it and the title open;
- the list of saves (`SavesPage`), over the pause menu or over the card that ends a reign. Save Game opens it to save as a new one or over one of them, Load Game and the card to go on with one; the title's Continue takes the latest that can be read, and the news say so where that is not the last one written. A reign whose save is deleted counts as unsaved. What cannot be had back asks in its row. The page signals and `GameRoot` acts: the kernel writes and reads the save, and `SavedReigns` (`Session.saves`) keeps the folder, `user://saves`. Beside each save lie its name and house (`.cfg`) and a picture of the map (`.webp`, `Map3DView.picture`); the date and whether this version can read it come from the save's first lines (`SaveLoad.peek`), so no save is read whole to be listed. One that cannot be read is listed and says so.

The WAR ROOM's first opening waits for nothing that could be made before it. As it is made in play, and again as a reign's screen is laid, it has threads paint its wall's two pictures and work out the relief of the reign's home sheet (`WarRoomScreen.make_ready`); what any sheet's ink needs of the map pack is worked out behind the loading wheel (`WarSheetInk.pack_works`). None of it reads the campaign. Another pack or another home is made anew.

Each is placed with its rule for a screen switch (`place_overlay`, or `set_switch_rule` for one made on first use), and `_overlays_in_order` is their stacking.

**A window closes with its reign.** Every overlay's switch rule shuts it on the title (`State.MENU`), and what it holds of the clock goes with it, however it is hidden. When another reign takes the place of the one that is played (`GameShell.put_reign_away`: a new one, a load), the shell settles every overlay by that rule and then lays the new reign's screen, which brings back the bar, the news and the slips, and opens the question that waits in the new reign. So a new window needs its place in `_overlays_in_order` and its rule, and no word where a reign begins. What a part of the shell remembers of a reign besides, it forgets in the same call.

**The map panel** is `MapScreen`'s: it puts a `Map3DView` in the screen's map panel, feeds it from the session, and connects the panels that open on its signals:

- the fact card (`MapDetailPanel`); a person's name on it opens their own page over the map (`CharacterDossier`, which `ShellBattles` holds). An order of a card that has a sheet (`OrderOffer.sheet`) opens it beside the column instead of being given at once (`OrderSheet`): what the order asks and brings, who could carry it out, and the button that gives it. A new kind of such an order is a class of its own, a `SheetOrder`, named in `OrderSheet.order_of`, and its facts come from the kernel as a card;
- the hovered country (`CountryPanel`);
- the regiments' order menu (`ArmyOrderMenu`). It opens at the pointer, on whichever side covers no other unit's mark (`MenuSpot`, from `Map3DOrderView.other_mark_rects`): a menu takes every press inside it.

The spies' order menu (`SpyOrderMenu`) follows the same view. The LEDGER has its own order menu (`LedgerOrderMenu`).

**Escape** goes to whatever stands nearest the player. A window that can be shut answers it as its Close does, in its own `_unhandled_input`, which runs before the flow's. With no window over the map (`GameShell.is_under_window`) the flow asks the reign screen to give up one thing (`ReignScreen.step_back`: an aimed order, an open stack, the regiments chosen), and only when there is none does it open the pause menu. An order menu is a `PopupMenu`, a window with keys of its own: shut, it hears none, so it answers through `step_back`.

## The score

`GameRoot` makes one `MusicScore` once the overlays stand, and it outlives every screen. Each frame it takes the first row of `data/screens/ui/music_cues.csv` that holds (the title, a battle's result as its window opens, a card of the chapter, an event on the stage or its answer, the talk, a battle the crown's men fight, a battle's decision, a hazard on the realm, the season, the year of the reign, a scene the king has answered, else the map) and plays that cue's pieces (`music_pieces.csv`) by turns, with silence between them, or its one piece without an end; a cue without a piece is a silence. A piece heard to its end keeps out every lower row but those its row names in `gives_way_to`. The first line of each table says what its columns mean.

- **A screen plays no music and asks for none.** A new moment with music of its own is a row. A new kind of moment is a value of `when` (`MusicCue`) and its line in `MusicScore.__holds`, which reads what the shell and the state already say.
- **The score does not tell what the player does not know.** A row stands on what is before him or public in the realm, never on an enemy the crown has not seen or a plot it has not found.
- **A file comes from `assets/audio/`** with a line in its folder's `SOURCES.md`: the model or the author, the date and the licence.

## The interface's sounds

`GameRoot` makes one `InterfaceSounds` (`scripts/common/sound/`) before any screen, and it plays everything the player hears from the interface, on the `Effects` bus. What each kind sounds like, how loud and which goes before which is `data/screens/ui/interface_sounds.csv`; its first line says what the columns mean.

- **A button, tab, list row or link needs no line**: the player listens to whatever enters the tree. A button that is more than a press says its kind (`InterfaceSounds.set_kind`).
- **A sheet says so once** (`InterfaceSounds.watch`): it is heard to open and to close. An overlay placed by the shell is watched by `GameShell.set_switch_rule`.
- **What is no press is asked for** (`InterfaceSounds.play`): a click on the map, by its view's signal (what it chose, and a stack it opened); an order's answer, in `Session` (turned down, gold paid, an order to the army: what goes to the men sounds as an order though it takes gold, save what buys something, `Session.BOUGHT`); a seal. A view below the game UI asks for nothing: it signals.
- **One press, one sound.** What is asked for within the hold (`ui_sound_hold_s`) is heard as the one of the highest priority.
- **Silent**: hovering, the news ticker, the battle strip, the clock's steps.
- **A file comes from `assets/audio/ui/`**, cut by `tools/audio/ui_sounds.py`, with its line in `SOURCES.md` there.

## What can wait

Work that need not be done in the frame that finds it goes through one class, `FrameShare` (`scripts/common/frame/`), so that several such works never fall into one frame together. `GameRoot` makes one node of it, which runs last of all `_process`; the screens reach it as `Session.frame_share`, the map as `Map3DContext.share`, from its feed. The camera, the walking pieces and the poses run before it and never go through it.

- **A piece of work is a `FrameWork`**: what it is for, and one step that does a little and says whether it is done. The step is a method of its owner, never a lambda: the engine calls a lambda valid after its owner was freed, so the work would never be dropped (`tests/test_threads.gd`). Its owner makes it once, keeps the list of what is left, and hands it over with `FrameShare.soon`. A `FrameJob` is one whose labour a background thread does and whose only step takes the result. The labour is a class of its own (`FrameLabour`), made with the values it needs, since the main thread goes on writing the state meanwhile (`tests/test_threads.gd`). A work marked `from_next` gets its first step in the frame after the one that handed it over: for what a frame finds that is heavy already, as the one in which the camera leaps.
- **Once a frame there is one common budget**: `frame_target_ms` less what the frame has taken, what the engine took last time between the scripts and the drawing, and what drawing that picture took, at most `frame_share_ms` (`balance.csv`). It goes first to what the player waits for (`NOW`), the nearest first, then to the day (`DAY`), then to what is made ahead (`AHEAD`). `NOW` and `DAY` get at least one step in every frame; on a late frame nothing is made ahead. After the first, a step begins only if one as long as the work's longest still fits. At most `frame_uploads` steps a frame hand the graphics card something whose price falls due only when the frame is drawn, a texture or letters (`FrameWork.uploads`). A batch of houses is filled within its step, so that step is timed and not counted.
- **What is still waiting must look right meanwhile.** Its owner shows what it knew before: a regiment walks out yesterday's march, the ground keeps the last spell's weather, a figure on the top bar stands, a law's sheet has a mark where the price of bread is still being worked out, as has the ECONOMY page's line on what a price will be (and keeps the figures it had until new ones are told, except at an order given on it, which drops them and holds its levers until the new ones are told), a letter on supplies says what was written until the next town is found.
- **Without one the work is done at once** (a tool, a preview, a test of one part; `frame_share_ms` 0, as the suite sets it). What would only be made ahead is then not handed over at all (`FrameShare.shares`). A test of the sharing sets `steps_a_frame`, never a time.

The frame a day ends in also delivers `month_closed` and `revision` to every screen, so what their handlers do adds up in it:

- **What nobody sees is not worked out.** The price of a council's offer runs the order on a copy of the state, so `OfferButton` asks for it only while the council's column is open, one offer a step of the frame's share, or when its hint is shown, and again only once `state_changed` has come.
- **What a view reads from the whole state on `revision` waits for a share of a frame**, however little of it moved: the realm's card, the open card of a place, a page or a person on the map (`MapDetailPanel`), who waits in the council (`WaxSeal`), the month's figures (`TopBar`), the price of bread beside them (`BreadPrice`; a bar just laid has no price to stand by, and reads its first at once).
- **An open card is read again, never patched.** The card keeps what it is of (`MapDetailPanel.shown`), not the figures it was drawn with. Each revision it reads them again and draws itself only if it says anything new; while the player holds a button down or has its list open it waits. So an order given from it needs no line of its own to show.
- **What opens, opens in its place.** Another card opens at its head, and the one that stands keeps where the player had scrolled to (`MapDetailPanel.__open`). A panel that opens over the map lies inside the map's frame and beside the open column, not over it (`MarchConfirmPanel.room_of`). An order that a letter or a window asks for stands outside what scrolls, or whole within it.
- **A view that fills itself on `revision` does not listen to `month_closed` too**: a month's close always moves the revision. `month_closed` is for who needs the month's report itself.

## Who owns what

| State | Owner |
|---|---|
| Which screen shows, the overlays and their stacking | `GameShell` |
| Which tool is open over the map | `ShellTools` (one door) |
| The clock's speed, holds and banked days | `PlayClock`, one per session (`Session.clock`) |
| Which windows are pages, and the clock's hold (`page`) while one is open | `GameShell` (`__pages`): a new page goes in that list and says nothing of the clock itself |
| Whether a running clock waits behind the pause menu, a card or a report (`PlayClock.waits`; `passing` is the speed days pass at, which the map is fed) | the flow, each frame, from `ShellDay.time_may_run` |
| What is left of each frame, and what the scripts took of it (`scripts_ms`: the FPS counter says it in DEV MODE) | `FrameShare`, one per game ("What can wait") |
| Whether time may run | `ShellDay.time_may_run` |
| When the main story's event opens by itself, and the clock's hold (`story_event`) while it waits | `ShellDay.bring_story`, asked each frame by the flow; what it waits for is `GameShell.is_covered` (any overlay that does not lie beside the map), so a new overlay is waited for without a word here; over a page (`GameShell.is_page_open`) it says who waits (`WaitingLine`), and the card an answer opened on the map (`look_at_the_land`) |
| The map view switches (height, manors, armies) | `GameShell` (`set_height_view`, `set_manor_view`, `set_army_view`), which passes them to the reign screen; `show_place` takes the player where an event's answer sends him (`ConversationScene.place_requested`): `show_manor` lights the manors and opens one's card, `show_regiment` selects a regiment and opens its card, and the story waits until the card is closed; `ShellTools.open_law` opens LAWS with a law in hand, and the story waits until the page is |
| Which music is heard | `MusicScore` (`scripts/app/music_score.gd`), one per game, above the screens ("The score") |
| The saved settings (language, music, the effects' loudness, quality, frame cap, day and night, DEV MODE) | `GameSettings`; the flow applies each change as GameSettings reports it. DEV MODE changes no state, so the flow has the open views read theirs again (`Session.redraw`). Its orders are sent by the panels on the two sides of the pause menu: `DevTools` runs the reign on, gives gold and opens an event, `DevNumbersPanel` sets a number |
| The map's selection, aim and display state | the 3D map's owners (`MAP3D.md`, "Who owns what") |
| Game facts | the kernel; the UI only reads them |

## Where a new piece goes

- **A panel that opens on a map click or a bottom-bar tab:** its scene in `scenes/panels/` and its script in `scripts/ui/` (or `scripts/ui/map/` for the map's cards and order menus). The screen or the shell connects it to the signal that opens it.
- **A tool over the map:** made as an overlay (`overlay_steps`, `place_overlay`), opened through `ShellTools`.
- **Any window over the screens:** an overlay in `_overlays_in_order` whose switch rule shuts it on the title ("The overlays").
- **A new kind of reign screen:** extend `ReignScreen`, and implement what it declares.
- **Words a node writes itself:** a `reword()` and the `_notification` that calls it (`I18N.md`, "Changing the language").
- **After a change to a screen:** `tools/random_screens.gd` walks the screens by random presses (with `--map 1` the 3D map too) and finds what no test asks for; its header says how to run it and how to read it. `tools/screens/screen_sizes.gd` opens every screen at the window sizes players have, in one language, and measures what is cut off, covered, off the window or past the end of its list.
