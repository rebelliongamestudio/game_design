class_name Map3DTownTrip
extends RefCounted
## One day's way of the carts a town sends to a column that passes it, in world XZ: loaded out along the
## road, a halt where the column goes by, a turn, and home empty by the day's end. Only the maths, by the
## day's share; Map3DLayerTownCarts draws it. View-only.

## The shares of what the day still had as they set out: the first cart is there, the sacks are off and it turns,
## it is on its way back.
const MEETS := 0.42
const TURNS := 0.52
const LEAVES := 0.57
## Past this share of the day, what is left of it is too short to go there and back.
const LATEST := 0.4


## Where one of the carts is.
class Stand:
	extends RefCounted
	var at := Vector2.ZERO
	var heading := Vector2.ZERO
	var loaded := true
	var goes := false  ## it walks, or stands by the column
	var alpha := 0.0  ## how far it is seen: it comes out of the town and goes into it


var town := ""
var column := ""  ## the regiment it goes to
var day := 0  ## the absolute day it is drawn
var carts := 1
var begins := 0.0  ## the day's share they set out at
## The road, from where it leaves the town to the column's place; empty until it is found.
var way := PackedVector2Array()
var gap := 1.0  ## from one cart to the next, world metres
var aside := 1.0  ## how far from the road's middle they keep, out on one side and home on the other

var __length := 0.0


## The day's share at which carts that set out at `begins` are with the column.
static func meets_at(p_begins: float) -> float:
	return lerpf(p_begins, 1.0, MEETS)


func _init(p_town := "", p_column := "", p_day := 0, p_carts := 1) -> void:
	town = p_town
	column = p_column
	day = p_day
	carts = p_carts


## The road they take, from the day's share `p_begins` on; they stop `short` of its end.
func lay(p_way: PackedVector2Array, p_begins: float, short: float, p_gap: float, p_aside: float) -> void:
	begins = p_begins
	way = p_way
	gap = p_gap
	aside = p_aside
	__length = maxf(Map3DSupplyRoad.arc(way) - short, 0.0)


## Whether there is a way worth a cart: a column that lies before the gate is fed without one being seen.
func goes() -> bool:
	return way.size() >= 2 and __length > gap and begins <= LATEST


## The world metres a second a cart goes, for a day of `day_s` seconds at `clock` times the pace.
func speed(day_s: float, clock: int) -> float:
	return __length / MEETS / maxf(day_s * (1.0 - begins), 0.001) * float(clock)


## The `nth` cart (0: the first) at the day's share `of_day`.
func stand(nth: int, of_day: float) -> Stand:
	var out := Stand.new()
	var share := clampf(inverse_lerp(begins, 1.0, of_day), 0.0, 1.0)
	var back := nth * gap
	var there := __length - back
	var turned := clampf(inverse_lerp(TURNS, LEAVES, share), 0.0, 1.0)
	var arc := there
	if share < MEETS:
		arc = __length * share / MEETS - back
	elif share > LEAVES:
		arc = there - __length * (share - LEAVES) / (1.0 - LEAVES)
	out.goes = share < MEETS or share > TURNS
	out.loaded = share < TURNS
	out.alpha = clampf(arc / gap, 0.0, 1.0)
	var ahead := __heading(arc)
	var side := Vector2(-ahead.y, ahead.x)
	var angle := PI * turned
	# out on one side of the road, half a circle, home on the other
	out.at = __point(arc) + side * aside * cos(angle) + ahead * aside * sin(angle)
	out.heading = ahead * cos(angle) - side * sin(angle)
	return out


func __point(arc: float) -> Vector2:
	return MarchRoute.along(way, clampf(arc / maxf(Map3DSupplyRoad.arc(way), 0.001), 0.0, 1.0))


func __heading(arc: float) -> Vector2:
	var reach := gap * 0.5
	var span := __point(maxf(arc, 0.0) + reach) - __point(maxf(arc, 0.0) - reach)
	return span.normalized() if span.length() > 0.001 else Vector2.RIGHT
