class_name MonthYield
extends RefCounted
## What a month brings, in whole gold: the tax, the strategic goods and the civil goods of a
## province, of the realm, or of one purse's share of it (RealmEconomy). A province's and the realm's months also
## carry what of the goods of each pool the hazards took, which they would have brought besides
## (ManorEconomy.line_of); in a purse's share and a town's month those two stay 0. Derived, not saved.

var tax := 0
var strategic := 0
var civil := 0
var lost_strategic := 0
var lost_civil := 0


func _init(p_tax := 0, p_strategic := 0, p_civil := 0, p_lost_strategic := 0, p_lost_civil := 0) -> void:
	tax = p_tax
	strategic = p_strategic
	civil = p_civil
	lost_strategic = p_lost_strategic
	lost_civil = p_lost_civil


func add(other: MonthYield) -> void:
	tax += other.tax
	strategic += other.strategic
	civil += other.civil
	lost_strategic += other.lost_strategic
	lost_civil += other.lost_civil


## What the hazards took of a pool's goods, by its name.
func lost_of(pool: String) -> int:
	return lost_civil if pool == "civil" else lost_strategic


## One of the three by its name, as a table names it.
func of(pool: String) -> int:
	match pool:
		"tax": return tax
		"strategic": return strategic
		"civil": return civil
	return 0


func same_as(other: MonthYield) -> bool:
	return tax == other.tax and strategic == other.strategic and civil == other.civil \
		and lost_strategic == other.lost_strategic and lost_civil == other.lost_civil


func _to_string() -> String:
	return "tax %d, strategic %d, civil %d, lost %d and %d" % [tax, strategic, civil, lost_strategic, lost_civil]
