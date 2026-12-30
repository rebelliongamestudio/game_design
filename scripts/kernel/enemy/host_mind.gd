class_name HostMind
extends StateRecord
## What a host at war with the crown thinks and remembers, and nobody but the enemy and what stands after it may read:
## `state.enemy.minds[host code]`. What it is, does and has is its EnemyHost.
## A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read its fields, write it only
## through its methods, on the record EnemyData.mind_to_write hands out.
## It has no static function that is handed the state: who reads it says `state.enemy`.
##
## `raided`, what it has had of each manor (RaidSystem). Its days, -1 until they happen: `meal_due_day` and
## `meal_eaten_day` (EnemyHostMarch), and the war beats' `came_on_day` and `field_lost_day`, with `field_held_by`,
## who kept such a field (WarBeats). `returns` is how often it has come home to set out again (EnemyMuster). `cut`:
## where the road it eats by is cut, null while it is open (HostRoad); `empty_days`, for how many days on end it has
## had no food (HostHunger).

@export_group(UNLESS_AT_REST)
var meal_due_day := -1
var meal_eaten_day := -1
## Manor cell (as a text) -> what the host has had of it.
var raided: Dictionary[String, Raid] = {}
var came_on_day := -1
var field_lost_day := -1
var field_held_by: Array[String] = []
## How many times it has come home to set out again (EnemyMuster), of those its doctrine counts.
var returns := 0
var cut: Cut = null
var empty_days := 0


## Where the crown cuts a host's road: the point of the road, whole metres, and the regiment that stands by it.
class Cut:
	extends StateRecord
	var x_m := 0
	var y_m := 0
	var by := ""

	func at() -> Vector2i:
		return Vector2i(x_m, y_m)


## A host's raid on one manor: the days it has lived off it and the gold it has taken.
class Raid:
	extends StateRecord
	var days := 0
	var taken := 0


func _new_part(_field: String) -> StateRecord:
	return Cut.new()


static func from_dict(d: Dictionary) -> HostMind:
	var mind := HostMind.new()
	mind.read(d)
	return mind


func owe_meal(day: int) -> void:
	touch()
	meal_due_day = day


## Whether a meal is due on `day` that it has not eaten yet.
func eats_today(day: int) -> bool:
	return meal_due_day == day and meal_eaten_day != day


func ate(day: int) -> void:
	touch()
	meal_eaten_day = day


## Its road is cut at `at` by the crown's regiment `by`.
func road_cut(at: Vector2i, by: String) -> void:
	touch()
	cut = Cut.new()
	cut.x_m = at.x
	cut.y_m = at.y
	cut.by = by


func road_open() -> void:
	touch()
	cut = null


## A day's `gold` off manor `cell`.
func note_raid(cell: String, gold: int) -> void:
	touch()
	if not raided.has(cell):
		raided[cell] = Raid.new()
	var raid: Raid = raided[cell]
	raid.touch()
	raid.days += 1
	raid.taken += gold


func came(day: int) -> void:
	touch()
	came_on_day = day


## It was beaten on `day`.
func lost_field(day: int) -> void:
	touch()
	field_lost_day = day


## It left the crown a battle's field, which `leaders` kept.
func field_was_held_by(leaders: Array[String]) -> void:
	touch()
	for person: String in leaders:
		if not person in field_held_by:
			field_held_by.append(person)
	_hold("field_held_by")


## The day ends with less than a day's food in hand (`empty`), or not.
func count_empty(empty: bool) -> void:
	touch()
	empty_days = empty_days + 1 if empty else 0


## It is home: no road, no hunger. A `counted` time is one of those its doctrine allows.
func come_home(counted: bool) -> void:
	road_open()
	count_empty(false)
	returns += 1 if counted else 0
