class_name WarRoomViewState
extends RefCounted
## What WarRoomView and its components share about the table now: the data, the
## laid sheet, the pack rect it shows and the table's width in world units.

var repo: DataRepository
## The laid sheet's index; -1 before the first lay.
var sheet := -1
## The laid sheet's pack rect.
var rect := Rect2()
## The table's width in world units.
var table_w := 1.4
## What they ask: the answers about the reign the view is bound to (bind), and those of its subjects they ask most.
var reign: ReignAnswers
var room: WarRoomAnswers:
	get: return reign.war_room
var sight: SightAnswers:
	get: return reign.sight
var units: UnitAnswers:
	get: return reign.units
var names: NameAnswers:
	get: return reign.names
var orders: OrderAnswers:
	get: return reign.orders
var plans: PlanAnswers:
	get: return reign.plans
var couriers: CourierAnswers:
	get: return reign.couriers
var land: LandAnswers:
	get: return reign.land
var letters: LetterAnswers:
	get: return reign.letters
var supply: SupplyAnswers:
	get: return reign.supply
