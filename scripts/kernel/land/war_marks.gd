class_name WarMarks
extends RefCounted
## The map's points of interest the WAR ROOM knows: a geography/markers.csv row whose type
## data/army/war_marks.csv lists. Public geography: no intel gate. Pure; marks in code order.


static func km_per_px(repo: DataRepository) -> float:
	return float(MapCoords.metres_per_pack_px(repo)) / 1000.0


## Every mark, code order: {code, label, type, at, note}.
static func all(repo: DataRepository) -> Array:
	var out: Array = []
	var codes: Array = repo.markers.keys()
	codes.sort()
	for code: String in codes:
		var m := repo.markers[code]
		var kind: MarkKind = repo.war_marks.get(m.type)
		if kind != null:
			out.append({"code": code, "label": m.label, "type": kind.type, "at": m.at, "note": kind.noted()})
	return out


## The marks within `km` of `at`, nearest first (ties in code order), at
## most `max_n`, each with its `distance_km`.
static func near(repo: DataRepository, at: Vector2, km: float, max_n: int) -> Array:
	var per_px := km_per_px(repo)
	var out: Array = []
	for m: Dictionary in all(repo):
		var d := (m["at"] as Vector2).distance_to(at) * per_px
		if d <= km:
			var e := m.duplicate()
			e["distance_km"] = d
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["distance_km"]) < float(b["distance_km"]) \
			or (float(a["distance_km"]) == float(b["distance_km"]) and String(a["code"]) < String(b["code"])))
	return out.slice(0, max_n)
