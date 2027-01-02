class_name CountryData
extends SubjectData
## What holds in the country besides who has which place of it (Land): the laws, the hazards, what the realms learn and
## where they stand, and how provinces and manors changed.

## What the crown has decreed, by the law's code.
var law_decree: Dictionary[String, LawDecree] = {}
## What each place or unit follows, by its scope key ("province:<code>", "town:<code>", "unit:<code>"). One with no
## entry follows the law's default (LawSystem.value).
var law_in_force: Dictionary[String, LawsHeld] = {}
## The law's code -> the month until which it cannot be decreed anew.
var law_cooldown: Dictionary[String, int] = {}
## The hazards that come and go (Hazards), by id; an ended one stays (end <= tick).
var hazards: Dictionary[String, Hazard] = {}
## What the king has chosen for his realm to learn, one a tier, under way or mastered (Learnings). The other realms choose nothing.
var learning: Array[Learning] = []
## The choices of what to learn that he has been told stand open, "<axis>_<tier>" each (Learnings.tell_open).
var learning_told: Array[String] = []
## Where each realm stands on the axes of development, by its code, and every move with its reason (DevelopmentSystem).
var development: Dictionary[String, DevelopmentScore] = {}
var development_log: Array[Change.Entry] = []
## One line per transfer, about the province: whose it was and whose it became.
var territory_log: Array[Change.Entry] = []
## One line per transfer, building, work or focus, about the cell; its `kind` is one of ChangeLog's (OWNER, BUILT, …).
var manor_log: Array[Change.Entry] = []
@export_group(_SAVED_BY_HAND)
## The `revision` at which a hazard was last laid or ended: a change key, not saved.
var hazards_revision := 0


# --- The laws ----------------------------------------------------------------------

## A new reign has no laws yet.
func begin_laws() -> void:
	touch()
	law_decree = {}
	law_in_force = {}
	law_cooldown = {}


func decree(law: String, what: LawDecree) -> void:
	_put(law_decree, law, what)


func decree_to_write(law: String) -> LawDecree:
	return _edit(law_decree, law) as LawDecree


func rest_law(law: String, until: int) -> void:
	touch()
	law_cooldown[law] = until


## The place or unit `key` follows `laws` and no other.
func hold(key: String, laws: LawsHeld) -> void:
	_put(law_in_force, key, laws)


func held_to_write(key: String) -> LawsHeld:
	return _edit(law_in_force, key) as LawsHeld


## `key` follows the defaults again.
func let_go_of_laws(key: String) -> void:
	_drop(law_in_force, key)


# --- The hazards -------------------------------------------------------------------

func lay(id: String, hazard: Hazard) -> void:
	_put(hazards, id, hazard)
	hazards_revision = revision


func hazard_to_write(id: String) -> Hazard:
	var hazard := _edit(hazards, id) as Hazard
	hazards_revision = revision
	return hazard


# --- What the realms learn, and where they stand -----------------------------------

func learn(what: Learning) -> void:
	_add(learning, what)


func tell_open(choice: String) -> void:
	touch()
	learning_told.append(choice)


func develop(realm: String, score: DevelopmentScore) -> void:
	_put(development, realm, score)


func development_to_write(realm: String) -> DevelopmentScore:
	return _edit(development, realm) as DevelopmentScore


# --- What changed ------------------------------------------------------------------

func log_development(entry: Change.Entry, keep: int) -> void:
	ChangeLog.add(development_log, _noted(entry) as Change.Entry, keep)


func log_territory(entry: Change.Entry) -> void:
	ChangeLog.add(territory_log, _noted(entry) as Change.Entry)


func log_manor(entry: Change.Entry) -> void:
	ChangeLog.add(manor_log, _noted(entry) as Change.Entry)


# --- Saving and copying ------------------------------------------------------------

func load_from(saved: Dictionary) -> void:
	super(saved)
	hazards_revision = revision


func copy() -> SubjectData:
	var out := super() as CountryData
	out.hazards_revision = hazards_revision
	return out
