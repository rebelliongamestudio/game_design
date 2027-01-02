class_name Unit
extends StateRecord
## One unit of a kingdom's army: a row of ForceData.force.army_roster, keyed by its code (the pack's
## regiments split into units once, ArmySplit). What a unit IS: its realm, its home province, its
## name, where the pack places it, its men by arm, whether it is a fleet or the royal household,
## the regiment it was split from, the town it camps by, and the pack rows its men came from.
## Where it stands and what it does now is its Regiment (ForceData.regiments, foes).
## A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4): read with Units.row (null for none),
## assign after ForceData.unit_to_write.
##
## Each field is saved as what it is.

## The arms a unit counts its men in: the keys of military/unit_types.csv.
const ARMS: Array[String] = ["infantry", "archers", "cavalry", "artillery", "fleet", "axemen",
	"heavy_infantry", "militia", "spearman", "halberdier", "scale_infantry"]

var regiment_code := ""
var kingdom_code := ""
var province_code := ""
var label := ""
## Where the pack places it, pack px.
var x := 0.0
var y := 0.0
var infantry := 0
var archers := 0
var cavalry := 0
var artillery := 0
var fleet := 0
var axemen := 0
var heavy_infantry := 0
var militia := 0
var spearman := 0
var halberdier := 0
var scale_infantry := 0
var is_naval := false
var is_royal := false
## The regiment of the pack it was split from; "" for a fleet or a whole regiment.
var parent_code := ""
var camp_town := ""
@export_group(_UNLESS_AT_REST)
## The arm it was raised in, the unit it was split from and why (a message).
var organization_arm := ""
var organization_parent := ""
var organization_reason: Variant = null
## The figure it is drawn with when not its arm's (TownMilitia._FIGURE); "" for its arm's.
var figure := ""
var source_parts: Array[Part] = []
## Its company's code (data/army/companies.csv), "" for every other unit.
var company := ""


## A unit from a row shaped as its save.
static func from_row(d: Dictionary) -> Unit:
	var u := Unit.new()
	u.read(d)
	return u


## A regiment the pack opens with, whole, as a unit.
static func of(opening: OpeningRegiment) -> Unit:
	var u := Unit.new()
	u.regiment_code = opening.regiment_code
	u.kingdom_code = opening.kingdom_code
	u.province_code = opening.province_code
	u.label = opening.label
	u.x = opening.x
	u.y = opening.y
	for arm in opening.men:
		u.set_men(arm, opening.men[arm])
	u.is_naval = opening.is_naval
	return u


## Its men in `arm` (one of ARMS); 0 for any other key.
func men(arm: String) -> int:
	return int(get(arm)) if arm in ARMS else 0


## Its men by arm, every arm of ARMS: the counts a battle or a matchup weighs.
func arms() -> Dictionary:
	var out := {}
	for arm: String in ARMS:
		out[arm] = get(arm)
	return out


## Its men in `arm` set to `count`. A writer, so it touches first.
func set_men(arm: String, count: int) -> void:
	touch()
	set(arm, count)


## Its source parts set.
func set_parts(parts: Array[Part]) -> void:
	touch()
	_hold("source_parts")
	source_parts = parts


## Where the pack places it, pack px.
func at_px() -> Vector2:
	return Vector2(x, y)


## Its place set to `px`, rounded to the thousandth of a pixel as a row of the pack is.
func put_px(px: Vector2) -> void:
	touch()
	x = ("%.3f" % px.x).to_float()
	y = ("%.3f" % px.y).to_float()


func clone() -> Unit:
	return super() as Unit


## One pack row its men came from: its code and province, the arm, how many pieces of
## equipment, and the crew a piece needs.
class Part:
	extends StateRecord
	var regiment_code := ""
	var province_code := ""
	var arm := ""
	var equipment_count := 0
	var crew_per_element := 0
	@export_group(_UNLESS_AT_REST)
	var origin_basis := ""
	var origin_reason: Variant = null

	static func make(regiment: String, province: String, p_arm: String, count: int, crew: int) -> Part:
		var p := Part.new()
		p.regiment_code = regiment
		p.province_code = province
		p.arm = p_arm
		p.equipment_count = count
		p.crew_per_element = crew
		return p

	static func of(d: Dictionary) -> Part:
		var p := Part.new()
		p.read(d)
		return p
