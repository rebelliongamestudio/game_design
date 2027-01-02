# Kernel interface

How code outside `scripts/kernel/` uses the simulation, and what kernel code owes when it
changes the state (section 7). Read this before calling the kernel from a screen, a tool or a
test. How the kernel is built inside: `KERNEL_INTERNALS.md`.

The **kernel** is the module that simulates every event and every calculation: the
folder `scripts/kernel/`, entered through the class `Kernel`.

| To | Section |
|---|---|
| change something from a screen | 3.1 (`send`, `ask`), 2.2 (the commands), 4 (an order) |
| ask for something | 6.2 (by subject), 2.3 (the few asked by name) |
| know when to redraw | 6.3; the kernel's events: 2.4 |
| stop or run the clock | 3.2 |
| arrange a state in a test or a tool | 1, 2.2 (`fixture`, `adopt_state`) |
| change the state inside the kernel | 7 |
| save and load | 2.2, 8 |

## 1. Who may call what

| Layer | Folder | May use | May not |
|---|---|---|---|
| Kernel | `scripts/kernel/` | itself, `DataRepository`, `GameState` | anything in a higher layer (`ui/`, `llm/`, `common/`, the session among them; `tests/test_layers.gd`); threads (`tests/test_threads.gd`) |
| The UI's end of the queues | `Session` (`scripts/ui/session.gd`) | `Kernel`: `post`, `step`, `drain_outbox`, `query` | writing the state; deciding presentation |
| Model seam | `scripts/llm/` | the kernel's validators | the state directly; it is reached only through `CourtVoice` |
| Flow and views | `scripts/app/`, `scripts/ui/`, `scripts/map3d/`, `scripts/war_room/`, `scripts/ledger3d/` | what the kernel **answers** (section 6); `session.send` / `session.ask` for every write | writing anything the kernel holds; working an answer out of the state themselves |
| Foundation | `scripts/common/` | kernel keys and reads | the state; anything above it (`CLAUDE.md`, "Layers") |

Which view folders may not reach the session, and the tests that check it: `CLAUDE.md`, "Layers".

Four rules hold everywhere:

- **Only the kernel writes the kernel's state.** Code outside `scripts/kernel/` never
  changes the `GameState` a `Kernel` holds or anything inside it, by any route: not an
  assignment, not `append` / `erase` / `clear` on a table, not a write through a local
  variable that holds part of the state. A write is a command on the inbound
  queue. A test or a tool arranges a fixture the same way, with the `fixture` command
  (`session.fixture(func(s: GameState) -> void: ...)`), which runs inside a step.
  Two checks enforce this: a source scan (`test_kernel_access.gd`) and the write
  seal (section 2.5).
  A test that calls a rule directly may write a `GameState` that no `Kernel` holds
  (`SuiteData.campaign`, `GameState.new()`): it has no queue and no seal. Once a kernel
  takes it (`adopt_state`), the rule above holds for it.
- **Writes are queued; reads are not.** A read changes nothing, so it is synchronous.
- **The kernel answers.** Code outside asks it and gets a value or a small result; it does not hand
  the whole state to a rule and work the answer out itself (section 6.1).
- **The kernel decides; the model only words.** Model output enters the kernel only
  as validated action codes, clamped tone deltas (±3) and world deltas on paths listed
  in `data/realm/world_schema.csv` (CLAUDE.md invariants 1, 2).

## 2. The kernel: `Kernel`

`Kernel` (`scripts/kernel/kernel.gd`, `RefCounted`) holds `data: DataRepository`,
`state: GameState`, `engine: TickEngine` (the day and month machinery) and
`current_report: TickReport` (the last month closed, `state.month_report`, saved with the
reign; null before a reign's first month closes). One kernel runs one campaign; a test may make its own
with `Kernel.new(repo)`. What it answers is asked of one object for each subject, `kernel.units`,
`kernel.land` and so on (section 6.2). `ReignAnswers` holds these objects and the kernel extends it, so a view
that needs only the answers, such as the map or the war room's table, is handed a `ReignAnswers`:
the kernel, or the title's preview.

### 2.1 The queues

| Member | What it does |
|---|---|
| `post(kind, args := []) -> int` | puts a command on the inbound queue; returns its id |
| `step()` | takes the **whole** inbound queue and runs it in the order posted; a command posted during the step waits for the next one |
| `drain_outbox() -> Array[Kernel.Sent]` | hands over the outbound queue and empties it |
| `query(kind, args := []) -> Variant` | a computed read, synchronous; returns values or copies, never a reference into the state |
| `revision: int` | counts those commands (`state_changed`), for the kernel's own answers and for tests. No view reads it: it hears the event |
| `unsaved: bool` | whether the reign holds anything its last `save_campaign` or `load_campaign` does not, the war room's plans among it. The `mark_…` commands of what the player has seen leave it as it was. What loading and leaving ask about (`GameRoot`) |
| `has_pending() -> bool` | whether commands wait |

An id is the kernel's own sequence number, 1, 2, 3 …: unique within one kernel and
deterministic. A command's reply goes out as a `Kernel.Sent` with its `id`, `kind` and `reply`. An event the
kernel raises by itself goes out as one with `id` 0 and its `payload`, before the reply of the
command that raised it.

`preview_campaign(seed) -> ReignAnswers` answers about the campaign `start_campaign(seed)` would begin, made
once, for the title to show. The start then takes this very campaign, so one the title has shown is not made
twice. It is dropped when any reign begins.

The kernel is single-threaded. Every caller runs on the main thread; a worker thread
hands its result to the main thread before anything is posted, and never reads the state:
it is given the values it needs when it is made (`FrameLabour`, `UI.md`; `tests/test_threads.gd`).

### 2.2 Commands

The `kind` is the name; `args` the parameters in order. "—" is a command that replies nothing.

| Area | Command (args) | Reply |
|---|---|---|
| Campaign | `start_campaign(seed := 42)` | `Kernel.Result`: `OK`, or `CAMPAIGN_INVALID` with `last_error_detail` |
| | `load_campaign(path)` | `Kernel.Result`: `OK`, `NO_SAVE` (no file), `DAMAGED_SAVE` (a file that cannot be read), `NEWER_SAVE`, `OUTDATED`, `MAP_MISSING`, `PERSONNEL`; a refused load leaves the running campaign as it was |
| | `save_campaign(path, resume_speed := 1)` | `bool`; writes `GameState.to_dict()` as one JSON file |
| | `restart()` | — ; drops the reign |
| Day | `advance_day(parts := 0)` | a `DayReply`: how the day went, `ticked` on a month's last, its `status` (`Progress`), and what happened in it as events (section 2.4); with `parts` > 0, `RUNNING` until the day's last part (section 5) |
| | `next_tick()` | `TickReport`, or `null` when a decision blocks the month |
| | `resolve_battle_decision(token, choice)` | a `DecisionReply`: `ACCEPTED`, `DUPLICATE`, `STALE`, `INVALID` (its `error` says why) or `FAILED`, and the decision's `kind`; for a parley a `BattleParley.Reply` (below) |
| | `apply_event_choice(choice_id)` | an `OrderOutcome.OfEvent`: the event's `effects` (a `show_manor`, `show_regiment` or `show_law` deed names what the screen should open), the `drift` of opinions and the choice's authored `pose` (a `talk_poses.csv` code or `""`); `null` when no such choice waits |
| Orders | `try_execute(req: ActionRequest)` | an `OrderOutcome`: what the order did, or refused with its reason; `validate` first, then `execute` |
| | `form_army_group(codes)`, `disband_army_group(id)` | an `ArmyGroups.Formed`; whether there was one. Selection groups: bookkeeping, not orders |
| | `move_to(location_code)` | whether the king moved |
| | `hear(speaker, text, heard_by)`, `apply_order(answer: CourtAnswer)` | whether anyone heard; an `OrderPipeline.Done`, what was applied. A typed order's two halves (section 4.4) |
| War room | `plant_draft`, `plant_front`, `strike_draft`, `discard_drafts`, `restore_drafts`, `deploy_drafts` | the pencilled orders: a `WarDrafts.Outcome` for a front and for what is sealed and sent, whether there was one for `strike_draft` |
| | `place_plan_piece`, `move_plan_piece`, `edit_plan_piece`, `remove_plan`, `clear_plans`, `draw_plan`, `reshape_plan`, `shift_plan`, `restyle_plan`, `restore_plans` | the annotations: a new id, `true`, or a count when the write landed (`Kernel.landed`) |
| Letters | `mark_missive_read(id)`, `mark_missives_seen(id := -1)` | — / whether any was unseen |
| Council | `mark_matters_heard(ids, all := false)` | — ; the ministers `ids`, or with `all` the whole council, have been heard on the month's matters (`state.court.heard_ids`, `heard_all`; a month's close clears them) |
| | `keep_council_phase(phase)` | whether anything changed; the phase of the council's help the king keeps whatever the month is, `""` to let it follow the months (`CouncilPhase`, `state.court.council_phase_kept`); bookkeeping, not an order |
| DEV MODE | `dev_run_on(tick)` | an `Answer`; plays whole days until the month turns, events given their first answer and battles the commander's: asked again until `state.tick` is the month wanted (`DevOrders`). Refused, as the three below, while DEV MODE is off |
| | `dev_gold(gold)` | an `Answer`; the treasury's, with its reason |
| | `dev_event(event_id)` | an `Answer`; the event stands before the crown whatever its month and trigger, one that waited opens again in its turn |
| | `dev_set(path, value)` | an `Answer`; the number at the path (`DevNumbers`) is `value` from now on, through the writer that owns it: a realm's, a province's, a house's, a regiment's, a person's, or a law's value in force everywhere. Refused, with nothing changed, for a path that is none of them or a value out of its range |
| Chapter | `mark_card_seen(card_id)` | whether the player went on from the card (`ChapterCards`) for the first time |
| Tests, tools | `fixture(edit: Callable)` | what `edit(state)` returned; it runs inside the step. `scripts/` never posts it |
| | `adopt_state(state)` | — ; begins a reign on a state built elsewhere, as a load would. `scripts/` never posts it |
| | `hold_day_before_month_end(day_ceiling)` | whether the day rolled back (`tools/map3d/bench.gd`) |

**A parley's reply**, a `BattleParley.Reply`: its `talk` says how the envoys' step ended
(`kernel.battles.talk_result` makes a `BattleView.Talk` of it for the screen), because the battle it ends is no longer in
`battle_view`; its `rite` is what the king did (`kernel.battles.rite_result`), `{}` for nothing.

**A letter's orders** are no command of their own. `kernel.letters.page_of` gives what the letter
says and offers now, a `MissiveBoard.Page`; a letter on supplies takes many turns of `read_on` to be
whole. Each offer is an `OrderOffer` checked against the state now, as a card's are, with what the
king should know before he gives it in `hint`. A button sends its `request` by `try_execute`.

What says whether something was done is an `Answer`: `is_ok()`, and `error`, the message why
not. One that brings something back is a small class that extends it, in its giver's file.
`Progress` is the answer of what may stop short of its end (a day, a battle's step), with its
`status` and the `decision` it waits for.

`Result.OK` is `0`: compare with `== Kernel.Result.OK`, never as a bool.
`last_error_detail` is the kernel's reason, as data: a message, or a String that is itself data (`SaveLoad`'s code, a map id); `CampaignMessages` words it.

### 2.3 Queries

| Query (args) | Returns |
|---|---|
| `pending_decision()` | the decision the day waits on, a `KingQuestion` (`token`, `kind`, `choices` and whom it is about; below); `null` when none |
| `battle_view()` | a `BattleView` (`BattlePresentation.snapshot`): what the crown knows of its battles, made new for each call from copied facts and delivered estimates, never battle truth. `decision` is the waiting decision as its window shows it, a `DecisionView` by kind (`kernel.battles.decision` makes the same of `pending_decision()`); the war room reads a unit's tasks as a `TaskView` and prices one with `kernel.battles.task_quote` |
| `event_costs()` | what each choice of the pending event would take: choice id -> `EventSystem.Cost`; `{}` when none waits. A what-if: each choice is answered on a copy |
| `order_cost(req: ActionRequest)` | what the order would take now, as an `EventSystem.Cost`; null when it would be refused. A what-if: it is run on a copy |
| `review_drafts()` | the war room's resolutions as they would be sealed now: a what-if |

**What a day may wait on**, by the `kind` of the pending decision. A battle's carries its
`battle_id`, a siege's the `siege`; the answer is one of its `choices`, sent by
`resolve_battle_decision` with its `token`.

| `kind` | What is asked | `choices` |
|---|---|---|
| `encounter` | a face-off's notice | `continue` |
| `battle_event` | an event of a battle (`BattleEvents`) | the event's own |
| `siege_terms` | a siege's terms (`SiegeTerms`) | `accept`, `refuse`; `continue` alone when it tells the king that what he agreed to is off |
| `siege_event` | EV-36 (`SiegeMine`) | the event's own |
| `parley`, step `envoys` | the envoys (`BattleEnvoys`); `called` is the enemy's opening: `pay:<gold>`, `truce`, `leave` or `defiance` | `accept`, `offer:<term>`, `refuse` |
| `parley`, step `duel` | the champions (`BattleParley`); `called` is the enemy's, `""` for none | `champion:<id>`, `pass` or `refuse` |
| `parley`, step `rite` | the king's rite (`BattleKingsRite`) | `raise:<id>`, `pray`, `banner`, `strike`, `pass` |
| `tactics` | the choice of tactics (`BattleTacticChoice`) | `commanders` takes every commander's pick; an answer `<unit>=<tactic>,…` names some or all. A small force of the crown's answers with one of `SmallForce._CHOICES`, and a break-out ends the battle at once |

### 2.4 Events

| Event | Payload | When |
|---|---|---|
| `reign_began` | `"new"`, `"loaded"` or `"ended"` | a campaign started, loaded, or was dropped |
| `month_closed` | `TickReport` | a month closed |
| `order_explained` | `OrderLessons.Said`: the `speaker`, the `changes` as messages and the `lesson`, whose line the talk words | an order carried out by `try_execute` or `apply_order` is the first of its kind while the council explains (`COUNCIL_SYSTEM.md`, "Scaffolding decay"); it comes before the order's reply |
| `decision` | the pending decision (`KingQuestion`), `null` when none | the pending decision changed |
| `day_stopped` | the kernel's error, a message or a String | a kernel error stopped the day; `CampaignMessages.day_stopped` words it |
| `plans_changed` | — | a war-room plans write landed |
| `missives_seen` | — | letters went from unseen to seen |
| `state_changed` | — | a command changed the state the views mirror (not the war room's plans): what was worked out of it no longer holds. A day under way changes nothing until it is over. It comes before what else the command has to tell as it ends |
| `letter_came` | `KernelEvent.LetterCame`: the letter's `id` | a letter was written, one event each, in order: at once for one an order brought, once the day is over for one the day brought. Not for the letters of a reign as it begins (`next_tick`, a load), nor of days played at once (`dev_run_on`) |
| `work_finished`, `work_advanced`, `column_arrived` | `KernelEvent.WorkFinished`, `WorkAdvanced`, `ColumnArrived` | a building is finished, or has passed a share that is news; a regiment has come to rest |
| `attack_ended`, `courier_news` | `AttackEnded`, `OfCourier` | an attack on a foe or his camp is over; a courier delivered, was held up or lost |
| `courier_set_out` | `OfCourier`: a `CourierRide`, of the class of what he rides for | a courier will ride from the next day on: at once for one an order sent, and as a reign begins for all who wait. The news says so as the clock starts that day (`PlayClock`) |
| `column_fed`, `supply_barred`, `supply_open_again` | `ColumnFed`, `SupplyBarred`, `SupplyOpenAgain` | a town on its way fed a regiment; the town that supplies it lies ahead of it now; or no longer |
| `battle_ended` | `BattleEnded` | a battle is over, one that a town's fall called off too |
| `town_besieged`, `storm_repulsed`, `siege_lifted`, `town_lost`, `town_freed`, `town_taken`, `town_given_up`, `town_passed` | the class of that name (`TownLost`, …): the `town`, and the enemy `host` | the war's turns at a town; `town_taken` and `town_given_up` are of a town the crown took; `won_back_by` and `won_back` say that its own realm has it again; `TownPassed` says to which realm (`to`) a town held for months now belongs |
| `raid_began`, `raid_spoils` | `RaidBegan`, `RaidSpoils` | a host begins to plunder; a beaten one's plunder comes in |
| `building_idle`, `hazard_news` | `BuildingIdle`, `HazardNews` | with a month's end: a building stands idle; a hazard's toll, or its end |

What a day brought (`KernelEvent.OF_A_DAY`) is told once the day is over, before the reply that tells of it, in the
order of the day's phases (`DayEvents`), and before the day's letters; the days of `next_tick` and `dev_run_on` tell
nothing. The news bar gathers it and says it in an order of its own (`DayNews`).

What has happened in the reign is a value of a class of its own (`KernelEvent`), and no screen finds it out by
comparing numbers. A command's events come before its reply. As a reign begins, whatever the one before
still had to tell is dropped.

A view that mirrors the state redraws once a pump in which `state_changed` came (`&"revision"`, section 3.1), and
decides what changed itself with a cheap change key (section 6.3).

### 2.5 The write seal

In debug builds and in the test suite (`Kernel.check_writes`), the kernel hashes
every saved field of its state (`GameState.fingerprints()`) at the end of every step and
checks the hashes at the start of the next. The check reads every field anew; at the end of a
step a record that nothing took to write keeps the hash it had (`KERNEL_INTERNALS.md` §4). A day
run in parts is checked before its first part and sealed after its last. A write between two
steps, by any route, fails an assertion that names the two steps and the fields written.
Release builds skip the check, and so does the map's bench (`tools/map3d/bench.gd`), which
times what a player's build runs.

## 3. The UI's end: `Session`

A `Session` (`scripts/ui/session.gd`) holds one running `Kernel` (`session.kernel`), the
play clock (`session.clock`, section 3.2) and the model seam. It changes no state.

There is no global session. A view finds its own in the scene tree:

- `Session.provide(node, s)` makes `node` the provider of `s` for everything under it.
- `Session.of(node)` walks up from `node` to the nearest provider and returns its
  session, or null when there is none.
- A view looks it up once, as it enters the tree: `var session: Session`, set by
  `session = Session.of(self)` in `_enter_tree`. A lookup walks the tree, so nothing
  calls `Session.of` per read (no getter). A node used before it enters the tree is
  handed its session by whoever makes it (`view.session = session`).
- `GameRoot` uses a session provided above it if there is one; otherwise it makes its
  own in `_enter_tree`, before its children enter. Either way it provides it.
- A tool's root node makes one with `Session.make_on(self)`: a child, provided on it.
- A test file extends `SessionTest` (`tests/session_test.gd`): the test node provides
  the file's own session, made with the suite's settings when the test enters the tree.
  A node a test never adds to the tree has no provider above it: the test provides on
  it directly.
- A static helper has no node to ask: it takes the session, or the `data` and `state`
  it reads, as arguments.

In `scripts/`, only `GameRoot` and `Session` make or provide a session; two sessions
can run side by side, each on its own kernel (`tests/ui/test_session_lookup.gd`).

### 3.1 Sending and receiving

| Member | Use |
|---|---|
| `send(kind, args := [], on_reply := Callable()) -> int` | post a command; `on_reply(reply)` runs after the step that runs it |
| `await ask(kind, args := [])` | post a command and wait for its reply (the next frame at the latest). The caller is a coroutine from there on |
| `run(kind, args := [])` | post, step at once and return the reply. Only for `PlayClock` (a day's result decides whether the next runs), tools and tests (`test_kernel_access.gd`) |
| `pump()` | step the kernel if anything waits and deliver what came out; `Session._process` calls it once a frame |
| `on(kind, handler)`, `off(kind, handler)` | a handler for an event kind (section 2.4), or for `&"revision"` (no argument). A handler whose object is freed is dropped |
| `fixture(edit := Callable())` | tests and tools: the `fixture` command, run at once |
| `take_lessons(speaks)` | the explanations of orders no talk has said yet, handed over once, of whoever the callable lets speak. The session keeps them from `order_explained` until then |
| `kernel` | the running `Kernel`: a view reads the state through it (`session.kernel.state`, `session.kernel.data`, section 6); the session keeps no forwards |

Delivery happens only in `pump`, after a step has finished: no handler runs while the
kernel is half-way through a change. In a pump, the replies and events go out in the
order the kernel produced them, then the `revision` handlers once if the state changed: a view that keeps something
worked out of the state drops it on `state_changed`, one that shows it draws again on `revision`.

Two places step the kernel: `Session.pump` and `Session.run`. In `scripts/`, only
`play_clock.gd` calls `run`; every other write is `send` or `ask`, the session's own too.

### 3.2 The clock

Time flows; there is no End Turn. The kernel never sees a second (invariant 2): the
clock is the player's pacing and lives outside it, in `PlayClock` (`session.clock`).
`GameRoot._process` (`scripts/app/game_root.gd`) steps it; it runs each due day with `session.run(&"advance_day", …)`.

A day's end is spread over frames: it is a work of `FrameShare` (`UI.md`, "What can wait"), one
part of the day a step; without a share it runs whole, as in the test suite. It begins before the day is out,
by a little more than the last one took, so the day is settled about as it ends. Until it
completes `settling` is true and no `state_changed` comes. The day goes on on the map
meanwhile: a part walks what it already knows of the day (its march, its ride) and takes nothing new from the state (`Map3DGameView.settling`). A day caught
part-way by a pause or a menu still runs to its end.

| Member | Meaning |
|---|---|
| `speed`, `set_speed(speed) -> bool` | 0 paused, 1, `time_speed_fast`, `time_speed_faster`; refused while held. A change of speed or a stop keeps the share of the day already gone; a stop forgets whole days banked (a long frame's), so none runs in a burst after it |
| `resume_speed`, `set_resume_speed(speed)` | the speed Space resumes at; saved with the campaign |
| `day_progress`, `set_day_progress(share)` | share of the current day gone, 0..1; presentation only. A stopped clock holds it, so all the map draws from it stands still |
| `banked()`, `forget_banked()` | the days banked toward the next one: `day_progress` is this number held to 0..1. It passes 1 when a day settles late and falls under 0 when one settles early, so what must never stop or step back reads it (the marches). Forgetting it puts the day back to its dawn: a report, a battle decision, a day that stops short and a new reign do |
| `hold(who)`, `release(who, force := false)`, `is_holding(who)`, `held` | named holds, one for each thing that stops the clock ("ledger", "war_room", "parley_result", "battle_decision" …); a held clock does not start. Letting go starts nothing, "battle_decision" stays while a decision is pending, and `force` lets go of all the others |
| `watch_a_day()` | runs what is left of the day and the whole day after at the slowest speed, then goes back to the speed the clock had |
| `speed_changed(speed)`, `held_changed(held)` | its own signals |

The session keeps the clock in step with the kernel: a `decision` event holds it
("battle_decision") or lets go; `day_stopped` holds it ("simulation_error");
`reign_began` stops and unholds it; an accepted `resolve_battle_decision` stops it,
and a face-off's notice runs it on at the resume speed.

### 3.3 Notifications between views

`news_published(said)` (through `session.publish_news`, which takes a message, never a
worded line, and lets `Msg.ok()` pass unsaid), `menu_requested`,
`realm_card_requested`, `own_page_requested`, `battle_view_requested(regiment)` and
`book_requested(entry)` are signals on the session.
They are UI to UI and carry no kernel state.

## 4. Orders

### 4.1 `ActionRequest`

```gdscript
var req := ActionRequest.make("ARMY_MARCH", {"regiment": code, "dest_px": at, ...}, target)
session.send(&"try_execute", [req], func(outcome: OrderOutcome) -> void: ...)
```

Whether an order would be taken now is `kernel.orders.refusal_of(req)`, and for a war-room pencil
`place_refusal_of(req)`. Inside the kernel they are `ActionSystem.validate(req, state)` and
`validate_place`. The answer is a message (`Msg`, `{key, params}`): `Msg.ok()` (key `""`) when
the order is legal, else the refusal's key and its params. Test it with `Msg.is_ok(m)`; the
screens word it with `Words.text`. What it would take is `order_cost` (section 2.3). Whatever carries a refusal on (an
`error`, a `refused`, a `reason`) carries this message. How messages, keys and
translation tables work: `docs/design/I18N.md`.

`try_execute` replies an `OrderOutcome` (`ActionSystem.execute`), what the order did: `ok`, or the
`error` it was refused with; its `effects` in order, each an `Effect` with its `reason`; and
the `drift` of opinions. `outcome.under("treasury")` answers what moved under one metric,
`effect.line(data)` the ledger's line. A clicked suggestion is a real `ActionRequest` with real
parameters: always legal, always affordable, no model call.

### 4.2 Action codes

The codes `ActionSystem` handles, by area. Each has a row in
`data/realm/order_costs.csv` (its cost, CLAUDE.md invariant 8); most also have an
ideological signature in `data/realm/action_signatures.csv` (how each ideology in the
council feels about it, which drives opinion drift).

| Area | Codes |
|---|---|
| Army | `ARMY_MARCH`, `ARMY_GARRISON`, `ARMY_STANCE`, `ARMY_SEAT`, `ARMY_CAMP`, `ARMY_CAMP_STRIKE`, `ARMY_DRILL`, `ARMY_RECRUIT`, `ARMY_TASK`, `ARMY_TASK_CANCEL`, `SIEGE_PLAN`, `SIEGE_ASSAULT`, `SIEGE_TERMS`, `LEVY_RAISE`, `MERCENARY_HIRE` (`company`), `MERCENARY_DISMISS` (no parameters) (`Companies`) |
| Supply | `SUPPLY_POINT_SET`, `SUPPLY_TOWN_CHANGE`, `SUPPLY_POINT_CLEAR`, `SUPPLY_CARRY_SET`, `WORKSHOP_RATE` |
| Battle | `BATTLE_ORDER`, `BATTLE_TASK`, `BATTLE_TASK_CANCEL` |
| Prisoners | `PRISONER_PROPOSE`, `PRISONER_RESPOND`, `PRISONER_SETTLE` |
| Houses' men | `HOUSE_SUMMON` (`house`, optional `regiments`: rides by courier, answered on arrival by `HouseSummons`), `HOUSE_COUNTER` (`house`, `offer` = `gold`\|`manor`\|`forgive`, `gold` or `manor`: answered at once, once per short answer), `HOUSE_SEND_HOME` (`house`, optional `regiments`: they march home, `HouseLevies.send_home`), `CROWN_SEND_HOME` (no parameters: the crown's own that stand idle march home, `CrownSendHomeOrder`) |
| Manors and economy | `MANOR_BUY`, `MANOR_SELL`, `MANOR_BUILD`, `MANOR_SEIZE`, `MANOR_FOCUS`, `MANOR_DEMOLISH`, `MANOR_RUSH`, `BUILD_ECONOMIC`, `GOODS_BUY`, `GOODS_SELL`, `GOODS_GIVE`, `PROVINCE_WASTE` (`province`: rides by courier, burned on arrival by `ScorchedLand`), `TREASURY_GIFT` (`gold`: from the king's own purse to the treasury), `ROYAL_RELIEF` (no parameters: `relief_gold` from the treasury for `relief_contentment`, once in its `cooldown_ticks`), `TOWN_WALL` (`town`: begins a wall round an open town of the realm, `TownWalls`), `TRADE_ROUTE_SET`, `DUES_PRESS`, `DUES_FORGIVE` |
| Foreign realms | `REALM_GIFT` (`kingdom`, `gold`: the gold goes to the realm, its standing rises by `RealmGiftOrder._worth`), `TRIBUTE_SET` (`kingdom`, `gold`, `months`; `gold` 0 ends it: paid at the month's end by `ForeignCourts.settle_month`) |
| Credit | `LOAN_BORROW` (`lender` = a house's family, `guilds` or a foreign kingdom, `gold`, `security` = `{manor: cell}` or `{tariff: burg}`: answered at once by `LoanBorrowOrder`), `LOAN_REPAY` (`loan`: all the crown owes on it, a loan in default included, `LoanRepayOrder`), `AID_ASK` (`occasion` = `knight`, `ransom`, `marriage` or `other`: `AidAskOrder`) |
| Governance and law | `GOVERNOR_SET`, `LEDGER_AUDIT`, `LAW_SET`, `REALM_LEARN` (`learning`: a code of `data/realm/learning.csv`; what may be chosen today is `Learnings._choices`, `Learnings`) |
| Court | `COUNCIL_CONSULT`, `COUNCIL_DEBATE_RULE` (`side` = one of the two ministers who argue, or `neither`: ends the debate in `state.court.debate`, `DebateRuleOrder`), `CHARACTER_REWARD`, `CHARACTER_PUNISH` (`mode` = `reprimand`, `imprison` or `exile`) and `CHARACTER_FREE` (their target is the person, `PunishOrder`, `FreeOrder`), `CHARACTER_CONFIDE`, `CHARACTER_INVESTIGATE` (its target is the person: the Spymaster writes some days later, `Inquiries`), `RECRUIT_COURTIER` (`seat`, `candidate`: fills an empty seat, `SeatFillOrder`) |
| Factions | `FACTION_NEGOTIATE` (`faction`, `terms` = `all`\|`part`: decrees the faction's demand, or half of the way to it), `FACTION_SPLIT` (`faction`, `character`: buys a member away); both `FactionOrders`, answered at once |
| Spies | `SPY_SEND`, `SPY_MISSION` |
| Events | `EVENT_CHOICE` (through `OrderPipeline`) |

The action tables also hold rows that no system executes yet: `ActionRule._UNBUILT`.
`validate` refuses them before any cost (`order.refused.not_built`), and the model's
catalog, its promises and the dossier's tools leave them out by asking
`ActionRule.executes`. The kinds of `ARMY_TASK` that nothing carries out are refused
in the same way (`TaskKind.UNBUILT`; `TaskKind.carried_out` gives the others). A code or
a kind leaves its list with the change that builds it (`test_unbuilt_orders.gd`).

### 4.3 Paid retries are replays

Orders that spend or reserve (recruitment, battle orders, battle and army tasks,
prisoner actions) carry a request id. A repeated request returns the saved outcome
and spends nothing; the same id with a different request is refused. Where the receipts
are kept: `KERNEL_INTERNALS.md` §5.

### 4.4 A typed order (the model)

`Session.submit_free_text` → `CourtVoice` → `Voicer` makes **one** model call that returns a
narrative and its impacts.

1. The words the player typed reach the kernel first, as the `hear` command. The model is asked once they are heard: its
   prompt tells what the listeners remember. Who listens, who answers and which event waits are those of the moment he spoke.
2. `ResponseValidator` makes a `CourtAnswer` of the model's text. It keeps only legal action codes,
   clamped deltas and schema-listed world paths on the player's realm.
3. The answer reaches the kernel as `apply_order`. It carries the event that waited as the king
   spoke (`event_id`): a choice in it answers that event and no other.
4. `OrderPipeline.apply_order` executes the actions, applies the world deltas through
   `WorldLedger`, applies the court reaction, charges the generic cost if nothing else cost
   anything, and returns the ledger lines that actually applied.
5. The screen prints the narrative and then those lines, so an overreaching narrative shows as such.

A month has `prompt_calls_per_tick` such calls; past them the player is told so and no call is made.
A reply that does not come or cannot be read is a `CourtAnswer` whose `error` is a message for the
player; what was wrong with it goes to the log. Without an API key the game runs offline:
`Session.has_model()` is false, the line the player types on is not shown, and the pause menu says why. Low-stakes
minister lines use `TemplateVoicer` (no call).

A council debate has a call of its own, `Session.voice_debate` → `Voicer.debate`: it returns the words of the two
ministers (`DebateLines`), which the screen posts as `hear`, and nothing that changes the state.

## 5. The day and the month

`TickEngine.resolve_day(state)` runs one day as a saved, resumable transaction
(`state.day_resolution`, `DayResolution.PHASES`). The phases, the tactical substeps
and the month settlement are listed in `KERNEL_INTERNALS.md` §6. For a caller:

- one call ends the current day, unless it blocks on a decision;
- with `parts` > 0 a call runs that many parts (a phase, a piece of a long one,
  or of a tactical substep the march with its contacts, in a crowd a few columns at a time, then each battle) and replies
  `Progress.RUNNING` while more are left; the day ends exactly as one run whole. Between
  parts no command meets half a day: the kernel runs the rest of the day before any other
  command, and the next `advance_day` gives that day's reply;
- a blocked day is saved half-done; saving and loading in between is allowed, and the
  day resumes at the same phase, substep and battle;
- the thirtieth day's end closes the month (`TickReport`);
- `resolve_decision(state, token, choice)` accepts a decision once; a stale or
  repeated token changes nothing.

## 6. Reading the state

### 6.1 Rules

- **Ask the kernel.** It applies visibility, defaults and canonical ids, and the caller needs neither
  the state nor the tables. A question that is new from outside becomes a typed method of the kernel's
  object for its subject, not another static function that takes a `GameState`, and not a name for
  `Kernel.query`, whose call by name costs fourteen times a method's.
- **Nothing outside the kernel names `GameState` or reads `kernel.state`**, tools and tests excepted, nor does it call
  a static function of the kernel's that takes one (`tests/kernel/test_kernel_answers.gd`). Whether anybody reigns is
  `kernel.has_reign()`, which reign it is `kernel.time.reign()`; a view that redraws on a change asks the subject for its
  change key.
- **An answer asked for every frame** is laid out once a kernel step for all who ask, and replaced as a
  whole. The state changes only in a step, so nothing has to be dropped in between. It is done where a
  measurement asks for it: a small rule, such as where a unit stands, takes no longer than looking a kept
  answer up. `KernelAnswers`, the base of every subject's class, says when to begin anew. While a day runs in
  parts (section 5) the revision stands and the state moves on: a unit that a kept answer names may be gone, or
  have come to a battle since, so who looks it up again allows for none.
- Never keep a reference to a state dictionary across a new `revision`; the kernel may
  replace it.
- **Another realm's unit** is answered for by what is seen of it: its `UnitSign`, where it stands, what it does. Out of
  the crown's sight it is no unit at all, and its people, food, road and goal are never told (`row`, `fit` and the like
  are the crown's own units'), save in DEV MODE. `kernel.sight` says what may be known of its strength.
- The player sees only what reached the king. `Intel`, `Sight` and
  `BattlePresentation` decide that, and `kernel.sight` answers by them; a view never reads `foes` or `battles` to show the
  enemy's truth. In DEV MODE (`DevMode.on`) they show the truth, and what is hidden by other means is
  written beside what the king was told by `DevTruth` alone, which answers with nothing while it is off.
  A rule, and whatever the save keeps, never asks for DEV MODE.

### 6.2 The common queries

| Need | Call |
|---|---|
| The units | `kernel.units` (`UnitAnswers`), by a unit's code: `has`, `sign_of` (a `UnitSign`: whose it is, its name, arm and picture), `label_of`, `realm_of`, `is_foe`, `is_ours` (and all of those, `ours`), `commander_of`, `position_of`, `order_of`, `facing_of`, `destination_of`, `road_of`, `day_march_m`, `march_days`, `arrival_days`, `loads`, `members_of` an army, `drill_price`, `burn_terms` and `km_to_camp` for an enemy camp, the change keys `drawn_key` of all the map draws them by and `march_key` of a day's walk, `fit`, `has_fit` and the rest of its methods. The 3D map asks its own, `Map3DGameView.units`, which answers for the state the map was fed |
| The people at court | `kernel.people` (`PeopleAnswers`): a `person` by their id, a copy; `has`, `everybody`, `king_is_at`; `present`, `reachable`, `listeners`, `speaker_for`, `addressed_absent`; by a person's id `ties_of`, `memory_of`, `knowledge_of`, `removal_of`, `factions_of`, `is_dead`; `is_inquired_into`, `inquiry_told`; the change key `fates_key` |
| Couriers and decrees | `kernel.couriers` (`CourierAnswers`): `days_to_unit`, `days_to`, `spy_days_to`, `fee_of`, `riding_march`, `riding`, `sent`, `ride_ahead`; by a law's code `decree_reach`, `decree_quote`, `decree_untold`, and `decree_key`, the change key of the first two. The 3D map asks its own, `Map3DGameView.rides` |
| What the king knows | `kernel.sight` (`SightAnswers`), the map's `Map3DGameView.sight`. The armies: `units` (codes: his own and the foes in sight), `foes`, `sees`, `ghosts`, `scouting`, `strengths`, `reckoned_men`, `men_drawn`, `reading_of`, `awaits_report`, `abandoned_camps`. The enemy's food: `enemy_roads`, `enemy_camps`, and `enemy_roads_key`, their change key. The land: `manors_in_full`, `manor_bars`, `manor_bar`. The change keys: `taken_key` of the towns taken by arms, `manors_key` of the bars and the manors known in full |
| The council and the story | `kernel.court` (`CourtAnswers`): the `event` before the crown, a copy, and by its id alone `event_waiting`; `seats`, `holder_of` one; `matters` (the concerns and proposals of a month's report), `still_holds`, `remark_of`, `worries`, `spokesman_for`, `proposes_orders`, `keeps_to_a_phase`, `begins_to_remind`, `is_heard_out`, `was_heard`; `debate`, `debate_answers`; `empty_chairs`, `candidates_for`, `seat_offers`; `title_card_due`, `has_heard` a scene that comes once, `stories` of the CHRONICLE, `scene_words`, `war_preparation`, `is_crown_lost` |
| An order before it is given | `kernel.orders` (`OrderAnswers`): why one is refused now, `refusal_of`, and of a draft its place alone, `place_refusal_of`; `fill_refusals` of offers, `choices` (what the model may name in the orders it proposes), `outcomes_this_month`, `drill`, `waste_terms`, `places_abreast`; the WAR ROOM's drafts, `draft_of`, `has_drafts` |
| Which arm, which piece | `Units.arm_of(repo, unit)`, `Units.piece_of(repo, unit)` |
| One thing on the map: a pick, a selection, a card's or an order's target, a letter's subject | `MapTarget`: a constructor for each kind, `same_as`; what the map knows of it now, `kernel.sight`: `placed`, `name_of`, `realm_of`, and `kernel.land.realm_at`; a letter's is `Missive.subject`. Two kinds lie nowhere on the map and only a letter is about them: a flow of the LEDGER and a faction |
| Places and roads | `MapCoords.metres_to_pack`, `MapCoords.pack_to_metres`, `MapCoords.metres_per_pack_px`, `ArmyRoute.curve_px` |
| Counts of men | The crown's own: `kernel.units.fit` of a unit, `people_by_arm` of them all. Any unit's as the crown reckons it: `kernel.sight.reckoned_men` |
| Battles | `kernel.battles` (`BattleAnswers`), by a unit's code or a battle's id: how a unit stands in its battle, `stand_of`; `fights`, `is_on`, `fought`, `has_any`, `crown_is_fighting`, `battle_of`, `name_of`; for the windows and the map `contact`, `decision`, `talk_result`, `rite_result`, `map_view`; for an order `task_view`, `task_quote`, `retreat_text`, `march_warning`. The 3D map asks its own, `Map3DGameView.battles`. A unit's strength as the crown knows it: `kernel.sight.strengths`, and of a foe in a battle that is over: `KnownStrength.of_record(repo, record, side)` |
| Land and towns | `kernel.land` (`LandAnswers`): who holds a province, a manor or a town (`realm_of`, `provinces_of`, `holdings` of the whole map, `realm_of_town`, `province_of_town`, `realm_at` a target), the crown (`crown`, `home_province`, `crown_people`), what the map draws (`name_grounds`, `borders`, `outline_of`, `borders_drawn`, `weather_of` with its change key `weather_key`, `burnt_cells` of land laid waste; `border_key` is the change key, `holdings_key` that of `holdings`), a town's works (`has_walls`, `works_of`), what is being built (`paid_walls`, `works_under_way`), `place_label`, and every manor at once with what the king knows of it, `manors` (`manors_told_key` is the change key of what letters say there). The 3D map asks its own, `Map3DGameView.land`; for a state no kernel steps (the title's preview) a view makes its own `LandAnswers`. From the tables alone: `ManorPlace.label_of`, `MapTerrain.is_water`, `MapTerrain.cell_center` |
| The markets of the provinces | `kernel.market` (`MarketAnswers`), by a province's code and a pool: the `provinces` of the realm that have one, the gold a cart at the base price (`base_gold`), how long a pool's stock lasts (`cover`, per mille of a month; "" for the realm's all together); what a cart of it fetches there (`gold_a_cart`; "" is the realm's, the mean of its prices by need), how much more than a month ago (`trend`) and `why`; the `levers` on that price (`MarketLever`: an order, or the page it is given on, why it is refused, what a sale `brings` the treasury and what a road `costs` the king), and what it would fetch two months on with each, `ahead`, worked out a `step` at a time (`MarketAhead`), with the levers of the same `key`. A province without a market answers 0 or nothing. Keep an answer until the change key `key` moves; it moves far more often than prices do, so finish a reading before beginning the next |
| The realm | `kernel.realm` (`RealmAnswers`): the month's change key `month_key`, `is_reckoned`, and `reckon_a_part` to spread the reckoning over frames; a `figure` by its metric's name (`has_figure`), its `strength`, `told_strength_of` another realm, `is_at_court`, `has_faction`, `faction_leader`, `is_hazard_active`, and what the model may move: `world_fields`, `is_own_field` |
| Sieges of the crown's | `kernel.sieges` (`SiegeAnswers`), by the town's code: `is_ours`, `commander_of`, `town_on_card`; one to be ordered: `can_besiege`, `refusal`, `order_for`; its commander's page, `page_of`, `buys`, and `plan_quote`, `storm_quote`, `terms_quote`, `lift_quote` |
| What the realm learns | `kernel.learning` (`LearningAnswers`): an axis's `score`, `months_to`, `points_by_law`, what is `chosen`, how a thing stands (`stand_of`), `waiting` |
| The WAR ROOM's plans | `kernel.plans` (`PlanAnswers`): the `paper` they are on, a copy shared until they change, and its change `key` |
| Raising units | `kernel.muster` (`MusterAnswers`): `towns`, `commanders`, `quote`, the `projects` paid for and the `unit_filled_by` one, and `is_free` for an order's id |
| Supply | `kernel.supply` (`SupplyAnswers`), the map's `Map3DGameView.supply`. The lines: `town_of`, `rate_of`, `lines_in`, `route_of`, `cut_roads`. A town to be chosen: `towns_for`, `towns_for_march`, `may_keep`, `nearest_first`. What it would cost: `quote`, `quote_to`, `day_fee_milli`, `stock_days`. A road by itself: `SupplyLines.road_between_px` |
| Letters | `kernel.letters` (`LetterAnswers`): `letter` by its id, a column `on_board`, `first_unread`, `unseen`, `spy_reports`, `sighting_in` a realm; a letter's page as he opens it, `page_of` and `read_on`; the news bar's lines of a day, `headlines_of`; a letter's date, `Calendar.date_of_day` |
| World ledger | A figure of the realm by its metric's name, `kernel.realm.figure(metric)`: the realm keeps most (`RealmData.FIGURES`); the tax, the tariff and the ration are what the crown decreed (`LawSystem.FIGURES`), and the army's quality is the mean of the regiments' training (`ArmyTraining`) |
| Laws | `kernel.laws` (`LawAnswers`): `decreed`, `decree_id`; `LawRule.def`; what one would do at another value, `ahead` (it settles a copy: keep the answer until its change key `ahead_key` moves; a figure that takes longer than a frame has is told by its `step`, and an answer for the same law hands its look at the markets to the next); who minds a decree that was given, `objection` |
| The time of the reign | `kernel.time` (`TimeAnswers`), the map's `Map3DGameView.time`: `reign`, a number to tell one from another; `tick`, `today` counted from the reign's first day, `day_of_month`, `day_of_season`, `season`, `year`; the messages `date`, `month`, `month_ends`; `is_first_day`, `is_day_under_way`, and the `saved_speed` of the clock |
| The month under way | `kernel.month` (`MonthAnswers`): `has_lived_one`, whether the treasury `is_short`, and what it will do to each purse, `ahead`, worked out a `step` at a time |
| The words | `Words.text(names, message)` takes `kernel.names` (`NameAnswers`), all it learns of a reign: what a `person` and a `unit` are called, and the `tables` for the rest. The 3D map's stand in `Map3DGameView.names`, the war room's in `WarRoomViewState.names`; where there are the tables alone, `NameAnswers.of_the_tables` |
| A card | `kernel.cards` (`CardAnswers`): `card_of` any `MapTarget`, null for what the king does not know of; the `country` under the pointer |
| The LEDGER | `kernel.ledger` (`LedgerAnswers`), by a node's id: the whole `galaxy`, `label_of`, its card (`carded` where the map has one, else `entry`), a `thread`'s, `place_of`; the `orders_on` it, each with its `line_of` and `hint_of` |
| What DEV MODE may set | `kernel.dev` (`DevAnswers`): the `subjects` of a kind and the `figures` of one, each with its path and its limits; nothing while DEV MODE is off |
| War room | `kernel.war_room` (`WarRoomAnswers`): the crown's units as `pieces`, `pieces_on` a sheet or `split_by` it, `place_of`, `pennant_of`, `tag_of`, `figures_of`; what the king was told, `hints`, `hint_of`, `hazards`, `rides` (`told_key` is the change key); a slip's lines, `ground_lines`, `supposed_lines`, `slip_of`; the folio, `brief_of`, `sections_of`, `arms_of`; a supposed piece's `sides`, `side_at`. The room's view asks its own, which stand in `WarRoomViewState`: `room`, `units`, `sight`, `orders`, `couriers`, `land`, `letters`. `WarPlans.*`, `WarGround.on_land`, `WarSheets.series`, `WarFront.*` |
| Costs | `OrderCost.gold_of`, `OrderCost.opinion_seats_of` |

### 6.3 Change keys

`state_changed` says only that something changed. A view rebuilds when its key changes:
`[state, state.absolute_day(), StateRecord.revision_of(state.force.regiments), ...]`, and works the key out only
then: hashing the tables is the dearer part. The 3D map hears it from its screen (`MapScreen.feed_from`,
`Map3DView.state_moved`) and keeps its keys through `Map3DGameView.per_revision`; nobody tells of a state with
no kernel behind it (a test's, the title's preview), and its keys are worked out on every read.

A table of records needs `StateRecord.revision_of(table)` in the key (`revision_of_list` for
a list): its own `hash()` sees only which records are in it, not that one was written. Only
`military_cohorts.hash()` sees every change, because a stored cohort is replaced, never
edited in place.

## 7. Changing the state from kernel code

- **A table has owners**; other systems call the owner's function.
- **Every opinion change, land or manor move, world-ledger write and population change
  carries its reason** when it is made (invariant 4): `MapOwnership.set_owner(..., reason)`,
  `WorldLedger.apply(repo, state, path, delta, reason, source)`,
  `Character.change_opinion(delta, reason, tick)`.

How a record is written (`SubjectData._edit`) is `KERNEL_INTERNALS.md` §4, a change that happens
whole or not at all (`StateTx`) §5, and what a test builds its state with §9.

## 8. Saves

A screen saves and loads with the commands of section 2.2. Under them, for the kernel and the tests:

| Call | Contract |
|---|---|
| `SaveLoad.save_game(state, path)` | one JSON file; every table in the order its keys were added, and read back in it. It is written beside `path` and renamed once it is whole, so a write that fails leaves the save that was there |
| `SaveLoad.load_game(path)` | a `GameState` or `null`; `SaveLoad.last_error` is `"missing"`, `"corrupt"`, `"outdated"` or `"newer"`, `""` after a good load |
| `SaveLoad.peek(path)` | the save's version verdict and its date from its first lines, without reading it: for the list of saves (`SavedReigns`) |
| `SaveLoad._state_hash(state)` | SHA-256 of the save with its keys sorted: the determinism check |
| `GameState.to_dict()` / `GameState._from_dict(d)` | the save format; a save of another `SAVE_VERSION` is refused by `load_game` (`KERNEL_INTERNALS.md` §3.2) |

`SAVE_VERSION` stands in `game_state.gd`. Floats are written as `"f"` + 16 hex
digits (the float64 bits), so a value reads back bit-exact. In memory the state may use
any structure, as long as `to_dict` / `from_dict` round-trip bit-exact (invariant 7).

The same save and the same inputs give the same state (`KERNEL_INTERNALS.md` §8).
