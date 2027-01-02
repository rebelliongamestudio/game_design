class_name Town
extends Place
## A town as the reign has it: who sits in it, what it has in store, the wall the crown paid for, who has taken it by arms.
## Land alone writes it. `children` is its country, which goes with it when it joins another province; `near` is what may
## fall with it on the day it is taken, and is no part of its country: 100 manors at 90 towns of today's map lie near one
## town and belong to another. The map's own row of it is Burg.

@export_group(_SAVED_BY_HAND)   # Land saves of each town what is not as the map has it
var near: Array[int] = []            ## the manors within siege_capture_radius_km, its own first; the map's, never written
var seat := ""                       ## the regiment that sits in it (ArmySeats); "" for none
var stock: TownStock = null          ## its strategic stores (TownStores); null for a town with none
var wall: TownWall = null            ## the wall the crown pays for, in building or standing (TownWalls); null for none
var damage: WallDamage = null        ## what a siege left of its walls, until they are mended (WallMending); null while they are whole
var occupation: Occupation = null    ## who took it and holds it now (SiegeSystem); null while its realm has it


func clone() -> StateRecord:
	var out := super() as Town
	out.near = near           # nobody writes it
	out.seat = seat
	out.stock = stock.clone() as TownStock if stock != null else null
	out.wall = wall.clone() as TownWall if wall != null else null
	out.damage = damage.clone() as WallDamage if damage != null else null
	out.occupation = occupation.clone() if occupation != null else null
	return out


func fingerprint() -> int:
	return hash([super(), seat] + [stock, wall, damage, occupation].map(func(held: StateRecord) -> int:
		return held.fingerprint() if held != null else 0))
