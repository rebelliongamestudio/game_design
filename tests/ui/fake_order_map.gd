extends Map3DOrderView
## A stand-in map for the order menus' tests: the signals and the aim of
## Map3DOrderView, with a selection a test sets, and no 3D world.

## The selected regiment (selected_army) and the selected regiments.
var picked := ""
var selection: Array = []
## The other units' marks (other_mark_rects).
var marks: Array[Rect2] = []


func screen_pos_of_px(_pack_px: Vector2) -> Variant: return null
func other_mark_rects(_code: String) -> Array[Rect2]: return marks
func selected_army() -> String: return picked
func selected_armies() -> Array: return selection
func clear_selection() -> void: picked = ""
