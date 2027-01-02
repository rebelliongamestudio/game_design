# Kernel internals

How the simulation in `scripts/kernel/` is built, and the rules that keep it deterministic. What
one class or field is stands in its own comment, not here. For calling the kernel from outside,
read `KERNEL_INTERFACE.md`; for the tables and where their data comes from,
`docs/design/DATA_ARCHITECTURE.md`.

## 1. Shape of the code

- **One entry.** `Kernel` (`kernel.gd`) holds the running campaign and is the only code that
  writes it (`KERNEL_INTERFACE.md` §2).
- **Systems are static.** A rule is a `static func` that takes `(repo: DataRepository,
  state: GameState, ...)` and holds no state of its own. Instances are the records, the values
  a call answers with, and the few that carry something through a day or an order
  (`TickEngine`, `ActionSystem`, `EventSystem`, `StateTx`).
- **One class per file**, `class_name` = the file name in PascalCase.
- **A name says who may use it** (`test_no_private_reach.gd`). `__name`: its own file. `_name`: its own subject, the
  files of one folder; the tests and the tools may too. Outside the kernel `_name` is its own file's alone. No underscore:
  public, for everybody, with a line above it that says what it answers or does.
- **Headless.** Nothing in the kernel touches a Node, a scene, the session or a view class
  (`tests/test_layers.gd`). Art, colours and terrain paint for kernel keys live in
  `scripts/common/art/`.
- **Three layers, and names go downward only**, so whoever changes a rule needs to know only
  what lies under it (`tests/kernel/test_kernel_layers.gd`, which says how a file's layer is
  told):
  1. *Tables*: the rows' classes, their reader, `DataRepository`, and the plain values that
     name neither a table nor the state (`Msg`, `Calendar`, `Answer`).
  2. *State*: `GameState` and its records, which may name each other, and what holds, copies
     and saves them.
  3. *Rules*: what works on the state, up to `TickEngine` and the orders.

  A static function that needs a rule is a rule and stands in a rule's file, not in the
  record's. A record that needs one number of a rule is handed it by its caller. A function
  that only passes a call on, a getter, an interface with one implementation or a signal does
  not take a reference away, it hides it. There is no exception (issue #1536).
- **The rules stand in subjects, and the subjects in three layers**: a subject is a folder of
  `scripts/kernel/` with whatever folders are inside it (`tests/kernel/test_rule_subjects.gd`). The rows and
  records a subject is about stand in its folder with its rules, and its private functions and data are its own.

  | Layer | Subjects | Who may use what |
  |---|---|---|
  | The top: the day, the orders, the pages | orders: orders and their checks; pages: what a page shows; month: the day, the month, the campaign; and `kernel.gd` | calls the public functions of all below |
  | The peers | march: the ground, the way, the camps, supply, a land laid waste; post: the couriers' ride, and the letters the king has; sight: what the crown sees and knows; battle; siege; regiments: what a regiment does in its day; enemy: what the enemy wants, and the road its hosts are fed by; council: the story, the council's affairs, the decrees of a law; letters: what gathers the letters for the king | call one another's public functions, for an answer needed on the spot; what needs none is news on the bus (§5.1) |
  | The ground | base: the state and what holds and saves it, the tables' reader, dates, messages; land: the map and its manors; people: who there is; realm: money, laws, houses, factions, the realms abroad; market: what each province has for sale, and at what price; force: units, their men, stores and pay | everybody reads its data, but the markets'; its owner alone writes it. land, people, realm, market and force call one another's public functions, and `base` calls none of them. The ground calls no peer: what it must know of one its caller hands in, or it is news |

  Only the top's subjects stand in an order, as listed: a rule there names its own and those before it. In the ground
  `base` alone lies under the others. `tests/kernel/` has the same folders; a guard over the
  whole kernel stands at its top. No rule names a later subject (issue #1536): what only looks into the state moves to the record
  it reads, a call moves up to its caller, or the caller hands the value in.
- **What a subject gives the others is listed**, for those in `ModuleApi.LISTED` (`tests/kernel/module_api.gd`), one after
  another: `tests/kernel/api/<subject>.txt` holds every public name that others may use, with its parameters and types.
  `tests/kernel/test_module_api.gd` holds the code to it, so a change of it is seen in the pull request.
  - What nobody outside uses is private, one underscore or two.
  - After a change that is meant, write the list anew: `godot --headless --path . -s tools/module_api.gd`.
  - To rename or take away a listed name, or to change what it takes or gives, say so in the issue first and change its
    callers in the same pull request. A new one is added where no listed one will do.
  - Its data is its own, the peers' and the markets': the others ask its functions. What the rest of the ground keeps
    anyone may read, and only its own subject writes.
  - It does one thing, whole: what only makes use of it stands with whom it concerns (a decree rides with a courier and is the
    council's), and the steps of its own work are not taken one by one from outside (`CourierArrivals.ride_day`).
  - Two functions that answer the same question are one; several always called in turn are one, their steps private; one that
    only passes the call on for a single caller is not there. A short one that many use stays, and two are not made one by
    a parameter that switches between them.
- **The kernel stops at the regiment.** It keeps regiment-level state (position in
  whole metres, order, counts) and tells what happens between regiments; it has no model of a
  single figure. Where each figure stands, walks and turns is the 3D map's, derived and
  never saved.

## 2. The data: `DataRepository`

`DataRepository.load_all("res://data")` reads every table the kernel's rules read, once at start:

- `data/tables.csv` indexes the CSV tables by scene folder (`army`, `battle`,
  `council`, `economy`, `intel`, `ledger`, `realm`, `screens`, `story`, `world`).
  Each folder has a `balance.csv` of named numbers. The rules' are read with `repo.bal(key)`; those
  under `data/screens/` are not here but in `LookTables.number(key)`, and the kernel reads none of
  them. No key stands in two of these files (`tests/kernel/test_data_layout.gd`). A test may change a
  screens' number in `LookTables.numbers`; the next test begins with the old one (`tests/pre_run.gd`).
  A table no rule reads is not here: what the screens draw by is `LookTables`
  (`scripts/common/look/`), what the 3D map alone draws by `Map3DTables`. So the kernel
  names no table under `data/screens/` (`tests/kernel/test_data_layout.gd`). Something both sides know has a table on each:
  which places the WAR ROOM knows is `data/army/war_marks.csv`, how they are drawn `war_mark_looks.csv`.
  Every other row is an object of a class of its own, in the folder of its subject (§1):
  `repo.laws[code]` is a `LawRule`. Which class reads a table: look for the table's name in
  `DataLoad` or `MapPackLoader`.
- `data/maps/<id>/` is the map pack: provinces, burgs, kingdoms, manor cells, roads,
  elevation, the starting border. Its things are objects too (`repo.burgs[code]` is a `Burg`);
  the geometry (`repo.routes`, `repo.rivers`, coasts, borders, cells) is dictionaries.
- `repo.resolve_realm(slot)` binds `player_realm`, `raider_realm`, `neighbor_realm`,
  `empire_realm`, `rebel_realm` to the pack's kingdoms. Authored text never names a kingdom.
- The rebels' realm is a kingdom of the pack that holds no land until a revolt gives it some. So a
  list of realms that a player or the model meets is made from `ArmySystem.realms_in_play` (it
  holds a province or has a host) or `RealmBorders.realms` (it has a border), never from
  `repo.kingdoms`; `tests/map3d/base/test_realms_in_play.gd` holds every such list, and the few scripts
  that may go over all kingdoms. It is no foreign court, with land or without: `ForeignCourts.ensure`.
- Design values live in `data/`, never in code (invariant 13).

`DataRepository` holds the tables and the lookups; `DataCsv` reads the files and the
index, and `DataLoad` is the register of the tables: one line for each says the class of its
rows and the field of the repository they go into, and the tables are read in its order. So a new
table is a row of `data/tables.csv`, the class of its rows, a field and that line.
`MapPackLoader.load_map(repo, id)` loads a map pack into it, after the definition tables
and again whenever the pack changes (a save of another pack).

**A row that is a class.** The class holds what the tables say of one thing, whichever file
each column is in, and answers what its readers would work out from it (`Burg.works`). Its
`static func of(line: CsvLine)` builds it while the file is read (`DataCsv.read_lines`):

- Each getter of `CsvLine` converts and checks one cell. A missing column or a wrong cell
  ends the loading: the line keeps the file, the row and the column in its own `error`, and
  `DataCsv.read_lines` hands it on to `DataCsv.last_error`.
- The object is made once and never written again. It is not a `StateRecord`: it has no
  `edit_of` and no saved form, and a thread may read it. What changes in play is the state's
  (`Land`, `WorldLedger`).
- Fields only some of the things have are a member class, null for the rest
  (`ArmRule.hire`: an arm nobody can recruit has none).
- What the pack says and what the game says of the same thing are two classes, because a
  campaign on another pack changes only the first: `repo.arms[arm]` is what the pack's
  soldiers are, `repo.arm_rules[arm]` (`ArmRule`) how the game treats them.
- A reference to another row stays its code. An unknown code gives null from the table's
  `get`, and the code itself from `repo.burg_label`, `province_label` and `realm_label`.
- A column no code asks for is a note to whoever writes the table; it is not kept.
- A row whose text the translation table mirrors extends `WordedRow`. It gets its line's key
  as its table is read (`MirroredTable.key_rows`), by properties named as the key columns of the table's
  `MirroredTable` (a row of the manifest), and hands a cell on as a message (`ActionRule.named`).

A test that changes a row changes its own: `SuiteData.repo()` copies the objects too.

The repository is read-only during play, but for `derived_cache`: what the rules work out
from the tables, filled on first use (§4.1). Tests skip it when they hash or copy a repository.

## 3. The state: `GameState`

One object; its fields, with what each holds, are at the top of `game_state.gd`. A new reign
comes from `CampaignFactory.new_campaign(repo, seed)`, a save from `GameState._from_dict`.

### 3.1 Overlay

The state holds only what differs from the map pack, plus a log for each kind of change
(`Change.Entry`: the month, the change, the reason).

### 3.2 Save format

`to_dict()` is the save (invariant 7): one JSON file, every table in the order its
keys were added, floats as `"f"` + 16 hex digits, whole numbers as `"i5"`. A text that would be read back as one of
these has `=` before it (`SavedValues.__WORDS_MARK`), so the words a player types are safe in any field that is encoded.

**A save is read only by the version that wrote it.** `SaveLoad.load_game` refuses one of any other `SAVE_VERSION`
(`game_state.gd`); of an older one the title says that it is too old. Whoever changes what a save holds (a field more, fewer,
renamed, or meaning something else) raises `SAVE_VERSION` in the same pull request and writes no conversion. A field
that this version itself leaves out while it is empty keeps its default in `from_dict`.

`MilitaryBootstrap.check_loaded` refuses a save whose army does not hold together. What only the data tables can fill, `load_campaign` adds
once the state has loaded: each system's `ensure(data, state)` seeds what the save lacks
(a new row of `data/intel/facts.csv`: `KnowledgeBase.ensure`) and leaves what it holds.
`PrisonerSystem._close_dead` closes the batch of a captive who died and is still held.

In memory the structure is free, as long as `to_dict` / `from_dict` round-trip
bit-exact. Some tables are typed (section 4); the rest are dictionaries and arrays.

### 3.3 Copies

`GameState.copy()` duplicates every container of plain data, clones every `Character`, every
`Faction` and `rng`, and gives the copy its own tables of the same records
(`GameState._RECORDS`). A record two states hold is never written again: whoever writes takes
a clone (`StateRecord`, section 4). Unsaved caches start empty, the `StateCache` included.

### 3.4 What a subject keeps

A subject keeps its data in one object on the state, of a class that extends `SubjectData`
(`state.sight` is a `SightData`); its class stands in the subject's folder, and `GameState.subjects()` lists them. The field
has the folder's name, but for `regiments`: what the regiments' days leave is `state.army`, and the regiments themselves are `state.force.regiments` and `foes`; and for `council`:
what the council keeps is `state.court`, and who holds which seat is `state.people.council`. The land keeps two: `state.land` (`Land`) is who has which place, `state.country` (`CountryData`) what holds there, the laws, the hazards, what is learned. What the kernel keeps of a host at war with the crown is in two: `state.force.hosts` (`EnemyHost`) is what battles, sieges and the king's scouts may find of it, `state.enemy.minds` (`HostMind`) what it thinks and remembers. `EnemyRoll.raise` and `EnemyRoll.dismiss` make and drop both. The armed men of every realm are `state.force` too: the units (`army_roster`), who serves in them (`military_rosters`, `military_cohorts`), the receipts of what was done to them, and the prisoners. The fields that are not yet with a subject stand in `GameState`
itself, and what follows is not for them.

- **The class declares its fields and no more**, as a record does (section 4). The save, the copy, the
  commit and the fingerprints follow from that; no list in `GameState` names a field of it. In
  the save its fields stay keys of the file's top level; `GameState.to_dict` keeps their places.
- **A field has one of four shapes**: a value (a number, a text, a flag); a list or a table typed to hold values; a list or a table typed to
  hold records; one record. Any other, such as a list inside a table, could hide a record that two states then
  write, and is an error when the class is first used. It becomes a record, or stands under `_SAVED_BY_HAND`
  (section 4), where the class saves, reads, copies and fingerprints it, around `super`.
- **Only its own methods write its fields. Who reads them goes by the layer** (§1): the data of the ground everybody; a
  peer's its own subject alone, and the others ask its public functions, which may hand out a record to be read. The
  files that still read a peer's are counted in `STILL_READ` in `tests/kernel/test_subject_data.gd`, which only
  shrinks. `siege` is the model: `Siege.at_town`, `Siege.ids`, `SiegeGround.besieged`. A record goes into a field, and is taken to be
  written, by the base's functions alone (listed at the top of `subject_data.gd`), which note it: a copy marks as shared what was
  written since the last one, and does not go through the rest. A method that hands out a record to write is called
  `…_to_write`: the record's own change key has moved already, and where there is none it gives null and writes nothing.
  A method that writes otherwise calls `touch()` first. It
  changes this subject's fields and nothing else, and is handed what it needs to know of others.
  Two guards hold this and make up for each other: a scan of the source (`tests/kernel/test_subject_data.gd`), and the
  kernel's write seal, which reports a subject whose data a step changed while its `revision` stood still. The scan
  does not follow a table that is handed on; the seal does not see such a write in a step that also wrote properly.
- **It is data, so it names no rule** (§1). The rules stay static functions of `(repo, state)` in their
  files: they look things up, decide, and call the methods. A rule or a record of the ground reads the data of the
  whole ground, of `base` none; what a peer keeps, the caller hands in. A function of a later record that reads it
  counts as reading it.
- **Each state has its own**, and the records in its tables are shared as ever (§3.3). A transaction
  that wrote a subject commits it whole, without its being named.
- **A regiment is one record with several owners**: where it stands is the march's, its ties to a battle are battle's, its
  morale and its food are force's. Everybody reads it; a field is written by its owner's files alone, and whoever else wants it changed
  calls a public function of the owner's. `OWNERS` in `tests/kernel/test_regiment_fields.gd` names the owner of each field, and the
  scan there tells who writes. Whoever makes a regiment fills it before it stands in a table.
- **`revision` is a change key** for everything the subject keeps: no two writes ever have the same, not in
  a copy that was let go either.
- What only the map can fill is not made in `GameState.new()` or `from_dict`, which have no tables, but by a rule that
  is handed the repository (`ensure`, §3.2). Until then and after, the subject saves the same and has the same
  fingerprints, and making it is no write: no `touch()`. A subject whose saved keys are not its fields overrides `save_into`
  and `load_from`.

**The land is a tree.** `state.land` (`Land`) holds the realms, provinces, towns and manors of the reign; each is a
`Place` with the ids of what it lies in (`parent`) and of what lies in it (`children`).

- **What follows from the tree alone, the land answers**, by codes and cells: `realm_of`, `provinces_of`, `province_of`,
  `manors_of`, `province_of_town`, `realm_of_town`, `towns_of`, `seat_of`. What needs the map's tables too (an area, a
  price, who holds a town by arms) is a rule's, in `scripts/kernel/land/`.
- **`move_province` and `join` alone change it**, both ways at once. The rules call them where they write the reason:
  `MapOwnership.set_owner`, `Annexation.join`.
- **What a manor has stands on it** (`Manor`): the house it was given, what is built and what goes up, the focus set, its
  workshop's rate, what stands idle. The land's own functions write it, by cell (`give`, `raise_building`, `begin_work`,
  `set_focus`, …); who may, what it costs and why are the rules' (`MapManors`, `ManorBuildings`, `ManorFocus`). `built`,
  `works_under_way` and `cells_where` give the manors that have some of it.
- **What a town has stands on it** (`Town`): who sits in it, its stores, the crown's wall, what a siege left of its
  walls, its occupation. The same way:
  `seat_unit`, `stock_to_fill`, `wall_to_write`, `occupy`, `occupation_to_write`, `end_occupation`. What a day asks of all towns
  at once (`seated`, `stocked`, `occupied`) is kept as they are written. The rules stand in `ArmyGround`, `TownStores`,
  `TownWalls` and `SiegeSystem`.
- **It has a change key for each kind of thing**: `tree_revision`, `manors_revision`, `houses_revision`, `yields_revision`, `held_revision`. Not
  `revision`, which moves with every day of a work.
- **A manor hangs under the town whose country it is** while both lie in one province, else under its province; a town
  goes with the manor it stands in. What lies *near* a town (`Town.near`) is another thing: what falls with it on the
  day it is taken. It is of the map, never moves, and may reach into another town's country.
- **`LandMap` is what the map says**, made once for a repository and shared by all its reigns: a reign that has written nothing
  holds the map's own places, and a write takes a clone. The map's lists are read-only.
- **It answers once the map is laid under it** (`Land.lay`), as a campaign begins, is loaded or is adopted; asked before,
  it is an error, never "nobody's". A test takes its state from `SuiteData` (`campaign`, `blank`, `reloaded`,
  `load_save`). Where there may be no reign yet, `LandMap.land(repo, state)` gives the map's.
- The save has of the land what is not as the map has it, by names (`Land.KEYS`).

## 4. Typed records and indexes

**A struct is a class.** A value whose fields are known when the code is written is a class with typed
fields, also when it only passes from one function to the next and is never saved. A Dictionary is for keys
that are data (a town's code to its value), a set, a cache, JSON from outside, the words of a `Msg`, the
parameters of an order and the request whose digest a `PersonnelReceipt` keeps. Those last ones stand in a
variable called `words`, `params` or `request`, or in a function whose name ends so.
`tests/kernel/test_struct_dictionaries.gd` tells them by that, counts what is left of the others, and the
number only falls.

What the state keeps of one thing (a person, a regiment, a battle, a siege) is a record: an
object of a class that extends `StateRecord`. `GameState._RECORDS` names every field that holds
some.

A class writes each field once. Every `var` is saved, copied and fingerprinted, in the order the
class declares them, those of a class it extends first; `to_dict`, `read`, `clone`, `fingerprint`
and the keys it does not know (`extra`) come from the base. A field that is something else stands
under a heading, which holds to the next one:

```gdscript
class_name Siege extends StateRecord
var town := ""
var days := 0
@export_group(_UNLESS_AT_REST)   # saved only when not at the value an untouched record has, or held (`_hold`)
var breach := 0
```

`_FLAT_PARTS` and `_SAVED_BY_HAND` are the other two. A misspelled heading does not compile, and a
field that no save would carry is an error when the class is first used (`misnamed()`). So is a
private `__` variable, which would be saved like any other: a cache goes into `state.cache`. Sixteen
classes name their fields in lists instead (`_always`, `_sometimes`): the kinds of `Effect`, `Change`
and `MenMove`, and `TownTake.Loss`, which save a field of their own before one of the class they
extend. `tests/kernel/base/test_state_record.gd` names them, and no other class may. To put a record
into the state:

1. The class extends `StateRecord`: typed fields, and the methods that read or change it. `static func from_dict` and a typed `clone` are two lines each
   (`unit_roster.gd`). A field is saved as what it is: a flag as true or false, a number
   as a number. `read` also takes another spelling of it (a flag as 0 or 1, or "0" or
   "1"; a number as text), as the type of the field. A saved form that is a different
   shape (`WarPlans.Stroke`'s points as pairs) is turned in `to_dict` and `read`, around
   `super`.
2. What holds it follows from how it is asked for. Known, fixed keys are plain fields. Things that
   come one after another, and a few things that are walked through, are a list, the newest at the
   end; the record carries its own id, and its class finds it (`BattleOrder.find`, null for none).
   A dictionary is for what code everywhere looks up by its id: people, regiments, foes, factions,
   sieges, manors, and receipts asked for by nothing else.
   The field in `GameState` is typed (`Dictionary[String, Siege]`, `Array[Battle]`, or one
   record) and named in `GameState._RECORDS`. That makes `copy`, `fingerprints` and `StateTx`
   handle it. `GameState.to_dict` writes it with `StateRecord.save_table` / `save_list`
   (inside `encode_values` where the table was encoded before), `from_dict` reads it with
   `load_table` / `load_list` into the empty typed container; a field that is one record
   uses its own `to_dict` and `read`.
3. A field may be assigned by whoever took the record with `_edit` (or the class's `edit_of`,
   which touches it), and by nobody else; a method of the record's own that writes calls
   `touch()` first. A subject takes its record with `SubjectData._edit(table, key)` (`_edit_at(list, i)` or `_edit_where` for a list, `_to_edit` for
   a field that is one record) and hands it out once, with its type (`ForceData.roster_to_write`); its class may too (`Regiment.edit_of`). It clones a shared record the first
   time, puts the clone in the table and hands out that one afterwards. A variable read
   before the edit still holds the old record.
4. A field may hold a record, a typed array or a typed dictionary of records (a part). It is
   saved and cloned with its owner, and written by the owner's methods, after the owner's
   `touch()`. A part that is null at rest needs `_new_part`.
   A *flat part* is a part whose keys lie in its owner's row instead of under a key of its
   own, for a group of fields the save keeps flat (under `_FLAT_PARTS`; the part's own fields are
   its row keys). The class makes it with the record (Regiment's
   groups), or leaves it null until the row holds any of its keys. A key claimed twice, by the owner and a flat part or by two flat
   parts, is an error when the class's plan is made (`clashes()`; `test_state_record.gd`
   checks every kernel record). How the save lies decides only `to_dict` and `read`, never
   which class a field belongs to.
   A list may hold *several classes* that extend the one it names (`BattleNews` and `RegimentNews`,
   one class for the kinds of news that have the same fields). The named class overrides `_as_saved(row)`, which gives the record a saved row
   is read into; everything else, the copies too, goes by the record's own class.
5. Look for what read the table as plain data: `table.hash()` now sees only which records are
   in it, so a cache key adds `StateRecord.revision_of(table)` (`revision_of_list` for a
   list), `==` compares identity, and `duplicate(true)` copies the table and not the records
   in it.

`touch()` on a shared record is an error, and in the test suite (`StateRecord.on_shared_write`)
it fails the test. There a transaction that ends also compares every record it shared with how
it began, which finds a field set from outside or without a `touch()`.

The kernel's write seal (`KERNEL_INTERFACE.md` §2.5) leans on the same rule. As a step begins it
reads every record. As a step ends it reads again only the records taken to write since
(`to_write`, `touch()`) and keeps the hash of the others
(`GameState.fingerprints(true)`), so a kernel write without a `touch()` fails as the next step
begins. After a `fixture` and at the start of a reign it reads them all.

**A battle is written down twice.** While it is fought it is a `Battle`; once over it is a
`BattleRecord`, the truth, never changed after. What a realm is told is a filtered copy
(`BattleReport.for_realm`), which the king has the day it is written. The screens read the reports he
has (`BattlePresentation`), never the kernel's record.

**A purse moves through `Purses` alone** (`purses.gd`): the crown's `treasury`, `strategic` and
`grain`, the king's house's `lord_gold`, `lord_strategic` and `lord_civil`. `Purses.move` and
`Purses.put` change the figure and count the move under its reason, so over a month a purse at
the start plus its lines is the purse at the end; `tools/random_reign.gd` holds every reign to
it, and `tests/kernel/realm/test_purses.gd` an army's months. A reason that comes back every day is a
message without the day's figures, or the month has a line a day. The last piece of the month's
settlement hands the lines to `TickReport.purses` and the count begins again. The founding of a
campaign is no move.

Derived indexes are never saved and are rebuilt when stale:

- `ForceData.by_person`: person → cohort ids, asked through `cohorts_of`. `put_cohort` and `drop_cohort` keep it
  current; it is built when first asked for, and again when the table has another size than it was built from. A
  commit brings the work's with its table. `cohorts_of` looks each id up, so it never returns a cohort that no longer
  holds the person.
- `Hazards` cell index, keyed by `CountryData.hazards_revision`.
- `BattleContacts._contact_scan`: per-scan bounds and distances for contact detection.
- `QuietPairs` (in `state.cache`): the pairs of foes the last contact scan passed over, with what it
  read of each unit and of them all; the next scan looks only at pairs with a unit that has stirred.
  What the scan newly reads to pass a pair over is added to what `QuietPairs` keeps.

### 4.1 Caches and static state

What a rule works out and keeps between reads lives on what it was worked out from, in named
buckets (`DerivedCache`): never saved, never read as truth, gone with its owner. No rule holds a
static cache, so nobody has to be named to be told to forget.

**From the tables: `repo.derived_cache`.** `repo.derived_cache.bucket(&"weather")`. It is emptied in
one place, `DataRepository.forget_derived`, when a map is loaded (`MapPackLoader.load_map`); a
key names only what may change without that (a balance value a test tunes).
Asking for a bucket may write it, so a cache is asked only on the thread that made it, and
`bucket` asserts it. A `FrameLabour` may read the repository's tables; what it needs of the
cache it asks for as it is made, on the main thread, and takes along.

**From a state.** What a subsystem derives from a state lives on that state:
`state.cache`, a `StateCache` of named buckets (`StateCache.of(state, &"owner")`, a
throwaway bucket when there is no state). Never saved, never read as truth. A copy's
starts empty; `StateTx.begin` shares the live state's with `work`, so a command reads
warm caches and keeps what it built, committed or not. That rests on one rule: a
bucket's key is everything the answer reads (content hashes), or includes the state
object. What `work` built is then either right for the live state or never matched
by it, and no write, commit or rollback has to drop anything.

A `static var` is process-wide, so it never holds what depends on a campaign's
state. In the kernel it holds nothing worked out from the tables either. It may hold, outside
the kernel, data derived only from the repository or the map pack and keyed
by it or by `DataRepository.derived_generation`, loaded assets and memos of pure functions, process switches and test seams,
instrumentation, a static loader's last error, or the scope of one call
(`LedgerResolvers._memo`). `tests/kernel/test_static_state.gd`
lists every one under `scripts/` with its reason; a new one fails until listed. No static holds a
lambda, nor anything that holds one: it is freed after its script as the engine leaves, and the heap breaks.
`tests/post_run.gd` fails a run that ends with one (`tests/static_lambdas.gd`); hold an object of a class instead. A
screen's state for one game is never one of them: it is the session's (`Session`).

## 5. Transactions and receipts

Four mechanisms keep changes atomic or once-only. Use the one that fits; do not add a
fifth.

1. **`StateTx`** (`state_tx.gd`): all-or-nothing for one operation. `work` is a copy of the
   state (§3.3) that shares its records. A commit puts the named fields of `work`, and every
   table of records in which one was written, into the live state; a transaction that ends
   without one, or is dropped, has changed nothing. Where news was posted in `work` (§5.1), a commit
   brings every field that changed, named or not; anywhere else the test suite reports a field that was
   written and is neither named nor carried over by hand. A commit over another one made since the
   transaction began is an error. Used by orders (`ActionSystem`, `BattleOrders`,
   `RecruitmentSystem`, `PrisonerDisposition`), wound recovery in battle, reorganization and
   bootstrap.
2. **The day transaction** (`day_resolution.gd`): the day is a saved cursor
   (`phase_cursor`, `substep_index`, `battle_ids`, `battle_index`, `battle_step`,
   `pending_decision`, `consumed_tokens`) and its `journal`. A day that blocks
   on a decision is saved half-done and resumes exactly there, across a save. Phase
   names and order are part of the save protocol (`protocol_version` 5); `DayResolution.refusal`
   says why this build cannot go on with a saved day.
3. **Receipts** (replay logs): an operation that spends or reserves saves its request
   (or the request's digest) and result under an id. A repeat returns the result; a
   different request under the same id is refused. `military_events`
   (`PersonnelReceipt`, which keeps a round's losses and no other result), `battle_orders`, `unit_tasks`,
   `army_tasks`, `battle_events`, `prisoner_events`, `recruitment_projects`. A
   receipt that nothing can replay any more is dropped at the month's end
   (`MilitaryRoster.forget_spent`: a past day's desertions, a past month's wages, a
   battle that is over), or a long war fills the save with them; a total that must
   last is kept as a figure (a regiment's `deserters`).
4. **Reason logs**: `world_log`, `territory_log`, `manor_log`, `opinion_log`,
   `attribute_log`, `development_log`, `army_group_log`, each a list of `Change.Entry`
   (`ChangeLog`). They record why, not how to undo.

### 5.1 What has happened: the bus

A subject that needs an answer calls for it (§1). What has *happened* it tells on the bus
(`NewsBus.post(repo, state, news)`), and knows nobody who listens. The parts, all in `base/`:

| Class | What it is |
|---|---|
| `News` | one thing that has happened: a class with its fields: numbers and codes, or a copy of a record. It carries the day, and how far the day had come |
| `NewsListener` | a subject that hears: its name, and what it does when it is woken. It holds nothing |
| `NewsTable` | who hears of what, and how. The game's own is `NewsRegister` (`month/`), which may name every subject |
| `NewsBox` | the inboxes, `state.news_box`: saved rows, absent from a save while nothing waits |

**Two ways to hear.** `WAKE`: a later reader of what the subject keeps would be wrong, so it is woken at once, in the
order the table gives the subjects (the day's), never in the order of a row. `ON_TURN`: it finds the news in its
inbox when its turn in the day comes (`NewsBus.collect`), which empties it. The listener decides which, not the one
who posts.

**What a post does.** The inboxes are filled, then the woken change their data, then what those posted in their turn
goes the same way, first come first served. When the first `post` returns all of it is done. A `post` by one who has
just been woken only waits its turn: nothing has come of it yet when it returns. A chain of more than `MAX_CHAIN`
is an error that says how it came about.

**Rules.**

1. Who posts has finished his own change.
2. Who is woken changes his own subject's data alone; to have another's changed he posts.
3. Who is woken never stops to ask the player. He notes it down and asks when his turn comes.
4. News that no row knows, and news posted while no table is in use, are errors. `NewsRegister.open` puts the game's
   table in use; the kernel, the engine and the factory of campaigns call it. News in an inbox whose kind no row
   knows any more is an error too, and is dropped.
5. How things stand is no news: it is read.

**Copies.** The bus keeps nothing of a reign, so what is posted into a copy is told there alone, inboxes included,
even while the state it was copied from is in the middle of telling something.

To add a thing that can happen: a class of `News` and a row in `NewsRegister`. A subject that is given a second kind must
tell the kinds apart as it reads its inbox, and report one it has no use for (`NewsBus.not_expected`). `tests/kernel/base/test_news_bus.gd`
fails for a class that stands in no row, and for a row nobody hears.

## 6. One day

`TickEngine.resolve_day(state)`:

1. Resume the saved day, or begin one (`DayResolution.begin`), after a check of who holds
   the prisoners (`PrisonerSystem.settle_unguarded`).
2. Run the phases in `DayResolution.PHASES` order, saving the cursor after each:

| Phase | What happens |
|---|---|
| `WORKS` | building on the manors goes on |
| `MARCH_ORDERS_AND_ROUTE_SETUP` | attacks and tasks are aimed anew; each marching unit's road and budget are fixed for the day (`DayColumn`) |
| `COURIERS` | couriers ride; a delivered order takes effect |
| `AI_AND_SCOUT` | the enemy decides; houses defend their land |
| `SIGHTING_AND_INTEL_REFRESH` | scouts look |
| `FIXED_TACTICAL_SUBSTEPS` | `battle_substeps` times (default 10): columns march a slice, new contacts are found (one may block for the player), every live battle steps once, camps go up or come down by a part. Then `BattleSystem.finish_day` |
| `SIEGES` | the king's questions about terms and mines (each may block), then every siege's day |
| `RAIDS` | plunder, and the beat a foray leaves |
| `CAMPS_AND_SIGHTING` | a regiment at an enemy's camp burns his depot (`CampBurning`), the days of rest and of life in camp, and what the crown sees at the day's end |
| `SUPPLY_AND_CONDUCT` | wagons, meals, hunger, conduct in camp, levies in training; what the Marshal hears of a regiment goes to the letters by the bus (`RegimentTold`) |
| `DAILY_ECONOMY` | the realm's goods, foreign hosts in the land, the day's pay, the houses' men |
| `REPORTS` | the day's letters, all through `LettersOfTheDay.write`: who writes in what order, and which letter tells of a thing |
| `MONTH_END_IF_NEEDED` | on the 30th the month is settled (below) |
| `CALENDAR` | the next day; the month's close has already set the next month |

The game runs a day in parts, one a step of a frame's share (`KERNEL_INTERFACE.md` §5). A phase that
takes milliseconds is therefore cut into pieces, one a part (`TickEngine.__run_pieces`,
`__month_pieces`; the columns' march, a few of them a part: `__march_on`). What a piece leaves for the next stays on the engine, never in the state: nothing
is asked of the kernel, and nothing saved, between two parts.

`MonthAhead` tells what the month under way will do to each purse by settling a copy with the same
functions (`TickEngine.purse_pieces`). A new piece of the month's end that moves a purse, or changes what such a piece
reads (the month's goods into the towns, which the gear asks about), belongs in both lists, and
a cost a purse pays day by day in `MonthAhead.__DAILY`; `tests/kernel/month/test_month_ahead.gd` compares them.

`LawAhead` tells what a law is worth now and at another value: it asks each rule that pays by a law, first on a copy
where every courier has arrived (`LawDecrees.arrive_everywhere`), then on the state. A new rule that reads a law and
moves a figure of the month belongs in `LawAhead`'s month too.

`MarketAhead` tells what a cart of a pool would fetch two month's ends on, as things stand and with each lever on the
price: on copies, it asks the rents of the two months once and then settles the markets by their own month
(`ProvinceMarkets.settle_month`), a step at a time. What it leaves out stands in its class comment. A law that reaches
the markets is listed in `ProvinceMarkets.LAWS`: only those have the price of bread on their sheet (`LawAhead`), and
only for them do the markets move `laws.ahead_key`.

The month is settled in the order of `TickEngine.__month_pieces`, whose comments say why each
stands where it does: income, dues and loans; the army's worn gear; the provinces' markets; what buildings and workshops use and make, tolls;
the towns' wealth and stores; the army's pay and recovery; the houses and the realms abroad;
laws and development; supply; then people, factions and the chapter's stories, and last what
worries the council. Each change of a figure carries its reason in the `TickReport`.

**When a thing may happen at court is a cell of a table.** `data/realm/happenings.csv` has a row for each: a tie at court, a
faction that forms, moves or ends, a step of a story, a quarrel left alone, an event of the random pool. Its `when` says on
which days of a month it is asked about (`HappeningRule._EVERY`): at the turn alone, twice a month or on any day.
- The turn of the month asks about all of them, whatever the table says, for what is counted by months is counted there.
  On the other days `CourtHappenings._of_the_day` asks, in one fixed order, as the day ends.
- A chance is what a month brings the thing with, all its draws together, and it comes once at the most: none in a month whose turn
  has opened a scene (`EventSystem.draw_in`). What comes once a month at the most finds in the state
  whether it has: nothing is kept of having asked, and a save inside a month goes on the same.
- What needs the turn, such as the accounts that have just closed, is named with its reason in `HappeningRule._BOUND`, and its row can say nothing else.
- A new happening is a row, a branch in `CourtHappenings` and its place in the month's turn.

**What the story decides for the war stands in the state.** Whom the story still needs, whom of them the king may
take all the same, and which factions are put down are written in `GameState.story_hold`. The battles, the prisoners,
the rosters and the money read it there (`StoryPeople`, `FactionSystem.obstructing`), and none of them asks the
story's conditions (`TriggerDsl`). `StoryWatch.settle` alone writes it, wherever a condition may have moved: as a reign
begins, after every command that changed the state, as a day begins and after each of its phases, as the month turns
and once that night's factions and stories are settled, and inside a command between two effects of one line, once an
event is answered and once an order is carried out. A new condition in `story_people.csv` or `enforced_by` that moves
at another moment needs a call there.

## 7. Subsystems

A file stands in the folder of its subject (§1), and the comment at its top says what it does.
The names say the rest: `*_system` holds the rules of a thing, the bare name its record in the
state (`siege.gd`), `*_rule` and `*_kind` a row of a table, `*_letters` what its subject writes to the
king, `*_card` and `*_cards` what a page shows of it.

### 7.1 An order is a class

An order the king gives is one class that extends `CrownOrder`, in the folder of its group
(`scripts/kernel/orders/court/`, `land/`, `army/`, `treasury/`, `muster/`, `spies/`,
`prisoners/`, `realm/`, `houses/`, `supply/`, `battle/`, `siege/`); what all orders share stands in
`orders/` itself. It holds why the order is refused now (`refusal`), what it takes and does
(`carry_out`), what the council judges it by (`judged`), and what is left once it has been judged and paid
for (`conclude`), and `CrownOrders` names it in one line. Where the table's notes do not say which codes the model may
name in it, it says them itself (`choices`). What every order shares is `ActionSystem`'s,
before and after it: the fee and the rest of its rows in the tables, the council's opinion, the promises it
keeps, the receipt.

What only some orders need has a default in `CrownOrder`, whose comments say when each is asked: a price of its own
(`price`), a rest under another key (`rest_key`) or answered for by itself (`rests_itself`), the answer to a request that
came before (`answered_before`, `file`), or nothing taken at all (`is_free`). An order that may find out as it is carried out that it cannot be
done says so (`may_fail`). It fails before it has changed anything, or with all it did in a `StateTx` that it does not
commit (§5); a debug build stops at one that has changed the state. The orders about captives alone answer from first
to last by themselves (`whole`), for their fee, their letters and their deed are one transaction; the common way is the
rule, and `test_crown_order.gd` names those that leave it. The two that send a decree
share a class of their own, `DecreeingOrder`, for the council judges the decree beside the order.

An order that rides with a courier has two more. What a save keeps of it is a class of `CourierOrder`
(`scripts/kernel/post/courier_order.gd`). What his card and the receipt say of it and what happens when he arrives is an
`Errand` (`scripts/kernel/post/errands/`), which `Errands` names in one line. An order that says where a regiment goes
or stands extends `ColumnErrand`, where the newest wins; one that no regiment takes, a decree or a summons, answers `close`.
The receipt tells of those alone that have a line for it (`said`).

What an order may be given stands in its row of the action tables, in the column `params`: each param and its kind (`ActionRule.__KINDS`).
`ActionSystem` asks that before it reads anything of the order, for a model writes orders too, and a param of the wrong kind is
refused in words. So a class reads its params as what they are. One that says in its own words what is wrong with a param has
it down as `own`. `test_order_params.gd` gives every param of every order a value of every kind.

A new order is written so: every order that is carried out has its class (`test_crown_order.gd`).

## 8. Determinism

- **One RNG.** `state.rng` is the only random source in the simulation. A draw is
  part of the state; `Rng.clone()` copies the stream position.
- **Order.** A loop whose order decides an outcome sorts its keys (`codes.sort()`) or
  relies on dictionary insertion order, which the save keeps.
- **Whole numbers.** Positions are whole metres; gold is whole and rounded once, at the
  manor (invariant 11); personnel are whole people. `SavedValues.whole()` normalises
  loaded numbers.
- **No outside input.** No wall-clock, no frame time, no camera, no `day_progress`.
- **The check.** `SaveLoad._state_hash(state)`: two runs from the same save and inputs
  must hash the same. `tests/kernel/test_determinism.gd` and `tests/simulation/` run it
  (the opt-in simulation category). The hash sorts every table's keys, so it does not see a
  lost order; `tools/random_reign.gd` does. It plays reigns by random orders, saves them on
  the way, and compares the loaded game with the one never saved.
- **What must hold in every state.** `tools/state_rules.gd` says it, a function a table:
  people are neither made nor lost, a thing is in one place, a reference names something
  there is, no stock is below nothing. `tools/random_reign.gd` asks after every order and
  every day. A new table that holds people, units or stocks gets its rule there.

## 9. Tests and gates

- **Categories** (`tests/categories.json`): kernel-core, kernel-economy,
  kernel-military, gameplay, map3d, ui, ledger3d, war_room run by default on a PR,
  selected by the diff (`tools/select_gut_tests.py`, git-tracked files only);
  simulation is opt-in. Run with `./run_tests.sh` (`--test file`, `--category name`,
  `--fast`).
- **Fixtures.** `tests/suite_data.gd`: `SuiteData.repo()` (a copy of the loaded
  data, the battle stand-off off), `SuiteData.loaded()` (a copy exactly as loaded),
  `SuiteData.campaign(repo, seed)` (a copy of a cached new campaign, LRU of 12). A test
  that runs the kernel or puts a view in the tree extends `SessionTest`
  (`tests/session_test.gd`, `KERNEL_INTERFACE.md` §3). A scene a test puts in the
  tree stays loaded, with its art, until the run ends (`tests/pre_run.gd`), so a test
  that changes a material or a style of a scene changes a copy of it.
- **A day that waits for an answer is answered.** `resolve_day` gives such a day back as it stands, so
  a run that only asks for the next one plays no day at all and compares nothing. The suite listens
  (`TickEngine.on_waiting_day`) and fails the test that asks. An unattended run answers through
  `Play.day` (`tests/invasion_play.gd`); a test that asks again on purpose uses `Play.ask_again`.
- **State corpus.** `tests/state_corpus.gd` builds four states (`opening`, `day20`,
  `battle`, `paused_day`). Any change to how the state is held must keep their saves
  byte-identical: `test_state_corpus.gd`, and `tools/state_golden.gd -- --days N`
  prints each state's hash before and after N days, to compare against `main`.
- **Structure guards** scan the source for what a rule of these documents forbids. Those over
  the whole code stand at the top of `tests/` and `tests/kernel/`, those of one class with its
  tests, and each says in its first lines what it guards.
- **What a parse does not catch.** `tools/parse_all.gd` does not reject a read of a member that a
  typed object lacks, so a removed or renamed member needs a search for its old form too.
