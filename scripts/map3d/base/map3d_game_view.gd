class_name Map3DGameView
extends RefCounted
## The game the 3D map draws, for the parts that read it (docs/architecture/MAP3D.md):
## the reign, the clock's speed, the day's share run and how often the state has changed
## (the screen's feed, Map3DFeed), DEV MODE, and what the map may see of the regiments
## (the player's own, foes under the fog, the ghosts). The view fills it;
## a part that reads it gets this at bind, nothing else of the map's.

var repo: DataRepository
## All that is answered about the reign the map draws (Map3DFeed.reign; a preview's has none in it); about no reign
## until one is fed.
var reign: ReignAnswers
## Its answers about the units, what a person and a unit are called, the land, the couriers, what the king knows (the
## foes in sight, the ghosts, what may be said of a place), the supply lines, the battles and the time.
var units: UnitAnswers:
	get: return reign.units
var names: NameAnswers:
	get: return reign.names
var land: LandAnswers:
	get: return reign.land
var rides: CourierAnswers:
	get: return reign.couriers
var sight: SightAnswers:
	get: return reign.sight
var supply: SupplyAnswers:
	get: return reign.supply
var battles: BattleAnswers:
	get: return reign.battles
var time: TimeAnswers:
	get: return reign.time
## DEV MODE (the pause menu's switch): every realm's
## regiments on the map, not only the player's.
var dev: bool:
	get: return DevMode.on
## -> int, the clock's speed. Unset: 0 (paused).
var clock_fn: Callable = Callable()
## -> float, the share of the day already run (PlayClock.banked: past 1, or under 0, as a
## day settles late or early). Unset: 0.
var day_fn: Callable = Callable()
## -> int, how often the state has changed (Map3DView.moves): it stands while this does.
## Unset (a reign with no kernel: tests, the title): per_revision works its answer out every call.
var revision_fn: Callable = Callable()
## -> bool, whether the kernel is part-way through a day (PlayClock.settling). Unset: no.
## The day goes on on the map meanwhile: a part walks what it already knows of the day
## (its march, its ride) and takes nothing new from the state.
var settling_fn: Callable = Callable()
## -> bool, whether a page or a scene holds the clock still (PlayClock.held). Unset: no.
var held_fn: Callable = Callable()
## The time the map moves by, still while the clock stands.
var motion := Map3DMotion.new()
## unit -> the tactic the player is weighing for it (Map3DView.weigh_tactics): its men stand in it on
## the map, though nothing is chosen yet.
var weighed: Dictionary = {}
var _revised: Array = []  ## the [reign, revision] _per_revision holds answers for
var _per_revision: Dictionary = {}


func _init(p_repo: DataRepository) -> void:
	repo = p_repo
	reign = ReignAnswers.of(repo, null)


## How often the state has changed, -1 when nobody says.
func revision() -> int: return int(revision_fn.call()) if revision_fn.is_valid() else -1
func has_reign() -> bool: return reign.has_reign()
## The speed the map is drawn at: the clock's, or while the map is still the one it was last drawn
## moving at, so that a man stopped in his stride keeps it.
func clock_speed() -> int: return motion.speed if motion.still else running_speed()
## The clock's own speed, 0 while it stands.
func running_speed() -> int: return int(clock_fn.call()) if clock_fn.is_valid() else 0
func held() -> bool: return bool(held_fn.call()) if held_fn.is_valid() else false
func settling() -> bool: return bool(settling_fn.call()) if settling_fn.is_valid() else false
func day_share() -> float: return clampf(float(day_fn.call()), 0.0, 1.0) if day_fn.is_valid() else 0.0
## The same, under 0 for a day that came early: a march begins the moment its day does.
func march_share() -> float: return minf(float(day_fn.call()), 1.0) if day_fn.is_valid() else 0.0
## `march_share` of the absolute day `day`. The state turns a little before the day is over on the
## map: a part still in the day before walks it out.
func share_of(day: int) -> float:
	var since := maxi(time.today() - day, 0) if not settling() else 0
	return minf(march_share() + since, 1.0)


## What `make` returns for the state now, worked out once a kernel revision and kept under
## `name` (KERNEL_INTERFACE §6.3: a view decides what changed on a new revision, not each
## frame); every call when no revision is fed. What it returns is shared: read, never edited.
func per_revision(name: StringName, make: Callable) -> Variant:
	var rev := revision()
	if rev < 0:
		return make.call()
	var now := [time.reign(), rev]
	if now != _revised:
		_revised = now
		_per_revision.clear()
	if not _per_revision.has(name):
		_per_revision[name] = make.call()
	return _per_revision[name]


## The units the map draws, each at its true place: in DEV MODE every realm's, else the player's and the foes in
## sight. A FOGGED one (a foe out of DEV MODE) shows no bars, no road ahead and no order menu, and its people only
## as an estimate; the GHOSTS are where the crown last knew the others.
func regiments() -> Array[UnitSign]: return units.signs()
func fogged(code: String) -> bool: return not dev and units.is_foe(code)
## The units on the march whose road ahead the map may show, by code: an enemy's is not the crown's to see.
func marching() -> Dictionary[String, bool]:
	return per_revision(&"marching_dev" if dev else &"marching", func() -> Dictionary[String, bool]: return units.marching(dev))
func ghosts() -> Array[Sight.Ghost]: return [] as Array[Sight.Ghost] if dev else sight.ghosts()
## The couriers on the road, as they stood at the kernel's last revision.
func couriers() -> Array[Courier]: return rides.riding()
