class_name WarMarks
extends RefCounted
## The map's points of interest the WAR ROOM knows: a geography/markers.csv row whose type
## data/army/war_marks.csv lists. Public geography: no intel gate. Pure; marks in code order.


static func km_per_px(repo: DataRepository) -> float:
	return float(MapCoords.metres_per_pack_px(repo)) / 1000.0


## A mark on the map.
class Mark:
	extends RefCounted
	var code := ""
	var label := ""
	var type := ""            ## its MarkKind
	var at := Vector2.ZERO    ## pack px
	var note: Variant = ""    ## what it is, a message


## A mark and how far off it is.
class Near:
	extends RefCounted
	var mark: Mark
	var km := 0.0

	func _init(p_mark: Mark, p_km: float) -> void:
		mark = p_mark
		km = p_km


## Every mark, code order.
static func all(repo: DataRepository) -> Array[Mark]:
	var out: Array[Mark] = []
	var codes: Array = repo.markers.keys()
	codes.sort()
	for code: String in codes:
		var m := repo.markers[code]
		var kind: MarkKind = repo.war_marks.get(m.type)
		if kind != null:
			var mark := Mark.new()
			mark.code = code
			mark.label = m.label
			mark.type = kind.type
			mark.at = m.at
			mark.note = kind.noted()
			out.append(mark)
	return out


## The marks within `km` of `at`, nearest first (ties in code order), at
## most `max_n`.
static func near(repo: DataRepository, at: Vector2, km: float, max_n: int) -> Array[Near]:
	var per_px := km_per_px(repo)
	var out: Array[Near] = []
	for m in all(repo):
		var d := m.at.distance_to(at) * per_px
		if d <= km:
			out.append(Near.new(m, d))
	out.sort_custom(func(a: Near, b: Near) -> bool:
		return a.km < b.km or (a.km == b.km and a.mark.code < b.mark.code))
	return out.slice(0, max_n)
