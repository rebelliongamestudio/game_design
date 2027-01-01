class_name GameState
extends RefCounted

var tick: int = 0
## The day within the tick, 1..Calendar.DAYS_PER_TICK
## (the smallest unit of time is a day; the clock advances it, and the
## thirtieth day's end is the tick). Saved.
var day: int = 1
var rng: Rng
## The family name of the royal house, set as the reign is founded (CampaignFactory), and what the house was called
## before, "" for no other name (MapManors, HouseArms).
var family_name := ""
var house_was := ""
## What has happened and each subject has still to read (NewsBus).
var news_box := NewsBox.new()
## How many news were posted into this state since it was made, loaded or copied (NewsBus); not saved. A transaction
## in which any was brings back every field it wrote (StateTx.commit).
var news_posts := 0
## The last month closed (TickReport), null before one has.
var month_report: TickReport = null

const _SEASONS := ["spring", "summer", "autumn", "winter"]


## The day counted from the reign's first: what works in progress are
## measured against.
func absolute_day() -> int:
	return Calendar.absolute_day(tick, day)

func season() -> String:
	# Calendar is the one place for season and year boundaries.
	return Calendar.season_name(tick).to_lower()

func year() -> int:
	return Calendar.year_of(tick)

## The map pack this campaign is played on (data/world/maps.csv). Part of the
## world definition, so it is saved: reloading must restore the same world,
## not whichever map happens to be default.
var map_id: String = ""
## The world ledger's overrides: resolved path -> value, holding ONLY fields
## that have moved (WorldLedger). An absent path still
## reads the pack's starting value. Read and write it through WorldLedger,
## never directly.
var world: Dictionary = {}
## Whom the story protects now and which factions are put down, written by StoryWatch alone.
var story_hold := StoryHold.new()
## The hosts at war with the crown, as anybody may find them.
var force := ForceData.new()
## What those hosts think and remember.
var enemy := EnemyData.new()
## The realms, provinces, towns and manors, a tree (Land).
var land := Land.new()
## The laws, the hazards, what the realms learn and where they stand, and what changed.
var country := CountryData.new()
## The people of the reign, and what they feel, know and remember.
var people := PeopleData.new()
## What the realm keeps of its own affairs, its figures with them; `world` has those that were moved from the pack's.
var realm := RealmData.new()
## Each province's market: its stocks and prices.
var market := MarketData.new()
## The supply lines and the camps left standing.
var march := MarchData.new()
## What the sieges keep.
var siege := SiegeData.new()
## The battles, and what they keep beside themselves.
var battle := BattleData.new()
## What the regiments' days leave behind. (`regiments` is the table of the regiments themselves.)
var army := ArmyData.new()
## What the crown knows of the enemy.
var sight := SightData.new()
## What the council keeps.
var court := CourtData.new()
## What the orders leave behind them.
var orders := OrdersData.new()
## The couriers on the road and the king's letters.
var post := PostData.new()
## What those who write to the king keep.
var letters := LettersData.new()
## What the kernel derives from this state and keeps (StateCache): not saved,
## empty in a copy, shared with a transaction's `work` (StateTx.begin).
var cache := StateCache.new()
## How many transactions were committed here (StateTx.commit): not saved.
var commits := 0

## The day under way, null between days.
var day_resolution: DayResolution = null
## The clock speed the player last chose (1, 2 or 4; 0 none yet), saved so a
## loaded reign's Space resumes at it. The session writes it on save and reads it on
## load; the kernel never reads it.
var resume_speed := 0

## A save is read only by the version that wrote it (#2289). Whoever changes what a save holds, a field more,
## fewer, renamed or meaning something else, raises this in the same pull request and writes no conversion.
const _SAVE_VERSION := 58
## The oldest save this build loads.
const _MIN_SAVE_VERSION := _SAVE_VERSION

func to_dict() -> Dictionary:
	var saved := {
		"version": _SAVE_VERSION, "map_id": map_id,
		"tick": SavedValues.encode_values(tick), "day": SavedValues.encode_values(day), "rng": rng.to_dict(),
		"metrics": null,
		"purse_month": null, "gold_set_aside": null,
		"characters": null, "council": null,
		"relationships": null,
		"knowledge": null,
		"source_trust": null,
		"claims": null,
		"agent_memory": null,
		"family_name": family_name, "house_was": house_was,
		"current_location": null,
		"cooldowns": null, "recent_outcomes": null,   # a null keeps a key's place in the file; the subjects fill them below
		"promises": null,
		"event_state": null,
		"story_hold": SavedValues.encode_values(story_hold.to_dict()),
		"pending_event": null, "debate": null, "inquiry": null,
		"month_report": SavedValues.encode_values(month_report.to_dict()) if month_report != null else {},
		"heard_ids": null, "heard_all": null,
		"territory_log": null,
		"world": SavedValues.encode_values(world.duplicate()),
		"world_log": null,
		"closed_routes": null,
		"factor_civil": null, "factor_strategic": null,
		"provinces": null,
		"governors": null,
		"skims": null,
		"caught": null,
		"records": null,
		"manor_log": null,
		"houses": null,
		"realms": null,
		"loans": null,
		"loan_next_id": null,
		"aids_asked": null, "aids_outside": null, "factions": null,
		"arcs": null,
		"regiments": null,
		"foes": null,
		"hosts": null,
		"minds": null,
		"sieges": null, "siege_next_id": null,
		"abandoned_camps": null,
		"companies": null,
		"learning": null, "learning_told": null,
		"battles": null, "battle_aliases": null, "battle_orders": null,
		"unit_tasks": null,
		"army_tasks": null,
		"army_task_next_id": null,
		"battle_events": null,
		"day_resolution": SavedValues.encode_values(day_resolution.to_dict() if day_resolution != null else {}),
		"resume_speed": resume_speed,
		"military_rosters": null,
		"military_cohorts": null,
		"military_events": null,
		"prisoner_batches": null,
		"prisoner_events": null,
		"prisoner_proposals": null,
		"unit_prize_gold": null,
		"battle_records": null,
		"battle_reports": null, "battle_untold": null,
		"recruitment_projects": null,
		"town_losses": null,
		"town_takes": null,
		"sightings": null, "scout_log": null,
		"foe_next_id": null,
		"army_roster": null,
		"couriers": null,
		"war_drafts": null, "war_plans": null,
		"army_groups": null, "army_group_next_id": null,
		"army_group_log": null,
		"next_courier_id": null,
		"missives": null, "next_missive_id": null, "missives_seen_id": null, "works_told": null,
		"supply_lines": null,
		"hazards": null,
		"law_decree": null,
		"development": null,
		"development_log": null,
		"law_in_force": null,
		"law_cooldown": null,
		"advice": null,
		"council_phase_kept": null,
		"grievance": null,
		"conduct_marks": null, "men_marks": null,
	}
	if realm.holds("revolt"):   # a reign without one saves no key for it
		saved["revolt"] = null
	if court.holds("deeds"):   # nor for these while there is nothing in them
		saved["deeds"] = null
	for subject in subjects():
		subject.save_into(saved)
	if not news_box.rows.is_empty():
		saved["news_box"] = SavedValues.encode_values(news_box.to_dict())
	return saved

## The fields the save leaves out: caches and change keys.
const _UNSAVED: Array[String] = ["cache", "commits", "news_posts"]

## The fields that hold records (StateRecord): a typed table or list of them, or one. A copy
## holds the same records, never written again (StateRecord, "SHARING").
const _RECORDS: Array[String] = ["month_report", "story_hold",
	"news_box", "day_resolution"]

## The fields that hold objects of other classes; `fingerprints` and `copy` take each by its name.
const _OBJECTS: Array[String] = ["rng"]

## What each subject keeps, the lowest first. A copy, a commit, the save and the fingerprints go through this list.
func subjects() -> Array[SubjectData]:
	return [land, country, people, realm, market, force, march, post, sight, siege, battle, army, enemy, court, letters, orders]


## Every record this state holds.
func _held_records() -> Array:
	var out: Array = []
	for field in _RECORDS:
		out.append_array(StateRecord._records_in(get(field)))
	for subject in subjects():
		out.append_array(subject._held_records())
	return out


## Field name -> a hash of its value, for every saved field (the kernel's write
## seal). Read from the live values, with nothing copied. An object hashes by
## identity, so the fields that hold objects hash each one's own fingerprint().
## With `known`, a record nobody has taken to write since it was last read keeps the hash it had
## then (StateRecord._fingerprint_table). A look in the middle of a step does not `remember`: else a record written
## without a mark (StateRecord.touch) before it would pass the seal.
func fingerprints(known := false, remember := true) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for p: Dictionary in get_property_list():
		var name: String = p["name"]
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not name in _UNSAVED and not get(name) is SubjectData:
			out[name] = 0 if name in _OBJECTS \
				else hash(get(name)) if not name in _RECORDS \
				else StateRecord._fingerprint_table(get(name), known) if remember else StateRecord._fingerprint_of(get(name))
	out["rng"] = rng.fingerprint() if rng != null else 0
	for subject in subjects():
		out.merge(subject.fingerprints(known, remember))
	return out

## The saved fields that differ from what `fingerprints` said before, by name.
func changed_since(before: Dictionary[String, int], remember := true) -> Array[String]:
	var out: Array[String] = []
	var now := fingerprints(false, remember)
	for field in now:
		if now[field] != before.get(field):
			out.append(field)
	return out


## An independent copy of this state, for a transaction (StateTx) or a
## what-if run: changing either leaves the other as it was. Saved fields are
## copied as they are held (no save round trip: invariant 7 fixes the save
## format, not how state is copied); the caches that are not saved start empty
## and every template metric is present, as in a loaded state. The tables of records
## (_RECORDS) are its own, the records in them shared: from now on neither state writes
## them, a writer takes a clone (SubjectData._edit).
func copy() -> GameState:
	var s := GameState.new()
	for p: Dictionary in get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var name: String = p["name"]
		if name in _RECORDS:
			s.set(name, StateRecord.hand_out(get(name)))
			continue
		var v: Variant = get(name)
		if v is Dictionary or v is Array:
			s.set(name, v.duplicate(true))
		elif v is SubjectData:
			s.set(name, v.copy())
		elif not v is Object:
			s.set(name, v)
	s.rng = rng.clone() if rng != null else null
	s.news_posts = 0
	return s

static func _from_dict(d: Dictionary) -> GameState:
	# Pre-versioning saves carry no field and count as version 1. A newer
	# save fails closed (null) rather than half-loading; push_warning (not
	# push_error) so the refusal path stays testable under run_tests.sh's
	# exact kernel-error count.
	if int(d.get("version", 1)) > _SAVE_VERSION:
		push_warning("GameState: save version %d is newer than this build's %d"
			% [int(d.get("version", 1)), _SAVE_VERSION])
		return null
	var s := GameState.new()
	var under_way: Dictionary = SavedValues.decode_values(d.get("day_resolution", {}))
	s.resume_speed = int(SavedValues.decode_values(d.get("resume_speed", 0)))
	s.day_resolution = DayResolution.of_saved(under_way)
	s.map_id = String(d.get("map_id", ""))
	s.tick = int(SavedValues.decode_values(d["tick"]))
	s.day = clampi(int(SavedValues.decode_values(d.get("day", 1))), 1, Calendar.DAYS_PER_TICK)
	s.rng = Rng._from_dict(d["rng"])
	s.family_name = String(d.get("family_name", ""))
	s.house_was = String(d.get("house_was", ""))
	s.story_hold.read(SavedValues.decode_values(d.get("story_hold", {})))
	s.news_box.read(SavedValues.decode_values(d.get("news_box", {})))   # absent where nothing waits
	var closed: Dictionary = SavedValues.decode_values(d.get("month_report", {}))
	if not closed.is_empty():
		s.month_report = TickReport.new()
		s.month_report.read(closed)
	s.world = SavedValues.decode_values(d.get("world", {}))
	for subject in s.subjects():
		subject.load_from(d)
	return s

