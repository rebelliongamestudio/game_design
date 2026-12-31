class_name MarchStep
extends RefCounted
## The march of one tactical substep under way: ArmyMarch.march_columns takes its columns a few at a
## time, so that a day run in parts (TickEngine) never moves them all in one. In memory only: it is
## over before anything else is asked of the kernel.

var pace_divisor := 1
var substep_index := 0
## The regiments on the march today as the day found them, by code (DayResolution.march_entries).
var columns: Dictionary[String, DayColumn] = {}
## Who holds ground, kept up as the columns walk.
var ground: MarchGround
## Those that walk in this substep, the crown's in code order, then the foes'; `next` is the first
## that has not walked yet.
var codes: Array[String] = []
var next := 0
var arrived: Array = []
## Those of them that came where the order they stand under sent them: they hold their ground now. The others got a
## newer order on the way.
var came_to_stand: Array[String] = []
## The regiments that got another order while they walked today's: their road for tomorrow is still to
## be laid from where today leaves them (ArmyMarch.lay_roads). One dictionary for the whole day.
var roads_due: Dictionary[String, bool] = {}


## Whether every column has walked it.
func is_over() -> bool:
	return next >= codes.size()
