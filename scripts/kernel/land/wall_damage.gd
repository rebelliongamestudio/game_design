class_name WallDamage
extends StateRecord
## What a siege left of one town's walls or citadel, until they are mended: Town.damage
## (leave; WallMending mends it a day at a time and says how long it takes). A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4). It stays with the town, whoever holds it.

var town := ""  ## its code
var start := 0  ## the integrity it began to be mended from, of 1000
var mended := 0  ## the days of work done on it
var integrity := 0  ## what it is now, of 1000
var breach := false  ## a stretch is down, and open


func _init(p_town := "", p_start := 0, p_breach := false) -> void:
	town = p_town
	start = p_start
	integrity = p_start
	breach = p_breach


## A siege of `of_town` is over for its besiegers: what is left of the works stays with the town. A breach
## that was open before this siege, and that its fire has not battered further, keeps the work done on it.
static func leave(state: GameState, of_town: String, left: int, breached: bool) -> void:
	if left <= 0 and not breached:
		return  # an open town
	var before := state.land.town(of_town).damage
	if breached and before != null and before.breach and left >= before.integrity:
		return
	if breached:
		state.land.batter(WallDamage.new(of_town, 0, true))
	elif left < 1000:
		state.land.batter(WallDamage.new(of_town, left))
	else:
		state.land.mend(of_town)


## A day's work where a wall wholly down takes `days`; an open breach closes at `closes` of 1000.
func work(days: int, closes: int) -> void:
	touch()
	mended += 1
	@warning_ignore("integer_division")
	integrity = mini(start + 1000 * mended / days, 1000)
	breach = breach and integrity < closes
