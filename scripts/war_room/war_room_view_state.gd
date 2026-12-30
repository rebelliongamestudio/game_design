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
## What they ask the kernel, of the state the view is bound to.
var room: WarRoomAnswers
var sight: SightAnswers
var units: UnitAnswers
var names: NameAnswers
var orders: OrderAnswers
var plans: PlanAnswers
var couriers: CourierAnswers
var land: LandAnswers
var letters: LetterAnswers
var supply: SupplyAnswers
