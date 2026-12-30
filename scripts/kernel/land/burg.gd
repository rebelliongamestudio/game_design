class_name Burg
extends PackPlace
## A town of the map pack: political/burgs.csv and economy/burgs.csv.

const CAPITALS_ONLY := -1   ## as the least people a town is drawn with: the capitals alone

var province_code := ""
var kingdom_code := ""       ## as the pack begins; who holds it now is MapOwnership's and SiegeSystem's
var is_capital := false
var is_port := false
var type := ""               ## River, Naval, Highland, …
var group := ""              ## fort, village, town, city or capital
var features: Array[String] = []
var culture_code := ""
var elevation_m := 0
var treasury := 0.0
var product := 0.0           ## what it makes in the pack's own measure


static func of(line: CsvLine) -> Burg:
	var out := Burg.new()
	out.code = line.text("burg_code")
	out.label = line.text("label")
	out.population = line.whole("population")
	out.at = line.point("x", "y")
	out.province_code = line.text("province_code")
	out.kingdom_code = line.text("kingdom_code")
	out.is_capital = line.flag("is_capital")
	out.is_port = line.flag("is_port")
	out.type = line.text("type")
	out.group = line.text("group")
	out.features = line.parts("features")
	out.culture_code = line.text("culture_code")
	out.elevation_m = line.whole("elevation_m")
	return out


func read_economy(line: CsvLine) -> void:
	treasury = line.number("treasury")
	product = line.number("product")


func has_walls() -> bool:
	return "walls" in features


## The best works it begins with: citadel, walls, or town for neither. What it has now: TownWalls.
func works() -> String:
	return "citadel" if "citadel" in features else ("walls" if has_walls() else "town")


func figure(field: String) -> Variant:
	match field:
		"treasury":
			return treasury
		"product":
			return product
	return null


## A town's own point in pack pixels; the origin for no such town.
static func px_of(repo: DataRepository, town: String) -> Vector2:
	return repo.burgs[town].at if repo.burgs.has(town) else Vector2.ZERO


## Whether the map draws `b` while only towns of `min_pop` people or more are shown (least_people_at).
static func is_drawn(b: Burg, min_pop: int) -> bool:
	return b.is_capital or (min_pop >= 0 and b.population >= min_pop)


## LOD rule from balance.csv. view_scale = screen px per native map px.
static func least_people_at(repo: DataRepository, view_scale: float) -> int:
	if view_scale >= repo.bal("map_lod_village_scale"):
		return 0
	if view_scale >= repo.bal("map_lod_town_scale"):
		return int(repo.bal("map_lod_town_pop"))
	return CAPITALS_ONLY
