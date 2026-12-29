class_name WarRoomViewState
extends RefCounted
## What WarRoomView and its components share about the table now: the data, the
## laid sheet, the pack rect it shows and the table's width in world units.

var repo: DataRepository
## The kernel's answers about what the king knows, of the state the room is bound to.
var sight: SightAnswers
## The laid sheet's index; -1 before the first lay.
var sheet := -1
## The laid sheet's pack rect.
var rect := Rect2()
## The table's width in world units.
var table_w := 1.4
