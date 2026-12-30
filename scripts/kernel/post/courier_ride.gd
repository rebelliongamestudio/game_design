class_name CourierRide
extends StateRecord
## A turn of a courier's errand: he sets out, is held up, or has done with it (CourierSystem.event_of). In the day's
## list DayJournal.couriers; the event `OfCourier` holds one, and CourierNews says it in the news bar. A class for each
## thing a courier rides for. By itself: a letter to a foreign court, or to the king.

const SET_OUT := "set_out"
const SLOW := "slow"
const DELIVERED := "delivered"
const STALE := "stale"            ## a newer order had come first
const LAPSED := "lapsed"          ## it could no longer be obeyed
const LOST := "lost"              ## whom he sought is gone
const FUSE := "fuse"              ## he has ridden too long
const LAID_ASIDE := "laid_aside"  ## a house lays the king's decrees aside
const SPY_REPORT := "spy_report"

var what := ""       ## one of these
var courier := 0     ## his id
var regiment := ""   ## whom he rides to (CourierNews.recipient)
@export_group(UNLESS_AT_REST)
var weather := ""          ## what slows him
var from_capital := false  ## he sets out from there


func _as_saved(row: Dictionary) -> StateRecord:
	if row.has("law"):
		return Decree.new()
	if row.has("house"):
		return Summons.new()
	if row.has("province"):
		return Waste.new()
	if row.has("battle_place"):
		return Report.new()
	if row.has("place"):
		return Spy.new()
	return Orders.new() if row.has("town") else CourierRide.new()


## Copies of `rides`: neither list sees what is written in the other.
static func copies_of(rides: Array[CourierRide]) -> Array[CourierRide]:
	var out: Array[CourierRide] = []
	for ride in rides:
		out.append(ride.clone() as CourierRide)
	return out


## With orders for a regiment.
class Orders:
	extends CourierRide
	var town := ""   ## that is to feed it, where he takes a supply order; "" for none
	@export_group(UNLESS_AT_REST)
	var why: Variant = ""                  ## his order lapsed, a message; "" where nothing says it
	var supply: Array[RegimentNews] = []   ## what came of the supply orders he brought


## With the king's decree on a law, for one place.
class Decree:
	extends CourierRide
	var law := ""
	var decree_id := 0
	@export_group(UNLESS_AT_REST)
	var reach: Reach = null   ## with the decree's last courier

	func _new_part(_field: String) -> StateRecord:
		return Reach.new()


## How far a decree got: the places it reached, of all it was sent to, in so many days.
class Reach:
	extends StateRecord
	var reached := 0
	var total := 0
	var days := 0


## He summons a house.
class Summons:
	extends CourierRide
	var house := ""


## A province is to be laid waste.
class Waste:
	extends CourierRide
	var province := ""


## He brings the king the report of a battle.
class Report:
	extends CourierRide
	var battle_place: Variant = ""   ## a message


class Spy:
	extends CourierRide
	var place: Variant = ""   ## he is bound for, a message
	@export_group(UNLESS_AT_REST)
	var missive := 0                     ## the letter that tells what he saw
	var host_food: Array[HostNews] = []  ## and what he learnt of the hosts' food
