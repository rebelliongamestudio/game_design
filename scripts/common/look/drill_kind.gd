class_name DrillKind
extends WordedRow
## A drill the folio's figure can show: a row of data/screens/war_room/war_drills.csv.

var key := ""
var clip := ""                  ## the end of the clip's name in the arm's model
var label := ""
var arms: Array[String] = []


static func of(line: CsvLine) -> DrillKind:
	var out := DrillKind.new()
	out.key = line.text("key")
	out.clip = line.text("clip")
	out.label = line.text("label")
	out.arms = line.parts("arms")
	return out


func named() -> Variant:
	return said("label", label)


## The drills of `arm` whose clip is among its model's `clips`, in the table's order: {key, label, clip_name}.
static func drills_for(arm: String, clips: PackedStringArray) -> Array:
	var out: Array = []
	for drill in LookTables.all().war_drills:
		if not arm in drill.arms:
			continue
		for name: String in clips:
			if name.to_upper().ends_with(drill.clip):
				out.append({"key": drill.key, "label": drill.named(), "clip_name": name})
				break
	return out


## Whether an arm has a figure of its own to drill: some war_drills row lists
## it. The guns have none, so the folio draws their icon instead.
static func modelled(arm: String) -> bool:
	for drill in LookTables.all().war_drills:
		if arm in drill.arms:
			return true
	return false


## Which of `drills` (drills_for) shows what a unit does under `order`; the first when none does.
static func current(drills: Array, order: String) -> int:
	var want := WarRoom.pose_action(order)
	for i in drills.size():
		if String(drills[i]["clip_name"]).to_upper().ends_with(want):
			return i
	return 0
