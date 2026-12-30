class_name TownTake
extends StateRecord
## A town that changed hands, kept as the key that makes it count once. A TownTake is a town
## the crown took (SiegeSystem._occupation_gains): SiegeData.town_takes holds one per
## occupation, its `day` the occupation's, so a capture pays the crown once. A TownTake.Loss is
## a town of the crown's lost to a siege (DefeatSystem._on_town_lost): SiegeData.town_losses
## holds one per loss, and its `host` too, so a loss costs the crown once. StateRecords
## (docs/architecture/KERNEL_INTERNALS.md §4), made once and never written.

var town := ""
## Absolute day.
var day := 0


## The towns of the crown's lost to a siege in this reign, in the order they fell.
static func losses(state: GameState) -> Array[Loss]:
	return state.siege.town_losses


## The towns the crown took in this reign, in the order it took them.
static func takes(state: GameState) -> Array[TownTake]:
	return state.siege.town_takes


static func _make(town_code: String, on_day: int) -> TownTake:
	var t := TownTake.new()
	t.town = town_code
	t.day = on_day
	return t


## Of `town_code`, taken on `on_day`.
func is_of(town_code: String, on_day: int) -> bool:
	return town == town_code and day == on_day


static func from_dict(d: Dictionary) -> TownTake:
	var t := TownTake.new()
	t.read(d)
	return t


func clone() -> TownTake:
	return super() as TownTake


## A town of the crown's lost: the take's town and day, and the host that took it.
## A list names its saved fields (`_always`): the host stands between the two it has from TownTake.
class Loss:
	extends TownTake
	const SAVED: Array[String] = ["town", "host", "day"]
	var host := ""

	func _always() -> Array[String]:
		return SAVED

	static func lost(town_code: String, host_code: String, on_day: int) -> Loss:
		var l := Loss.new()
		l.town = town_code
		l.host = host_code
		l.day = on_day
		return l

	func is_loss(town_code: String, host_code: String, on_day: int) -> bool:
		return is_of(town_code, on_day) and host == host_code

	func clone() -> Loss:
		return super() as Loss
