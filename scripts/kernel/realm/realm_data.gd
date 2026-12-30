class_name RealmData
extends SubjectData
## What the realm keeps of its own affairs: how its purses moved this month, what gold is kept for something, why its
## figures changed, what stands between the crown and each house, foreign realm and lender, who governs which flow and
## what he skims, the aids the crown has asked for, the factions, and the one that rose in arms. The figures themselves
## are GameState.metrics and `world`.

## What moved each purse since the month began, by the purse (Purses).
var purse_month: Dictionary[String, PurseMonth] = {}
## The gold of the treasury that is kept for something, by what for (Purses.set_aside).
var gold_set_aside: Dictionary[String, int] = {}
## One line per ledger write, about the path; `to` where the field holds a word (WorldLedger).
var world_log: Array[Change.Entry] = []
## What stands between the crown and each house of the player's realm, by family (HouseContract); the
## crown's house has none.
var houses: Dictionary[String, HouseBook] = {}
## How each foreign realm stands toward the crown, by kingdom (ForeignCourts); the player's has none.
var realms: Dictionary[String, ForeignRealm] = {}
## The crown's open loans (CrownLoans), by id order; loan_next_id is the id the next one takes.
var loans: Array[CrownLoan] = []
var loan_next_id := 0
## Kingdom codes whose trade route the crown has closed, sorted: a
## closed route still carries its trade in the books, and pays no toll.
var closed_routes: Array[String] = []
## Flow type -> character id, only flows given away from their seat (Governance).
var governors: Dictionary[String, String] = {}
## By character what he skimmed since an audit last caught him (the truth). Per FLOW: the audit of a flow
## reads that flow's books, whoever kept them.
var skims: Dictionary[String, SkimBook] = {}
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


# --- The houses, the foreign realms, the lenders -----------------------------------

func open_book(family: String, book: HouseBook) -> void:
	_put(houses, family, book)


func house_to_write(family: String) -> HouseBook:
	return _edit(houses, family) as HouseBook


func keep_realm(kingdom: String, realm: ForeignRealm) -> void:
	_put(realms, kingdom, realm)


func realm_to_write(kingdom: String) -> ForeignRealm:
	return _edit(realms, kingdom) as ForeignRealm


## A new loan; it takes the next id.
func add_loan(loan: CrownLoan) -> void:
	loan.id = loan_next_id
	loan_next_id += 1
	_add(loans, loan)


func loan_to_write(id: int) -> CrownLoan:
	return _edit_where(loans, func(loan: CrownLoan) -> bool: return loan.id == id) as CrownLoan


## The crown owes nothing on the loan `id` any more.
func strike_loan(id: int) -> void:
	touch()
	loans = loans.filter(func(loan: CrownLoan) -> bool: return loan.id != id)


# --- Trade and the flows -----------------------------------------------------------

func close_route(kingdom: String) -> void:
	touch()
	closed_routes.append(kingdom)
	closed_routes.sort()


func open_route(kingdom: String) -> void:
	touch()
	closed_routes.erase(kingdom)


## `who` governs `flow` from now on, "" for the holder of its own seat.
func give_flow(flow: String, who: String) -> void:
	touch()
	if who == "":
		governors.erase(flow)
	else:
		governors[flow] = who


## What `who` has skimmed, to be written; begun with the first.
func skims_of(who: String) -> SkimBook:
	if not skims.has(who):
		_put(skims, who, SkimBook.new())
	return _edit(skims, who) as SkimBook


## Nothing is left of what `who` skimmed on `flow`.
func drop_skims(who: String, flow: String) -> void:
	var his := skims_of(who)
	his.by_flow.erase(flow)
	if his.by_flow.is_empty():
		_drop(skims, who)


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
