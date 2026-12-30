class_name RealmData
extends SubjectData
## What the realm keeps of its own affairs: how its purses moved this month, what gold is kept for something, why its
## figures changed, the aids the crown has asked for, the factions, and the one that rose in arms. The figures
## themselves are GameState.metrics and `world`, the houses' books GameState.houses.

## What moved each purse since the month began, by the purse (Purses).
var purse_month: Dictionary[String, PurseMonth] = {}
## The gold of the treasury that is kept for something, by what for (Purses.set_aside).
var gold_set_aside: Dictionary[String, int] = {}
## One line per ledger write, about the path; `to` where the field holds a word (WorldLedger).
var world_log: Array[Change.Entry] = []
## The occasions of custom on which the crown has asked the houses for an aid in this reign (AidAskOrder), each once.
var aids_asked: Array[String] = []
## The months in which it has asked for one outside custom, the oldest first (HouseContract.aid_price).
var aids_outside: Array[int] = []
## The factions founded in this reign, by their id (FactionSystem). One that is over stays.
var factions: Dictionary[String, Faction] = {}
@export_group(UNLESS_AT_REST)
## The faction in arms against the crown, or how its war ended (Revolts); null while there has been none.
var revolt: Revolt = null


func _new_part(_field: String) -> StateRecord:
	return Revolt.new()


# --- The purses --------------------------------------------------------------------

## The month of `purse`, to write; its first move begins it.
func month_of(purse: String) -> PurseMonth:
	if not purse_month.has(purse):
		_put(purse_month, purse, PurseMonth.new())
	return _edit(purse_month, purse) as PurseMonth


## The months that end, purse by purse; the next begin with none.
func take_purse_months() -> Dictionary[String, PurseMonth]:
	touch()
	var closed := purse_month
	purse_month = {}
	return closed


## `gold` is kept for `purpose` from now on, 0 for nothing any more.
func set_gold_aside(purpose: String, gold: int) -> void:
	if gold == gold_set_aside.get(purpose, 0):
		return
	touch()
	if gold == 0:
		gold_set_aside.erase(purpose)
	else:
		gold_set_aside[purpose] = gold


func log_world(entry: Change.Entry) -> void:
	ChangeLog.add(world_log, _noted(entry) as Change.Entry)


# --- The aids ----------------------------------------------------------------------

func ask_by_custom(occasion: String) -> void:
	touch()
	aids_asked.append(occasion)


func ask_outside_custom(month: int) -> void:
	touch()
	aids_outside.append(month)


# --- The factions ------------------------------------------------------------------

func found(id: String, faction: Faction) -> void:
	_put(factions, id, faction)


func faction_to_write(id: String) -> Faction:
	return _edit(factions, id) as Faction


## A faction rises in arms.
func rise(begun: Revolt) -> void:
	revolt = _noted(begun) as Revolt


## The revolt, to be written; there is one.
func revolt_to_write() -> Revolt:
	revolt = _to_edit(revolt) as Revolt
	return revolt
