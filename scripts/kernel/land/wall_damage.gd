class_name WallDamage
extends StateRecord
## What a siege left of one town's walls or citadel, until they are mended: in GameState.wall_damage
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


## The damage of `of_town`, null for none. Read only.
static func find(state: GameState, of_town: String) -> WallDamage:
	for damage in state.wall_damage:
		if damage.town == of_town:
			return damage
	return null


## The same, to write.
static func edit_of(state: GameState, of_town: String) -> WallDamage:
	return edit_in(state.wall_damage, find(state, of_town)) as WallDamage


## The siege `rec` is over for its besiegers: what is left of the works stays with the town. A breach
## that was open before this siege, and that its fire has not battered further, keeps the work done on it.
static func leave(state: GameState, rec: Siege) -> void:
	if rec.integrity <= 0 and not rec.breach:
		return  # an open town
	var before := find(state, rec.town)
	if rec.breach and before != null and before.breach and rec.integrity >= before.integrity:
		return
	forget(state, rec.town)
	if rec.breach:
		state.wall_damage.append(WallDamage.new(rec.town, 0, true))
	elif rec.integrity < 1000:
		state.wall_damage.append(WallDamage.new(rec.town, rec.integrity))


static func forget(state: GameState, of_town: String) -> void:
	if find(state, of_town) != null:
		state.wall_damage = state.wall_damage.filter(func(damage: WallDamage) -> bool: return damage.town != of_town)


## A day's work where a wall wholly down takes `days`; an open breach closes at `closes` of 1000.
func work(days: int, closes: int) -> void:
	touch()
	mended += 1
	@warning_ignore("integer_division")
	integrity = mini(start + 1000 * mended / days, 1000)
	breach = breach and integrity < closes
